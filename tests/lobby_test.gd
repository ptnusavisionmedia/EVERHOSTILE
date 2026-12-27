extends SceneTree
## Skenario dashboard lobby (LB01-LB13, satu proses).
## godot --headless --path . -s tests/lobby_test.gd

var failures := 0
var checks := 0
var game


func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		printerr("GAGAL: ", label)
	else:
		print("ok   ", label)


func _init() -> void:
	_run.call_deferred()


func wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func key(code: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.keycode = code
		ev.pressed = down
		root.push_input(ev)


func primary() -> Button:
	return game.hud.lobby.primary


## Model dari Blender: lengkap, satu bahan, dan tetap dalam batas segitiga.
## Tombol sentuh tidak boleh digambar ulang bila tidak ada yang berubah (penyebab lag di HP).
func _touch_redraw() -> void:
	var t = preload("res://scripts/ui/touch.gd").new()
	root.add_child(t)
	t.safe = Rect2(0, 0, 1280, 720)
	t.enabled = true
	var draws := [0]
	t.draw.connect(func(): draws[0] += 1)
	for i in 5:
		t.refresh()
		await process_frame
	var before: int = draws[0]
	for i in 10:
		t.refresh()
		await process_frame
	check(draws[0] == before, "tombol sentuh diam tidak digambar ulang")
	var knob: Vector2 = t._knob.position
	t._down(0, t.center_of("stick") + Vector2(40, 0))
	t.refresh()
	check(t._knob.position.x > knob.x and t.move_vector.x > 0.0, "kenop stik mengikuti jari")
	t._up(0)
	t.refresh()
	check(t._knob.position.is_equal_approx(knob), "kenop stik kembali ke tengah")
	before = draws[0]
	t.glowing = {"menu": true}
	t.refresh()
	await process_frame
	await process_frame
	check(draws[0] > before, "tombol digambar ulang saat menyala")
	t.queue_free()


func _weapon_models() -> void:
	for family in Cfg.FAMILIES:
		for slot in Cfg.TIERS:
			var id := Cfg.weapon_id(family, slot)
			var full := Models3D.weapon_mesh(id)
			var arena := Models3D.weapon_arena_mesh(id)
			var many := full.surface_get_array_index_len(0) / 3
			var few := arena.surface_get_array_index_len(0) / 3
			check(full.get_surface_count() == 1 and arena.get_surface_count() == 1, "model %s satu bahan" % id)
			check(many <= 58000 and few <= 1700, "model %s ringan (%d dan %d segitiga)" % [id, many, few])
			var a := full.get_aabb()
			var b := arena.get_aabb()
			check(a.position.distance_to(b.position) < 0.1 and a.end.distance_to(b.end) < 0.1, "model arena %s seukuran model lobby" % id)
			for mesh in [full, arena]:
				_weapon_motion(id, family != "classic", mesh)
			check(preload("res://scripts/ui/ui_kit.gd").gun_art(id).get_reference_count() > 1, "siluet %s ada dan tetap dipegang" % id)


## Senjata fantasy bergerak, gagang yang digenggam tetap diam; senjata klasik tidak bergerak.
func _weapon_motion(id: String, alive: bool, mesh: ArrayMesh) -> void:
	var moving := mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_CUSTOM0 != 0
	check(moving == alive, "gerak senjata %s sesuai keluarganya" % id)
	if not moving:
		return
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var sway: PackedByteArray = arrays[Mesh.ARRAY_CUSTOM0]
	var axle: PackedByteArray = arrays[Mesh.ARRAY_CUSTOM2]
	check(sway.size() == points.size() * 8 and axle.size() == points.size() * 4, "data gerak %s lengkap" % id)
	var grip: Vector3 = Models3D.GRIPS[Cfg.kind(id)][0]
	var busy := 0
	var widest := 0.0
	var held := 0.0
	for i in points.size():
		var way := Vector3(sway.decode_half(i * 8), sway.decode_half(i * 8 + 2), sway.decode_half(i * 8 + 4)).length()
		if way > 0.002 or axle.decode_u32(i * 4) & 0xffffff != 0:
			busy += 1
		widest = maxf(widest, way)
		if points[i].distance_to(grip) < 0.035:
			held = maxf(held, way)
	check(busy > points.size() / 4, "%s: %d dari %d titik bergerak" % [id, busy, points.size()])
	check(widest < 0.08, "%s: goyangan paling lebar %.3f m" % [id, widest])
	check(held < 0.012, "%s: gagang tetap diam (%.3f m)" % [id, held])


## Senjata di halaman Senjata diputar dengan geseran sungguhan, tanpa batas sudut.
func _weapon_turn() -> void:
	game.menu_action("weapons")
	await wait(0.6)
	var stage = game.hud.lobby.stage
	var from: float = stage._weapon_yaw
	var at := Vector2(root.get_visible_rect().size) * Vector2(0.5, 0.45)
	_press(at, true)
	for i in 60:
		var move := InputEventMouseMotion.new()
		move.position = at
		move.global_position = at
		move.relative = Vector2(12, 0)
		move.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(move, true)
	check(stage.held and stage._weapon_yaw - from > TAU, "geseran memutar senjata lebih dari satu putaran (%.0f derajat)" % rad_to_deg(stage._weapon_yaw - from))
	_press(at, false)
	check(not stage.held, "jari dilepas, adegan tidak lagi ditahan")
	_press(at, true, true)
	_press(at, false)
	check(stage._weapon_yaw == stage.FRONT and stage._weapon_pitch == 0.0, "ketuk dua kali mengembalikan sisi depan")
	game.menu_action("home")
	await wait(0.4)


## Tim penuh delapan orang: tombol utama harus tetap di dalam layar pada ukuran terkecil.
func _full_team() -> void:
	game.host_lan(24613)
	await wait(0.4)
	for id in range(2, 9):
		game.sim.add_peer(id, "Pemain Nama Panjang %d" % id)
	var before := root.content_scale_size
	var window := root.size
	for logical in [Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(914, 514)]:
		root.size = logical
		root.content_scale_size = logical
		await wait(0.6)
		var screen := root.get_visible_rect()
		check(screen.encloses(primary().get_global_rect()), "tim penuh: tombol utama di dalam layar %s (%s)" % [screen.size, primary().get_global_rect()])
		check(game.hud.lobby._scroll.size.y >= 50.0, "tim penuh: daftar pemain tetap terlihat di %s" % logical)
	root.size = window
	root.content_scale_size = before
	game.go_solo(["lan.back_solo"])
	await wait(0.5)


func _press(at: Vector2, on: bool, twice := false) -> void:
	var button := InputEventMouseButton.new()
	button.position = at
	button.global_position = at
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = on
	button.double_click = twice
	root.push_input(button, true)


func _run() -> void:
	_weapon_models()
	await _touch_redraw()
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute("user://lobby_profile.json" + suffix)
	game = load("res://scenes/Main.tscn").instantiate()
	game.profile.path = "user://lobby_profile.json"
	root.add_child(game)
	await wait(0.5)
	for id in ["weapons", "records", "home"]:
		game.menu_action(id)
		await wait(0.5)
	# Gambar kartu tiap kelas dibuat sekali saat pertama dibuka.
	for slot in ["minigun", "rifle", "shotgun", "pistol"]:
		game.hud.lobby.pages["weapons"].tabs[slot].pressed.emit()
	# Ruang dan arena kedua peta disimpan setelah dibuat, jadi dibangun dulu sebelum dihitung.
	game._prepare_maps()
	await wait(0.3)
	await _weapon_turn()
	await _full_team()
	var baseline: int = game.world.find_children("*", "", true, false).size()
	var ui_base: int = game.hud.find_children("*", "", true, false).size()
	check(game.mode == "solo" and game.hud.lobby.visible and primary().text == "Siap", "LB01 dashboard Solo langsung tampil")
	check(game.players.is_empty(), "LB01 tanpa avatar atau input gerak")

	primary().pressed.emit()
	await wait(0.4)
	check(game.sim.phase == "COUNTDOWN" and game.sim.time_left <= 5.0, "LB02 hitung mundur 5 detik")
	check(primary().text == "Batal Siap" and game.hud.lobby.labels["countdown"].text.begins_with("Mulai dalam 00:0"), "LB02 label batal dan waktu")
	primary().pressed.emit()
	await wait(0.4)
	check(game.sim.phase == "LOBBY" and game.players.is_empty(), "LB02 batal kembali idle")

	key(KEY_F)
	primary().pressed.emit()
	await wait(0.4)
	check(game.sim.peers[1]["ready"], "LB03 F dan tombol bersamaan hanya satu perubahan")

	# LB08: setelan terbuka sampai waktu habis.
	game.menu_action("settings")
	await wait(0.3)
	check(game.hud._overlay.visible and not game.paused, "LB08 waktu terlihat di atas setelan, tidak dijeda")
	await wait(5.5)
	check(game.sim.phase == "PREPARE" and game.hud.modal_name == "" and game.players.size() == 1, "LB08 masuk arena, panel tertutup")
	check(not game.hud.lobby.visible and not game._fire_queued, "LB08 kontrol bersih")
	game.sim.reset_to_lobby()
	await wait(0.5)
	check(game.players.is_empty() and game.hud.lobby.visible, "reset ke dashboard")

	# LB09: IP salah, percobaan dibatalkan.
	game.join_lan("abc", Cfg.PORT)
	await wait(0.3)
	check(not game.connecting and game.hud.lobby.labels["error"].text != "" and not primary().disabled, "LB09 IP salah: ada pesan, Solo tetap bisa")
	game.join_lan("127.0.0.1", 24611)
	await wait(0.3)
	check(game.connecting and primary().disabled and game.hud.lobby.buttons["cancel_connect"].visible, "LB09 menghubungkan bisa dibatalkan")
	game.toggle_ready()
	await wait(0.2)
	check(game.sim.phase == "COUNTDOWN" or game.sim.phase == "LOBBY", "tidak menggantung")
	game.hud.lobby.buttons["cancel_connect"].pressed.emit()
	game.sim.reset_to_lobby()
	await wait(0.5)
	check(not game.connecting and game.mode == "solo" and not primary().disabled, "LB09 batal memulihkan Solo")

	# LB12: Kembali menutup satu lapisan per tekan.
	game.menu_action("lan")
	game.back_pressed()
	check(game.hud.modal_name == "", "LB12 Kembali menutup panel")
	game.back_pressed()
	check(game.hud.modal_name == "quit", "LB12 lalu konfirmasi keluar")
	game.back_pressed()
	check(game.hud.modal_name == "", "LB12 batal keluar")

	for panel in ["lan", "settings"]:
		game.menu_action(panel)
		await wait(0.1)
		game.hud.close()
	var lobby = game.hud.lobby
	for id in ["weapons", "training", "records", "home", "records", "weapons", "home"]:
		game.menu_action(id)
		await wait(0.6)
		check(lobby.page == id and lobby.pages[id].visible and is_zero_approx(lobby.pages[id].position.x), "halaman %s tergeser masuk" % id)
	# Ganti halaman cepat sebelum geseran selesai.
	for id in ["weapons", "training", "records", "training", "home"]:
		game.menu_action(id)
	await wait(0.8)
	var shown: Array = lobby.pages.keys().filter(func(k): return lobby.pages[k].visible)
	check(shown == ["home"] and lobby.training == null, "ganti cepat: hanya beranda tampil")
	game.menu_action("weapons")
	await wait(0.5)
	check(not primary().is_visible_in_tree(), "halaman senjata memakai seluruh layar")
	var shop = lobby.pages["weapons"]
	shop.tabs["rifle"].pressed.emit()
	check(shop.selected == "classic_rifle", "daftar kiri membuka senjata yang dipakai di kelas itu")
	shop.cards["classic_rifle"].pressed.emit()
	check(shop.selected == "classic_rifle", "kartu bawah memilih keluarga lain, kelas tetap")
	check(shop.equip.disabled and game.profile.data["settings"]["arsenal"]["rifle"] == "classic_rifle", "senjata klasik sudah dipakai sejak awal")
	shop.choose("rifle")
	check(shop.cards["rifle"].disabled and shop.selected == "classic_rifle", "senjata laut Coming Soon tidak bisa dibuka")
	shop.cards["undead_rifle"].pressed.emit()
	check(shop.equip.disabled and shop.equip.text == "Kurang 800 Token", "token kurang: tombol beli mati")
	game.profile.data["tokens"] = 1000
	shop.choose("undead_rifle")
	shop.equip.pressed.emit()
	check(game.profile.data["tokens"] == 1000 and shop.equip.text == "Tekan Lagi untuk Beli", "tekanan pertama hanya bertanya")
	shop.choose("undead_pistol")
	shop.choose("undead_rifle")
	shop.equip.pressed.emit()
	check(not game.profile.owns("undead_rifle"), "pindah senjata membatalkan pertanyaan")
	shop.equip.pressed.emit()
	check(game.profile.data["tokens"] == 200 and game.sim.peers[1]["loadout"] == "undead_rifle", "terbeli dan langsung dipakai")
	check(not shop.tabs.has("knife") and not shop.cards.has("classic_knife"), "tidak ada lagi senjata jarak dekat")
	game.back_pressed()
	await wait(0.5)
	check(lobby.page == "home" and game.hud.modal_name == "" and primary().is_visible_in_tree(), "Kembali menuju beranda")

	# Pilih peta di beranda, lalu kembali ke pemakaman.
	var home = lobby.pages["home"]
	home._maps["hell"].pressed.emit()
	await wait(0.3)
	check(game.map_id == "hell" and game.sim.map == "hell" and home._map.text == "NERAKA" and game.profile.data["settings"]["map"] == "hell", "peta Neraka dipilih")
	check(game.arena.zones.size() == 4 and game.arena.is_inside_tree() and game.crowd.hell, "arena dan musuh berganti")
	home._maps["graveyard"].pressed.emit()
	await wait(0.3)
	check(game.map_id == "graveyard" and home._map.text == "PEMAKAMAN" and not game.crowd.hell and not Txt.hell, "kembali ke pemakaman")

	# LB13: tiga sesi, kembali lebih awal.
	for i in 3:
		game.toggle_ready()
		await wait(5.5)
		game.sim.time_left = 0.05
		await wait(0.5)
		var saved: int = game.profile.data["tokens"]
		game.sim.players[1]["tokens"] += 25
		await wait(0.2)
		check(game.profile.data["tokens"] == saved + 25 and MatchSim.held(game.sim.players[1]) == "classic_pistol" and game.sim.players[1]["arsenal"]["rifle"] == "undead_rifle", "LB13 token masuk tabungan sekali, mulai dari tahap 1 dengan pilihan dibawa")
		game.sim.damage_player(1, 999)
		await wait(0.5)
		check(game.sim.phase == "RESULTS", "LB13 sesi %d berakhir" % (i + 1))
		game.return_from_results()
		await wait(0.6)
		check(game.sim.phase == "LOBBY" and not primary().disabled and primary().text == "Siap", "LB13 tombol aktif lagi")
	await wait(2.0)
	var after: int = game.world.find_children("*", "", true, false).size()
	var ui_after: int = game.hud.find_children("*", "", true, false).size()
	check(after <= baseline + 5 and ui_after <= ui_base + 5, "LB13 tanpa node berlipat (%d->%d, UI %d->%d)" % [baseline, after, ui_base, ui_after])
	check(primary().pressed.get_connections().size() == 1, "LB13 signal tidak berlipat")

	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute("user://lobby_profile.json" + suffix)
	print("%d pemeriksaan, %d gagal" % [checks, failures])
	quit(1 if failures > 0 else 0)
