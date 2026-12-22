extends RefCounted
## Lapisan antarmuka tiap halaman lobby; adegan 3D-nya ada di stage3d.gd.

const View3D := preload("res://scripts/ui/view3d.gd")
const UI := preload("res://scripts/ui/ui_kit.gd")

const WHITE := Color("f4f5f1")
const SOFT := Color("c3ccd4")
const AMBER := Color("ffae38")
const GLASS := Color(0.05, 0.07, 0.1, 0.74)


## Judul peta di kiri bawah; karakter terlihat di belakang.
static func home() -> Control:
	var page := Control.new()
	var titles := VBoxContainer.new()
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titles.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 6)
	titles.grow_vertical = Control.GROW_DIRECTION_BEGIN
	titles.add_theme_constant_override("separation", -4)
	page.add_child(titles)
	for data in [["ENDLESS SURVIVAL", 16, AMBER, true], ["PEMAKAMAN", 52, WHITE, true], ["Bertahan selama mungkin.", 17, SOFT, false]]:
		var l := UI.text(titles, data[0], data[1], data[2], data[3])
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("shadow_offset_y", 3)
	return page


## Kartu statistik di kanan dan deretan senjata di bawah; modelnya berputar di panggung.
class Weapons extends Control:
	var selected := "pistol"
	var cards := {}
	var stage
	var reduce_motion := false
	var _name: Label
	var _price: Label
	var _bars := {}
	var _values := {}

	func _ready() -> void:
		var info_panel := PanelContainer.new()
		info_panel.add_theme_stylebox_override("panel", UI.card(GLASS))
		info_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		info_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		info_panel.custom_minimum_size = Vector2(250, 0)
		add_child(info_panel)
		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 2)
		info_panel.add_child(info)
		_name = UI.text(info, "", 30, WHITE, true)
		_price = UI.text(info, "", 13, AMBER)
		for pair in [["damage", "Damage"], ["rate", "Laju tembak"], ["range", "Jangkauan"]]:
			var row := HBoxContainer.new()
			info.add_child(row)
			UI.text(row, pair[1], 14, SOFT).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_values[pair[0]] = UI.text(row, "", 14, WHITE)
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size = Vector2(0, 7)
			bar.add_theme_stylebox_override("background", _bar_style(Color(1, 1, 1, 0.12)))
			bar.add_theme_stylebox_override("fill", _bar_style(AMBER))
			info.add_child(bar)
			_bars[pair[0]] = bar
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		row.grow_vertical = Control.GROW_DIRECTION_BEGIN
		add_child(row)
		for id in ["pistol", "shotgun", "rifle", "minigun", "knife"]:
			var b := Button.new()
			b.custom_minimum_size = Vector2(0, 96)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.tooltip_text = Cfg.WEAPONS[id]["name"]
			b.pressed.connect(func(): choose(id))
			row.add_child(b)
			var box := VBoxContainer.new()
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
			b.add_child(box)
			var thumb = View3D.new()
			thumb.size_flags_vertical = Control.SIZE_EXPAND_FILL
			box.add_child(thumb)
			thumb.show_model(Models3D.weapon(id), PI / 2)
			thumb.look(Vector3(0, 0.15, {"pistol": 1.1, "knife": 1.3, "shotgun": 1.9, "rifle": 2.0, "minigun": 2.1}[id]), Vector3(0, -0.04, 0), 30.0)
			UI.text(box, Cfg.WEAPONS[id]["name"], 15, WHITE, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cards[id] = b
		choose(selected)

	func _bar_style(color: Color) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = color
		s.set_corner_radius_all(3)
		return s

	func choose(id: String) -> void:
		selected = id
		var w: Dictionary = Cfg.WEAPONS[id]
		stage.show_weapon(id)
		_name.text = str(w["name"]).to_upper()
		_price.text = "SENJATA SAMPING" if id == "knife" else ("TAHAP 1 • AWAL" if w["price"] == 0 else "TAHAP %d • %d KOIN" % [Cfg.TIERS.find(id) + 1, w["price"]])
		var damage: int = w["damage"] * w["pellets"]
		var rate: float = 1.0 / w["cooldown"]
		_stat("damage", damage, 130.0, "%d x %d" % [w["pellets"], w["damage"]] if w["pellets"] > 1 else str(damage))
		_stat("rate", rate, 23.0, "%.1f/dtk" % rate)
		_stat("range", w["range"], 75.0, "%.1f m" % w["range"])
		for other in cards:
			var on: bool = other == id
			cards[other].add_theme_stylebox_override("normal", UI.card(Color(0.16, 0.13, 0.07, 0.88) if on else GLASS, AMBER if on else Color(1, 1, 1, 0.14), 2 if on else 1))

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
		var title := UI.text(self, "REKOR LOKAL", 30, WHITE, true)
		title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		title.grow_horizontal = Control.GROW_DIRECTION_BOTH
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		row.grow_vertical = Control.GROW_DIRECTION_BEGIN
		add_child(row)
		for pair in [["best_solo", "SOLO"], ["best_coop", "CO-OP"]]:
			var panel := PanelContainer.new()
			panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			panel.add_theme_stylebox_override("panel", UI.card(GLASS))
			row.add_child(panel)
			var box := VBoxContainer.new()
			box.add_theme_constant_override("separation", 0)
			panel.add_child(box)
			for data in [[18, AMBER, true], [36, WHITE, true], [15, SOFT, false]]:
				var l := UI.text(box, pair[1], data[0], data[1], data[2])
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				if data[0] == 36:
					_waves[pair[0]] = l
				elif data[0] == 15:
					_times[pair[0]] = l
		_warning = UI.text(self, "", 15, Color("ff9898"))
		_warning.position.y = 44

	func update(game) -> void:
		for key in _waves:
			var best: Dictionary = game.profile.data[key]
			_waves[key].text = "%d WAVE" % best["completed"]
			_times[key].text = "Waktu aktif %s" % game.format_time(best["active_ms"] / 1000.0)
		_warning.text = game.profile.status
