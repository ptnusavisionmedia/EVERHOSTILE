extends SceneTree
## Kamera atas dan first person, tembakan ditahan, peluru yang mengejar, dan rangka prajurit.
## godot --headless --path . -s tests/view_test.gd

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


## Letakkan zombie diam di sekitar pemain; sisanya disingkirkan jauh.
func stage(spots: Array) -> void:
	for i in ids.size():
		var e = game.enemies[ids[i]]
		e.set_physics_process(false)
		e.state = "frozen"
		e.set_anim(0)
		e.stuck_time = 0.0         # zombie yang sengaja dibekukan bukan zombie macet
		game.sim.enemies[ids[i]]["hp"] = 9999999
		e.global_position = p.global_position + (spots[i] if i < spots.size() else Vector3(-90, 0, 3 * i))
		e.force_update_transform()
	game.seeker.reset()
	await physics_frame
	await physics_frame


func hp(i: int) -> int:
	return game.sim.enemies[ids[i]]["hp"]


func click(down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = down
	game._unhandled_input(ev)
	game._mouse_aim = false        # tidak ada kursor sungguhan di pengujian


func press(code: Key) -> void:
	key(code)
	await wait(0.08)
	key(code, false)
	await wait(0.05)


func key(code: Key, down := true) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)


func _run() -> void:
	game = load("res://scenes/Main.tscn").instantiate()
	game.profile.path = "user://view_profile.json"
	root.add_child(game)
	await wait(0.5)
	check(not game.first_person(), "lobby memakai kamera biasa")
	game.toggle_view()
	check(game.profile.data["settings"]["camera_view"] == "top", "V tidak berpengaruh di lobby")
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
	check(ids.size() == 6, "enam zombie hadir")
	# Zombie lain tidak ikut serta dan tidak ada yang datang lagi.
	game.sim.queue.clear()
	await wait(1.5)
	for eid in game.sim.enemies.keys():
		if not ids.has(eid):
			game.sim.damage_enemy(eid, 1, 9999999)
	p = game.players[1]
	var seeker = game.seeker
	await rig_checks()

	# --- Tembakan ditahan, kamera atas ---
	var south := TopDown.yaw_of(0, 1)
	p.yaw = south
	game._mouse_aim = false
	await stage([Vector3(0, 0, 6)])
	await wait(0.4)
	check(hp(0) == 9999999, "tidak ditahan: tidak menembak")
	click(true)
	await wait(0.6)
	var after := hp(0)
	check(after < 9999999, "klik ditahan: menembak")
	await wait(0.5)
	check(hp(0) < after, "tetap ditahan: terus menembak")
	click(false)
	await wait(0.15)
	after = hp(0)
	await wait(0.4)
	check(hp(0) == after, "klik dilepas: berhenti")
	key(KEY_SPACE)
	await wait(0.5)
	key(KEY_SPACE, false)
	await wait(0.15)
	var stopped := hp(0)
	check(stopped < after, "Spasi ditahan juga menembak")
	await wait(0.3)
	check(hp(0) == stopped, "Spasi dilepas: berhenti")

	# --- Peluru mengejar, pemain tidak diputar ---
	await stage([Vector3(4, 0, 5)])
	p.yaw = south
	click(true)
	await wait(0.6)
	click(false)
	check(hp(0) < 9999999, "zombie 39 derajat dari arah hadap tetap kena")
	check(absf(angle_difference(p.yaw, south)) < 0.001, "arah hadap tidak diputar otomatis")
	await stage([Vector3(0, 0, -5)])
	p.yaw = south
	click(true)
	await wait(0.6)
	click(false)
	check(hp(0) == 9999999 and seeker.target == 0, "zombie di belakang tidak dikejar")
	check(absf(angle_difference(p.yaw, south)) < 0.001, "dan pemain tidak berbalik sendiri")

	# --- Pilihan sasaran ---
	p.yaw = south
	await stage([Vector3(0, 0, 11), Vector3(2, 0, 4)])
	check(seeker.choose(p, "pistol") == ids[1], "zombie terdekat didahulukan")
	await stage([Vector3(0, 0, 21)])
	check(seeker.choose(p, "shotgun") == 0, "di luar jangkauan shotgun diabaikan")
	await stage([Vector3(6, 0, 5), Vector3(0.5, 0, 8)])
	check(seeker.choose(p, "pistol") == ids[1], "yang lebih searah laras didahulukan")
	var wall := StaticBody3D.new()
	wall.collision_layer = Build.WORLD
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3, 4, 0.2)
	cs.shape = box
	wall.add_child(cs)
	game.world.add_child(wall)
	wall.global_position = p.global_position + Vector3(0, 1.5, 2.0)
	await stage([Vector3(0, 0, 4), Vector3(6, 0, 5)])
	check(seeker.choose(p, "pistol") == ids[1], "zombie di balik tembok dilewati")
	wall.queue_free()
	var inside := Vector3(0, 0, -6)
	await stage([inside])
	game.enemies[ids[0]].set_anim(3)
	p.yaw = TopDown.yaw_of(inside.x, inside.z)
	check(seeker.choose(p, "pistol") == 0, "zombie yang masih bangkit belum dikejar")
	game.enemies[ids[0]].set_anim(0)

	# --- First person ---
	await press(KEY_V)
	await wait(0.5)
	check(game.first_person() and game._blend == 1.0, "V: pindah ke first person")
	check(game.viewmodel.visible and game.viewmodel._gun.mesh != null and game.viewmodel._hands.body.visible, "senjata dan tangan tampil")
	check(not p._rig.visible, "badan sendiri tidak menutupi kamera")
	check(game.spectator_cam.global_position.distance_to(p.eye_position()) < 0.25, "kamera di mata pemain")
	var turned: float = p.yaw
	game.turn_camera(Vector2(30, -10))
	check(absf(angle_difference(turned, p.yaw) + deg_to_rad(30)) < 0.01 and absf(p.pitch - deg_to_rad(10)) < 0.01, "geser kamera memutar pandangan")
	game.turn_camera(Vector2(0, -400))
	check(p.pitch <= 1.401, "pandangan tidak bisa terbalik")
	for id in ["pistol", "shotgun", "rifle", "minigun"]:
		hold(Cfg.kind(id))
		await wait(0.3)
		check(hands_on_gun(), "tangan menempel di senjata: %s" % id)
		# Ujung laras tetap di kanan bawah titik bidik, jadi bidikan tidak tertutup.
		var tip: Vector3 = game.spectator_cam.global_transform.affine_inverse() * game.viewmodel.muzzle_world()
		check(tip.z < 0.0 and tip.x / -tip.z > 0.04 and tip.y / -tip.z < -0.04, "senjata tidak menutupi bidikan: %s" % id)
	var View = game.viewmodel.get_script()
	for id in Cfg.WEAPONS:
		var fits: Array = View.rest(id)
		var top := [-INF, -INF]
		var wide := [INF, -INF]
		for aim in 2:
			for v in Models3D.weapon_arena_mesh(id).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				var q: Vector3 = fits[aim] * v
				if q.z < -0.16:
					var tall: float = -q.z * tan(deg_to_rad(View.LENS[aim] * 0.5))
					top[aim] = maxf(top[aim], q.y / tall)
					if aim == 0 and q.y / tall > -1.0:
						wide = [minf(wide[0], q.x / tall), maxf(wide[1], q.x / tall)]
		check(top[0] < -0.15 and top[1] < -0.05, "%s: bagian tertinggi di bawah titik bidik (%.2f, membidik %.2f)" % [id, top[0], top[1]])
		check(wide[0] > -0.15 and wide[1] > 0.3 and wide[1] - wide[0] > 0.35, "%s: di kanan bawah dan terlihat jelas (%.2f sampai %.2f)" % [id, wide[0], wide[1]])
	# Setelan FOV hanya melebarkan dunia; senjata di layar tetap sama besar.
	var spots: Array = []
	for fov in [60.0, 100.0]:
		game.profile.data["settings"]["fov"] = fov
		await wait(0.1)
		game.viewmodel._time = 0.0
		var there: Vector3 = game.spectator_cam.global_transform.affine_inverse() * game.viewmodel.muzzle_world()
		spots.append(Vector2(there.x, there.y) / -there.z / tan(deg_to_rad(game.spectator_cam.fov * 0.5)))
	game.profile.data["settings"]["fov"] = 75
	check(spots[0].distance_to(spots[1]) < 0.03, "FOV pemain tidak mengubah letak senjata di layar (%.3f)" % spots[0].distance_to(spots[1]))
	hold("pistol")
	p.pitch = 0.0
	p.yaw = south
	await stage([Vector3(1.2, 0, 7), Vector3(0, 0, -5)])
	var flown: int = game.fx._bolts[p.weapon].shown
	click(true)
	await wait(0.7)
	click(false)
	check(game.fx._bolts[p.weapon].shown > flown, "model peluru keluar dari laras")
	check(hp(0) < 9999999 and hp(1) == 9999999, "ditahan: yang di layar kena, yang di belakang tidak")
	check(absf(angle_difference(p.yaw, south)) < 0.001 and p.pitch == 0.0, "kamera tidak ditarik ke zombie")
	await stage([Vector3(6, 0, 0.8)])
	check(seeker.choose(p, "pistol", true) == 0, "zombie di luar tepi layar tidak dikejar")

	# Efek peluru: tiap senjata api punya modelnya, habis terbang tidak ada yang tersisa.
	for id in Cfg.WEAPONS:
		var muzzle: Vector3 = p.eye_position()
		for i in 60:
			game.fx.tracer(id, muzzle, muzzle + Vector3(0, 0, 12))
			game.fx.snake(id, game.fx.swerve(muzzle, muzzle + Vector3(3, 0, 8), muzzle + Vector3(4, 0, 12), Vector3(0, 0, 1), 6.0))
		check(game.fx._bolts[id].used == game.fx._bolts[id].COUNT, "peluru berlebih memakai tempat lama: %s" % id)
	var waiting: int = game.fx._later.size()
	game.fx.impact(p.eye_position() + Vector3(0, 0, 9), Vector3(0, 0, 1), "pistol", 0.12)
	check(game.fx._later.size() == waiting + 1, "hantaman tembok menunggu pelurunya sampai")
	await wait(0.8)
	var left := 0
	for id in game.fx._bolts:
		left += game.fx._bolts[id].used
	check(left == 0 and game.fx._later.is_empty(), "peluru yang sudah sampai tidak digambar lagi")

	# Lari: menahan tembak didahulukan, dilepas langsung lari.
	await stage([Vector3(0, 0, 9)])
	p.yaw = south
	key(KEY_SHIFT)
	key(KEY_W)
	await wait(0.3)
	check(p.sprinting, "Shift + W: lari")
	click(true)
	await wait(0.3)
	check(not p.sprinting and hp(0) < 9999999, "tembak ditahan saat lari: menembak sambil berjalan")
	click(false)
	await wait(0.2)
	check(p.sprinting, "dilepas: lari lagi")
	await stage([Vector3(0, 0, 9)])      # posisi awal lagi, supaya tidak menabrak tembok
	p.yaw = south
	game.ads = true
	await wait(0.4)
	check(p.sprinting and Vector2(p.velocity.x, p.velocity.z).length() > Cfg.WALK_SPEED, "membidik sambil lari: tidak melambat")
	check(game.ads and game._zoom > 0.9, "tetap membidik saat lari")
	game.ads = false
	key(KEY_SHIFT, false)
	key(KEY_W, false)
	await stage([Vector3(0, 0, 7)])
	await wait(0.2)

	# Panel terbuka.
	click(true)
	game.hud.open("settings")
	await wait(0.2)
	var before := hp(0)
	await wait(0.4)
	check(hp(0) == before and not game.wants_mouse(), "panel terbuka: berhenti, kursor dilepas")
	game.hud.close()
	click(false)

	# Tombol sentuh.
	game.profile.data["settings"]["force_touch"] = true
	game.apply_settings()
	await wait(0.2)
	var touch = game.hud.touch
	check(touch.shown.has("view"), "tombol KAMERA tampil")
	await stage([Vector3(0, 0, 7)])
	p.yaw = south
	p.pitch = 0.0
	touch._down(5, touch.center_of("fire"))
	await wait(0.5)
	before = hp(0)
	check(before < 9999999, "TEMBAK ditekan: menembak")
	touch._drag(5, touch.center_of("fire") + Vector2(40, 0))
	await wait(0.1)
	check(angle_difference(south, p.yaw) < -0.02, "jari di TEMBAK juga memutar kamera")
	touch._up(5)
	await wait(0.15)
	before = hp(0)
	await wait(0.4)
	check(hp(0) < before and game.fire_held(), "sekali ketuk: terus menembak setelah jari diangkat")
	touch._down(5, touch.center_of("fire"))
	touch._drag(5, touch.center_of("fire") + Vector2(60, 0))
	touch._up(5)
	check(game.fire_held(), "TEMBAK digeser untuk membidik: tidak mati")
	touch._down(5, touch.center_of("fire"))
	touch._up(5)
	await wait(0.15)
	before = hp(0)
	await wait(0.3)
	check(hp(0) == before and not game.fire_held(), "ketuk lagi: berhenti")
	# Di HP area aman tergeser lubang kamera: sentuhan memakai koordinat layar.
	var area: Control = game.hud.safe_area
	var home := area.position
	area.position = home + Vector2(90, 0)
	var event := InputEventScreenTouch.new()
	event.index = 6
	event.pressed = true
	event.position = touch.get_global_transform_with_canvas() * (touch.center_of("fire") + Vector2(touch.radius_of("fire") * 0.9, 0))
	touch._input(event)
	check(game.fire_held(), "area aman tergeser: tepi tombol tetap bisa ditekan")
	touch.release_all()
	area.position = home
	touch._down(6, touch.center_of("fire"))
	touch._up(6)
	touch._down(5, touch.center_of("view"))
	touch._up(5)
	await wait(0.6)
	check(game.fire_held(), "ganti kamera: tembak otomatis tetap menyala")
	touch.release_all()
	check(not game.first_person() and game._blend == 0.0 and not game.viewmodel.visible and p._rig.visible, "tombol KAMERA: kembali ke kamera atas")
	await wait(0.3)
	# Stik bidik mengubah arah tembak tanpa menyalakan tembakan.
	check(touch.shown.has("aim"), "stik bidik tampil di kamera atas")
	touch._down(7, touch.center_of("aim") + Vector2(touch.radius_of("aim") * 0.8, 0))
	await wait(0.15)
	check(absf(angle_difference(p.yaw, TopDown.yaw_of(1, 0))) < 0.05 and not game.fire_held(), "stik ke kanan: menghadap kanan, belum menembak")
	touch._down(5, touch.center_of("fire"))
	touch._drag(7, touch.center_of("aim") + Vector2(0, -touch.radius_of("aim")))
	touch._up(5)
	await wait(0.15)
	check(absf(angle_difference(p.yaw, TopDown.yaw_of(0, -1))) < 0.05 and game.fire_held(), "menembak sambil mengubah arah; tombol dilepas, arah stik tetap")
	touch._up(7)
	check(touch.aim_vector == Vector2.ZERO and touch.aim_stick == Vector2.ZERO, "stik dilepas: kenop kembali ke tengah")
	touch.release_all()
	check(not game._sky.visible and game.arena.foliage[0].visibility_range_end == 0.0, "langit dan batas jarak rumput dimatikan")
	game.profile.data["settings"]["force_touch"] = false
	game.apply_settings()

	# Biaya memilih sasaran.
	await stage([Vector3(3, 0, 3), Vector3(4, 0, 3), Vector3(5, 0, 3), Vector3(-3, 0, 3), Vector3(-4, 0, 3), Vector3(-5, 0, 3)])
	var started := Time.get_ticks_usec()
	for i in 200:
		seeker.choose(p, "minigun")
	print("     memilih sasaran: %.3f ms" % ((Time.get_ticks_usec() - started) / 200000.0))

	game.set_camera_view("fps")
	await wait(0.5)
	game.sim.god_mode = false
	game.sim.damage_player(1, 999)
	await wait(0.6)
	game.return_from_results()
	await wait(0.6)
	check(game.sim.phase == "LOBBY" and not game.viewmodel.visible and not game._sky.visible and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "kembali ke lobby: kamera, senjata, dan kursor normal")
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute("user://view_profile.json" + suffix)
	print("%d pemeriksaan, %d gagal" % [checks, failures])
	game.audio.silence()
	await wait(0.1)
	quit(1 if failures > 0 else 0)


## Jarak telapak kanan ke pegangan senjata.
func hands_on_gun() -> bool:
	var rig = game.viewmodel._hands
	var seat: Array = rig.grip("r", rig.gun.transform)
	return rig.bone_at("hand_r").distance_to(seat[0]) < 0.02 and rig.bone_at("hand_l").distance_to(rig.grip("l", rig.gun.transform)[0]) < 0.02


## Rangka: kaki menapak tanpa meluncur, sendi utuh, tangan di senjata, 8 arah, tiap jenis senjata.
func rig_checks() -> void:
	for file in ["soldier", "soldier_arena", "soldier_hands", "soldier_hands_arena"]:
		var mesh: ArrayMesh = Models3D.soldier_mesh(file)
		var arrays := mesh.surface_get_arrays(0)
		var pull: PackedByteArray = arrays[Mesh.ARRAY_CUSTOM3]
		var joint: PackedByteArray = arrays[Mesh.ARRAY_CUSTOM2]
		var worst := 255
		var top := 0
		for i in pull.size() / 4:
			worst = mini(worst, pull[i * 4] + pull[i * 4 + 1] + pull[i * 4 + 2] + pull[i * 4 + 3])
			for k in 4:
				top = maxi(top, joint[i * 4 + k])
		check(mesh.get_meta("bones").size() == 51 and worst > 240 and top < 51, "%s: 51 tulang, tiap titik terikat (bobot terkecil %d)" % [file, worst])
	var slide := 0.0
	var loose := 0.0
	var sunk := 0.0
	var steps := 0
	for id in ["pistol", "shotgun", "rifle", "minigun"]:
		var rig := SoldierRig.new()
		game.world.add_child(rig)
		rig.setup(Models3D.soldier_mesh("soldier_arena"), Look.soldier("soldier_arena"), Color.RED)
		rig.hold(id, Models3D.weapon_arena_mesh(id))
		for turn in 8:
			rig.velocity = Vector3(0, 0, -4.2).rotated(Vector3.UP, TAU * turn / 8.0)
			for i in 40:
				rig.advance(1.0 / 60.0)
			var old := [rig.bone_at("foot_r"), rig.bone_at("foot_l")]
			for i in 60:
				rig.advance(1.0 / 60.0)
				var now := [rig.bone_at("foot_r"), rig.bone_at("foot_l")]
				for n in 2:
					sunk = minf(sunk, now[n].y - 0.095)
					# Telapak yang rata di tanah harus bergerak mundur persis secepat badan maju.
					if now[n].y < 0.100 and old[n].y < 0.100:
						slide = maxf(slide, ((now[n] - old[n]) * 60.0 + rig.velocity).length())
						steps += 1
				old = now
				var seat: Array = rig.grip("r", rig.gun.transform)
				loose = maxf(loose, rig.bone_at("hand_r").distance_to(seat[0]))
		rig.queue_free()
	check(steps > 200 and slide < 1.0, "kaki menapak, tidak meluncur: paling besar %.2f m/s dari 4,2 (%d contoh)" % [slide, steps])
	check(sunk > -0.01, "kaki tidak tembus lantai: %.3f m" % sunk)
	check(loose < 0.03, "tangan kanan tetap di pegangan: selisih %.3f m" % loose)
