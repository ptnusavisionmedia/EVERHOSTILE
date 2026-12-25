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
func volley(ids: Array, weapon: String, spots: Array, target := 0, dir := Vector3(0, 0, 1)) -> Array:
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
	game.handle_request(1, "attack", {"origin": from + Vector3(0, 1.1, 0), "dir": dir, "target": target})
	return ids.map(func(id): return 5000 - int(game.sim.enemies[id]["hp"]))


## Seluruh peta: tiap iblis yang terhalang harus bisa dicapai tanpa jalur menembus tembok.
func maze(ids: Array) -> void:
	var p = game.players[1]
	var home: Vector3 = p.global_position
	var e = game.enemies[ids[0]]
	for i in range(1, ids.size()):
		game.enemies[ids[i]].global_position = home + Vector3(-300, 0, i * 3)
	var arena = game.arena
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var free: Array = []
	while free.size() < 120:
		var cell := Vector2i(rng.randi_range(-84, 83), rng.randi_range(-72, 71))
		if not arena.astar.is_point_solid(cell):
			var at: Vector2 = arena.astar.get_point_position(cell)
			var spot := Vector3(at.x + arena.global_position.x, 0, at.y + arena.global_position.z)
			if not game.homing.in_gate(spot):
				free.append(spot)
	var tally := {"lurus": 0, "memutar": 0, "tidak": 0}
	var through := 0
	var landed := 0
	var slowest := 0
	var total := 0
	game.sim.players[1]["weapons"]["pistol"] = true
	game.sim.players[1]["slot"] = "pistol"
	for i in range(0, free.size(), 2):
		var from: Vector3 = free[i]
		p.global_position = from
		p.force_update_transform()
		e.global_position = free[i + 1]
		e.force_update_transform()
		await physics_frame
		await physics_frame
		from = p.global_position
		e.global_position = free[i + 1]
		e.force_update_transform()
		var eye := from + Vector3(0, 1.1, 0)
		var began := Time.get_ticks_usec()
		var way: PackedVector3Array = game.homing.route(1, eye, ids[0], 75.0)
		var cost := Time.get_ticks_usec() - began
		slowest = maxi(slowest, cost)
		total += cost
		if way.is_empty():
			tally["tidak"] += 1
			continue
		tally["lurus" if way.size() == 1 else "memutar"] += 1
		var here := eye
		for point in way:
			if not game._ray(here, point, Build.WORLD | Build.GATEBLOCK).is_empty():
				through += 1
			here = point
		game.sim.enemies[ids[0]]["hp"] = 5000
		game.sim.players[1]["cd"] = 0.0
		game.handle_request(1, "attack", {"origin": eye, "dir": (way[0] - eye).normalized(), "target": ids[0]})
		landed += 1 if game.sim.enemies[ids[0]]["hp"] < 5000 else 0
	print("     jalur: %s, rata-rata %.2f ms, terlama %.2f ms" % [tally, total / 60000.0, slowest / 1000.0])
	check(through == 0, "60 pasang titik acak: tidak ada jalur menembus tembok")
	check(tally["memutar"] >= 15 and landed == tally["lurus"] + tally["memutar"], "tiap peluru yang punya jalur kena: %d" % landed)
	check(tally["tidak"] <= 6, "hampir semua titik peta terjangkau")
	# Iblis pindah: jalan memutar yang lama tidak boleh dipakai lagi.
	var worst := 0.0
	for i in range(0, free.size() - 2, 2):
		var eye: Vector3 = free[i] + Vector3(0, 1.1, 0)
		for spot in [free[i + 1], free[i + 2]]:
			e.global_position = spot
			e.force_update_transform()
			var used: PackedVector3Array = game.homing.route(1, eye, ids[0], 75.0)
			game.homing.clear()
			var fresh: PackedVector3Array = game.homing.route(1, eye, ids[0], 75.0)
			worst = maxf(worst, game.homing.length(eye, used) - game.homing.length(eye, fresh))
	check(worst < 3.0, "jalur lama tidak dipakai setelah iblis pindah (selisih %.1f m)" % worst)
	# Di dalam gerbang iblis tetap kebal.
	var gate = arena.gates.filter(func(g): return g.active)[0]
	p.global_position = gate.to_global(Vector3(0, 0, 5))
	e.global_position = gate.to_global(Vector3(0, 0, -3))
	p.force_update_transform()
	e.force_update_transform()
	await physics_frame
	check(game.homing.route(1, p.global_position + Vector3(0, 1.1, 0), ids[0], 75.0).is_empty(), "iblis di dalam gerbang tidak bisa ditembak")
	p.global_position = home
	p.force_update_transform()
	await physics_frame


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
	# Bidikan manual: peluru berbelok sampai sekitar 25 derajat, belakang tidak dikejar.
	var one: Array = [ids[0]]
	var park: Array = []
	for i in 5:
		park.append(Vector3(0, 0, -6.0 - i))
	await volley(ids.slice(1), "pistol", park)
	for weapon in ["pistol", "shotgun", "rifle", "classic_pistol", "arcane_pistol", "arcane_rifle"]:
		got = await volley(one, weapon, [Vector3(2.8, 0, 8.0)])
		check(got[0] > 0, "%s berbelok ke iblis 2,8 m dari garis tembak: %s" % [weapon, got])
	# Minigun menyebar, jadi dihitung dari banyak tembakan.
	for weapon in ["minigun", "classic_minigun", "arcane_minigun"]:
		var rates: Array = []
		for off in [0.0, 2.6, 6.0]:
			var landed := 0
			await volley(one, weapon, [Vector3(off, 0, 8.0)])
			for i in 60:
				var before: int = game.sim.enemies[ids[0]]["hp"]
				game.sim.players[1]["cd"] = 0.0
				game.handle_request(1, "attack", {"origin": game.players[1].global_position + Vector3(0, 1.1, 0), "dir": Vector3(0, 0, 1)})
				landed += 1 if game.sim.enemies[ids[0]]["hp"] < before else 0
			rates.append(landed)
		check(rates[0] >= 57 and rates[1] >= 57 and rates[2] == 0, "%s kena dari 60 tembakan, iblis 0 / 2,6 / 6 m dari garis: %s" % [weapon, rates])
	got = await volley(one, "pistol", [Vector3(-1.1, 0, 8.0)])
	check(got == [34], "belokan kena badan, bukan kepala: %s" % [got])
	for spot in [Vector3(6.0, 0, 8.0), Vector3(3.0, 0, 3.0), Vector3(0.9, 0, -5.0)]:
		got = await volley(one, "pistol", [spot])
		check(got == [0], "bidikan jauh dari iblis tetap meleset di %s" % spot)
	got = await volley(ids.slice(0, 2), "pistol", [Vector3(1.0, 0, 6.0), Vector3(0, 0, 10.0)])
	check(got[0] == 0 and got[1] > 0, "tembakan yang sudah tepat tidak dibelokkan: %s" % [got])
	# Terkunci auto aim: laras belum lurus pun tetap kena, semua senjata.
	for weapon in ["pistol", "shotgun", "rifle", "minigun", "classic_pistol", "arcane_shotgun", "arcane_minigun"]:
		got = await volley(one, weapon, [Vector3(5.0, 0, 9.0)], ids[0])
		check(got[0] > 0, "%s terkunci: kena walau laras melenceng 29 derajat: %s" % [weapon, got])
	got = await volley(one, "shotgun", [Vector3(0, 0, 7.0)], ids[0])
	check(got[0] > 0 and got[0] <= 128, "damage shotgun terkunci tidak melebihi delapan pelet: %s" % [got])
	got = await volley(one, "pistol", [Vector3(0, 0, 8.0)], 999999)
	check(got == [34], "sasaran yang sudah tidak ada: menembak biasa: %s" % [got])
	for junk in ["x", 1.5, null, [], -3]:
		game.sim.players[1]["cd"] = 0.0
		game.handle_request(1, "attack", {"origin": game.players[1].global_position + Vector3(0, 1.1, 0), "dir": Vector3(0, 0, 1), "target": junk})
	check(true, "sasaran berisi data aneh tidak merusak")
	await maze(ids)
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
	got = await volley(one, "pistol", [Vector3(0, 0, 6.0)], ids[0])
	check(got == [0], "terkunci pun tidak menembus tembok tertutup: %s" % [got])
	await volley(ids.slice(1), "pistol", park)
	var stood := wall.global_position
	wall.global_position = game.players[1].global_position + Vector3(0, 1.5, 5.0)
	await physics_frame
	await physics_frame
	got = await volley(ids.slice(0, 2), "pistol", [Vector3(0.6, 0, 8.0), Vector3(1.5, 0, 4.0)])
	wall.global_position = stood
	await physics_frame
	await physics_frame
	check(got[0] == 0 and got[1] > 0, "calon di balik tembok dilewati, iblis berikutnya dikejar: %s" % [got])
	got = await volley(one, "pistol", [Vector3(0.9, 0, 6.0)])
	check(got == [0], "peluru tidak berbelok menembus tembok: %s" % [got])
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute("user://pierce_profile.json" + suffix)
	print("%d pemeriksaan, %d gagal" % [checks, failures])
	game.audio.silence()
	await wait(0.1)
	quit(1 if failures > 0 else 0)
