extends SceneTree
## Skill senjata tahap 4: pengisian, pemicu, damage, dan batasnya.
## Jalankan: godot --headless --path . -s tests/skill_test.gd

const Sim := preload("res://scripts/match_sim.gd")
var checks := 0
var failed := 0
var game


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		print("GAGAL ", label)


func _family(weapon: String) -> void:
	var skill: Dictionary = Cfg.SKILLS[weapon]
	var key: String = skill["key"]
	var sim = game.sim
	for eid in game.enemies.keys():
		sim.damage_enemy(eid, 0, 999999)
	var me = sim.players[1]
	me["arsenal"]["minigun"] = weapon
	me["weapons"] = Cfg.TIERS.duplicate()
	me["slot"] = "minigun"
	me["tier"] = 3
	me["charge"] = 0
	check(Sim.held(me) == weapon, key + ": senjata di tangan")
	# Pengisian: hanya pemicunya sendiri, tepat sampai penuh.
	for i in skill["need"] - 1:
		sim._charge(1, skill["by"])
	sim._charge(1, "kills" if skill["by"] == "shots" else "shots")
	check(me["charge"] == skill["need"] - 1 and sim.ready_skill(1) == "", key + ": belum penuh")
	me["slot"] = "pistol"
	sim._charge(1, skill["by"])
	check(me["charge"] == skill["need"] - 1, key + ": senjata lain tidak mengisi")
	me["slot"] = "minigun"
	for i in 3:
		sim._charge(1, skill["by"])
	check(me["charge"] == skill["need"] and sim.ready_skill(1) == weapon, key + ": penuh dan tidak lewat batas")
	me["life"] = "down"
	check(sim.ready_skill(1) == "", key + ": tidak keluar saat tumbang")
	me["life"] = "active"
	# Tunggu zombie datang sendiri, lalu skill harus keluar sekali.
	# Tanpa menembak, atau menembak menjauhi zombie, skill tidak boleh keluar.
	var before: int = game.skills.used.get(key, 0)
	var foe = await _nearest()
	for i in 40:
		await physics_frame
	check(game.skills.used.get(key, 0) == before, key + ": menunggu tembakan")
	var away: Vector3 = -_toward(foe)
	check(game.skills._targets_near(game.players[1], away).all(func(e): return away.dot(_toward(e)) >= Cfg.SKILL_CONE - 0.01), key + ": sasaran hanya di arah tembak")
	var kills: int = me["kills"]
	var limit := 60 * 40
	while game.skills.used.get(key, 0) == before and limit > 0:
		limit -= 1
		foe = await _nearest()
		game.skills.fired(1, _toward(foe))
		await physics_frame
	var cast: Dictionary = game.skills._casts[0]
	var ahead: Array = [cast["at"]] if key in ["kraken", "grave", "eclipse"] else cast["shots"].map(func(s): return s["goal"])
	check(ahead.all(func(at): return Vector3(at.x - game.players[1].global_position.x, 0, at.z - game.players[1].global_position.z).normalized().dot(cast["dir"]) > Cfg.SKILL_CONE - 0.05), key + ": keluar ke arah tembak")
	check(game.skills.used.get(key, 0) == before + 1, key + ": keluar saat zombie mendekat")
	check(me["charge"] == 0, key + ": pengisi kembali kosong")
	var low := 0
	limit = 60 * 8
	while game.skills.active() > 0 and limit > 0:
		limit -= 1
		for e in game.enemies.values():
			low = maxi(low, int(game.skills.grip(e) != Vector3.ZERO))
		await physics_frame
	check(game.skills.active() == 0, key + ": selesai dan dibersihkan")
	check(me["kills"] > kills, key + ": kill dihitung untuk pemilik (%d)" % (me["kills"] - kills))
	check(me["charge"] == 0, key + ": kill dari skill tidak mengisi skill berikutnya")
	check(low == int(key in ["kraken", "grave", "eclipse"]), key + ": zombie ditahan atau ditarik")
	check(game.audio.played.get({"rockets": "rocket_boom", "kraken": "kraken_slam", "grave": "grave_reap", "eclipse": "eclipse_nova"}[key], 0) > 0, key + ": suaranya berbunyi")


func _toward(e) -> Vector3:
	var to: Vector3 = e.global_position - game.players[1].global_position
	return Vector3(to.x, 0, to.z).normalized()


func _nearest():
	while game.enemies.is_empty():
		await physics_frame
	var all: Array = game.enemies.values()
	all.sort_custom(func(a, b): return a.global_position.distance_squared_to(game.players[1].global_position) < b.global_position.distance_squared_to(game.players[1].global_position))
	return all[0]


func _run() -> void:
	game = load("res://scenes/Main.tscn").instantiate()
	game.profile.path = "user://skill_test.json"
	root.add_child(game)
	await process_frame
	Engine.time_scale = 2.0
	game.toggle_ready()
	while game.sim.phase != "PREPARE":
		await process_frame
	game.sim.god_mode = true
	game.sim.start_wave(12)
	for weapon in Cfg.SKILLS:
		check(Cfg.kind(weapon) == "minigun", weapon + " tahap 4")
		await _family(weapon)
	check(Cfg.SKILLS.size() == Cfg.FAMILIES.size(), "setiap keluarga punya skill")
	# Data rusak dari jaringan tidak boleh memutar apa pun.
	for bad in [{}, {"weapon": "pistol"}, {"weapon": "minigun", "at": 3}, {"weapon": "minigun", "at": Vector3.ZERO, "targets": PackedInt32Array()}, {"weapon": "minigun", "at": Vector3.ZERO, "targets": [1]}]:
		game.skills.start(bad)
	check(game.skills.active() == 0, "pesan rusak ditolak")
	game.skills.start({"weapon": "minigun", "id": 1, "at": game.ARENA_ORIGIN, "dir": Vector3.FORWARD, "targets": PackedInt32Array(), "seed": 1, "level": 0})
	game._clear_effects()
	check(game.skills.active() == 0, "dibersihkan saat pertandingan selesai")
	# Semua kunci suara punya berkas.
	for key in game.audio.RULES:
		check(not game.audio.sounds[key].is_empty(), "berkas suara " + key)
	DirAccess.remove_absolute(game.profile.path)
	print("%d pemeriksaan, %d gagal" % [checks, failed])
	quit(1 if failed else 0)
