extends SceneTree
## Uji LAN dua proses di satu komputer.
## godot --headless --path . -s tests/lan_test.gd -- host
## godot --headless --path . -s tests/lan_test.gd -- client

const PORT := 24599

var failures := 0
var game
var role := "host"


func check(cond: bool, label: String) -> void:
	print("%s [%s] %s" % ["ok   " if cond else "GAGAL", role, label])
	if not cond:
		failures += 1


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		role = args[0]
	_run.call_deferred()


func wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func until(cond: Callable, limit: float) -> bool:
	var end := Time.get_ticks_msec() + int(limit * 1000)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await process_frame
	return cond.call()


func finish() -> void:
	print("[%s] selesai, %d gagal" % [role, failures])
	quit(1 if failures > 0 else 0)


func _run() -> void:
	game = load("res://scenes/Main.tscn").instantiate()
	game.profile.path = "user://lan_%s.json" % role
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(game.profile.path + suffix)
	root.add_child(game)
	await wait(0.5)
	if role == "host":
		await run_host()
	else:
		await run_client()
	finish()


func phase() -> String:
	return game.view.get("phase", "")


func toast() -> String:
	return game.hud._labels["toast"].text


func run_host() -> void:
	game.set_language("id")
	game.host_lan(PORT)
	check(game.mode == "host", "sesi dibuat")
	check(await until(func(): return game.sim.peers.size() == 2, 20), "client bergabung")
	var other: int = game.net.accepted.keys()[0]
	await wait(0.5)
	game.pick_map("hell")
	await wait(0.5)
	game.toggle_ready()
	check(await until(func(): return phase() == "PREPARE", 30), "keduanya siap, masuk persiapan")
	check(game.map_id == "hell" and game.arena.get_script().resource_path.ends_with("hell.gd"), "host bermain di peta Neraka")
	check(game.sim.players.size() == 2, "2 peserta")
	check(MatchSim.held(game.sim.players[other]) == "classic_pistol" and MatchSim.held(game.sim.players[1]) == "classic_pistol", "senjata tiap pemain berbeda")
	game.sim.time_left = 0.5
	check(await until(func(): return phase() == "WAVE", 5), "wave 1")
	check(await until(func(): return game.hud.combat_panel.info.get("wave_no", 0) == 1, 2), "host melihat nomor wave di panel atas")
	check(game.sim.remaining() == 45, "45 musuh untuk 2 pemain")
	game.sim.god_mode = true
	await wait(5.0)
	check(game.sim.players[other]["cd"] > 0.0 or game.sim.players[other]["invuln"] <= Cfg.HIT_INVULN, "tembakan client disahkan host")
	# Skill senjata tahap 4 milik host harus terlihat di client.
	var me: Dictionary = game.sim.players[1]
	var kept := {"weapons": me["weapons"], "slot": me["slot"]}
	me["weapons"] = Cfg.TIERS.duplicate()
	me["slot"] = "minigun"
	me["charge"] = 999
	check(await until(func():
		for e in game.enemies.values():
			if not e.rising():
				game.skills.fired(1, e.global_position - game.players[1].global_position)
		return game.skills.used.has("rockets"), 25), "skill host keluar")
	me["slot"] = kept["slot"]
	me["weapons"] = kept["weapons"]
	game.sim.players[other]["charge"] = 7
	await wait(1.0)
	# Down dan revive oleh client.
	game.sim.god_mode = false
	game.sim.players[1]["invuln"] = 0.0
	game.players[other].global_position = game.players[1].global_position + Vector3(1.0, 0, 0)
	game.sim.damage_player(1, 999)
	check(game.sim.players[1]["life"] == "down", "host tumbang")
	game.sim.god_mode = true
	check(await until(func(): return game.sim.players[1]["life"] == "active", 28), "client menolong host")
	for i in 60:
		for eid in game.sim.enemies.keys():
			game.sim.damage_enemy(eid, 1, 99999)
		if phase() == "SHOP":
			break
		await wait(0.3)
	check(phase() == "SHOP", "wave 1 selesai")
	game.sim.players[other]["hp"] = 50
	game.sim.players[other]["cash"] += 1000
	check(await until(func(): return game.sim.players[other]["hp"] == Cfg.HP_BASE + Cfg.HP_STEP, 8), "pembelian client diproses")
	game.sim.time_left = 0.5
	check(await until(func(): return phase() == "WAVE", 5), "wave 2")
	check(await until(func(): return game.sim.peers.size() == 1, 25), "client putus terdeteksi")
	check(game.sim.players.size() == 1 and phase() == "WAVE", "host tetap bermain")
	await wait(0.5)
	# Client kedua masuk di tengah sesi lalu host keluar.
	check(await until(func(): return game.sim.peers.size() == 2, 25), "pengunjung masuk di tengah wave")
	check(game.sim.players.size() == 1, "pengunjung tidak jadi peserta")
	await wait(4.0)
	game.go_solo(["lan.left"])
	await wait(1.0)


func run_client() -> void:
	# Bahasa client sengaja berbeda dari host.
	game.set_language("en")
	game.join_lan("127.0.0.1", PORT)
	check(await until(func(): return game.mode == "client" and phase() != "", 15), "terhubung")
	# Tiap pemain membawa senjata pilihannya sendiri.
	game.profile.data["tokens"] = 450
	check(game.buy_weapon("undead_shotgun"), "client membeli Rahang Kubur")
	game.set_loadout("classic_pistol")
	game.toggle_ready()
	check(await until(func(): return phase() == "PREPARE", 30), "persiapan diterima")
	check(await until(func(): return game.players.has(game.my_id) and game.players[game.my_id].global_position.x > 150.0, 3), "avatar dibuat di arena")
	check(game.map_id == "hell" and game.arena.get_script().resource_path.ends_with("hell.gd") and game.crowd.hell, "client ikut peta Neraka pilihan host")
	check(await until(func(): return phase() == "WAVE", 15), "wave 1 diterima")
	check(await until(func(): return game.hud.combat_panel.info.get("wave_no", 0) == 1, 2), "client melihat nomor wave yang sama")
	check(int(game.view["remaining"]) == 45, "sisa 45 sama dengan host")
	check(await until(func(): return game.enemies.size() > 0, 10), "musuh tersinkron")
	var p = game.players[game.my_id]
	var start: Vector3 = p.global_position
	Input.action_press("move_left")
	await wait(0.6)
	Input.action_release("move_left")
	await wait(0.6)
	check(p.global_position.distance_to(start) > 1.0, "gerak client diterima")
	for i in 3:
		game._fire_queued = true
		await wait(0.4)
	check(game.shots_shown > 0, "client menerima efek tembakan")
	var shown: int = game.shots_shown
	game._mouse_fire = true
	check(await until(func(): return game.shots_shown >= shown + 4, 25), "tembakan ditahan di client terus keluar lewat host")
	game._mouse_fire = false
	check(game.audio.played.has("rise") and game.audio.played.has("growl_walker"), "client mendengar kubur terbongkar dan zombie")
	check(await until(func(): return game.skills.used.has("rockets"), 35), "client melihat skill host")
	check(await until(func(): return int(game.my_data()["charge"]) == 7, 5), "pengisi skill client tersinkron")
	check(await until(func(): return game.view["players"].get(1, {}).get("life") == "down", 15), "melihat host tumbang")
	p.global_position = game.players[1].global_position + Vector3(1.0, 0, 0)
	await wait(0.4)
	game.interact_pressed()
	check(await until(func(): return game.view["players"][1]["life"] == "active", 10), "revive selesai")
	game.interact_released()
	check(await until(func(): return phase() == "SHOP", 25), "jeda diterima")
	check(await until(func(): return int(game.my_data()["hp"]) == 50, 6), "HP diterima")
	game.upgrade_health()
	check(await until(func(): return toast() == "Max HP is now 125", 4), "pesan upgrade HP dari host tampil dalam bahasa Inggris")
	check(await until(func(): return int(game.my_data()["hp"]) == 125, 6), "saldo dan HP diperbarui")
	game.upgrade_weapon()
	check(await until(func(): return int(game.my_data()["tier"]) == 1 and MatchSim.held(game.my_data()) == "undead_shotgun", 6), "client naik tahap ke Rahang Kubur")
	check(int(game.my_data()["tokens"]) == game.banked and game.profile.data["demon_tokens"] == game.banked, "token iblis client masuk tabungannya sendiri (%d)" % game.banked)
	game.select_slot("pistol")
	check(await until(func(): return game.my_data()["slot"] == "pistol", 6), "client kembali ke senjata sebelumnya")
	game.select_slot("minigun")
	await wait(0.6)
	check(game.my_data()["slot"] == "pistol", "senjata terkunci ditolak host")
	check(await until(func(): return phase() == "WAVE", 15), "wave 2 diterima")
	await wait(1.0)
	game.go_solo(["lan.left"])
	await wait(1.5)
	check(game.mode == "solo" and phase() == "LOBBY", "bisa solo tanpa restart")
	game.join_lan("127.0.0.1", PORT)
	check(await until(func(): return game.mode == "client" and phase() == "WAVE", 15), "gabung saat wave berjalan")
	check(game.my_data().is_empty(), "status penonton")
	game.toggle_spectate()
	check(game.watching, "bisa menonton")
	check(await until(func(): return game.mode == "solo", 20), "host keluar, kembali ke solo")
	check(phase() == "LOBBY", "lobby lokal")
