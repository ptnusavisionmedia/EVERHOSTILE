extends SceneTree
## Lobby asli (kamera game): tiap kelas senjata (baris) pada beberapa detik loop (kolom).
## Butuh jendela, bukan headless. Argumen: berkas png keluaran.
## godot --path . -s tests/lobby_poses.gd -- D:/keluaran/pose.png
var game

func _init() -> void:
	_run.call_deferred()

func wait(s: float) -> void:
	await create_timer(s).timeout

func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	load("res://scripts/ui/fit.gd").fake_dpi = 270.0
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1600, 720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = Vector2i(1280, 720)
	DirAccess.remove_absolute("user://foto_lobi.json")
	game = load("res://scenes/Main.tscn").instantiate()
	game.profile.path = "user://foto_lobi.json"
	root.add_child(game)
	await wait(1.0)
	root.size = Vector2i(1600, 720)
	var Rig = load("res://scripts/soldier_rig.gd")
	var guns := ["demon_pistol", "demon_shotgun", "demon_rifle", "demon_minigun"]
	var times := [0.0, 2.9, 4.3, 5.3, 7.3]
	var cell := Rect2i(380, 110, 360, 530)
	var sheet := Image.create(cell.size.x * times.size(), cell.size.y * guns.size(), false, Image.FORMAT_RGBA8)
	for g in guns.size():
		game.profile.data["demon_tokens"] = 999999
		game.profile.data["undead_tokens"] = 999999
		game.profile.buy(guns[g])
		game.set_loadout(guns[g])
		game.hud.lobby.show_page("home")
		await wait(1.5)
		var rig = null
		for n in root.find_children("*", "Node3D", true, false):
			if n.get_script() == Rig and n.kind != "" and n.is_visible_in_tree():
				rig = n
		for t in times.size():
			rig._time = times[t]
			rig.advance(0.0)
			await process_frame
			await RenderingServer.frame_post_draw
			var shot := root.get_texture().get_image()
			shot.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(shot, cell, Vector2i(t * cell.size.x, g * cell.size.y))
	sheet.save_png(out)
	DirAccess.remove_absolute("user://foto_lobi.json")
	quit()
