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
	me["weapons"][weapon] = true
	me["slot"] = weapon
	me["cd"] = 0.0
	var p = game.players[1]
	var from: Vector3 = p.global_position
	for i in ids.size():
		game.sim.enemies[ids[i]]["hp"] = 5000
		game.enemies[ids[i]].set_physics_process(false)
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
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute("user://pierce_profile.json" + suffix)
	print("%d pemeriksaan, %d gagal" % [checks, failures])
	game.audio.silence()
	await wait(0.1)
	quit(1 if failures > 0 else 0)
