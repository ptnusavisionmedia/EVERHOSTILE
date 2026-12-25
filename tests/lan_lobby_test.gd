extends SceneTree
## Lobby LAN banyak proses di satu komputer.
## LB04: host, ready, ready, view  |  LB10: hostmenu, ready, ready
## godot --headless --path . -s tests/lan_lobby_test.gd -- <peran> <jumlah-koneksi>

const PORT := 24601

var failures := 0
var game
var role := "host"
var total := 4


func check(cond: bool, label: String) -> void:
	print("%s [%s] %s" % ["ok   " if cond else "GAGAL", role, label])
	if not cond:
		failures += 1


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		role = args[0]
		total = int(args[1])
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


func phase() -> String:
	return game.view.get("phase", "")


func _run() -> void:
	game = load("res://scenes/Main.tscn").instantiate()
	game.profile.path = "user://lanlobby_%s_%d.json" % [role, OS.get_process_id()]
	root.add_child(game)
	await wait(0.5)
	if role.begins_with("host"):
		await run_host()
	else:
		await run_client()
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(game.profile.path + suffix)
	print("[%s] selesai, %d gagal" % [role, failures])
	quit(1 if failures > 0 else 0)


func run_host() -> void:
	var in_menu := role == "hostmenu"
	game.host_lan(PORT)
	check(await until(func(): return game.sim.peers.size() == total, 30), "%d koneksi" % total)
	await wait(1.0)
	if not in_menu:
		game.toggle_ready()
	check(await until(func(): return phase() == "PREPARE", 35), "masuk persiapan")
	var expected := 2 if in_menu else 3
	check(game.sim.players.size() == expected, "%d peserta" % expected)
	await wait(0.5)
	check(game.players.size() == expected, "avatar hanya untuk peserta")
	game.sim.time_left = 0.5
	check(await until(func(): return phase() == "WAVE", 5), "wave 1")
	game.sim.god_mode = true
	var walkers := 45 if in_menu else 60
	check(game.sim.remaining() == walkers, "%d Walker" % walkers)
	if in_menu:
		check(game.hud.lobby.visible and not game.players.has(1), "LB10 host tetap di menu tanpa avatar")
		await wait(3.0)
		check(game.enemies.size() > 0, "LB10 simulasi wave berjalan di host")
		game.menu_action("watch")
		await wait(0.5)
		check(game.watching and not game.hud.lobby.visible, "LB10 host menonton")
		game.back_pressed()
		await wait(0.3)
		check(not game.watching and game.hud.lobby.visible and game.sim.players.size() == 2, "LB10 host kembali ke menu")
	await wait(10.0)
	game.go_solo(["lan.left"])
	await wait(0.5)


func run_client() -> void:
	game.join_lan("127.0.0.1", PORT)
	check(await until(func(): return game.mode == "client" and phase() != "", 20), "terhubung")
	check(await until(func(): return game.view["peers"].size() == total, 30), "daftar tim lengkap")
	if role == "view":
		game.menu_action("weapons")
		game.set_loadout("classic_rifle")
		check(await until(func(): return game.view["peers"][game.my_id]["loadout"] == "classic_rifle", 5), "pilihan senjata sampai ke host")
		check(await until(func(): return phase() == "WAVE", 40), "wave diterima")
		check(game.my_data().is_empty() and game.players.size() == 3, "LB04 tiga avatar peserta di klien pengunjung")
		check(not game.players.has(game.my_id), "tidak ada avatar lokal")
		game.hud.close()
		await wait(0.5)
		check(game.hud.lobby.visible and game.hud.lobby.primary.text == "Tonton", "tombol Tonton")
		game.hud.lobby.primary.pressed.emit()
		await wait(0.5)
		check(game.watching, "LB04 pengunjung menonton")
	else:
		game.toggle_ready()
		check(await until(func(): return phase() == "WAVE", 45), "wave diterima")
		await wait(0.5)
		check(not game.hud.lobby.visible and game.players.has(game.my_id), "peserta di arena")
	await until(func(): return game.mode == "solo", 30)
	# Layar diperbarui pada frame berikutnya.
	await wait(0.5)
	check(game.hud.lobby.visible and game.players.is_empty(), "host keluar: kembali ke menu bersih")
