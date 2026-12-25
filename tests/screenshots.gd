extends SceneTree
## Ambil gambar beberapa layar (butuh jendela, bukan headless).
## godot --path . -s tests/screenshots.gd -- <folder-keluaran> [id|en]

var game
var out := "user://"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = args[0]
	_run.call_deferred()


func wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func shot(label: String) -> void:
	await wait(0.4)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(label + ".png"))
	print("simpan ", label)


func size_to(w: int, h: int, scale: float = 1.0) -> void:
	root.size = Vector2i(w, h)
	root.content_scale_factor = scale
	await wait(0.3)
	game.hud.update_safe_area()
	await wait(0.3)


func _run() -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = Vector2i(1280, 720)
	DirAccess.remove_absolute("user://shot_profile.json")
	game = load("res://scenes/Main.tscn").instantiate()
	game.profile.path = "user://shot_profile.json"
	root.add_child(game)
	if OS.get_cmdline_user_args().size() > 1:
		game.set_language(OS.get_cmdline_user_args()[1])
	# Alamat contoh supaya IP komputer tidak ikut di screenshot.
	game._ip_cache = "192.168.1.10"
	game._ip_time = 1 << 60
	await wait(1.5)
	await shot("01_solo")
	game.toggle_ready()
	await wait(0.6)
	await shot("02_hitung_mundur")
	game.hud.open("settings")
	await shot("03_setelan_hitung_mundur")
	game.hud.close()
	game.toggle_ready()
	await wait(0.4)
	game.menu_action("weapons")
	await wait(0.12)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("04_geser.png"))
	for id in ["weapons", "training", "records"]:
		game.menu_action(id)
		await wait(0.6)
		await shot("04_" + id)
	game.menu_action("weapons")
	await wait(0.5)
	game.hud.lobby.pages["weapons"].choose("rifle")
	await shot("04_rifle")
	game.menu_action("home")
	await wait(0.6)
	game.hud.open("lan")
	await shot("04_lan")
	game.hud.close()
	# LAN penuh: delapan nama panjang.
	game.host_lan(24603)
	await wait(0.5)
	for id in range(2, 9):
		game.sim.add_peer(id, "Pemain Nama Panjang %d" % id)
		if id < 6:
			game.sim.set_ready(id, true)
	await wait(0.6)
	await shot("05_lan_penuh")
	for case in [["06_20x9", 1600, 720, 1.0], ["07_4x3", 1024, 768, 1.0], ["08_kecil", 960, 540, 1.0], ["09_teks125", 1280, 720, 1.25], ["10_sempit", 720, 720, 1.0]]:
		await size_to(case[1], case[2], case[3])
		await shot(case[0])
	await size_to(1280, 720)
	# Pengunjung: arena dipakai pemain lain.
	for id in range(6, 9):
		game.sim.remove_peer(id)
	game.sim.time_left = 0.1
	await wait(1.0)
	await shot("11_pengunjung")
	game.sim.time_left = 0.1
	game.sim.god_mode = true
	await wait(4.0)
	game.menu_action("watch")
	await wait(0.6)
	await shot("12_menonton")
	game.go_solo(["lan.back_solo"])
	await wait(0.4)
	game.toggle_ready()
	await wait(5.6)
	game.sim.time_left = 0.1
	game.sim.god_mode = true
	await wait(6.0)
	game.profile.data["settings"]["force_touch"] = true
	game.apply_settings()
	game._fire_queued = true
	await shot("13_arena_sentuh")
	game.profile.data["settings"]["force_touch"] = false
	game.apply_settings()
	await shot("21_arena_pc")
	for i in 200:
		for eid in game.sim.enemies.keys():
			game.sim.damage_enemy(eid, 1, 99999)
		if game.sim.phase == "SHOP":
			break
		await wait(0.1)
	game.hud.open("shop")
	await shot("22_toko")
	game.hud.close()
	game.hud.open("settings")
	await shot("23_pengaturan")
	game.hud.close()
	game.sim.god_mode = false
	game.sim.time_left = 0.1
	await wait(0.5)
	game.sim.players[1]["invuln"] = 0.0
	game.sim.damage_player(1, 999)
	await wait(0.6)
	await shot("24_hasil")
	DirAccess.remove_absolute("user://shot_profile.json")
	quit()
