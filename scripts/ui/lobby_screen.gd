extends Control
## Dashboard lobby 2D. Hanya menampilkan data dan mengirim aksi; tidak menulis ke simulasi.

signal action(name: String)

const Pages := preload("res://scripts/ui/pages.gd")
const Stage := preload("res://scripts/ui/stage3d.gd")
const Icon := preload("res://scripts/ui/nav_icon.gd")
const View3D := preload("res://scripts/ui/view3d.gd")
const TrainingPanel := preload("res://scripts/ui/training_panel.gd")

const PAGES := ["home", "weapons", "training", "records"]
const PAGE_NAMES := {"home": "Beranda", "weapons": "Senjata", "training": "Latihan", "records": "Rekor"}
const SLIDE := 0.32

const BASE := Color("101418")
const PANEL := Color("1c242b")
const LINE := Color("39444d")
const WHITE := Color("f4f5f1")
const SOFT := Color("bcc7cf")
const AMBER := Color("ffae38")
const DARK_TEXT := Color("15191d")
const OK := Color("9edcaf")
const BAD := Color("ff9898")

var primary: Button
var rows := {}                  # id -> Button
var buttons := {}               # nama -> Button
var labels := {}
var min_touch := 48.0
var game
var page := "home"
var reduce_motion := false
var pages := {}                 # nama -> Control
var training: Control

var stage
var _margin: MarginContainer
var _root: VBoxContainer
var _header: HBoxContainer
var _content: HBoxContainer
var _nav: VBoxContainer
var _side: VBoxContainer
var _pager: Control
var _panel: PanelContainer
var _box: VBoxContainer
var _scroll: ScrollContainer
var _roster: VBoxContainer
var _indicator: ColorRect
var _tween: Tween
var _primary_action := "ready"
var _primary_style := ""
var _locked := false
var _notice := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = _make_theme()
	stage = Stage.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(stage)
	_shade(Vector2(0, 0), Vector2(0, 0.24), 0.85)
	_shade(Vector2(0, 1), Vector2(0, 0.68), 0.75)
	_shade(Vector2(1, 0), Vector2(0.62, 0), 0.6)
	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_margin)
	_root = VBoxContainer.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_margin.add_child(_root)

	# Bilah atas: profil, logo, setelan.
	_header = HBoxContainer.new()
	_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_theme_constant_override("separation", 10)
	_root.add_child(_header)
	var profile := _button(_header, "profile", "")
	profile.custom_minimum_size = Vector2(250, 60)
	var badge := VBoxContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	badge.add_theme_constant_override("separation", -2)
	profile.add_child(badge)
	_label(badge, "name", "", 19, WHITE).clip_text = true
	_label(badge, "record", "", 13, AMBER)
	var logo := _label(_header, "logo", "EVERHOSTILE", 30, WHITE)
	logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_theme_color_override("font_shadow_color", AMBER.darkened(0.45))
	logo.add_theme_constant_override("shadow_offset_y", 3)
	var bold := FontVariation.new()
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 1.1
	bold.spacing_glyph = 3
	logo.add_theme_font_override("font", bold)
	var right := HBoxContainer.new()
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.custom_minimum_size.x = 250
	right.alignment = BoxContainer.ALIGNMENT_END
	right.add_theme_constant_override("separation", 10)
	_header.add_child(right)
	_label(right, "session", "", 15, SOFT).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_button(right, "settings", "Setelan").custom_minimum_size.x = 120

	_content = HBoxContainer.new()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 16)
	_root.add_child(_content)

	# Menu samping dengan ikon.
	_nav = VBoxContainer.new()
	_nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nav.alignment = BoxContainer.ALIGNMENT_CENTER
	_nav.add_theme_constant_override("separation", 10)
	_content.add_child(_nav)
	for id in PAGES:
		var b := _button(_nav, id, "")
		b.custom_minimum_size = Vector2(92, 76)
		b.tooltip_text = PAGE_NAMES[id]
		var icon = Icon.new(id, PAGE_NAMES[id])
		b.add_child(icon)
		b.set_meta("icon", icon)
		b.item_rect_changed.connect(_place_indicator.bind(false))

	_pager = Control.new()
	_pager.clip_contents = true
	_pager.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pager.resized.connect(_fit_pages)
	_pager.gui_input.connect(_on_drag)
	_pager.mouse_default_cursor_shape = Control.CURSOR_DRAG
	_content.add_child(_pager)

	# Kolom kanan: tim, mode, tombol utama.
	_side = VBoxContainer.new()
	_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side.alignment = BoxContainer.ALIGNMENT_END
	_side.add_theme_constant_override("separation", 10)
	_content.add_child(_side)
	_panel = PanelContainer.new()
	_side.add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 4)
	_panel.add_child(_box)
	var head := HBoxContainer.new()
	_box.add_child(head)
	_label(head, "title", "", 21, WHITE).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(head, "count", "", 21, AMBER)
	_label(_box, "status", "", 15, SOFT)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(_scroll)
	_roster = VBoxContainer.new()
	_roster.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roster.add_theme_constant_override("separation", 3)
	_scroll.add_child(_roster)
	_label(_box, "info", "", 14, SOFT, true)
	_label(_box, "error", "", 15, BAD, true)
	var extra := HBoxContainer.new()
	_box.add_child(extra)
	for pair in [["cancel_connect", "Batal"], ["retry", "Coba Lagi"], ["leave", "Keluar Sesi"]]:
		_button(extra, pair[0], pair[1]).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var notice := _label(_side, "notice", "", 15, AMBER, true)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	notice.max_lines_visible = 2
	_label(_side, "countdown", "", 24, AMBER).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 6)
	_side.add_child(modes)
	_button(modes, "solo", "Solo").size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(modes, "lan", "LAN").size_flags_horizontal = Control.SIZE_EXPAND_FILL
	primary = _button(_side, "primary", "Siap")
	primary.add_theme_font_size_override("font_size", 30)
	primary.add_theme_font_override("font", bold)

	_indicator = ColorRect.new()
	_indicator.color = AMBER
	_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_indicator)
	_add_page("home", Pages.home())
	resized.connect(_relayout)
	_relayout()
	_tab("home", true)


## Gradasi gelap di tepi layar agar teks terbaca di atas adegan 3D. Hanya menutupi
## bagian yang memang gelap; lapisan bening selebar layar tetap membebani GPU.
func _shade(from: Vector2, to: Vector2, strength: float) -> void:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0.02, 0.03, 0.05, strength), Color(0.02, 0.03, 0.05, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	var across := absf(to.x - from.x) > absf(to.y - from.y)
	texture.width = 64 if across else 4
	texture.height = 4 if across else 64
	var forward: bool = to.x > from.x if across else to.y > from.y
	var axis := Vector2.RIGHT if across else Vector2.DOWN
	texture.fill_from = Vector2.ZERO if forward else axis
	texture.fill_to = axis if forward else Vector2.ZERO
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if across:
		rect.anchor_left = minf(from.x, to.x)
		rect.anchor_right = maxf(from.x, to.x)
	else:
		rect.anchor_top = minf(from.y, to.y)
		rect.anchor_bottom = maxf(from.y, to.y)
	add_child(rect)


func _on_drag(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		stage.drag(event.relative.x)


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		stage.shift_px = (size.x * 0.5) - (_pager.global_position.x - global_position.x + _pager.size.x * 0.5)


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 18
	t.set_color("font_color", "Label", WHITE)
	t.set_constant("outline_size", "Label", 0)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := _box_style({"normal": Color(0.05, 0.07, 0.1, 0.72), "hover": Color(0.16, 0.19, 0.24, 0.85), "pressed": AMBER.darkened(0.25),
			"focus": Color(0, 0, 0, 0), "disabled": Color(0.05, 0.06, 0.08, 0.7)}[state], Color(1, 1, 1, 0.16), 1)
		if state == "focus":
			box.border_color = WHITE
			box.set_border_width_all(3)
		t.set_stylebox(state, "Button", box)
	t.set_color("font_color", "Button", WHITE)
	t.set_color("font_disabled_color", "Button", SOFT.darkened(0.15))
	var panel := _box_style(Color(0.05, 0.07, 0.1, 0.72), Color(1, 1, 1, 0.14), 1)
	panel.border_width_top = 3
	panel.border_color = Color(1.0, 0.68, 0.22, 0.55)
	panel.shadow_color = Color(0, 0, 0, 0.4)
	panel.shadow_size = 10
	panel.set_content_margin_all(14)
	t.set_stylebox("panel", "PanelContainer", panel)
	return t


func _box_style(color: Color, border: Color, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(8)
	return box


func _label(parent: Node, id: String, text: String, font: int, color: Color, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_y", 2)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	labels[id] = l
	return l


func _button(parent: Node, id: String, text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(func(): action.emit(_primary_action if id == "primary" else ("settings" if id == "profile" else id)))
	parent.add_child(b)
	buttons[id] = b
	return b


func _add_page(id: String, control: Control) -> void:
	pages[id] = control
	control.visible = id == page
	_pager.add_child(control)
	_fit_pages()


func _fit_pages() -> void:
	if _tween and _tween.is_running():
		_tween.custom_step(SLIDE)
	for control in pages.values():
		control.position = Vector2.ZERO
		control.size = _pager.size


func _place_indicator(animated: bool) -> void:
	if _indicator == null or not buttons.has(page):
		return
	var b: Button = buttons[page]
	var at: Vector2 = b.global_position - global_position + Vector2(-9, 12)
	_indicator.size = Vector2(5, b.size.y - 24)
	if animated and not reduce_motion:
		create_tween().tween_property(_indicator, "position", at, SLIDE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_indicator.position = at


## Pindah halaman dengan geseran; latihan dibuat baru tiap kali dibuka dan dibuang saat ditinggal.
func show_page(id: String, instant := false) -> void:
	if not PAGES.has(id) or id == page:
		return
	if _tween and _tween.is_running():
		_tween.custom_step(SLIDE)
	var old_id := page
	var old: Control = pages[old_id]
	page = id
	if not pages.has(id):
		var made: Control
		match id:
			"weapons":
				made = Pages.Weapons.new()
				made.stage = stage
			"records":
				made = Pages.Records.new()
			"training":
				# Latar kaca agar kontrol latihan terbaca di atas adegan 3D.
				made = PanelContainer.new()
				training = TrainingPanel.new()
				training.setup(game)
				made.add_child(training)
		_add_page(id, made)
	var next: Control = pages[id]
	if id == "records":
		next.update(game)
	if id == "weapons":
		next.reduce_motion = reduce_motion
		stage.show_weapon(next.selected)
	stage.reduce_motion = reduce_motion
	stage.go(id, instant)
	next.visible = true
	var leaving_training := old_id == "training"
	if leaving_training:
		training.holding = false
		training.set_process(false)
		training = null
		pages.erase(old_id)
	var finish := func():
		if not is_instance_valid(old):
			return
		if leaving_training:
			old.queue_free()
		elif page != old_id:
			old.visible = false
			old.position = Vector2.ZERO
	var direction := 1.0 if PAGES.find(id) > PAGES.find(old_id) else -1.0
	var width := _pager.size.x
	if instant or reduce_motion or width <= 0.0:
		next.position = Vector2.ZERO
		finish.call()
	else:
		next.position = Vector2(width * direction, 0)
		_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_property(next, "position:x", 0.0, SLIDE)
		_tween.tween_property(old, "position:x", -width * direction, SLIDE)
		_tween.chain().tween_callback(finish)
	for other in PAGES:
		_tab(other, other == id)
	_place_indicator(not instant)


## Ukuran ulang untuk layar pendek atau sempit.
func _relayout() -> void:
	var compact := size.y < 640.0 or size.x < 1100.0
	var side := 14 if compact else 30
	var vertical := 10 if compact else 20
	var extra := int(maxf(0.0, (size.x - 1700.0) * 0.5))
	_margin.add_theme_constant_override("margin_left", side + extra)
	_margin.add_theme_constant_override("margin_right", side + extra)
	_margin.add_theme_constant_override("margin_top", vertical)
	_margin.add_theme_constant_override("margin_bottom", vertical)
	_root.add_theme_constant_override("separation", 8 if compact else 14)
	_side.custom_minimum_size.x = clampf(size.x * 0.28, 310.0, 380.0)
	primary.custom_minimum_size.y = maxf(min_touch, 62.0 if compact else 80.0)
	for id in buttons:
		if id in PAGES:
			buttons[id].custom_minimum_size = Vector2(80 if compact else 96, maxf(min_touch, 66.0 if compact else 80.0))
		elif not id in ["primary", "profile"]:
			buttons[id].custom_minimum_size.y = min_touch


func set_locked(locked: bool) -> void:
	## Saat modal terbuka, tombol di belakangnya tidak boleh menerima fokus.
	if locked == _locked:
		return
	_locked = locked
	var mode := Control.FOCUS_NONE if locked else Control.FOCUS_ALL
	for b in buttons.values() + rows.values():
		b.focus_mode = mode


func render(d: Dictionary) -> void:
	for id in ["name", "record", "title", "count", "status", "info", "error", "countdown", "session", "notice"]:
		var text: String = d.get(id, "")
		if labels[id].text != text:
			labels[id].text = text
		if id in ["info", "error", "countdown", "status", "notice", "count"]:
			labels[id].visible = text != ""
	var lan: bool = d.get("lan", false)
	_tab("solo", not lan)
	_tab("lan", lan)
	for id in ["cancel_connect", "retry", "leave"]:
		buttons[id].visible = d.get(id, false)
	_primary_action = d.get("action", "ready")
	if primary.text != d["primary"]:
		primary.text = d["primary"]
	primary.disabled = not d.get("enabled", true)
	_set_primary_style(d.get("style", "go"))
	_render_rows(d.get("rows", []))
	# Saat daftar tim tampil, pemberitahuan sementara disembunyikan agar daftar lega.
	labels["notice"].visible = labels["notice"].visible and (rows.is_empty() or size.y >= 700.0)
	_scroll.visible = not rows.is_empty()
	# Panel tim memanjang hanya bila ada daftar.
	_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL if not rows.is_empty() else Control.SIZE_SHRINK_END
	stage.set_team(d.get("team", [{"id": 1, "name": d.get("name", ""), "ok": false, "me": true}]))


func _tab(id: String, selected: bool) -> void:
	var b: Button = buttons[id]
	if b.has_meta("icon"):
		b.get_meta("icon").set_selected(selected)
	if b.get_meta("selected", false) == selected:
		return
	b.set_meta("selected", selected)
	for state in ["normal", "hover"]:
		if selected:
			b.add_theme_stylebox_override(state, _box_style(AMBER, AMBER, 1) if not b.has_meta("icon") else _box_style(Color(0.2, 0.15, 0.05, 0.9), AMBER, 2))
		else:
			b.remove_theme_stylebox_override(state)
	for key in ["font_color", "font_hover_color", "font_focus_color"]:
		if selected:
			b.add_theme_color_override(key, DARK_TEXT)
		else:
			b.remove_theme_color_override(key)


func _set_primary_style(style: String) -> void:
	if style == _primary_style:
		return
	_primary_style = style
	var go := style == "go"
	for state in ["normal", "hover", "disabled"]:
		var fill := Color("ffc21f") if go else Color(0.06, 0.07, 0.09, 0.85)
		if state == "hover":
			fill = fill.lightened(0.15)
		elif state == "disabled":
			fill = Color(0.12, 0.13, 0.15, 0.85)
		var box := _box_style(fill, Color("fff0b0") if go else AMBER, 3)
		box.skew = Vector2(0.18, 0)
		box.shadow_color = Color(1.0, 0.62, 0.05, 0.45) if go and state != "disabled" else Color(0, 0, 0, 0.4)
		box.shadow_size = 16
		primary.add_theme_stylebox_override(state, box)
	for key in ["font_color", "font_hover_color", "font_focus_color"]:
		primary.add_theme_color_override(key, DARK_TEXT if go else AMBER)


func _render_rows(list: Array) -> void:
	var seen := {}
	var index := 0
	for row in list:
		var id: int = row["id"]
		seen[id] = true
		if not rows.has(id):
			rows[id] = _make_row(id)
		var b: Button = rows[id]
		_roster.move_child(b, index)
		index += 1
		var line: HBoxContainer = b.get_child(0)
		var values := ["✓" if row["ok"] else "○", row["name"], row["tag"], row["state"]]
		for i in 4:
			var l: Label = line.get_child(i)
			if l.text != values[i]:
				l.text = values[i]
		line.get_child(0).add_theme_color_override("font_color", OK if row["ok"] else SOFT)
		line.get_child(3).add_theme_color_override("font_color", OK if row["ok"] else SOFT)
		b.tooltip_text = row["name"]
	for id in rows.keys():
		if not seen.has(id):
			_roster.remove_child(rows[id])
			rows[id].queue_free()
			rows.erase(id)


func _make_row(id: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 48)
	b.focus_mode = Control.FOCUS_NONE if _locked else Control.FOCUS_ALL
	b.pressed.connect(func(): action.emit("name:%d" % id))
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 10
	line.offset_right = -10
	line.add_theme_constant_override("separation", 8)
	b.add_child(line)
	for i in 4:
		var l := Label.new()
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if i == 1:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if i == 2:
			l.add_theme_color_override("font_color", AMBER)
			l.add_theme_font_size_override("font_size", 13)
		line.add_child(l)
	_roster.add_child(b)
	return b
