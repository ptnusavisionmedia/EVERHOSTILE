extends RefCounted
## Lapisan antarmuka tiap halaman lobby; adegan 3D-nya ada di stage3d.gd.

const View3D := preload("res://scripts/ui/view3d.gd")
const UI := preload("res://scripts/ui/ui_kit.gd")
const CombatPanel := preload("res://scripts/ui/combat_panel.gd")

const WHITE := UI.WHITE
const SOFT := UI.SOFT
const AMBER := UI.AMBER


## Beranda: tabungan token dan target berikutnya, senjata bawaan, lalu judul peta di kiri bawah.
## Karakter terlihat di tengah.
class Home extends Control:
	var game
	var open := Callable()       # dipanggil dengan nama halaman
	var crowded := false:        # tim LAN tampil: daftar senjata memberi tempat untuk rekan di kiri
		set(value):
			if value != crowded:
				crowded = value
				_fit()
	var _column: VBoxContainer
	var _tokens: Label
	var _goal: Label
	var _meter: ProgressBar
	var _rack: PanelContainer
	var _slots := {}             # kelas -> tombol
	var _names := {}
	var _titles: VBoxContainer
	var _map: Label

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_column = VBoxContainer.new()
		_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_column.add_theme_constant_override("separation", 10)
		add_child(_column)
		var purse := PanelContainer.new()
		purse.mouse_filter = Control.MOUSE_FILTER_IGNORE
		purse.add_theme_stylebox_override("panel", UI.box("glass", 20))
		UI.ornate(purse, UI.FAMILY["undead"])
		_column.add_child(purse)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		purse.add_child(box)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		box.add_child(line)
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(38, 38)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.draw.connect(func(): UI.token(icon, Vector2(19, 19), 16.0))
		line.add_child(icon)
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", -5)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(words)
		_tokens = UI.text(words, "0", 26, WHITE, true)
		var caption := UI.text(words, "", 12, SOFT)
		caption.clip_text = true
		Txt.bind(caption, "weapons.tokens")
		_meter = UI.meter(box, UI.FAMILY["undead"])
		_goal = UI.text(box, "", 12, SOFT)
		_goal.clip_text = true
		_goal.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

		_rack = PanelContainer.new()
		_rack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rack.add_theme_stylebox_override("panel", UI.box("glass", 20))
		UI.ornate(_rack)
		_column.add_child(_rack)
		var rack := VBoxContainer.new()
		rack.add_theme_constant_override("separation", 3)
		_rack.add_child(rack)
		UI.heading(rack, "home.loadout", "weapons")
		for slot in Cfg.TIERS:
			var b := Button.new()
			b.custom_minimum_size.y = 48
			for state in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(state, UI.flat(Color(1, 1, 1, 0.07 if state == "normal" else 0.18), 6))
			b.pressed.connect(func(): open.call("weapons"))
			b.draw.connect(_draw_slot.bind(b, slot))
			rack.add_child(b)
			_slots[slot] = b
			var name := UI.text(b, "", 14, WHITE, true)
			name.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			name.offset_left = 38
			name.offset_right = -84
			name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			name.clip_text = true
			_names[slot] = name

		_titles = VBoxContainer.new()
		_titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_titles.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 6)
		_titles.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_titles.add_theme_constant_override("separation", -6)
		add_child(_titles)
		for data in [["home.mode", 18, AMBER, true], ["home.map", 68, WHITE, true], ["home.tag", 17, SOFT, false]]:
			var l := UI.text(_titles, "", data[1], data[2], data[3])
			Txt.bind(l, data[0])
			l.add_theme_color_override("font_shadow_color", Color(UI.INK, 0.8))
			l.add_theme_constant_override("shadow_offset_y", 3)
			if data[1] == 68:
				_map = l
				UI.divider(_titles).custom_minimum_size.y = 20
		resized.connect(_fit)
		visibility_changed.connect(func():
			if is_visible_in_tree():
				retranslate())
		add_to_group(Txt.LIVE)
		_fit()
		retranslate()

	func _fit() -> void:
		var small := size.y < 480.0
		_column.custom_minimum_size.x = clampf(size.x * 0.32, 190.0, 270.0)
		_rack.visible = size.y >= 545.0 and not crowded
		_map.add_theme_font_size_override("font_size", 40 if small else (56 if size.y < 580.0 else 68))
		_column.reset_size.call_deferred()

	func _draw_slot(b: Button, slot: String) -> void:
		var weapon: String = game.profile.data["settings"]["arsenal"][slot]
		var tint: Color = UI.FAMILY[Cfg.family(weapon)]
		b.draw_rect(Rect2(3, 5, 4, b.size.y - 10), tint)
		UI.numeral(b, Vector2(22, b.size.y * 0.5), Cfg.TIERS.find(slot) + 1, tint)
		var s := minf(72.0 / UI.gun_width(weapon), b.size.y / 46.0)
		UI.gun(b, Vector2(b.size.x - 8 - UI.gun_width(weapon) * s, b.size.y * 0.5 - 8.0 * s), weapon, s, WHITE)

	func retranslate() -> void:
		var profile = game.profile
		var saved: int = profile.data["tokens"]
		_tokens.text = str(saved)
		var next := ""
		for slot in Cfg.TIERS:
			var id := Cfg.weapon_id("undead", slot)
			if next == "" and not profile.owns(id):
				next = id
		_meter.max_value = 1.0
		_meter.value = 1.0 if next == "" else clampf(float(saved) / Cfg.cost(next), 0.0, 1.0)
		_goal.text = Txt.t("home.all") if next == "" else Txt.t("home.can", [Txt.weapon(next)]) if saved >= Cfg.cost(next) else Txt.t("home.goal", [Txt.weapon(next), mini(saved, Cfg.cost(next)), Cfg.cost(next)])
		for slot in _slots:
			_names[slot].text = Txt.weapon(profile.data["settings"]["arsenal"][slot])
			_slots[slot].queue_redraw()


## Gudang senjata satu layar penuh: daftar kelas di kiri, model besar di tengah,
## pilihan keluarga di bawah, statistik dan tombol Pakai di kanan.
class Weapons extends Control:
	const STATS := ["damage", "rate", "range", "dps"]
	const STAT_ICON := {"damage": "skull", "rate": "sprint", "range": "training", "dps": "bolt"}
	const TOP := {"damage": 165.0, "rate": 23.0, "range": 75.0, "dps": 890.0}

	var selected := "pistol"
	var cards := {}            # senjata -> kartu di bawah
	var tabs := {}             # kelas -> tombol di kiri
	var stage
	var game
	var equip: Button
	var reduce_motion := false
	var _asked := ""           # senjata yang menunggu tekanan kedua untuk dibeli
	var _left: VBoxContainer
	var _info: PanelContainer
	var _rows := {}
	var _used := {}            # kelas -> label nama senjata yang dipakai
	var _badges := {}
	var _plates := {}
	var _tokens: Label
	var _tokens_note: Label
	var _clock: Label
	var _rule: Control
	var _name: Label
	var _family: Label
	var _pips: Control
	var _saving: VBoxContainer      # kemajuan tabungan untuk senjata yang belum dimiliki
	var _saving_bar: ProgressBar
	var _saving_text: Label
	var _small := false
	var _price: Label
	var _bars := {}
	var _values := {}
	var _deltas := {}
	var _skill: VBoxContainer
	var _skill_name: Label
	var _skill_info: Label

	func _ready() -> void:
		_build_left()
		_build_info()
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
		_left.add_theme_constant_override("separation", 6)
		add_child(_left)
		var purse := PanelContainer.new()
		purse.add_theme_stylebox_override("panel", UI.box("glass", 18))
		UI.ornate(purse, UI.FAMILY["undead"])
		_left.add_child(purse)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		purse.add_child(line)
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(34, 34)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.draw.connect(func(): UI.token(icon, Vector2(17, 17), 14.0))
		line.add_child(icon)
		_tokens = UI.text(line, "0", 22, WHITE, true)
		var caption := UI.text(line, "", 12, SOFT)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		caption.clip_text = true
		Txt.bind(caption, "weapons.tokens")
		_tokens_note = caption
		for slot in Cfg.TIERS:
			var b := Button.new()
			b.custom_minimum_size.y = 48
			b.size_flags_vertical = Control.SIZE_EXPAND_FILL
			b.pressed.connect(func(): choose(_arsenal()[slot]))
			b.draw.connect(_draw_tab.bind(b, slot))
			_left.add_child(b)
			tabs[slot] = b
			var names := VBoxContainer.new()
			names.mouse_filter = Control.MOUSE_FILTER_IGNORE
			names.add_theme_constant_override("separation", -3)
			names.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			names.offset_left = 40
			names.offset_right = -8
			names.alignment = BoxContainer.ALIGNMENT_CENTER
			b.add_child(names)
			Txt.bind(UI.text(names, "", 17, WHITE, true), "class." + slot)
			var used := UI.text(names, "", 12, SOFT)
			used.clip_text = true
			_used[slot] = used

	## Siluet senjata yang sedang dipakai dan titik warna keluarganya.
	func _draw_tab(b: Button, slot: String) -> void:
		var on := Cfg.kind(selected) == slot
		var weapon: String = _arsenal()[slot]
		var tint: Color = UI.FAMILY[Cfg.family(weapon)]
		UI.numeral(b, Vector2(21, b.size.y * 0.5), Cfg.TIERS.find(slot) + 1, tint)
		if b.size.x < 190.0:
			return                 # terlalu sempit: nama kelas lebih penting
		var color := Color.WHITE if on else Color(1, 1, 1, 0.8)
		var room := b.size.x * 0.32
		var s := minf(room / UI.gun_width(weapon), b.size.y / 52.0)
		UI.gun(b, Vector2(b.size.x - UI.gun_width(weapon) * s - 12, b.size.y * 0.5 - 8.0 * s), weapon, s, color)

	func _build_info() -> void:
		_info = PanelContainer.new()
		_info.add_theme_stylebox_override("panel", UI.box("panel", 26))
		UI.ornate(_info, UI.GOLD, "weapons")
		_info.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		_info.offset_top = 16.0        # ruang untuk lencana di tepi atas
		_info.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		add_child(_info)
		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 3)
		_info.add_child(info)
		var crest := HBoxContainer.new()
		info.add_child(crest)
		_family = UI.text(crest, "", 14, WHITE, true)
		_family.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_pips = Control.new()
		_pips.custom_minimum_size = Vector2(76, 16)
		_pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_pips.draw.connect(_draw_pips)
		crest.add_child(_pips)
		_name = UI.text(info, "", 32, WHITE, true)
		_name.clip_text = true
		_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_price = UI.text(info, "", 13, SOFT)
		_price.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_rule = UI.divider(info)
		for key in STATS:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			info.add_child(row)
			var mark := Control.new()
			mark.custom_minimum_size = Vector2(16, 16)
			mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			mark.draw.connect(func(): UI.icon(mark, STAT_ICON[key], Vector2(8, 8), 7.5, UI.GOLD))
			row.add_child(mark)
			var caption := UI.text(row, "", 14, SOFT)
			caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			caption.clip_text = true
			Txt.bind(caption, "stat." + key)
			_deltas[key] = UI.text(row, "", 13, UI.GREEN, true)
			_values[key] = UI.text(row, "", 17, WHITE, true)
			_bars[key] = UI.meter(info, UI.GOLD)
		# Skill senjata tahap 4.
		_skill = VBoxContainer.new()
		_skill.add_theme_constant_override("separation", -2)
		info.add_child(_skill)
		_skill_name = UI.text(_skill, "", 16, WHITE, true)
		_skill_info = UI.text(_skill, "", 12, SOFT)
		_skill_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var gap := Control.new()
		gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(gap)
		_saving = VBoxContainer.new()
		_saving.add_theme_constant_override("separation", 3)
		info.add_child(_saving)
		var purse := HBoxContainer.new()
		purse.add_theme_constant_override("separation", 8)
		_saving.add_child(purse)
		var coin := Control.new()
		coin.custom_minimum_size = Vector2(26, 26)
		coin.draw.connect(func(): UI.token(coin, Vector2(13, 13), 11.0))
		purse.add_child(coin)
		_saving_text = UI.text(purse, "", 17, WHITE, true)
		_saving_bar = UI.meter(_saving, UI.FAMILY["undead"], 12.0)
		var hint := UI.text(_saving, "", 12, SOFT)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		Txt.bind(hint, "weapons.hint")
		equip = Button.new()
		equip.add_theme_font_override("font", UI.font(true, 1))
		equip.pressed.connect(_equip)
		info.add_child(equip)

	## Empat permata: tahap senjata yang dipilih.
	func _draw_pips() -> void:
		var tier := Cfg.TIERS.find(Cfg.kind(selected)) + 1
		var tint: Color = UI.FAMILY[Cfg.family(selected)]
		for i in 4:
			UI.gem(_pips, Vector2(_pips.size.x - 66 + i * 19, 8), 5.5, tint if i < tier else Color("4c3a94"))

	## Kartu dibuat langsung; gambar 3D-nya baru saat kelas itu dibuka.
	func _build_row(slot: String) -> void:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 10)
		row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		row.grow_vertical = Control.GROW_DIRECTION_BEGIN
		row.visible = false
		add_child(row)
		_rows[slot] = row
		for family in Cfg.FAMILIES:
			var weapon := Cfg.weapon_id(family, slot)
			var b := Button.new()
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			Txt.bind(b, "weapon." + weapon, "tooltip_text")
			b.pressed.connect(func(): choose(weapon))
			row.add_child(b)
			cards[weapon] = b

	func _fill_row(slot: String) -> void:
		for family in Cfg.FAMILIES:
			var weapon := Cfg.weapon_id(family, slot)
			var b: Button = cards[weapon]
			var tint: Color = UI.FAMILY[family]
			var wash := TextureRect.new()
			wash.texture = _wash(tint)
			wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
			wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
			b.add_child(wash)
			var box := VBoxContainer.new()
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_theme_constant_override("separation", 0)
			box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
			b.add_child(box)
			var thumb = View3D.new()
			thumb.size_flags_vertical = Control.SIZE_EXPAND_FILL
			box.add_child(thumb)
			thumb.show_model(Models3D.weapon(weapon), PI / 2)
			# Kamera mundur untuk model yang tinggi, supaya tidak terpotong tepi kartu.
			var body := Models3D.weapon_mesh(weapon).get_aabb()
			var away: float = {"pistol": 1.1, "shotgun": 1.9, "rifle": 2.0, "minigun": 2.1}[slot]
			away = maxf(away, body.size.y * 3.1)
			var middle := body.get_center().y
			thumb.look(Vector3(0, middle + 0.12, away), Vector3(0, middle, 0), 21.0)
			thumb.freeze()
			var tag := UI.text(box, "", 15, WHITE, true)
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tag.clip_text = true
			Txt.bind(tag, "weapon." + weapon)
			var strip := ColorRect.new()
			strip.color = tint
			strip.custom_minimum_size.y = 4
			strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(strip)
			var badge := UI.text(b, "", 13, AMBER, true)
			badge.position = Vector2(12, 6)
			_badges[weapon] = badge
			# Pita harga bertoken di pojok kiri atas kartu, di bawah tulisannya.
			var plate := Control.new()
			plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
			plate.show_behind_parent = true
			plate.draw.connect(func():
				if not game.profile.owns(weapon):
					UI.chip(plate, Rect2(-5, -2, 38 + str(Cfg.cost(weapon)).length() * 8, 25), Color(UI.PLUM, 0.95), 11)
					UI.token(plate, Vector2(8, 10), 8.0))
			badge.add_child(plate)
			_plates[weapon] = plate

	func _wash(tint: Color) -> GradientTexture2D:
		var ramp := Gradient.new()
		ramp.colors = PackedColorArray([Color(tint, 0.25), Color(tint, 0.85)])
		var t := GradientTexture2D.new()
		t.gradient = ramp
		t.width = 4
		t.height = 32
		t.fill_to = Vector2(0, 1)
		return t

	## Lebar kolom dan tinggi tombol mengikuti ukuran layar.
	func _fit() -> void:
		var small := size.y < 520.0 or size.x < 960.0
		_small = small
		_rule.visible = not small
		for bar in _bars.values():
			bar.custom_minimum_size.y = 6.0 if small else 11.0
		_info.get_theme_stylebox("panel").set_content_margin_all(21.0 if small else 26.0)
		var left := clampf(size.x * 0.20, 160.0, 260.0)
		var right := clampf(size.x * 0.26, 240.0, 340.0)
		_left.custom_minimum_size.x = left
		_left.offset_right = left
		_info.custom_minimum_size.x = right
		_info.offset_left = -right
		_tokens_note.visible = left >= 200.0
		_name.add_theme_font_size_override("font_size", 23 if small else 32)
		equip.custom_minimum_size.y = 48 if small else 64
		equip.add_theme_font_size_override("font_size", 19 if small else 25)
		for row in _rows.values():
			row.offset_left = left + 14
			row.offset_right = -right - 14
		for card in cards.values():
			card.custom_minimum_size.y = 92 if small else 132

	func show_countdown(text: String) -> void:
		if _clock.text != text:
			_clock.text = text

	func retranslate() -> void:
		_describe()

	func _arsenal() -> Dictionary:
		return game.profile.data["settings"]["arsenal"]

	func choose(id: String) -> void:
		selected = id
		_asked = ""
		var slot := Cfg.kind(id)
		if not _badges.has(id):
			_fill_row(slot)
		for other in _rows:
			_rows[other].visible = other == slot
			UI.paint(tabs[other], "pick" if other == slot else "")
		for other in cards:
			UI.paint(cards[other], "pick" if other == id else "")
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

	func _describe() -> void:
		var profile = game.profile
		var saved: int = profile.data["tokens"]
		var arsenal := _arsenal()
		_tokens.text = str(saved)
		for slot in tabs:
			_used[slot].text = Txt.weapon(arsenal[slot])
			tabs[slot].queue_redraw()
		for id in _badges:
			var text := ""
			if not profile.owns(id):
				text = "     " + str(Cfg.cost(id))
			elif arsenal[Cfg.kind(id)] == id:
				text = Txt.t("weapons.badge")
			_badges[id].text = text
			_badges[id].position.x = 12.0 if profile.owns(id) else 13.0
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
		_family.text = "◆ " + Txt.t("family." + Cfg.family(selected))
		_family.add_theme_color_override("font_color", tint)
		_price.text = Txt.t("weapons.first") if Cfg.WEAPONS[selected]["price"] == 0 else Txt.t("weapons.tier", [Cfg.TIERS.find(slot) + 1, Cfg.WEAPONS[selected]["price"]])
		_pips.queue_redraw()
		_info.set_meta("tint", tint)
		_info.queue_redraw()
		_saving.visible = not profile.owns(selected) and not _small
		_saving_text.text = "%d / %d" % [mini(saved, price), price]
		_saving_bar.max_value = maxi(1, price)
		_saving_bar.value = mini(saved, price)
		var now := _numbers(selected)
		var before := _numbers(arsenal[slot])
		for key in STATS:
			_stat(key, now[key], before[key], tint)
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
	func _stat(key: String, value: float, before: float, tint: Color) -> void:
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
		var bar: ProgressBar = _bars[key]
		UI.fill(bar, tint)
		var target := clampf(value / TOP[key] * 100.0, 0.0, 100.0)
		if reduce_motion:
			bar.value = target
		else:
			bar.create_tween().tween_property(bar, "value", target, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Judul berhias, deretan lencana wave, dan dua papan rekor di bawah piala.
class Records extends Control:
	const MEDALS := [5, 10, 15, 20, 30]
	const METAL := [Color("e08a4a"), Color("c4d8ff"), Color("ffcc33"), Color("7dff3a"), Color("ff5fb0")]
	var _waves := {}
	var _times := {}
	var _next := {}
	var _best := 0
	var _warning: Label
	var _medals: Control
	var _title: Label

	func _ready() -> void:
		var top := VBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_theme_constant_override("separation", 0)
		top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		add_child(top)
		_title = UI.text(top, "", 36, WHITE, true)
		_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Txt.bind(_title, "records.title")
		var rule := UI.divider(top)
		rule.custom_minimum_size = Vector2(420, 14)
		rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_medals = Control.new()
		_medals.custom_minimum_size.y = 74
		_medals.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_medals.draw.connect(_draw_medals)
		top.add_child(_medals)
		_warning = UI.text(top, "", 15, Color("ff9db0"))
		_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 16)
		row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		row.grow_vertical = Control.GROW_DIRECTION_BEGIN
		add_child(row)
		for pair in [["best_solo", "records.solo", Color("ffcc33"), "skull"], ["best_coop", "records.coop", Color("a9c6ff"), "coop"]]:
			var panel := PanelContainer.new()
			panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			panel.add_theme_stylebox_override("panel", UI.box("glass", 18))
			UI.ornate(panel, pair[2], pair[3])
			row.add_child(panel)
			var box := VBoxContainer.new()
			box.add_theme_constant_override("separation", 0)
			panel.add_child(box)
			var lines: Array = []
			for data in [[18, pair[2], true], [44, WHITE, true], [15, SOFT, false], [13, AMBER, false]]:
				var l := UI.text(box, "", data[0], data[1], data[2])
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				l.clip_text = true
				lines.append(l)
			Txt.bind(lines[0], pair[1])
			_waves[pair[0]] = lines[1]
			_times[pair[0]] = lines[2]
			_next[pair[0]] = lines[3]
		resized.connect(func():
			_medals.visible = size.y >= 420.0
			_title.add_theme_font_size_override("font_size", 26 if size.y < 420.0 else 36))

	## Lencana wave: berwarna bila sudah diraih, abu ungu bila belum.
	func _draw_medals() -> void:
		var gap := minf(92.0, _medals.size.x / MEDALS.size())
		var x := _medals.size.x * 0.5 - gap * (MEDALS.size() - 1) * 0.5
		var font := UI.font(true, 0)
		var wide := gap * MEDALS.size()
		UI.chip(_medals, Rect2(_medals.size.x * 0.5 - wide * 0.5, 4, wide, 68), Color(UI.PLUM, 0.86), 34, 3)
		for i in MEDALS.size():
			var c := Vector2(x + i * gap, 38)
			var won: bool = _best >= MEDALS[i]
			var tint: Color = METAL[i] if won else Color("5a4a9c")
			if i > 0:
				_medals.draw_line(c - Vector2(gap - 27, 0), c - Vector2(27, 0), Color(UI.GOLD if won else tint, 0.8), 3.0)
			var star := PackedVector2Array()
			for k in 24:
				star.append(c + Vector2.UP.rotated(TAU * k / 24.0) * (28.0 if k % 2 == 0 else 23.0))
			_medals.draw_colored_polygon(star, UI.INK)
			_medals.draw_circle(c, 21.0, tint, true, -1.0, true)
			_medals.draw_circle(c, 16.5, UI.PLUM if won else Color("2a1a62"), true, -1.0, true)
			var words := str(MEDALS[i])
			_medals.draw_string_outline(font, c + Vector2(-20, 7), words, HORIZONTAL_ALIGNMENT_CENTER, 40, 19, 6, UI.INK)
			_medals.draw_string(font, c + Vector2(-20, 7), words, HORIZONTAL_ALIGNMENT_CENTER, 40, 19, WHITE if won else Color("9a8cd0"))

	func update(game) -> void:
		_best = 0
		for key in _waves:
			var best: Dictionary = game.profile.data[key]
			var done: int = best["completed"]
			_best = maxi(_best, done)
			_waves[key].text = Txt.t("records.wave", [done]) if done > 0 else Txt.t("records.none")
			_times[key].text = Txt.t("records.time", [game.format_time(best["active_ms"] / 1000.0)]) if done > 0 else " "
			var goal := 0
			for wave in MEDALS:
				if goal == 0 and wave > done:
					goal = wave
			_next[key].text = Txt.t("records.next", [goal]) if goal > 0 else Txt.t("records.full")
		_warning.text = Txt.t(game.profile.status)
		_warning.visible = _warning.text != ""
		_medals.queue_redraw()
