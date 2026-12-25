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


## Tabungan dan keluarga senjata di kiri, statistik di kanan, kartu senjata di bawah;
## modelnya berputar di panggung. Senjata arkana dibeli dengan koin tabungan.
class Weapons extends Control:
	var selected := "pistol"
	var cards := {}
	var stage
	var game
	var equip: Button
	var family := "sea"
	var tabs := {}
	var _rows := {}
	var _coins: Label
	var _asked := ""          # senjata yang menunggu tekanan kedua untuk dibeli
	var _badges := {}
	var reduce_motion := false
	var _name: Label
	var _price: Label
	var _bars := {}
	var _values := {}
	var _skill: VBoxContainer
	var _skill_name: Label
	var _skill_info: Label

	func _ready() -> void:
		var info_panel := PanelContainer.new()
		info_panel.add_theme_stylebox_override("panel", UI.box("glass", 14))
		info_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		info_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		info_panel.custom_minimum_size = Vector2(250, 0)
		add_child(info_panel)
		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 2)
		info_panel.add_child(info)
		_name = UI.text(info, "", 30, WHITE, true)
		_price = UI.text(info, "", 13, AMBER)
		for key in ["damage", "rate", "range"]:
			var row := HBoxContainer.new()
			info.add_child(row)
			var caption := UI.text(row, "", 14, SOFT)
			caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			Txt.bind(caption, "stat." + key)
			_values[key] = UI.text(row, "", 17, WHITE, true)
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size = Vector2(0, 5)
			bar.add_theme_stylebox_override("background", _bar_style(Color(1, 1, 1, 0.12)))
			bar.add_theme_stylebox_override("fill", _bar_style(AMBER))
			info.add_child(bar)
			_bars[key] = bar
		# Skill senjata tahap 4.
		_skill = VBoxContainer.new()
		_skill.add_theme_constant_override("separation", -2)
		info.add_child(_skill)
		_skill_name = UI.text(_skill, "", 17, WHITE, true)
		_skill_info = UI.text(_skill, "", 13, SOFT)
		_skill_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_skill_info.custom_minimum_size.x = 220
		var gap := Control.new()
		gap.custom_minimum_size.y = 6
		info.add_child(gap)
		equip = Button.new()
		equip.custom_minimum_size = Vector2(0, 48)
		equip.pressed.connect(_equip)
		info.add_child(equip)
		_build_left()
		for id in Cfg.FAMILIES:
			_build_row(id)
		choose(game.profile.data["settings"]["loadout"])
		visibility_changed.connect(func():
			if is_visible_in_tree():
				_asked = ""
				_describe())
		add_to_group(Txt.LIVE)

	func _build_left() -> void:
		var left := VBoxContainer.new()
		left.mouse_filter = Control.MOUSE_FILTER_IGNORE
		left.add_theme_constant_override("separation", 6)
		left.custom_minimum_size = Vector2(148, 0)
		add_child(left)
		var purse := PanelContainer.new()
		purse.add_theme_stylebox_override("panel", UI.box("glass", 8))
		left.add_child(purse)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		purse.add_child(line)
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(26, 26)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.draw.connect(func(): UI.coin(icon, Vector2(13, 13), 12.0))
		line.add_child(icon)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", -4)
		line.add_child(box)
		_coins = UI.text(box, "0", 24, WHITE, true)
		Txt.bind(UI.text(box, "", 12, SOFT), "weapons.coins")
		for id in Cfg.FAMILIES:
			var b := Button.new()
			b.custom_minimum_size = Vector2(0, 48)
			b.pressed.connect(func(): choose(Cfg.weapon_id(id, Cfg.kind(selected))))
			Txt.bind(b, "family." + id)
			left.add_child(b)
			tabs[id] = b

	## Tombol dibuat langsung; gambar 3D-nya baru saat keluarga itu dibuka.
	func _build_row(id: String) -> void:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		row.grow_vertical = Control.GROW_DIRECTION_BEGIN
		row.visible = false
		add_child(row)
		_rows[id] = row
		for slot in Cfg.SLOTS:
			var weapon := Cfg.weapon_id(id, slot)
			var b := Button.new()
			b.custom_minimum_size = Vector2(0, 96)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			Txt.bind(b, "weapon." + weapon, "tooltip_text")
			b.pressed.connect(func(): choose(weapon))
			row.add_child(b)
			cards[weapon] = b

	func _fill_row(id: String) -> void:
		for slot in Cfg.SLOTS:
			var weapon := Cfg.weapon_id(id, slot)
			var b: Button = cards[weapon]
			var box := VBoxContainer.new()
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
			b.add_child(box)
			var thumb = View3D.new()
			thumb.size_flags_vertical = Control.SIZE_EXPAND_FILL
			box.add_child(thumb)
			thumb.show_model(Models3D.weapon(weapon), PI / 2)
			thumb.look(Vector3(0, 0.15, {"pistol": 1.1, "knife": 1.75 if weapon == "arcane_knife" else 1.3, "shotgun": 1.9, "rifle": 2.0, "minigun": 2.1}[slot]), Vector3(0, -0.04, 0), 30.0)
			thumb.freeze()
			var tag := UI.text(box, "", 15, WHITE, true)
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tag.clip_text = true
			Txt.bind(tag, "weapon." + weapon)
			var badge := UI.text(b, "", 12, AMBER, true)
			badge.position = Vector2(8, 4)
			_badges[weapon] = badge

	func retranslate() -> void:
		_describe()

	func _bar_style(color: Color) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = color
		s.set_corner_radius_all(3)
		return s

	func choose(id: String) -> void:
		selected = id
		_asked = ""
		family = Cfg.family(id)
		if not _badges.has(id):
			_fill_row(family)
		for other in _rows:
			_rows[other].visible = other == family
			UI.paint(tabs[other], "pick" if other == family else "")
		var w: Dictionary = Cfg.WEAPONS[id]
		stage.show_weapon(id)
		_describe()
		var damage: int = w["damage"] * w["pellets"]
		var rate: float = 1.0 / w["cooldown"]
		_stat("damage", damage, 165.0, "%d x %d" % [w["pellets"], w["damage"]] if w["pellets"] > 1 else str(damage))
		_stat("rate", rate, 23.0, Txt.t("stat.per_sec", [rate]))
		_stat("range", w["range"], 75.0, "%.1f m" % w["range"])
		for other in cards:
			UI.paint(cards[other], "pick" if other == id else "")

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
		var loadout: String = profile.data["settings"]["loadout"]
		var arsenal: Dictionary = profile.data["settings"]["arsenal"]
		_coins.text = str(coins)
		for id in _badges:
			var text := ""
			if not profile.owns(id):
				text = str(Cfg.cost(id))
			elif id == loadout:
				text = Txt.t("weapons.badge")
			elif arsenal[Cfg.kind(id)] == id:
				text = Txt.t("weapons.carried")
			_badges[id].text = text
			_badges[id].add_theme_color_override("font_color", AMBER if id == loadout or not profile.owns(id) else SOFT)
		var slot := Cfg.kind(selected)
		var melee := slot == "knife"
		var used: bool = arsenal[slot] == selected if melee else selected == loadout
		var price := Cfg.cost(selected)
		var style := "on"
		if not profile.owns(selected):
			equip.text = Txt.t("weapons.short", [price - coins]) if coins < price else (Txt.t("weapons.confirm") if _asked == selected else Txt.t("weapons.buy", [price]))
			equip.disabled = coins < price
			style = "" if equip.disabled else "on"
		else:
			equip.text = Txt.t(("weapons.always" if melee else "weapons.equipped") if used else "weapons.equip")
			equip.disabled = used
			style = "" if used else "on"
		UI.paint(equip, style)
		var w: Dictionary = Cfg.WEAPONS[selected]
		_name.text = Txt.weapon(selected).to_upper()
		_price.text = Txt.t("weapons.side") if melee else (Txt.t("weapons.first") if w["price"] == 0 else Txt.t("weapons.tier", [Cfg.TIERS.find(slot) + 1, w["price"]]))
		_values["rate"].text = Txt.t("stat.per_sec", [1.0 / w["cooldown"]])
		var skill: Dictionary = Cfg.SKILLS.get(selected, {})
		_skill.visible = not skill.is_empty()
		if _skill.visible:
			_skill_name.text = "Skill: " + Txt.t("skill." + skill["key"])
			_skill_name.add_theme_color_override("font_color", CombatPanel.SKILL_TINT[skill["key"]])
			_skill_info.text = Txt.t("skill." + skill["key"] + "_info", [skill["need"], skill["count"]])

	func _stat(key: String, value: float, top: float, label: String) -> void:
		_values[key].text = label
		var target := clampf(value / top * 100.0, 0.0, 100.0)
		if reduce_motion:
			_bars[key].value = target
		else:
			_bars[key].create_tween().tween_property(_bars[key], "value", target, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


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
