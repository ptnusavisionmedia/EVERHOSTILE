extends SceneTree
## Foto 4 halaman lobby seukuran HP dan cari tombol/panel yang saling menimpa.
## godot --path . -s tests/ui_overlap.gd -- <folder> <lebar> <tinggi> <dpi> [awalan]

var game


func _init() -> void:
	_run.call_deferred()


func wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func overlaps(label: String) -> void:
	var found: Array = []
	var screen := root.get_visible_rect().grow(1.0)
	var all: Array = game.hud.lobby.find_children("*", "Button", true, false) + game.hud.lobby.find_children("*", "PanelContainer", true, false)
	var shown: Array = all.filter(func(c): return c.is_visible_in_tree() and c.size.x > 1 and c.size.y > 1)
	for c in shown:
		# Isi daftar gulir boleh lebih panjang dari layar.
		if not screen.encloses(c.get_global_rect()) and not c.get_parent() is ScrollContainer:
			found.append("keluar layar: %s %s" % [name_of(c), c.get_global_rect()])
	for i in shown.size():
		for j in range(i + 1, shown.size()):
			var a: Control = shown[i]
			var b: Control = shown[j]
			if a.is_ancestor_of(b) or b.is_ancestor_of(a):
				continue
			var hit := a.get_global_rect().intersection(b.get_global_rect())
			if hit.size.x > 1.0 and hit.size.y > 1.0:
				found.append("%s <> %s (%s)" % [name_of(a), name_of(b), hit.size])
	print("TUMPUK ", label, ": ", found.size())
	for line in found:
		print("   ", line)


func name_of(c: Control) -> String:
	var words: String = c.text if c is Button else ""
	return "%s '%s' %s" % [c.get_class(), words if words != "" else c.tooltip_text, c.get_global_rect()]


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var size := Vector2i(int(args[1]), int(args[2]))
	var prefix: String = args[4] if args.size() > 4 else ""
	load("res://scripts/ui/fit.gd").fake_dpi = float(args[3])
	root.mode = Window.MODE_WINDOWED
	root.size = size
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = Vector2i(1280, 720)
	DirAccess.remove_absolute("user://cek_ui.json")
	game = load("res://scenes/Main.tscn").instantiate()
	game.profile.path = "user://cek_ui.json"
	root.add_child(game)
	await wait(1.0)
	root.size = size
	game.hud.update_safe_area()
	await wait(0.8)
	print("ukuran UI: ", game.hud.lobby.size)
	for id in ["home", "weapons", "training", "records"]:
		if id != "home":
			game.menu_action(id)
		await wait(1.2)
		if id == "weapons":
			game.hud.lobby.pages["weapons"].choose("undead_minigun")
			await wait(0.8)
		overlaps(id)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(prefix + id + ".png"))
	DirAccess.remove_absolute("user://cek_ui.json")
	quit()
