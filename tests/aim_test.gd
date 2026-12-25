extends SceneTree
## Auto aim dan tombol tembak ON/OFF.
## godot --headless --path . -s tests/aim_test.gd

var failures := 0
var checks := 0
var game
var ids: Array = []
var p


func check(cond: bool, label: String) -> void:
	checks += 1
	print(("ok   " if cond else "GAGAL: ") + label)
	if not cond:
		failures += 1


func _init() -> void:
	_run.call_deferred()


func wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func hold(slot: String) -> void:
	game.sim.players[1]["weapons"][slot] = true
	game.sim.players[1]["slot"] = slot


## Letakkan iblis diam di sekitar pemain; sisanya disingkirkan jauh.
func stage(spots: Array) -> void:
	for i in ids.size():
		var e = game.enemies[ids[i]]
		e.set_physics_process(false)
		e.state = "frozen"
		e.anim = 0
		game.sim.enemies[ids[i]]["hp"] = 9999999
		e.global_position = p.global_position + (spots[i] if i < spots.size() else Vector3(-90, 0, 3 * i))
		e.force_update_transform()
	game.auto_aim.reset()
	await physics_frame
	await physics_frame


func hp(i: int) -> int:
	return game.sim.enemies[ids[i]]["hp"]


func tap(action: String) -> void:
	var touch = game.hud.touch
	var at: Vector2 = touch.center_of(action)
	touch._down(5, at)
	touch._up(5)


func key(code: Key, down := true) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)


func _run() -> void:
	game = load("res://scenes/Main.tscn").instantiate()
	game.profile.path = "user://aim_profile.json"
	root.add_child(game)
	await wait(0.5)
	check(game.auto_mode() and not game.auto_fire, "auto aim bawaan menyala, tembakan mulai OFF")
	game.toggle_auto_fire()
	check(not game.auto_fire, "tidak bisa dinyalakan dari lobby")
	game.toggle_ready()
	await wait(5.6)
	game.sim.god_mode = true
	game.sim.time_left = 0.1
	for i in 200:
		await wait(0.1)
		ids = game.sim.enemies.keys().filter(func(id): return game.enemies.has(id) and game.sim.enemies[id]["type"] == "walker")
		if ids.size() >= 6:
			break
	ids = ids.slice(0, 6)
	check(ids.size() == 6, "enam iblis hadir")
	# Iblis lain tidak ikut serta dan tidak ada yang datang lagi.
	game.sim.queue.clear()
	await wait(1.5)
	for eid in game.sim.enemies.keys():
		if not ids.has(eid):
			game.sim.damage_enemy(eid, 1, 9999999)
	p = game.players[1]
	var aim = game.auto_aim

	await stage([Vector3(0, 0, 6)])
	await wait(0.4)
	check(hp(0) == 9999999, "OFF: tidak menembak")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	game._unhandled_input(click)
	click = click.duplicate()
	click.pressed = false
	game._unhandled_input(click)
	await wait(0.6)
	var after := hp(0)
	check(game.auto_fire and after < 9999999, "satu klik lalu dilepas: terus menembak")
	await wait(0.4)
	check(hp(0) < after, "tetap menembak tanpa menahan tombol")
	await stage([Vector3(-5, 0, 0)])
	await wait(0.5)
	check(hp(0) < 9999999, "berputar sendiri ke iblis di arah lain")
	key(KEY_SPACE)
	await wait(0.1)
	key(KEY_SPACE, false)
	var stopped := hp(0)
	await wait(0.4)
	check(not game.auto_fire and hp(0) == stopped, "Spasi mematikan tembakan")

	# Pilihan sasaran.
	await stage([Vector3(0, 0, 9), Vector3(4, 0, 0)])
	check(aim.choose(p, "pistol") == ids[1], "iblis terdekat didahulukan")
	await stage([Vector3(0, 0, 3.0), Vector3(3.4, 0, 0)])
	game.enemies[ids[1]].anim = 1
	check(aim.choose(p, "pistol") == ids[1], "yang sedang menyerang didahulukan")
	await stage([Vector3(0, 0, 6.0), Vector3(6.4, 0, 0), Vector3(7.4, 0, 0), Vector3(8.4, 0, 0)])
	check(aim.choose(p, "pistol") == ids[1], "barisan iblis dipilih agar peluru tembus")
	await stage([Vector3(6.0, 0, 0), Vector3(0, 0, 5.7)])
	aim.target = ids[0]
	check(aim.choose(p, "pistol") == ids[0], "sasaran tidak berpindah bila selisihnya kecil")
	await stage([Vector3(0, 0, 21)])
	check(aim.choose(p, "shotgun") == 0, "di luar jangkauan shotgun diabaikan")
	# Jauh di luar layar, dan di balik bangunan.
	await stage([Vector3(0, 0, 21), Vector3(0, 0, 5)])
	check(aim.choose(p, "pistol") == ids[1], "yang dekat tetap didahulukan dari yang jauh")
	var spot := Vector3.ZERO
	var hidden := Vector3.ZERO
	for ix in range(-80, 80, 4):
		for iz in range(-68, 68, 4):
			var cell := Vector2i(ix, iz)
			if game.arena.astar.is_point_solid(cell):
				continue
			var at: Vector2 = game.arena.astar.get_point_position(cell)
			var there: Vector3 = Vector3(at.x, 0, at.y) + game.arena.global_position
			var far: float = there.distance_to(p.global_position)
			if far < 25.0 or far > 40.0 or game.homing.in_gate(there) or game.spectator_cam.is_position_in_frustum(there):
				continue
			if game.homing.open(p.global_position + Vector3(0, 1.1, 0), there + Vector3(0, 1.1, 0)):
				spot = there
			else:
				hidden = there
	for pair in [["di luar layar", spot], ["di balik bangunan", hidden]]:
		check(pair[1] != Vector3.ZERO, "ada titik %s" % pair[0])
		await stage([pair[1] - p.global_position])
		check(aim.choose(p, "pistol") == ids[0], "iblis %.0f m %s dipilih" % [pair[1].distance_to(p.global_position), pair[0]])
		game.auto_fire = true
		await wait(0.8)
		game.auto_fire = false
		check(hp(0) < 9999999, "dan kena: %d damage" % (9999999 - hp(0)))
	var gate = game.arena.gates.filter(func(g): return g.active)[0]
	await stage([gate.to_global(Vector3(0, 0, -3)) - p.global_position])
	check(aim.choose(p, "pistol") == 0, "iblis di dalam gerbang belum dibidik")
	var wall := StaticBody3D.new()
	wall.collision_layer = Build.WORLD
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3, 4, 0.2)
	cs.shape = box
	wall.add_child(cs)
	game.world.add_child(wall)
	wall.global_position = p.global_position + Vector3(0, 1.5, 2.0)
	await stage([Vector3(0, 0, 4), Vector3(7, 0, 0)])
	check(aim.choose(p, "pistol") == ids[1], "iblis di balik tembok dilewati")
	await stage([Vector3(0, 0, 4)])
	game.toggle_auto_fire()
	var shots: int = game.shots_shown
	await wait(0.4)
	check(game.shots_shown == shots, "tidak menembaki tembok")
	wall.queue_free()

	# Lari menghentikan tembakan sebentar, lalu lanjut sendiri.
	await stage([Vector3(0, 0, 6)])
	key(KEY_SHIFT)
	key(KEY_A)
	await wait(0.15)
	var ran := hp(0)
	await wait(0.35)
	check(p.sprinting and hp(0) == ran, "Shift: lari, tembakan berhenti")
	key(KEY_SHIFT, false)
	await wait(0.5)
	check(not p.sprinting and hp(0) < ran, "Shift dilepas: menembak lagi sambil berjalan")
	key(KEY_A, false)
	await wait(0.3)

	# Pisau hanya diayunkan bila kena.
	hold("knife")
	await stage([Vector3(0, 0, 9)])
	await wait(0.2)
	var before := hp(0)
	await wait(0.6)
	check(hp(0) == before and game._cd <= 0.0, "pisau diam saat iblis masih jauh")
	await stage([Vector3(0, 0, 1.4)])
	await wait(0.8)
	check(hp(0) < 9999999, "pisau mengenai iblis yang dekat")
	hold("pistol")

	# Panel terbuka.
	await stage([Vector3(0, 0, 6)])
	game.hud.open("settings")
	await wait(0.2)
	before = hp(0)
	await wait(0.4)
	check(hp(0) == before and game.auto_fire, "panel terbuka: berhenti, status ON tetap")
	game.hud.close()
	await wait(0.4)
	check(hp(0) < before, "panel ditutup: menembak lagi")

	# Tombol sentuh.
	game.profile.data["settings"]["force_touch"] = true
	game.apply_settings()
	await wait(0.2)
	check(not game.hud.touch.shown.has("ads"), "tombol BIDIK tidak perlu tampil")
	tap("fire")
	await wait(0.15)
	before = hp(0)
	await wait(0.3)
	check(not game.auto_fire and hp(0) == before, "ketuk TEMBAK: OFF")
	tap("fire")
	await wait(0.4)
	check(game.auto_fire and hp(0) < before and game.hud.touch.glowing["fire"], "ketuk lagi: ON dan tombol menyala")
	game.hud.touch.aim_vector = Vector2(1, 0)
	await wait(0.3)
	check(absf(angle_difference(p.yaw, TopDown.yaw_of(1, 0))) < 0.05, "geser sisi kanan: bidikan manual menang")
	game.hud.touch.aim_vector = Vector2.ZERO

	# Cara lama masih ada.
	game.auto_fire = false
	game.profile.data["settings"]["auto_aim"] = false
	await stage([Vector3(0, 0, 6)])
	game.hud.touch._down(5, game.hud.touch.center_of("fire"))
	await wait(0.4)
	before = hp(0)
	game.hud.touch._up(5)
	await wait(0.15)
	after = hp(0)
	await wait(0.3)
	check(before < 9999999 and hp(0) == after, "setelan mati: tahan untuk menembak seperti dulu")
	game.profile.data["settings"]["auto_aim"] = true

	# Biaya memilih sasaran.
	await stage([Vector3(3, 0, 3), Vector3(4, 0, 3), Vector3(5, 0, 3), Vector3(-3, 0, 3), Vector3(-4, 0, 3), Vector3(-5, 0, 3)])
	var started := Time.get_ticks_usec()
	for i in 200:
		aim.choose(p, "minigun")
	print("     memilih sasaran: %.3f ms" % ((Time.get_ticks_usec() - started) / 200000.0))

	game.auto_fire = true
	game.sim.god_mode = false
	game.sim.damage_player(1, 999)
	await wait(0.5)
	game.return_from_results()
	await wait(0.5)
	check(game.sim.phase == "LOBBY" and not game.auto_fire and not game._target_ring.visible, "kembali ke lobby: OFF")
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute("user://aim_profile.json" + suffix)
	print("%d pemeriksaan, %d gagal" % [checks, failures])
	game.audio.silence()
	await wait(0.1)
	quit(1 if failures > 0 else 0)
