extends SceneTree
## Peluru menembus iblis tetapi berhenti di tembok.
## godot --headless --path . -s tests/pierce_test.gd

var failures := 0
var checks := 0
var game


func check(cond: bool, label: String) -> void:
	checks += 1
	print(("ok   " if cond else "GAGAL: ") + label)
	if not cond:
		failures += 1


func _init() -> void:
	_run.call_deferred()


func wait(seconds: float) -> void:
	await create_timer(seconds).timeout


## Jajarkan iblis di garis lurus lalu tembak sekali; hasilnya damage tiap iblis.
func volley(ids: Array, weapon: String, spots: Array) -> Array:
	var me: Dictionary = game.sim.players[1]
	me["weapons"][Cfg.kind(weapon)] = true
	me["arsenal"][Cfg.kind(weapon)] = weapon
	me["slot"] = Cfg.kind(weapon)
	me["cd"] = 0.0
	var p = game.players[1]
	var from: Vector3 = p.global_position
	for i in ids.size():
		game.sim.enemies[ids[i]]["hp"] = 5000
		game.enemies[ids[i]].set_physics_process(false)
		game.enemies[ids[i]].state = "chase"
		game.enemies[ids[i]].global_position = from + spots[i]
		game.enemies[ids[i]].force_update_transform()
	await physics_frame
	for i in ids.size():
		game.enemies[ids[i]].global_position = from + spots[i]
		game.enemies[ids[i]].force_update_transform()
	me["cd"] = 0.0
	game.handle_request(1, "attack", {"origin": from + Vector3(0, 1.1, 0), "dir": Vector3(0, 0, 1)})
	return ids.map(func(id): return 5000 - int(game.sim.enemies[id]["hp"]))


func _run() -> void:
	game = load("res://scenes/Main.tscn").instantiate()
	game.profile.path = "user://pierce_profile.json"
	root.add_child(game)
	await wait(0.5)
	game.toggle_ready()
	await wait(5.6)
	game.sim.god_mode = true
	game.sim.time_left = 0.1
	var ids: Array = []
	for i in 200:
		await wait(0.1)
		ids = game.sim.enemies.keys().filter(func(id): return game.enemies.has(id) and game.sim.enemies[id]["type"] == "walker")
		if ids.size() >= 6:
			break
	check(ids.size() >= 6, "enam iblis hadir")
	ids = ids.slice(0, 6)
	# Iblis lain disingkirkan agar tidak ikut tertembak.
	var line: Array = []
	for i in 6:
		line.append(Vector3(0, 0, 2.0 + i * 1.1))
	var got: Array = await volley(ids, "pistol", line)
	check(got == [34, 29, 25, 21, 18, 17], "satu peluru pistol menembus enam iblis, damage turun 15%% tiap iblis: %s" % [got])
	got = await volley(ids, "shotgun", line)
	check(got.all(func(d): return d > 0) and got[0] > got[5], "shotgun menembus barisan: %s" % [got])
	# Peluru pencari: nyaris kena berbelok, meleset jauh tetap meleset, belakang tidak dikejar.
	var one: Array = [ids[0]]
	var park: Array = []
	for i in 5:
		park.append(Vector3(0, 0, -6.0 - i))
	await volley(ids.slice(1), "pistol", park)
	for weapon in ["pistol", "shotgun", "rifle", "classic_pistol", "arcane_pistol", "arcane_rifle"]:
		got = await volley(one, weapon, [Vector3(1.1, 0, 8.0)])
		check(got[0] > 0, "%s berbelok ke iblis 1,1 m dari garis tembak: %s" % [weapon, got])
	# Minigun menyebar, jadi dihitung dari banyak tembakan.
	for weapon in ["minigun", "classic_minigun", "arcane_minigun"]:
		var rates: Array = []
		for off in [0.0, 1.1, 2.6]:
			var landed := 0
			await volley(one, weapon, [Vector3(off, 0, 8.0)])
			for i in 60:
				var before: int = game.sim.enemies[ids[0]]["hp"]
				game.sim.players[1]["cd"] = 0.0
				game.handle_request(1, "attack", {"origin": game.players[1].global_position + Vector3(0, 1.1, 0), "dir": Vector3(0, 0, 1)})
				landed += 1 if game.sim.enemies[ids[0]]["hp"] < before else 0
			rates.append(landed)
		check(rates[0] >= 57 and rates[1] >= 40 and rates[2] == 0, "%s kena dari 60 tembakan, iblis 0 / 1,1 / 2,6 m dari garis: %s" % [weapon, rates])
	got = await volley(one, "pistol", [Vector3(-1.1, 0, 8.0)])
	check(got == [34], "belokan kena badan, bukan kepala: %s" % [got])
	for spot in [Vector3(2.4, 0, 8.0), Vector3(1.6, 0, 3.0), Vector3(0.9, 0, -5.0)]:
		got = await volley(one, "pistol", [spot])
		check(got == [0], "bidikan jauh dari iblis tetap meleset di %s" % spot)
	got = await volley(ids.slice(0, 2), "pistol", [Vector3(1.0, 0, 6.0), Vector3(0, 0, 10.0)])
	check(got[0] == 0 and got[1] > 0, "tembakan yang sudah tepat tidak dibelokkan: %s" % [got])
	line = line.slice(0, 6)
	await volley(ids, "shotgun", line)
	for id in ids:
		game.sim.enemies[id]["hp"] = 5000000
	var shot_count := 0
	var started := Time.get_ticks_usec()
	for i in 100:
		game.sim.players[1]["cd"] = 0.0
		game.handle_request(1, "attack", {"origin": game.players[1].global_position + Vector3(0, 1.1, 0), "dir": Vector3(0, 0, 1)})
		shot_count += 1
	var each := (Time.get_ticks_usec() - started) / 1000.0 / shot_count
	check(each < 4.0, "satu tembakan shotgun ke barisan %.2f ms" % each)
	# Tembok di antara iblis pertama dan kedua.
	var wall := StaticBody3D.new()
	wall.collision_layer = Build.WORLD
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4, 4, 0.2)
	cs.shape = box
	wall.add_child(cs)
	game.world.add_child(wall)
	wall.global_position = game.players[1].global_position + Vector3(0, 1.5, 2.55)
	await physics_frame
	await physics_frame
	got = await volley(ids, "pistol", line)
	check(got == [34, 0, 0, 0, 0, 0], "tembok menghentikan peluru: %s" % [got])
	got = await volley(one, "pistol", [Vector3(0.9, 0, 6.0)])
	check(got == [0], "peluru tidak berbelok menembus tembok: %s" % [got])
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute("user://pierce_profile.json" + suffix)
	print("%d pemeriksaan, %d gagal" % [checks, failures])
	game.audio.silence()
	await wait(0.1)
	quit(1 if failures > 0 else 0)
