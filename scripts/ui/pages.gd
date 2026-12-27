extends RefCounted
## Lapisan antarmuka tiap halaman lobby; adegan 3D-nya ada di stage3d.gd.

const View3D := preload("res://scripts/ui/view3d.gd")
const UI := preload("res://scripts/ui/ui_kit.gd")
const CombatPanel := preload("res://scripts/ui/combat_panel.gd")

const WHITE := UI.WHITE
const SOFT := UI.SOFT
const AMBER := UI.AMBER


## Beranda: tabungan token di kiri atas, nama peta dan senjata bawaan di kiri bawah.
## Bagian tengah kosong supaya karakternya terlihat utuh.
class Home extends Control:
	var game
	var open := Callable()       # dipanggil dengan nama halaman
	var _purse: PanelContainer
	var _tokens: Label
	var _goal: Label
	var _slots := {}             # kelas -> tombol
	var _titles: VBoxContainer
	var _map: Label
	var _demon_tokens: Label
	var _maps := {}              # id peta -> tombol

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_purse = PanelContainer.new()
		_purse.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_purse.add_theme_stylebox_override("panel", UI.box("glass", 12))
		add_child(_purse)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		_purse.add_child(line)
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(30, 30)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.draw.connect(func(): UI.token(icon, Vector2(15, 15), 13.0))
		line.add_child(icon)
		_tokens = UI.text(line, "0", 22, WHITE, true)
		var mark := Control.new()
		mark.custom_minimum_size = Vector2(30, 30)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mark.draw.connect(func(): UI.token(mark, Vector2(15, 15), 13.0, true))
		line.add_child(mark)
		_demon_tokens = UI.text(line, "0", 22, WHITE, true)
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", 3)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(words)
		_goal = UI.text(words, "", 12, SOFT)
		_goal.clip_text = true
		_goal.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

		_titles = VBoxContainer.new()
		_titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_titles.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		_titles.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_titles.add_theme_constant_override("separation", 0)
		add_child(_titles)
		for data in [["home.mode", 13, AMBER, true], ["map.graveyard", 36, WHITE, true], ["home.tag", 13, WHITE, false]]:
			var l := UI.text(_titles, "", data[1], data[2], data[3])
			Txt.bind(l, data[0])
			l.add_theme_color_override("font_shadow_color", Color(UI.INK, 0.8))
			l.add_theme_constant_override("shadow_offset_y", 2)
			l.add_theme_color_override("font_outline_color", Color(UI.INK, 0.85))
			l.add_theme_constant_override("outline_size", 6)
			if data[0] == "map.graveyard":
				_map = l
				l.add_theme_font_override("font", UI.title_font())
		var space := Control.new()
		space.custom_minimum_size.y = 12
		space.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_titles.add_child(space)
		var choice := HBoxContainer.new()
		choice.mouse_filter = Control.MOUSE_FILTER_IGNORE
		choice.add_theme_constant_override("separation", 6)
		_titles.add_child(choice)
		for id in Look.MAPS:
			var b := Button.new()
			b.custom_minimum_size = Vector2(118, 40)
			b.add_theme_font_override("font", UI.font(true, 1))
			b.add_theme_font_size_override("font_size", 14)
			Txt.bind(b, "map.pick_" + id)
			b.pressed.connect(func():
				game.pick_map(id)
				retranslate())
			choice.add_child(b)
			_maps[id] = b
		var gap := Control.new()
		gap.custom_minimum_size.y = 6
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_titles.add_child(gap)
		var rack := HBoxContainer.new()
		rack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rack.add_theme_constant_override("separation", 6)
		_titles.add_child(rack)
		for slot in Cfg.TIERS:
			var b := Button.new()
			UI.paint(b, "slim")
			b.pressed.connect(func(): open.call("weapons"))
			b.draw.connect(_draw_slot.bind(b, slot))
			rack.add_child(b)
			_slots[slot] = b
		resized.connect(_fit)
		visibility_changed.connect(func():
			if is_visible_in_tree():
				retranslate())
		add_to_group(Txt.LIVE)
		_fit()
		retranslate()

	func _fit() -> void:
		_purse.custom_minimum_size.x = clampf(size.x * 0.4, 280.0, 340.0)
		_purse.reset_size.call_deferred()
		_map.add_theme_font_size_override("font_size", 27 if size.y < 480.0 else 38)
		for b in _slots.values():
			b.custom_minimum_size = Vector2(clampf(size.x * 0.1, 56.0, 82.0), 48)

	func _draw_slot(b: Button, slot: String) -> void:
		var weapon: String = game.profile.data["settings"]["arsenal"][slot]
		UI.gun_in(b, Rect2(Vector2(7, 7), b.size - Vector2(14, 14)), weapon, WHITE)

	func retranslate() -> void:
		var profile = game.profile
		var saved: int = profile.data["tokens"]
		_tokens.text = str(saved)
		_demon_tokens.text = str(profile.data["demon_tokens"])
		Txt.bind(_map, "map." + game.map_id)
		var locked: bool = game.mode == "client"
		for id in _maps:
			UI.paint(_maps[id], "pick" if id == game.map_id else "slim")
			_maps[id].disabled = locked and id != game.map_id
			_maps[id].tooltip_text = Txt.t("map.host") if locked else ""
		var next := ""
		for family in ["undead", "demon"]:
			for slot in Cfg.TIERS:
				var id := Cfg.weapon_id(family, slot)
				if next == "" and not profile.owns(id):
					next = id
		# Target berikutnya memakai tabungan yang sesuai dengan senjatanya.
		var have: int = 0 if next == "" else profile.data[Cfg.currency(next)]
		_goal.text = Txt.t("weapons.tokens") if next == "" else Txt.t("home.can", [Txt.weapon(next)]) if have >= Cfg.cost(next) else Txt.t("home.goal", [Txt.weapon(next), mini(have, Cfg.cost(next)), Cfg.cost(next)])
		for slot in _slots:
			_slots[slot].tooltip_text = Txt.weapon(profile.data["settings"]["arsenal"][slot])
			_slots[slot].queue_redraw()


## Gudang senjata satu layar penuh: daftar kelas di kiri, model besar di tengah yang bisa
## diputar 360 derajat, pilihan keluarga di bawah, statistik dan tombol Pakai di kanan.
class Weapons extends Control:
	const STATS := ["damage", "rate", "range", "dps"]
	const STAT_ICON := {"damage": "skull", "rate": "sprint", "range": "training", "dps": "bolt"}
	const TOP := {"damage": 165.0, "rate": 23.0, "range": 75.0, "dps": 890.0}

	var selected := "classic_pistol"
	var cards := {}            # senjata -> kartu di bawah
	var tabs := {}             # kelas -> tombol di kiri
	var stage
	var game
	var equip: Button
	var reduce_motion := false
	var _asked := ""           # senjata yang menunggu tekanan kedua untuk dibeli
	var _left: VBoxContainer
	var _right: VBoxContainer
	var _info: PanelContainer
	var _hint: HBoxContainer        # ajakan memutar senjata; hilang setelah dicoba
	var _rows := {}
	var _used := {}            # kelas -> label nama senjata yang dipakai
	var _badges := {}
	var _plates := {}
	var _tokens: Label
	var _demon_tokens: Label
	var _coin: Control
	var _clock: Label
	var _name: Label
	var _family: Label
	var _pips: Control
	var _saving: VBoxContainer      # kemajuan tabungan untuk senjata yang belum dimiliki
	var _saving_text: Label
	var _price: Label
	var _values := {}
	var _deltas := {}
	var _skill: VBoxContainer
	var _skill_name: Label
	var _skill_info: Label

	func _ready() -> void:
		# Geseran di area kosong harus sampai ke lobby supaya senjatanya berputar.
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_build_left()
		_build_info()
		_hint = HBoxContainer.new()
		_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hint.alignment = BoxContainer.ALIGNMENT_CENTER
		_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
		add_child(_hint)
		_hint.draw.connect(func():
			var wide := _hint.get_combined_minimum_size().x + 24.0
			UI.chip(_hint, Rect2((_hint.size.x - wide) * 0.5, -2, wide, _hint.size.y + 4), Color(UI.COAL, 0.86)))
		var mark := Control.new()
		mark.custom_minimum_size = Vector2(20, 20)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.draw.connect(func(): UI.icon(mark, "turn", Vector2(10, 10), 8.0, WHITE))
		_hint.add_child(mark)
		Txt.bind(UI.text(_hint, "", 14, WHITE, true), "weapons.turn")
		for slot in Cfg.TIERS:
			_build_row(slot)
		_clock = UI.text(self, "", 26, AMBER, true)
		_clock.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_clock.grow_horizontal = Control.GROW_DIRECTION_BOTH
		resized.connect(_fit)
		_fit()
		choose(game.profile.data["settings"]["loadout"])
		visibility_changed.connect(func():
			if is_visible_in_tree():
				_asked = ""
				_describe())
		add_to_group(Txt.LIVE)

	func _build_left() -> void:
		_left = VBoxContainer.new()
		_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_left.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
		_left.add_theme_constant_override("separation", 8)
		add_child(_left)
		var purse := PanelContainer.new()
		purse.add_theme_stylebox_override("panel", UI.box("glass", 6.0))
		_left.add_child(purse)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		purse.add_child(line)
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(30, 28)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.draw.connect(func(): UI.token(icon, Vector2(15, 14), 12.0))
		line.add_child(icon)
		_tokens = UI.text(line, "0", 20, WHITE, true)
		var mark := Control.new()
		mark.custom_minimum_size = Vector2(30, 28)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mark.draw.connect(func(): UI.token(mark, Vector2(15, 14), 12.0, true))
		line.add_child(mark)
		_demon_tokens = UI.text(line, "0", 20, WHITE, true)
		purse.tooltip_text = Txt.t("weapons.tokens") + " • " + Txt.t("weapons.demon_tokens")
		for slot in Cfg.TIERS:
			var b := Button.new()
			b.custom_minimum_size.y = 52
			b.pressed.connect(func(): choose(_arsenal()[slot]))
			b.draw.connect(_draw_tab.bind(b, slot))
			_left.add_child(b)
			tabs[slot] = b
			var names := VBoxContainer.new()
			names.mouse_filter = Control.MOUSE_FILTER_IGNORE
			names.add_theme_constant_override("separation", -3)
			names.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			names.offset_left = 40
			names.offset_bottom = -6       # bibir bawah tombol
			names.offset_right = -8
			names.alignment = BoxContainer.ALIGNMENT_CENTER
			b.add_child(names)
			Txt.bind(UI.text(names, "", 15, WHITE, true), "class." + slot)
			var used := UI.text(names, "", 12, SOFT)
			used.clip_text = true
			_used[slot] = used

	func _draw_tab(b: Button, slot: String) -> void:
		UI.numeral(b, Vector2(21, b.size.y * 0.5), Cfg.TIERS.find(slot) + 1, UI.FAMILY[Cfg.family(_arsenal()[slot])])

	func _build_info() -> void:
		_right = VBoxContainer.new()
		_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_right.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		_right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		add_child(_right)
		_info = PanelContainer.new()
		_info.add_theme_stylebox_override("panel", UI.box("glass", 16))
		_info.mouse_filter = Control.MOUSE_FILTER_PASS
		# Statistik bisa digeser; tombol beli/pakai di bawahnya selalu kelihatan.
		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.scroll_deadzone = 8
		_right.add_child(scroll)
		_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(_info)
		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 3)
		_info.add_child(info)
		var crest := HBoxContainer.new()
		info.add_child(crest)
		_family = UI.text(crest, "", 13, WHITE, true)
		_family.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_pips = Control.new()
		_pips.custom_minimum_size = Vector2(76, 16)
		_pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_pips.draw.connect(_draw_pips)
		crest.add_child(_pips)
		_name = UI.text(info, "", 32, WHITE, true)
		_name.add_theme_font_override("font", UI.title_font(0))
		_name.clip_text = true
		_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_price = UI.text(info, "", 12, SOFT)
		_price.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		for key in STATS:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			info.add_child(row)
			var mark := Control.new()
			mark.custom_minimum_size = Vector2(16, 16)
			mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			mark.draw.connect(func(): UI.icon(mark, STAT_ICON[key], Vector2(8, 8), 7.5, UI.GOLD))
			row.add_child(mark)
			var caption := UI.text(row, "", 13, SOFT)
			caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			caption.clip_text = true
			Txt.bind(caption, "stat." + key)
			_deltas[key] = UI.text(row, "", 13, UI.GREEN, true)
			_values[key] = UI.text(row, "", 15, WHITE, true)
		# Skill senjata tahap 4.
		_skill = VBoxContainer.new()
		_skill.add_theme_constant_override("separation", -2)
		info.add_child(_skill)
		_skill_name = UI.text(_skill, "", 15, WHITE, true)
		_skill_info = UI.text(_skill, "", 12, SOFT)
		_skill_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_saving = VBoxContainer.new()
		_saving.add_theme_constant_override("separation", 3)
		info.add_child(_saving)
		var purse := HBoxContainer.new()
		purse.add_theme_constant_override("separation", 8)
		_saving.add_child(purse)
		var coin := Control.new()
		coin.custom_minimum_size = Vector2(22, 24)
		coin.draw.connect(func(): UI.token(coin, Vector2(11, 12), 9.5, Cfg.currency(selected) == "demon_tokens"))
		_coin = coin
		purse.add_child(coin)
		_saving_text = UI.text(purse, "", 15, WHITE, true)
		equip = Button.new()
		equip.add_theme_font_override("font", UI.font(true, 1))
		equip.pressed.connect(_equip)
		_right.add_child(equip)

	## Empat permata: tahap senjata yang dipilih.
	func _draw_pips() -> void:
		var tier := Cfg.TIERS.find(Cfg.kind(selected)) + 1
		var tint: Color = UI.FAMILY[Cfg.family(selected)]
		for i in 4:
			UI.gem(_pips, Vector2(_pips.size.x - 66 + i * 19, 8), 5.5, tint if i < tier else Color("4d453c"))

	## Kartu dibuat langsung; gambar 3D-nya baru saat kelas itu dibuka.
	func _build_row(slot: String) -> void:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		row.grow_vertical = Control.GROW_DIRECTION_BEGIN
		row.visible = false
		add_child(row)
		_rows[slot] = row
		for family in Cfg.FAMILIES:
			var weapon := Cfg.weapon_id(family, slot)
			var b := Button.new()
			if not Cfg.soon(weapon):
				Txt.bind(b, "weapon." + weapon, "tooltip_text")
			b.pressed.connect(func(): choose(weapon))
			row.add_child(b)
			cards[weapon] = b

	func _fill_row(slot: String) -> void:
		for family in Cfg.FAMILIES:
			var weapon := Cfg.weapon_id(family, slot)
			var b: Button = cards[weapon]
			var tint: Color = Color("8a8f9c") if Cfg.soon(weapon) else UI.FAMILY[family]
			var wash := TextureRect.new()
			wash.texture = _wash(tint)
			wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
			wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
			b.add_child(wash)
			var box := VBoxContainer.new()
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_theme_constant_override("separation", 0)
			box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
			b.add_child(box)
			# Baris kosong untuk label "Dipakai" atau harga, supaya tidak menimpa senjata.
			var head := Control.new()
			head.custom_minimum_size.y = 15
			head.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(head)
			var thumb = View3D.new()
			thumb.size_flags_vertical = Control.SIZE_EXPAND_FILL
			box.add_child(thumb)
			if Cfg.soon(weapon):
				b.disabled = true
				thumb.modulate = Color(0, 0, 0, 1)     # rahasia: hanya siluet
			thumb.show_model(Models3D.weapon(weapon), PI / 2)
			var body := Models3D.weapon_mesh(weapon).get_aabb()
			thumb.resized.connect(_frame.bind(thumb, body))
			_frame(thumb, body)
			thumb.freeze()
			var tag := UI.text(box, "", 13, WHITE, true)
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tag.clip_text = true
			if Cfg.soon(weapon):
				tag.text = "???"
				b.tooltip_text = ""
			else:
				Txt.bind(tag, "weapon." + weapon)
			var badge := UI.text(b, "", 13, AMBER, true)
			badge.position = Vector2(12, 6)
			_badges[weapon] = badge
			# Pita harga bertoken di pojok kiri atas kartu, di bawah tulisannya.
			var plate := Control.new()
			plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
			plate.show_behind_parent = true
			plate.draw.connect(func():
				if game.profile.owns(weapon) or Cfg.soon(weapon):
					if badge.text != "":
						UI.chip(plate, Rect2(-6, -1, badge.get_minimum_size().x + 12, 20), Color(UI.COAL, 0.92))
				else:
					UI.chip(plate, Rect2(-5, -2, 38 + str(Cfg.cost(weapon)).length() * 8, 25), Color(UI.COAL, 0.95), 11)
					UI.token(plate, Vector2(8, 10), 8.0, Cfg.currency(weapon) == "demon_tokens"))
			badge.add_child(plate)
			_plates[weapon] = plate

	## Kamera kartu: model dilihat dari samping, di tengah, dan pas di lebar maupun tingginya.
	func _frame(thumb: Control, body: AABB) -> void:
		if thumb.size.x < 1.0 or thumb.size.y < 1.0:
			return
		var spread := tan(deg_to_rad(21.0 * 0.5))
		var middle := body.get_center()
		# Model diputar 90 derajat: panjangnya (z) jadi lebar di layar.
		var at := Vector3(middle.z, middle.y, -middle.x)
		var away := maxf(body.size.y / spread, body.size.z / (spread * thumb.size.x / thumb.size.y)) * 0.5
		thumb.look(at + Vector3(0, 0, away * 1.06 + body.size.x * 0.5), at, 21.0)
		# Gambar diam: digambar ulang sesudah susunan layar selesai.
		if thumb.is_inside_tree():
			thumb.get_tree().create_timer(0.15).timeout.connect(thumb._redraw)


	func _wash(tint: Color) -> GradientTexture2D:
		var ramp := Gradient.new()
		ramp.colors = PackedColorArray([Color(tint, 0.10), Color(tint, 0.30)])
		var t := GradientTexture2D.new()
		t.gradient = ramp
		t.width = 4
		t.height = 32
		t.fill_to = Vector2(0, 1)
		return t

	## Lebar kolom dan tinggi tombol mengikuti ukuran layar.
	func _fit() -> void:
		var small := size.y < 520.0 or size.x < 960.0
		var left := clampf(size.x * 0.15, 164.0, 190.0)
		var right := clampf(size.x * 0.23, 214.0, 270.0)
		_left.offset_right = left
		_right.custom_minimum_size.x = right
		_right.offset_left = -right
		_fit_name()
		equip.custom_minimum_size.y = 48 if small else 56
		equip.add_theme_font_size_override("font_size", 18 if small else 21)
		for row in _rows.values() + [_hint]:
			row.offset_left = left + 14
			row.offset_right = -right - 14
		var card := Vector2(clampf((size.x - left - right - 48.0) / 3.0, 90.0, 164.0), 92.0 if small else 112.0)
		for b in cards.values():
			b.custom_minimum_size = card
		_hint.offset_bottom = -card.y - 12.0
		_hint.offset_top = _hint.offset_bottom - 24.0

	func turned() -> void:
		if _hint.modulate.a == 1.0:
			_hint.modulate.a = 0.99
			_hint.create_tween().tween_property(_hint, "modulate:a", 0.0, 0.4)

	func show_countdown(text: String) -> void:
		if _clock.text != text:
			_clock.text = text

	func retranslate() -> void:
		_describe()

	func _arsenal() -> Dictionary:
		return game.profile.data["settings"]["arsenal"]

	func choose(id: String) -> void:
		if Cfg.soon(id):
			return
		selected = id
		_asked = ""
		var slot := Cfg.kind(id)
		if not _badges.has(id):
			_fill_row(slot)
		for other in _rows:
			_rows[other].visible = other == slot
			UI.paint(tabs[other], "pick" if other == slot else "slim")
		for other in cards:
			UI.paint(cards[other], "pick" if other == id else "slim")
		stage.show_weapon(id)
		_describe()

	func _equip() -> void:
		var problem := ""
		if game.profile.owns(selected):
			game.set_loadout(selected)
		elif _asked != selected:
			# Tekanan pertama hanya bertanya, supaya token tidak terpakai karena salah sentuh.
			_asked = selected
		else:
			_asked = ""
			if not game.buy_weapon(selected):
				problem = Txt.t("weapons.failed")
		_describe()
		if problem != "":
			_price.text = problem

	## Nama panjang dikecilkan sampai muat, bukan dipotong.
	func _fit_name() -> void:
		var px := 20 if size.y < 520.0 or size.x < 960.0 else 26
		var font := _name.get_theme_font("font")
		var room := _right.custom_minimum_size.x - 40.0
		while px > 14 and font.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
			px -= 1
		_name.add_theme_font_size_override("font_size", px)

	func _describe() -> void:
		var profile = game.profile
		var saved: int = profile.data[Cfg.currency(selected)]
		var arsenal := _arsenal()
		_tokens.text = str(profile.data["tokens"])
		_demon_tokens.text = str(profile.data["demon_tokens"])
		_coin.queue_redraw()
		for slot in tabs:
			_used[slot].text = Txt.weapon(arsenal[slot])
			tabs[slot].queue_redraw()
		for id in _badges:
			var text := ""
			if Cfg.soon(id):
				text = Txt.t("weapons.soon")
			elif not profile.owns(id):
				text = "     " + str(Cfg.cost(id))
			elif arsenal[Cfg.kind(id)] == id:
				text = Txt.t("weapons.badge")
			_badges[id].text = text
			_badges[id].position.x = 12.0 if profile.owns(id) or Cfg.soon(id) else 13.0
			_plates[id].queue_redraw()
		var slot := Cfg.kind(selected)
		var used: bool = arsenal[slot] == selected
		var price := Cfg.cost(selected)
		if not profile.owns(selected):
			equip.text = Txt.t("weapons.short", [price - saved]) if saved < price else (Txt.t("weapons.confirm") if _asked == selected else Txt.t("weapons.buy", [price]))
			equip.disabled = saved < price
		else:
			equip.text = Txt.t("weapons.equipped" if used else "weapons.equip")
			equip.disabled = used
		UI.paint(equip, "" if equip.disabled else "on")
		var tint: Color = UI.FAMILY[Cfg.family(selected)]
		_name.text = Txt.weapon(selected).to_upper()
		_fit_name()
		_family.text = "◆ " + Txt.t("family." + Cfg.family(selected))
		_family.add_theme_color_override("font_color", tint)
		_price.text = Txt.t("weapons.first") if Cfg.WEAPONS[selected]["price"] == 0 else Txt.t("weapons.tier", [Cfg.TIERS.find(slot) + 1, Cfg.WEAPONS[selected]["price"]])
		_pips.queue_redraw()
		_info.set_meta("tint", tint)
		_info.queue_redraw()
		_saving.visible = not profile.owns(selected)
		_saving_text.text = "%d / %d" % [mini(saved, price), price]
		var now := _numbers(selected)
		var before := _numbers(arsenal[slot])
		for key in STATS:
			_stat(key, now[key], before[key])
		var skill: Dictionary = Cfg.SKILLS.get(selected, {})
		_skill.visible = not skill.is_empty()
		if _skill.visible:
			_skill_name.text = "Skill: " + Txt.t("skill." + skill["key"])
			_skill_name.add_theme_color_override("font_color", CombatPanel.SKILL_TINT[skill["key"]])
			_skill_info.text = Txt.t("skill." + skill["key"] + "_info", [skill["need"], skill["count"]])

	func _numbers(id: String) -> Dictionary:
		var w: Dictionary = Cfg.WEAPONS[id]
		var hit: float = w["damage"] * w["pellets"]
		return {"damage": hit, "rate": 1.0 / w["cooldown"], "range": w["range"], "dps": hit / w["cooldown"]}

	## Angka, batang, dan selisihnya terhadap senjata yang sedang dipakai di kelas yang sama.
	func _stat(key: String, value: float, before: float) -> void:
		var w: Dictionary = Cfg.WEAPONS[selected]
		match key:
			"damage": _values[key].text = "%d x %d" % [w["pellets"], w["damage"]] if w["pellets"] > 1 else str(int(value))
			"rate": _values[key].text = Txt.t("stat.per_sec", [value])
			"range": _values[key].text = "%.1f m" % value
			"dps": _values[key].text = str(roundi(value))
		var gap := value - before
		var tenths: bool = key in ["rate", "range"]
		var shown := absf(gap) >= (0.05 if tenths else 0.5)
		_deltas[key].text = (("%+.1f" if tenths else "%+.0f") % gap) if shown else ""
		_deltas[key].add_theme_color_override("font_color", UI.GREEN if gap > 0.0 else UI.RED)


## Judul berhias, deretan lencana wave, dan dua papan rekor di bawah piala.
class Records extends Control:
	const MEDALS := [5, 10, 15, 20, 30]
	const METAL := [Color("e08a4a"), Color("cdd3d6"), Color("f0b43c"), Color("9be03a"), Color("d8453a")]
	var _waves := {}
	var _times := {}
	var _next := {}
	var _best := 0
	var _warning: Label
	var _medals: Control
	var _title: Label

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var top := VBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_theme_constant_override("separation", 4)
		top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		add_child(top)
		_title = UI.text(top, "", 28, WHITE, true)
		_title.add_theme_font_override("font", UI.title_font())
		_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Txt.bind(_title, "records.title")
		_title.add_theme_color_override("font_outline_color", UI.INK)
		_title.add_theme_constant_override("outline_size", 8)
		_medals = Control.new()
		_medals.custom_minimum_size.y = 54
		_medals.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_medals.draw.connect(_draw_medals)
		top.add_child(_medals)
		_warning = UI.text(top, "", 15, Color("ff8d78"))
		_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 16)
		row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		row.grow_vertical = Control.GROW_DIRECTION_BEGIN
		add_child(row)
		for pair in [["best_solo", "records.solo", Color("f0b43c")], ["best_coop", "records.coop", Color("cdd3d6")]]:
			# Kartu kecil di tengah tiap separuh, tepat di bawah pialanya.
			var half := CenterContainer.new()
			half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			half.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(half)
			var panel := PanelContainer.new()
			panel.custom_minimum_size.x = 226
			panel.add_theme_stylebox_override("panel", UI.box("glass", 12))
			half.add_child(panel)
			var box := VBoxContainer.new()
			box.add_theme_constant_override("separation", 1)
			panel.add_child(box)
			var lines: Array = []
			for data in [[14, pair[2], true], [30, WHITE, true], [13, SOFT, false], [12, AMBER, false]]:
				var l := UI.text(box, "", data[0], data[1], data[2])
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				l.clip_text = true
				lines.append(l)
			Txt.bind(lines[0], pair[1])
			_waves[pair[0]] = lines[1]
			_times[pair[0]] = lines[2]
			_next[pair[0]] = lines[3]
		resized.connect(func(): _medals.visible = size.y >= 400.0)

	## Lencana wave: berwarna bila sudah diraih, abu bila belum.
	func _draw_medals() -> void:
		var gap := minf(74.0, _medals.size.x / MEDALS.size())
		var x := _medals.size.x * 0.5 - gap * (MEDALS.size() - 1) * 0.5
		var font := UI.font(true, 0)
		for i in MEDALS.size():
			var c := Vector2(x + i * gap, 27)
			var won: bool = _best >= MEDALS[i]
			var tint: Color = METAL[i] if won else Color("5c5348")
			var star := PackedVector2Array()
			for k in 24:
				star.append(c + Vector2.UP.rotated(TAU * k / 24.0) * (23.0 if k % 2 == 0 else 19.0))
			_medals.draw_colored_polygon(star, UI.INK)
			_medals.draw_circle(c, 17.0, tint, true, -1.0, true)
			_medals.draw_circle(c, 13.5, UI.COAL if won else Color("1c1815"), true, -1.0, true)
			var words := str(MEDALS[i])
			_medals.draw_string_outline(font, c + Vector2(-20, 6), words, HORIZONTAL_ALIGNMENT_CENTER, 40, 16, 5, UI.INK)
			_medals.draw_string(font, c + Vector2(-20, 6), words, HORIZONTAL_ALIGNMENT_CENTER, 40, 16, WHITE if won else Color("a79c8a"))

	func update(game) -> void:
		_best = 0
		for key in _waves:
			var best: Dictionary = game.profile.data[key]
			var done: int = best["completed"]
			_best = maxi(_best, done)
			_waves[key].text = Txt.t("records.wave", [done]) if done > 0 else Txt.t("records.none")
			_times[key].text = Txt.t("records.time", [game.format_time(best["active_ms"] / 1000.0)]) if done > 0 else " "
			_times[key].visible = done > 0
			var goal := 0
			for wave in MEDALS:
				if goal == 0 and wave > done:
					goal = wave
			_next[key].text = Txt.t("records.next", [goal]) if goal > 0 else Txt.t("records.full")
		_warning.text = Txt.t(game.profile.status)
		_warning.visible = _warning.text != ""
		_medals.queue_redraw()
