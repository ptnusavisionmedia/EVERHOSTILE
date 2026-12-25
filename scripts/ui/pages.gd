extends RefCounted
## Lapisan antarmuka tiap halaman lobby; adegan 3D-nya ada di stage3d.gd.

const View3D := preload("res://scripts/ui/view3d.gd")
const UI := preload("res://scripts/ui/ui_kit.gd")
const CombatPanel := preload("res://scripts/ui/combat_panel.gd")

const WHITE := UI.WHITE
const SOFT := UI.SOFT
const AMBER := UI.AMBER


## Judul peta di kiri bawah; karakter terlihat di belakang.
static func home() -> Control:
	var page := Control.new()
	var titles := VBoxContainer.new()
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titles.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 6)
	titles.grow_vertical = Control.GROW_DIRECTION_BEGIN
	titles.add_theme_constant_override("separation", -6)
	page.add_child(titles)
	for data in [["home.mode", 18, AMBER, true], ["home.map", 68, WHITE, true], ["home.tag", 17, SOFT, false]]:
		var l := UI.text(titles, "", data[1], data[2], data[3])
		Txt.bind(l, data[0])
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("shadow_offset_y", 3)
	return page


## Gudang senjata satu layar penuh: daftar kelas di kiri, model besar di tengah,
## pilihan keluarga di bawah, statistik dan tombol Pakai di kanan.
class Weapons extends Control:
	const STATS := ["damage", "rate", "range", "dps"]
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
	var _coins: Label
	var _coins_note: Label
	var _clock: Label
	var _name: Label
	var _family: Label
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
		for slot in Cfg.SLOTS:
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
		purse.add_theme_stylebox_override("panel", UI.flat(Color(0.02, 0.03, 0.05, 0.72), 7))
		_left.add_child(purse)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		purse.add_child(line)
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(24, 24)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.draw.connect(func(): UI.coin(icon, Vector2(12, 12), 11.0))
		line.add_child(icon)
		_coins = UI.text(line, "0", 22, WHITE, true)
		var caption := UI.text(line, "", 12, SOFT)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		caption.clip_text = true
		Txt.bind(caption, "weapons.coins")
		_coins_note = caption
		for slot in Cfg.SLOTS:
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
			names.offset_left = 16
			names.offset_right = -8
			names.alignment = BoxContainer.ALIGNMENT_CENTER
			b.add_child(names)
			Txt.bind(UI.text(names, "", 17, WHITE, true), "class." + slot)
			var used := UI.text(names, "", 12, SOFT)
			used.clip_text = true
			_used[slot] = used

	## Siluet senjata yang sedang dipakai dan garis penanda kelas terpilih.
	func _draw_tab(b: Button, slot: String) -> void:
		var on := Cfg.kind(selected) == slot
		var weapon: String = _arsenal()[slot]
		var tint: Color = UI.FAMILY[Cfg.family(weapon)]
		if on:
			b.draw_rect(Rect2(0, 0, 4, b.size.y), AMBER)
		b.draw_rect(Rect2(b.size.x - 4, 6, 3, b.size.y - 12), tint)
		if b.size.x < 165.0:
			return                 # terlalu sempit: nama kelas lebih penting
		var color := Color.WHITE if on else Color(1, 1, 1, 0.55)
		var room := b.size.x * 0.36
		var s := minf(room / UI.gun_width(weapon), b.size.y / 52.0)
		UI.gun(b, Vector2(b.size.x - UI.gun_width(weapon) * s - 12, b.size.y * 0.5 - 8.0 * s), weapon, s, color)

	func _build_info() -> void:
		_info = PanelContainer.new()
		_info.add_theme_stylebox_override("panel", UI.flat(Color(0.02, 0.03, 0.05, 0.78), 16))
		_info.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		_info.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		add_child(_info)
		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 3)
		_info.add_child(info)
		_family = UI.text(info, "", 14, WHITE, true)
		_name = UI.text(info, "", 32, WHITE, true)
		_name.clip_text = true
		_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_price = UI.text(info, "", 13, SOFT)
		_price.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		for key in STATS:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			info.add_child(row)
			var caption := UI.text(row, "", 14, SOFT)
			caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			caption.clip_text = true
			Txt.bind(caption, "stat." + key)
			_deltas[key] = UI.text(row, "", 13, UI.GREEN, true)
			_values[key] = UI.text(row, "", 17, WHITE, true)
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size = Vector2(0, 6)
			bar.add_theme_stylebox_override("background", UI.flat(Color(1, 1, 1, 0.12), 0.0, 0))
			info.add_child(bar)
			_bars[key] = bar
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
		equip = Button.new()
		equip.add_theme_font_override("font", UI.font(true, 1))
		equip.pressed.connect(_equip)
		info.add_child(equip)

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
			var away: float = {"pistol": 1.1, "knife": 1.75 if weapon == "arcane_knife" else 1.3, "shotgun": 1.9, "rifle": 2.0, "minigun": 2.1}[slot]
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
			var badge := UI.text(b, "", 12, AMBER, true)
			badge.position = Vector2(9, 5)
			_badges[weapon] = badge

	func _wash(tint: Color) -> GradientTexture2D:
		var ramp := Gradient.new()
		ramp.colors = PackedColorArray([Color(tint, 0.03), Color(tint, 0.38)])
		var t := GradientTexture2D.new()
		t.gradient = ramp
		t.width = 4
		t.height = 32
		t.fill_to = Vector2(0, 1)
		return t

	## Lebar kolom dan tinggi tombol mengikuti ukuran layar.
	func _fit() -> void:
		var small := size.y < 520.0 or size.x < 960.0
		var left := clampf(size.x * 0.19, 150.0, 250.0)
		var right := clampf(size.x * 0.25, 230.0, 330.0)
		_left.custom_minimum_size.x = left
		_left.offset_right = left
		_info.custom_minimum_size.x = right
		_info.offset_left = -right
		_coins_note.visible = left >= 200.0
		_name.add_theme_font_size_override("font_size", 23 if small else 32)
		equip.custom_minimum_size.y = 50 if small else 64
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
			# Tekanan pertama hanya bertanya, supaya koin tidak terpakai karena salah sentuh.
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
		var coins: int = profile.data["coins"]
		var arsenal := _arsenal()
		_coins.text = str(coins)
		for slot in tabs:
			_used[slot].text = Txt.weapon(arsenal[slot])
			tabs[slot].queue_redraw()
		for id in _badges:
			var text := ""
			if not profile.owns(id):
				text = str(Cfg.cost(id))
			elif arsenal[Cfg.kind(id)] == id:
				text = Txt.t("weapons.badge")
			_badges[id].text = text
		var slot := Cfg.kind(selected)
		var melee := slot == "knife"
		var used: bool = arsenal[slot] == selected
		var price := Cfg.cost(selected)
		if not profile.owns(selected):
			equip.text = Txt.t("weapons.short", [price - coins]) if coins < price else (Txt.t("weapons.confirm") if _asked == selected else Txt.t("weapons.buy", [price]))
			equip.disabled = coins < price
		else:
			equip.text = Txt.t(("weapons.always" if melee else "weapons.equipped") if used else "weapons.equip")
			equip.disabled = used
		UI.paint(equip, "" if equip.disabled else "on")
		var tint: Color = UI.FAMILY[Cfg.family(selected)]
		_name.text = Txt.weapon(selected).to_upper()
		_family.text = "◆ " + Txt.t("family." + Cfg.family(selected))
		_family.add_theme_color_override("font_color", tint)
		_price.text = Txt.t("weapons.side") if melee else (Txt.t("weapons.first") if Cfg.WEAPONS[selected]["price"] == 0 else Txt.t("weapons.tier", [Cfg.TIERS.find(slot) + 1, Cfg.WEAPONS[selected]["price"]]))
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
		bar.add_theme_stylebox_override("fill", UI.flat(tint, 0.0, 0))
		var target := clampf(value / TOP[key] * 100.0, 0.0, 100.0)
		if reduce_motion:
			bar.value = target
		else:
			bar.create_tween().tween_property(bar, "value", target, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Angka rekor di bawah dua piala.
class Records extends Control:
	var _waves := {}
	var _times := {}
	var _warning: Label

	func _ready() -> void:
		var title := UI.text(self, "", 36, WHITE, true)
		Txt.bind(title, "records.title")
		title.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05, 0.8))
		title.add_theme_constant_override("outline_size", 10)
		title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		title.grow_horizontal = Control.GROW_DIRECTION_BOTH
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		row.grow_vertical = Control.GROW_DIRECTION_BEGIN
		add_child(row)
		for pair in [["best_solo", "records.solo"], ["best_coop", "records.coop"]]:
			var panel := PanelContainer.new()
			panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			panel.add_theme_stylebox_override("panel", UI.box("glass", 14))
			row.add_child(panel)
			var box := VBoxContainer.new()
			box.add_theme_constant_override("separation", 0)
			panel.add_child(box)
			for data in [[18, AMBER, true], [44, WHITE, true], [15, SOFT, false]]:
				var l := UI.text(box, "", data[0], data[1], data[2])
				if data[0] == 18:
					Txt.bind(l, pair[1])
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				if data[0] == 44:
					_waves[pair[0]] = l
				elif data[0] == 15:
					_times[pair[0]] = l
		_warning = UI.text(self, "", 15, Color("ff9898"))
		_warning.position.y = 44

	func update(game) -> void:
		for key in _waves:
			var best: Dictionary = game.profile.data[key]
			_waves[key].text = Txt.t("records.wave", [best["completed"]]) if best["completed"] > 0 else Txt.t("records.none")
			_times[key].text = Txt.t("records.time", [game.format_time(best["active_ms"] / 1000.0)]) if best["completed"] > 0 else " "
		_warning.text = Txt.t(game.profile.status)
