extends SceneTree
## Dua bahasa: kelengkapan kamus, pergantian langsung di semua layar, dan teks yang muat.
## godot --headless --path . -s tests/language_test.gd

const PROFILE := "user://language_profile.json"

var failures := 0
var checks := 0
var game


func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		printerr("GAGAL: ", label)


func _init() -> void:
	_run.call_deferred()


func wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func marks(text: String) -> Array:
	var re := RegEx.create_from_string("%[0-9.]*[a-z]")
	return re.search_all(text).map(func(m): return m.get_string())


func files(dir: String) -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") and f != "txt.gd":
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(files(dir.path_join(d)))
	return out


func test_dictionary() -> void:
	var source := ""
	for f in files("res://scripts"):
		source += FileAccess.get_file_as_string(f)
	for key in Txt.T:
		var pair: Array = Txt.T[key]
		check(pair.size() == 2 and pair[0] != "" and pair[1] != "", "%s ada di dua bahasa" % key)
		check(marks(pair[0]) == marks(pair[1]), "%s punya isian yang sama" % key)
		var family: String = key.get_slice(".", 0) + "."
		var built: bool = family in ["weapon.", "family.", "class.", "skill.", "touch.", "gate.", "item.", "info.", "stat.", "set.", "nav.", "foe."] or key.begins_with("lobby.state_") or key.begins_with("hud.view_") or key.begins_with("say.view_")
		check(built or source.contains('"%s"' % key), "%s masih dipakai" % key)
	# Setiap kunci yang ditulis di kode harus ada di kamus.
	var re := RegEx.create_from_string('"((?:lobby|hud|say|end|shop|res|pause|quit|leave|set|edit|lan|net|profile|touch|train|records|weapons|home|lang)\\.[a-z_0-9]+)"')
	for m in re.search_all(source):
		if m.get_string(1).ends_with("_"):
			continue
		check(Txt.T.has(m.get_string(1)), "kunci %s ada di kamus" % m.get_string(1))
	for id in Cfg.WEAPONS:
		check(Txt.T.has("weapon." + id), "nama " + id)
	for id in Cfg.SHOP:
		check(Txt.T.has("item." + id) and Txt.T.has("info." + id), "barang " + id)
	Txt.set_language("en")
	check(Txt.say(["say.short", [50, ["weapon.rifle"]]]) == "You need 50 more coins for the " + Txt.t("weapon.rifle"), "nama di dalam pesan ikut diterjemahkan")
	check(Txt.say("cancel") == "cancel", "nama pemain tidak diterjemahkan")
	Txt.set_language("xx")
	check(Txt.lang == "id", "bahasa tak dikenal kembali ke Indonesia")


## Semua teks yang sedang tampil.
func shown() -> Array:
	var out: Array = []
	for n in game.hud.find_children("*", "Control", true, false):
		if (n is Label or n is Button) and n.is_visible_in_tree() and n.text != "":
			out.append(n)
	return out


func inspect(where: String, lang: String) -> void:
	await process_frame
	await process_frame
	# Teks yang hanya ada di bahasa lain berarti lupa diterjemahkan.
	var other := {}
	for key in Txt.T:
		var pair: Array = Txt.T[key]
		if pair[0] != pair[1] and marks(pair[0]).is_empty():
			other[pair[0 if lang == "en" else 1]] = key
	for key in Txt.T:
		other.erase(Txt.T[key][1 if lang == "en" else 0])
	var area := Rect2(Vector2.ZERO, game.hud.safe_area.size).grow(1.0)
	for n in shown():
		check(not other.has(n.text), "%s [%s] belum diterjemahkan: %s" % [where, lang, n.text])
		var scrolled := false
		var up: Node = n.get_parent()
		while up != null:
			scrolled = scrolled or up is ScrollContainer
			up = up.get_parent()
		if not scrolled and not n.clip_text:
			check(area.encloses(n.get_global_rect()), "%s [%s] keluar layar: %s %s" % [where, lang, n.text, n.get_global_rect()])


func both(where: String) -> void:
	for lang in ["en", "id"]:
		game.set_language(lang)
		await inspect(where, lang)


func screens(size: String) -> void:
	for page in ["weapons", "training", "records", "home"]:
		game.menu_action(page)
		await wait(0.45)
		await both(size + " " + page)
	for panel in ["general", "audio", "view", "controls", "lan", "leave", "pause", "quit"]:
		if panel in game.hud.SETTINGS:
			game.hud.settings_tab = panel
			panel = "settings"
		for lang in ["en", "id"]:
			game.set_language(lang)
			game.hud.open(panel)
			await inspect(size + " " + panel, lang)
			game.hud.close()


func _run() -> void:
	test_dictionary()
	Txt.set_language("id")
	root.size = Vector2i(1280, 720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = Vector2i(1280, 720)
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(PROFILE + suffix)
	game = load("res://scenes/Main.tscn").instantiate()
	game.profile.path = PROFILE
	root.add_child(game)
	await wait(0.5)
	check(game.hud.lobby.primary.text == "Siap", "bawaan Bahasa Indonesia")
	game.hud.lobby.buttons["language"].pressed.emit()
	await wait(0.2)
	check(game.hud.lobby.primary.text == "Ready" and game.hud.lobby.buttons["language"].text == "EN", "tombol lobby mengganti bahasa seketika")
	var saved := ProfileStore.new()
	saved.path = PROFILE
	saved.load_profile()
	check(saved.data["settings"]["language"] == "en", "pilihan bahasa tersimpan")
	game.reset_settings()
	check(Txt.lang == "en", "bahasa tetap setelah pengaturan dikembalikan")
	game.hud.close()
	await screens("1280x720")
	root.size = Vector2i(960, 540)
	root.content_scale_factor = 1.25
	await wait(0.2)
	game.hud.update_safe_area()
	await screens("960x540 125%")
	root.content_scale_factor = 1.0
	root.size = Vector2i(1280, 720)
	await wait(0.2)
	game.hud.update_safe_area()
	# Di dalam pertandingan.
	game.toggle_ready()
	await wait(5.6)
	await both("persiapan")
	game.sim.god_mode = true
	game.sim.time_left = 0.1
	await wait(0.6)
	await both("wave")
	game.toggle_rush()
	await both("skip wave")
	game.toggle_rush()
	game.profile.data["settings"]["force_touch"] = true
	game.apply_settings()
	await both("sentuh")
	game.profile.data["settings"]["force_touch"] = false
	game.apply_settings()
	for i in 200:
		for eid in game.sim.enemies.keys():
			game.sim.damage_enemy(eid, 1, 99999)
		if game.sim.phase == "SHOP":
			break
		await wait(0.1)
	check(game.sim.phase == "SHOP", "sampai ke toko")
	await both("jeda")
	for lang in ["en", "id"]:
		game.set_language(lang)
		game.hud.open("shop")
		await inspect("toko", lang)
		game.request_buy("upgrade2")
		await inspect("toko ditolak", lang)
		game.hud.close()
	game.sim.god_mode = false
	game.sim.time_left = 0.1
	await wait(0.4)
	game.sim.players[1]["invuln"] = 0.0
	game.sim.damage_player(1, 999)
	await wait(0.5)
	check(game.sim.phase == "RESULTS", "sampai ke hasil")
	for lang in ["en", "id"]:
		game.set_language(lang)
		game.hud.open("results")
		await inspect("hasil", lang)
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(PROFILE + suffix)
	print("%d pemeriksaan, %d gagal" % [checks, failures])
	game.audio.silence()
	await wait(0.1)
	quit(1 if failures > 0 else 0)
