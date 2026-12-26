extends Control
## Dashboard lobby 2D. Hanya menampilkan data dan mengirim aksi; tidak menulis ke simulasi.

signal action(name: String)

const Pages := preload("res://scripts/ui/pages.gd")
const Stage := preload("res://scripts/ui/stage3d.gd")
const UI := preload("res://scripts/ui/ui_kit.gd")
const Glyph := preload("res://scripts/ui/glyph.gd")
const View3D := preload("res://scripts/ui/view3d.gd")
const TrainingPanel := preload("res://scripts/ui/training_panel.gd")

const PAGES := ["home", "weapons", "training", "records"]
const SLIDE := 0.32

const WHITE := UI.WHITE
const SOFT := UI.SOFT
const AMBER := UI.AMBER
const DARK_TEXT := UI.DARK
const OK := Color("a6d95f")
const BAD := Color("ff8d78")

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
var _nav: HBoxContainer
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
var _shades: Array = []
var _notice := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UI.theme()
	stage = Stage.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(stage)
	_shade(Vector2(0, 0), Vector2(0, 0.22), 0.72)
	_shade(Vector2(0, 1), Vector2(0, 0.72), 0.55)
	_shade(Vector2(1, 0), Vector2(0.66, 0), 0.35)
	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_margin)
	_root = VBoxContainer.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_margin.add_child(_root)

	# Bilah atas: logo, tab halaman, profil, bahasa, pengaturan.
	_header = HBoxContainer.new()
	_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_theme_constant_override("separation", 10)
	_root.add_child(_header)
	var brand := HBoxContainer.new()
	brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand.add_theme_constant_override("separation", 10)
	_header.add_child(brand)
	var bar := ColorRect.new()
	bar.color = UI.AMBER
	bar.custom_minimum_size = Vector2(4, 30)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand.add_child(bar)
	var logo := _label(brand, "logo", "EVERHOSTILE", 30, WHITE)
	logo.add_theme_font_override("font", UI.title_font(1))
	logo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	logo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_nav = HBoxContainer.new()
	_nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nav.alignment = BoxContainer.ALIGNMENT_CENTER
	_nav.add_theme_constant_override("separation", 2)
	_header.add_child(_nav)
	# Alas gelap supaya ikon tab terbaca di atas latar yang ramai.
	var shelf := UI.box("glass", 4)
	_nav.draw.connect(func():
		var around := Rect2()
		for b: Control in _nav.get_children():
			around = b.get_rect() if around.size == Vector2.ZERO else around.merge(b.get_rect())
		_nav.draw_style_box(shelf, around.grow_individual(10, 0, 10, 0)))
	for id in PAGES:
		var b := _button(_nav, id, "")
		Txt.bind(b, "nav." + id, "tooltip_text")
		UI.iconize(b, "icons/" + id, 30, SOFT)
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, _tab_box(state == "normal", false))
		b.set_meta("tab", true)
		b.item_rect_changed.connect(_place_indicator.bind(false))
		b.item_rect_changed.connect(_nav.queue_redraw)
	# Garis emas berpermata di bawah bilah atas.
	_header.draw.connect(func():
		var y := _header.size.y + 5.0
		for side in [0.0, 1.0]:
			var x: float = _header.size.x * side
			_header.draw_polyline_colors(PackedVector2Array([Vector2(_header.size.x * 0.5, y), Vector2(x, y)]), PackedColorArray([Color(UI.GOLD, 0.75), Color(UI.GOLD, 0.05)]), 2.0)
		UI.gem(_header, Vector2(_header.size.x * 0.5, y), 4.5, UI.GOLD))
	var profile := _button(_header, "profile", "")
	profile.add_theme_stylebox_override("normal", UI.box("glass", 8))
	var badge := VBoxContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	badge.offset_left = 14
	badge.offset_top = 2
	badge.offset_bottom = -9       # bibir bawah kotak
	badge.alignment = BoxContainer.ALIGNMENT_CENTER
	badge.add_theme_constant_override("separation", -4)
	profile.add_child(badge)
	var who := _label(badge, "name", "", 17, WHITE)
	who.clip_text = true
	who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	who.add_theme_font_override("font", UI.font(false, 1))
	var record := _label(badge, "record", "", 12, AMBER)
	record.clip_text = true
	record.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_button(_header, "language", "")
	var gear := _button(_header, "settings", "")
	Txt.bind(gear, "settings", "tooltip_text")
	var glyph := Glyph.new("settings", 0, WHITE)
	glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gear.add_child(glyph)

	_content = HBoxContainer.new()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 16)
	_root.add_child(_content)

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
	_panel.add_theme_stylebox_override("panel", UI.box("glass", 16))
	UI.ornate(_panel)
	_side.add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 4)
	_panel.add_child(_box)
	_label(_box, "session", "", 13, AMBER)
	var head := HBoxContainer.new()
	_box.add_child(head)
	var title := _label(head, "title", "", 20, WHITE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", UI.font(true, 1))
	_label(head, "count", "", 18, AMBER).add_theme_font_override("font", UI.font(true, 1))
	_label(_box, "status", "", 14, SOFT)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(_scroll)
	_roster = VBoxContainer.new()
	_roster.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roster.add_theme_constant_override("separation", 3)
	_scroll.add_child(_roster)
	_label(_box, "info", "", 13, SOFT, true)
	_label(_box, "error", "", 15, BAD, true)
	var extra := HBoxContainer.new()
	_box.add_child(extra)
	for pair in [["cancel_connect", "cancel"], ["retry", "lobby.retry"], ["leave", "lobby.leave"]]:
		_button(extra, pair[0], pair[1]).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var notice := _label(_side, "notice", "", 15, AMBER, true)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	notice.max_lines_visible = 3
	var countdown := _label(_side, "countdown", "", 22, AMBER)
	countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	countdown.add_theme_font_override("font", UI.font(false, 1))
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 6)
	_side.add_child(modes)
	for id in ["solo", "lan"]:
		var mode := _button(modes, id, "")
		mode.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UI.iconize(mode, "icons/" + id, 28)
		Txt.bind(mode, id, "tooltip_text")
	primary = _button(_side, "primary", "")
	primary.add_theme_font_size_override("font_size", 25)
	primary.add_theme_font_override("font", UI.font(true, 2))
	primary.draw.connect(func():
		# Tengkorak dan permata mengapit tulisan tombol utama.
		var tint := Color("6b4210") if _primary_style == "go" and not primary.disabled else WHITE
		var wide := primary.get_theme_font("font").get_string_size(primary.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
		if wide > primary.size.x * 0.55:
			return
		for side in [-1.0, 1.0]:
			var c := Vector2(primary.size.x * (0.5 + side * 0.40), primary.size.y * 0.47)
			UI.skull(primary, c, 9.0, tint, Color(1, 1, 1, 0.85) if tint != WHITE else UI.INK)
			primary.draw_line(c - Vector2(side * 14, 0), c - Vector2(side * 26, 0), Color(tint, 0.6), 2.0))

	_indicator = ColorRect.new()
	_indicator.color = AMBER
	_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_indicator)
	var home = Pages.Home.new()
	home.game = game
	home.open = func(id): action.emit(id)
	_add_page("home", home)
	resized.connect(_relayout)
	_relayout()
	_tab("home", true)
	add_to_group(Txt.LIVE)
	retranslate()


## Halaman yang menyusun teksnya sendiri disegarkan saat bahasa berganti.
func retranslate() -> void:
	UI.iconize(buttons["language"], "flags/" + Txt.lang, 36)
	buttons["language"].tooltip_text = Txt.t("set.language") + ": " + Txt.LANGS[Txt.lang]
	if pages.has("records"):
		pages["records"].update(game)
	if pages.has("home"):
		pages["home"].retranslate()


## Gradasi gelap di tepi layar agar teks terbaca di atas adegan 3D. Hanya menutupi
## bagian yang memang gelap; lapisan bening selebar layar tetap membebani GPU.
func _shade(from: Vector2, to: Vector2, strength: float) -> void:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0.06, 0.045, 0.04, strength), Color(0.06, 0.045, 0.04, 0.0)])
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
	_shades.append(rect)


func _on_drag(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		stage.drag(event.relative)
		if page == "weapons":
			pages["weapons"].turned()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		stage.held = event.pressed
		if event.double_click:
			stage.face_front()


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		stage.shift_px = (stage.global_position.x + stage.size.x * 0.5) - (_pager.global_position.x + _pager.size.x * 0.5)


func _label(parent: Node, id: String, text: String, font: int, color: Color, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(UI.INK, 0.8))
	l.add_theme_constant_override("shadow_offset_y", 2)
	if font >= 20:
		UI.outline(l, font)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	labels[id] = l
	return l


func _button(parent: Node, id: String, key: String) -> Button:
	var b := Button.new()
	if key != "":
		Txt.bind(b, key)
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


func _tab_box(clear: bool, icon: bool) -> StyleBoxFlat:
	var s := UI.flat(Color(1, 1, 1, 0.0 if clear else 0.14), 3)
	if icon:
		s.content_margin_left = 36
	return s


func _place_indicator(animated: bool) -> void:
	if _indicator == null or not buttons.has(page):
		return
	var b: Button = buttons[page]
	var at: Vector2 = b.global_position - global_position + Vector2(12, b.size.y - 4)
	_indicator.size = Vector2(b.size.x - 24, 3)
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
				made.game = game
			"records":
				made = Pages.Records.new()
			"training":
				training = TrainingPanel.new()
				training.setup(game, stage)
				made = training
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
	# Halaman senjata memakai seluruh layar; tombol Siap ada di halaman lain.
	_side.visible = id != "weapons"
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
## Latar ruang tetap memenuhi layar, juga di belakang lubang kamera HP.
func bleed(left: float, top: float, right: float, bottom: float) -> void:
	for node in [stage] + _shades:
		node.offset_left = -left
		node.offset_top = -top
		node.offset_right = right
		node.offset_bottom = bottom


func _relayout() -> void:
	var compact := size.y < 640.0 or size.x < 1100.0
	var side := 16 if compact else 36
	var vertical := 10 if compact else 22
	var extra := int(maxf(0.0, (size.x - 1700.0) * 0.5))
	_margin.add_theme_constant_override("margin_left", side + extra)
	_margin.add_theme_constant_override("margin_right", side + extra)
	_margin.add_theme_constant_override("margin_top", vertical)
	_margin.add_theme_constant_override("margin_bottom", vertical)
	_root.add_theme_constant_override("separation", 12 if compact else 20)
	_side.custom_minimum_size.x = clampf(size.x * 0.22, 250.0, 300.0)
	_nav.add_theme_constant_override("separation", 8 if compact else 20)
	primary.custom_minimum_size.y = maxf(min_touch, 54.0 if compact else 62.0)
	labels["logo"].add_theme_font_size_override("font_size", 20 if compact else 26)
	buttons["profile"].custom_minimum_size = Vector2(130 if compact else 180, maxf(min_touch, 52.0))
	for id in ["language", "settings"]:
		buttons[id].custom_minimum_size.x = maxf(min_touch, 48.0)
	for id in buttons:
		if id in PAGES:
			buttons[id].custom_minimum_size = Vector2(maxf(min_touch, 56.0), maxf(min_touch, 48.0))
			for state in ["normal", "hover", "pressed"]:
				buttons[id].add_theme_stylebox_override(state, _tab_box(state == "normal", false))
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


## Daftar tim setinggi jumlah pemainnya, dibatasi ruang yang tersisa supaya tombol utama
## tidak pernah terdorong keluar layar; sisanya digulir.
func _fit_roster(count: int) -> void:
	var around := _margin.get_combined_minimum_size().y - _content.get_combined_minimum_size().y
	var others := _side.get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y
	var tall := minf(count * 51.0, maxf(51.0, floorf(size.y - around - others)))
	if _scroll.custom_minimum_size.y != tall:
		_scroll.custom_minimum_size.y = tall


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
	# Main sendiri tidak butuh panel: cukup pilihan mode dan tombol utama.
	_panel.visible = lan or d.get("error", "") != ""
	labels["session"].visible = labels["session"].visible and size.y >= 560.0
	_fit_roster(rows.size())
	if pages.has("weapons"):
		pages["weapons"].show_countdown(d.get("countdown", ""))
	stage.set_team(d.get("team", [{"id": 1, "name": d.get("name", ""), "ok": false, "me": true}]))


func _tab(id: String, selected: bool) -> void:
	var b: Button = buttons[id]
	if b.get_meta("selected", false) == selected:
		return
	b.set_meta("selected", selected)
	if not b.has_meta("tab"):
		UI.paint(b, "on" if selected else "")
		return
	for key in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		b.add_theme_color_override(key, AMBER if selected else SOFT)


func _set_primary_style(style: String) -> void:
	if style == _primary_style:
		return
	_primary_style = style
	var go := style == "go"
	for state in ["normal", "hover", "disabled"]:
		var kind := {"normal": "cta", "hover": "cta_hover", "disabled": "btn_off"} if go else {"normal": "btn_danger", "hover": "btn_hover", "disabled": "btn_off"}
		primary.add_theme_stylebox_override(state, UI.box(kind[state]))
	for key in ["font_color", "font_hover_color", "font_focus_color"]:
		primary.add_theme_color_override(key, DARK_TEXT if go else WHITE)
	primary.add_theme_constant_override("outline_size", 0 if go else 8)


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
		var cells: Array = b.get_meta("cells")
		var values := ["✓" if row["ok"] else "○", row["name"], row["tag"], row["state"]]
		for i in 4:
			var l: Label = cells[i]
			if l.text != values[i]:
				l.text = values[i]
			l.visible = l.text != ""
		cells[0].add_theme_color_override("font_color", OK if row["ok"] else SOFT)
		cells[3].add_theme_color_override("font_color", OK if row["ok"] else SOFT)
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
	# Nama di atas, tanda "Host" dan "Kamu" di bawahnya, supaya nama tidak terdesak.
	var who := VBoxContainer.new()
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	who.add_theme_constant_override("separation", -5)
	var cells: Array[Label] = []
	for i in 4:
		var l := Label.new()
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if i == 1:
			l.add_theme_font_size_override("font_size", 15)
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if i == 2:
			l.add_theme_color_override("font_color", AMBER)
			l.add_theme_font_size_override("font_size", 12)
		if i == 3:
			l.add_theme_font_size_override("font_size", 14)
		if i == 1:
			line.add_child(who)
		(who if i in [1, 2] else line).add_child(l)
		cells.append(l)
	b.set_meta("cells", cells)
	_roster.add_child(b)
	return b
