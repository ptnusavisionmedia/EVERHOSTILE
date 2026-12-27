extends SceneTree
## Skenario penuh pada scene Main.
## godot --headless --path . -s tests/integration.gd

var failures := 0
var checks := 0
var game
var ARENA := Vector3(180, 0, 0)


func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		printerr("GAGAL: ", label)
	else:
		print("ok   ", label)


func _init() -> void:
	Engine.physics_ticks_per_second = 360
	Engine.max_physics_steps_per_frame = 60
	Engine.time_scale = 6.0
	_run.call_deferred()


func wait(seconds: float) -> void:
	var frames := int(seconds * 60.0)
	for i in frames:
		await physics_frame


func wait_phase(phase: String, limit: float) -> bool:
	for i in int(limit * 60.0):
		if game.sim.phase == phase:
			return true
		await physics_frame
	return game.sim.phase == phase


func aim_at(point: Vector3) -> Dictionary:
	var p = game.players[1]
	var origin: Vector3 = p.eye_position()
	var dir := (point - origin).normalized()
	p.yaw = atan2(-dir.x, -dir.z)
	p.pitch = asin(dir.y)
	p.apply_look()
	return {"origin": origin, "dir": dir}


func cameras() -> int:
	var n := 0
	for cam in game.world.find_children("*", "Camera3D", true, false):
		if cam.current:
			n += 1
	return n


func _run() -> void:
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute("user://it_profile.json" + suffix)
	game = load("res://scenes/Main.tscn").instantiate()
	game.profile.path = "user://it_profile.json"
	root.add_child(game)
	await wait(1.0)
	check(game.view["phase"] == "LOBBY", "F01 mulai di lobby")
	check(cameras() == 1, "F01 satu kamera aktif")
	check(game.players.is_empty(), "LB01 tanpa avatar di menu")
	check(game.hud.lobby.visible and not game.hud.touch.visible, "LB01 dashboard tampil tanpa kontrol sentuh")
	check(not game.world.has_node("Lobby"), "LB01 ruang lobby fisik tidak ada")
	var baseline: int = game.world.find_children("*", "", true, false).size()

	game.toggle_ready()
	await wait(0.5)
	check(game.sim.phase == "COUNTDOWN", "L01 hitung mundur")
	game.toggle_ready()
	await wait(0.2)
	check(game.sim.phase == "LOBBY", "L01 batal sebelum nol")

	# Latihan 2D: magasin berkurang, tidak ada hadiah, bersih saat ditutup.
	var cash_before: Dictionary = game.profile.data.duplicate(true)
	game.menu_action("training")
	await wait(1.0)
	var panel = game.hud.lobby.training
	check(game.hud.lobby.page == "training" and panel != null, "latihan terbuka")
	panel.choose("rifle")
	await wait(0.4)
	panel.fire_button.button_down.emit()
	await wait(0.5)
	check(panel.shots > 3 and panel.last_damage == 27, "LB07 rifle menembak otomatis di latihan (%d)" % panel.shots)
	game.back_pressed()
	await wait(1.5)
	check(game.hud.lobby.page == "home" and game.hud.lobby.training == null and not is_instance_valid(panel), "LB07 latihan dibuang saat ditinggal")
	check(game.sim.players.is_empty() and game.enemies.is_empty(), "LB07 tidak ada tembakan liar")
	check(game.profile.data == cash_before, "latihan tidak mengubah profil")

	game.toggle_ready()
	check(await wait_phase("PREPARE", 8.0), "masuk persiapan")
	await wait(0.3)
	check(game.players[1].global_position.distance_to(ARENA) < 20.0, "pemain dipindah ke arena")
	check(not game.hud.lobby.visible and game.players.size() == 1, "masuk arena dengan avatar peserta")

	# A01: semua kubur menjangkau 8 spawn dan 4 sudut.
	var goals: Array = []
	for i in 8:
		goals.append(ARENA + game.ArenaScript.spawn_point(i))
	for c in [Vector3(-28, 0, -22), Vector3(28, 0, -22), Vector3(-28, 0, 22), Vector3(28, 0, 22)]:
		goals.append(ARENA + c)
	var missing := 0
	var graves := 0
	var buried_in_wall := 0
	for zone in game.arena.zones:
		for m in zone.spots.size():
			graves += 1
			var local := Vector2(zone.spots[m].x, zone.spots[m].z)
			if not game.arena._is_free(local):
				buried_in_wall += 1
			for goal in goals:
				var path: PackedVector3Array = game.arena.find_path(zone.spot_world(m), goal)
				if path.is_empty() or path[path.size() - 1].distance_to(goal) > 0.1:
					missing += 1
	check(graves == 22 and buried_in_wall == 0, "22 kubur bangkit ada di tanah lapang (%d, tertutup %d)" % [graves, buried_in_wall])
	check(missing == 0, "A01 semua jalur terjangkau (gagal %d)" % missing)

	check(await wait_phase("WAVE", 12.0), "wave 1 dimulai")
	check(game.sim.remaining() == 30, "30 zombie warga")
	var riser = null
	for i in 60 * 6:
		for eid in game.enemies:
			if game.enemies[eid].rising():
				riser = game.enemies[eid]
				break
		if riser != null:
			break
		await physics_frame
	check(riser != null, "zombie bangkit dari kubur")
	if riser != null:
		var id: int = riser.eid
		var at: Vector3 = riser.global_position
		var near := false
		for zone in game.arena.zones:
			for m in zone.spots.size():
				near = near or (zone.zone_id in ["north", "south"] and zone.spot_world(m).distance_to(at) < 0.1)
		check(near, "bangkit di kubur sisi utara atau selatan pada wave 1")
		check(riser.sink() > 0.3 and riser.torso.collision_layer == 0, "masih di dalam tanah dan belum bisa kena")
		var hp: int = game.sim.enemies[id]["hp"]
		check(game._apply_hit(id, 1, 50, false) == "" and game.skill_hit(id, 1, 50) == "" and game.sim.enemies[id]["hp"] == hp, "tidak bisa dilukai saat bangkit")
		await wait(0.3)
		check(riser.global_position.distance_to(at) < 0.05, "diam selama bangkit")
		await wait(1.8)
		check(not riser.rising() and riser.sink() == 0.0 and riser.torso.collision_layer == Build.HIT, "selesai bangkit, sudah bisa kena")
	game.sim.god_mode = true
	var reached := {}
	for i in 60 * 60:
		for eid in game.enemies:
			if game.enemies[eid].global_position.distance_to(game.players[1].global_position) < 2.2:
				reached[eid] = true
		if reached.size() >= 8:
			break
		await physics_frame
	check(reached.size() == 8, "Zombie keluar dari kubur dan mencapai pemain (%d/8)" % reached.size())

	# Tembak lewat hitbox dengan pistol sampai bersih.
	var shots := 0
	while game.sim.phase == "WAVE" and shots < 220:
		var best = null
		for eid in game.enemies:
			var e = game.enemies[eid]
			if best == null or e.global_position.distance_to(game.players[1].global_position) < best.global_position.distance_to(game.players[1].global_position):
				best = e
		if best == null:
			await wait(0.5)
			continue
		var ray := aim_at(best.global_position + Vector3(0, 0.9, 0))
		game.handle_request(1, "attack", ray)
		shots += 1
		await wait(0.3)
	check(game.sim.phase == "SHOP", "wave 1 bersih lewat tembakan (%d tembakan)" % shots)
	check(game.sim.players[1]["cash"] == 340, "saldo 340 (%d)" % game.sim.players[1]["cash"])
	game.sim.players[1]["hp"] = 50
	game.upgrade_health()
	check(game.sim.players[1]["cash"] == 190 and game.sim.players[1]["hp"] == 125 and game.sim.players[1]["max_hp"] == 125, "upgrade HP: maksimum naik dan terisi penuh")
	await wait(1.0)
	check(await wait_phase("WAVE", 22.0), "wave 2")
	check(game.hud.modal_name == "", "tidak ada panel yang menghalangi wave")

	# Kubur timur/barat dan boss.
	game.sim.start_wave(5)
	await wait(0.5)
	check(game.arena.zones[2].active and not game.arena.zones[3].active, "kubur timur aktif wave 5")
	game.sim.start_wave(10)
	await wait(0.5)
	check(game.arena.zones[3].active, "kubur barat aktif wave 10")
	var boss_near := false
	for i in 60 * 90:
		for eid in game.sim.enemies.keys():
			if game.sim.enemies[eid]["type"] != "crusher":
				game.sim.damage_enemy(eid, 1, 99999)
			elif game.enemies[eid].global_position.distance_to(game.players[1].global_position) < 3.0:
				boss_near = true
		if boss_near:
			break
		await physics_frame
	check(boss_near, "Raja Zombie bangkit dan mendekat")

	for i in 60 * 12:
		if game.audio.played.has("slam"):
			break
		await physics_frame
	game._mouse_fire = true
	await wait(1.0)
	game._mouse_fire = false
	await wait(1.5)
	for eid in game.sim.enemies.keys():
		game.sim.damage_enemy(eid, 1, 99999)

	# Kalah dan reset.
	game.sim.god_mode = false
	game.sim.damage_player(1, 999)
	await wait(0.5)
	check(game.sim.phase == "RESULTS", "kalah menampilkan hasil")
	check(game.hud.modal_name == "results", "panel hasil")
	check(game.profile.data["best_solo"]["completed"] == game.sim.results["completed"], "rekor tersimpan")
	game.return_from_results()
	await wait(3.0)
	check(game.view["phase"] == "LOBBY", "kembali ke lobby")
	check(game.enemies.is_empty() and game.players.is_empty(), "tanpa NPC dan avatar lama")
	check(game.hud.lobby.visible, "dashboard kembali")
	check(cameras() == 1, "satu kamera")
	check(not game.arena.zones[2].active and not game.arena.zones[3].active, "kubur timur dan barat tidur lagi")

	# Pertandingan kedua: zombie benar-benar bisa mengalahkan pemain.
	game.toggle_ready()
	check(await wait_phase("WAVE", 25.0), "pertandingan kedua")
	check(await wait_phase("RESULTS", 90.0), "zombie mengalahkan pemain yang diam")
	check(await wait_phase("LOBBY", 15.0), "otomatis kembali 12 detik")
	await wait(3.0)
	var after: int = game.world.find_children("*", "", true, false).size()
	check(after <= baseline + 5, "P01 jumlah node kembali (%d -> %d)" % [baseline, after])

	# Suara: semua berkas ada dan kejadian utama benar-benar berbunyi.
	var audio = game.audio
	var empty: Array = audio.RULES.keys().filter(func(k): return audio.sounds[k].is_empty())
	check(empty.is_empty(), "semua suara punya berkas %s" % [empty])
	for key in ["classic_pistol", "classic_pistol_tail", "rise", "wave", "hurt", "growl_walker", "attack_walker", "die_walker", "warn", "slam", "boss", "die_crusher"]:
		check(audio.played.has(key), "suara %s berbunyi" % key)
	for i in 400:
		audio.play("minigun")
	check(audio.active_count() <= audio.FLAT_VOICES + audio.WORLD_VOICES and audio.get_child_count() == audio.FLAT_VOICES + audio.WORLD_VOICES + 4, "pemutar suara tidak bertambah")
	audio.play("tidak_ada")
	check(not audio.played.has("tidak_ada"), "kunci suara asing diabaikan")

	print("%d pemeriksaan, %d gagal" % [checks, failures])
	quit(1 if failures > 0 else 0)
