extends CanvasLayer
## HUD tempur, dashboard lobby, toast dan semua panel modal.

const TouchScript := preload("res://scripts/ui/touch.gd")
const Reticle := preload("res://scripts/ui/reticle.gd")
const ShopPanel := preload("res://scenes/ShopPanel.tscn")
const ResultsPanel := preload("res://scenes/ResultsPanel.tscn")
const MobileHUD := preload("res://scenes/MobileHUD.tscn")
const LobbyScreen := preload("res://scenes/ui/LobbyScreen.tscn")

const INK := Color("101214")
const STEEL := Color("292d32")
const AMBER := Color("ff8a24")
const WHITE := Color("e5e7e8")
const GREEN := Color("a3d69c")

var game
var safe_area: Control
var reticle
var touch
var modal_name := ""

var _labels := {}
var _bars := {}
var lobby: Control
var _backdrop: ColorRect
var _skip_button: Button
var _upgrade_button: Button
var _return_button: Button
var _overlay: PanelContainer
var _overlay_time: Label
var _overlay_cancel: Button
var _opener: Control
var _modal: PanelContainer
var _modal_body: VBoxContainer
var _modal_content: Node
var _down: ColorRect
var _toast_time := 0.0
var _edit_bar: HBoxContainer
var _resume_only := false


func setup(owner_game) -> void:
	game = owner_game


func _ready() -> void:
	layer = 10
	safe_area = Control.new()
	safe_area.name = "SafeArea"
	safe_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_area.theme = _theme()
	add_child(safe_area)
	_down = ColorRect.new()
	_down.color = Color(0.35, 0.0, 0.0, 0.35)
	_down.set_anchors_preset(Control.PRESET_FULL_RECT)
	_down.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_down.visible = false
	safe_area.add_child(_down)
	reticle = Reticle.new()
	safe_area.add_child(reticle)
	_make_label("team", Control.PRESET_TOP_LEFT, Vector2(16, 12), Vector2(280, 220), 18, HORIZONTAL_ALIGNMENT_LEFT)
	_make_label("wave", Control.PRESET_CENTER_TOP, Vector2(-320, 8), Vector2(640, 40), 32, HORIZONTAL_ALIGNMENT_CENTER)
	_make_label("banner", Control.PRESET_CENTER_TOP, Vector2(-400, 74), Vector2(800, 30), 22, HORIZONTAL_ALIGNMENT_CENTER, AMBER)
	_make_label("toast", Control.PRESET_CENTER_TOP, Vector2(-400, 106), Vector2(800, 30), 18, HORIZONTAL_ALIGNMENT_CENTER)
	_make_label("right", Control.PRESET_TOP_RIGHT, Vector2(-276, 12), Vector2(260, 100), 24, HORIZONTAL_ALIGNMENT_RIGHT)
	_make_label("prompt", Control.PRESET_CENTER, Vector2(-300, 70), Vector2(600, 40), 20, HORIZONTAL_ALIGNMENT_CENTER, GREEN)
	_make_label("vitals", Control.PRESET_BOTTOM_LEFT, Vector2(16, -92), Vector2(260, 30), 24, HORIZONTAL_ALIGNMENT_LEFT)
	_make_label("ammo", Control.PRESET_BOTTOM_RIGHT, Vector2(-356, -88), Vector2(340, 72), 24, HORIZONTAL_ALIGNMENT_RIGHT)
	_make_label("center", Control.PRESET_CENTER, Vector2(-300, -130), Vector2(600, 40), 26, HORIZONTAL_ALIGNMENT_CENTER)
	_bars["hp"] = _make_bar(Color("d93636"), 16)
	_bars["stamina"] = _make_bar(AMBER, 10)
	_bars["boss"] = _make_bar(Color("9a5ac0"), 14)
	_upgrade_button = _add_button(safe_area, "UPGRADE", func(): game.upgrade_weapon())
	_upgrade_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_upgrade_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_upgrade_button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_upgrade_button.offset_bottom = -16
	_upgrade_button.focus_mode = Control.FOCUS_NONE
	_upgrade_button.visible = false
	_skip_button = _add_button(safe_area, "SKIP WAVE  [G]", func(): game.toggle_rush())
	_skip_button.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_skip_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_skip_button.offset_top = 140
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.visible = false
	_return_button = _add_button(safe_area, "Kembali ke Menu", func(): game.stop_watching())
	_return_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_return_button.position = Vector2(16, 16)
	_return_button.visible = false
	lobby = LobbyScreen.instantiate()
	lobby.game = game
	safe_area.add_child(lobby)
	lobby.action.connect(game.menu_action)
	touch = MobileHUD.instantiate()
	safe_area.add_child(touch)
	_build_modal()
	_edit_bar = HBoxContainer.new()
	_edit_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_edit_bar.position = Vector2(-220, 150)
	_edit_bar.visible = false
	safe_area.add_child(_edit_bar)
	_overlay = PanelContainer.new()
	_overlay.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_overlay.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_overlay.offset_top = 4
	_overlay.visible = false
	safe_area.add_child(_overlay)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_overlay.add_child(row)
	_overlay_time = Label.new()
	row.add_child(_overlay_time)
	_overlay_cancel = _add_button(row, "Batal Siap", func(): game.toggle_ready())
	_add_button(_edit_bar, "Selesai", func(): game.end_layout_edit(false))
	_add_button(_edit_bar, "Reset Tata Letak", func(): game.end_layout_edit(true))
	get_viewport().size_changed.connect(update_safe_area)
	update_safe_area()


func _theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 18
	t.set_color("font_color", "Label", WHITE)
	t.set_color("font_outline_color", "Label", INK)
	t.set_constant("outline_size", "Label", 5)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = {"normal": STEEL, "hover": STEEL.lightened(0.15), "pressed": AMBER, "focus": Color(0, 0, 0, 0), "disabled": STEEL.darkened(0.35)}[state]
		box.border_color = AMBER
		box.set_border_width_all(2 if state in ["hover", "focus", "pressed"] else 0)
		box.set_corner_radius_all(6)
		box.set_content_margin_all(10)
		t.set_stylebox(state, "Button", box)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(INK.r, INK.g, INK.b, 0.95)
	panel.border_color = AMBER
	panel.border_width_top = 4
	panel.set_corner_radius_all(8)
	panel.set_content_margin_all(18)
	t.set_stylebox("panel", "PanelContainer", panel)
	return t


func _make_label(id: String, preset: int, offset: Vector2, size: Vector2, font: int, align: int, color: Color = WHITE) -> Label:
	var l := Label.new()
	l.set_anchors_preset(preset)
	l.offset_left = offset.x
	l.offset_top = offset.y
	l.offset_right = offset.x + size.x
	l.offset_bottom = offset.y + size.y
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_area.add_child(l)
	_labels[id] = l
	return l


func _make_bar(color: Color, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.size = Vector2(260, height)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	safe_area.add_child(bar)
	return bar


func _add_button(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(120, 48)
	b.pressed.connect(func():
		game.audio.play("tick", "UI")
		action.call())
	parent.add_child(b)
	return b


func update_safe_area() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var rect := Rect2(Vector2.ZERO, vp)
	if OS.has_feature("mobile"):
		var screen := Vector2(DisplayServer.screen_get_size())
		var area := Rect2(DisplayServer.get_display_safe_area())
		if screen.x > 0 and area.size.x > 0:
			rect = Rect2(area.position / screen * vp, area.size / screen * vp)
	safe_area.position = rect.position
	safe_area.size = rect.size
	if touch and OS.has_feature("mobile"):
		lobby.min_touch = maxf(48.0, 48.0 * touch.dp())
		lobby._relayout()
	if touch:
		touch.safe = Rect2(Vector2.ZERO, rect.size)
		touch.queue_redraw()


# --- Pembaruan HUD ----------------------------------------------------------

func toast(text: String, duration: float = 3.0) -> void:
	_labels["toast"].text = text
	_toast_time = duration


func set_text(id: String, text: String) -> void:
	_labels[id].text = text


func refresh(info: Dictionary) -> void:
	var delta: float = info["delta"]
	_toast_time -= delta
	if _toast_time <= 0.0:
		_labels["toast"].text = ""
	for id in ["team", "wave", "banner", "right", "prompt", "vitals", "ammo", "center"]:
		_labels[id].text = info.get(id, "")
	var combat: bool = info.get("combat", false)
	var vp := safe_area.size
	var touching: bool = touch.enabled
	var hp_pos := Vector2(vp.x * 0.5 - 130, vp.y - 138) if touching else Vector2(16, vp.y - 54)
	_labels["vitals"].position = hp_pos + Vector2(0, -32)
	_labels["ammo"].position = Vector2(vp.x - 356, vp.y * 0.12 + 40) if touching else Vector2(vp.x - 356, vp.y - 88)
	_bars["hp"].visible = combat
	_bars["hp"].position = hp_pos
	_bars["hp"].value = info.get("hp", 0)
	_bars["stamina"].visible = combat
	_bars["stamina"].position = hp_pos + Vector2(0, 22)
	_bars["stamina"].value = info.get("stamina", 0)
	var boss: float = info.get("boss", 0.0)
	_bars["boss"].visible = boss > 0.0
	_bars["boss"].position = Vector2(vp.x / 2 - 130, 56)
	_bars["boss"].value = boss * 100.0
	_down.visible = info.get("down", false)
	# Di layar sentuh tombolnya ada di kontrol sentuh.
	_upgrade_button.visible = info.has("upgrade") and modal_name == "" and not touching
	_upgrade_button.text = info.get("upgrade", "")
	_upgrade_button.modulate = Color(1.0, 0.82, 0.35) if info.get("upgrade_ok", false) else Color(1, 1, 1, 0.65)
	_skip_button.visible = info.has("rush") and modal_name == "" and not touching
	_skip_button.text = "STOP SKIP WAVE  [G]" if info.get("rush", false) else "SKIP WAVE  [G]"
	if modal_name != "":
		for id in ["prompt", "center", "vitals", "ammo"]:
			_labels[id].text = ""
		_bars["hp"].visible = false
		_bars["stamina"].visible = false
	reticle.show_crosshair = info.get("crosshair", false) and modal_name == "" and not touching
	reticle.arrows = info.get("arrows", [])
	reticle.progress = info.get("progress", -1.0)
	var menu = info.get("menu")
	lobby.visible = menu != null and not touch.editing
	if menu != null:
		menu["notice"] = _labels["toast"].text
		lobby.render(menu)
		lobby.set_locked(modal_name != "")
	elif lobby.page != "home":
		lobby.show_page("home", true)
	touch.blocked = not touch.editing and (modal_name != "" or menu != null)
	touch.visible = touching and (menu == null or touch.editing)
	_return_button.visible = info.get("watch_return", false) and modal_name == ""
	var overlay = info.get("overlay")
	_overlay.visible = overlay != null and modal_name != ""
	if _overlay.visible:
		_overlay_time.text = overlay["time"]
		_overlay_cancel.visible = overlay["cancel"]
	if _modal_content and _modal_content.has_method("refresh"):
		_modal_content.refresh()
	if touching:
		touch.queue_redraw()


# --- Panel modal -------------------------------------------------------------

func _build_modal() -> void:
	_backdrop = ColorRect.new()
	_backdrop.color = Color(0, 0, 0, 0.55)
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.visible = false
	safe_area.add_child(_backdrop)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_area.add_child(center)
	_modal = PanelContainer.new()
	_modal.visible = false
	center.add_child(_modal)
	_modal_body = VBoxContainer.new()
	_modal_body.add_theme_constant_override("separation", 8)
	_modal.add_child(_modal_body)


func open(panel: String) -> void:
	if modal_name == "":
		_opener = get_viewport().gui_get_focus_owner()
	_clear_modal()
	modal_name = panel
	_modal.visible = true
	_backdrop.visible = true
	# Sisakan ruang di atas untuk bilah hitung mundur.
	var height := minf(600.0, safe_area.size.y - 160.0)
	_modal.custom_minimum_size = Vector2(minf(720.0, safe_area.size.x - 40.0), 0)
	match panel:
		"shop":
			_modal_content = ShopPanel.instantiate()
			_modal_content.setup(game, height - 110)
			_modal_body.add_child(_modal_content)
		"results":
			_modal_content = ResultsPanel.instantiate()
			_modal_content.setup(game)
			_modal_body.add_child(_modal_content)
		"settings":
			_build_settings(height - 130)
		"lan":
			_build_lan()
		"leave":
			_title("Keluar dari sesi LAN?")
			_text("Semua pemain lain akan terputus." if game.mode == "host" else "Kamu akan kembali ke mode Solo.")
			_add_button(_modal_body, "Ya, keluar sesi", func(): game.go_solo("Kembali ke mode solo"))
			_add_button(_modal_body, "Batal", func(): close())
		"pause":
			_title("JEDA")
			_add_button(_modal_body, "Lanjutkan", func(): close())
			if not _resume_only:
				_add_button(_modal_body, "Setelan", func(): open("settings"))
				_add_button(_modal_body, "LAN / Solo", func(): open("lan"))
				_add_button(_modal_body, "Keluar ke Lobby", func(): game.leave_to_lobby())
				_add_button(_modal_body, "Keluar dari Game", func(): open("quit"))
		"quit":
			_title("Keluar dari EVERHOSTILE?")
			_add_button(_modal_body, "Ya, keluar", func(): game.quit_game())
			_add_button(_modal_body, "Batal", func(): close())
	if not game.profile.data["settings"]["reduce_flashes"]:
		_modal.modulate.a = 0.0
		_modal.create_tween().tween_property(_modal, "modulate:a", 1.0, 0.16)
	_focus_first.call_deferred()
	game.on_modal_changed()


func _focus_first() -> void:
	if modal_name == "":
		return
	for b in _modal_body.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and b.focus_mode != Control.FOCUS_NONE:
			b.grab_focus()
			return


func resume_only() -> bool:
	return _resume_only


func _text(value: String) -> Label:
	var l := Label.new()
	l.text = value
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_body.add_child(l)
	return l


func close() -> void:
	if modal_name == "settings":
		game.save_settings()
	_clear_modal()
	var was := modal_name
	modal_name = ""
	_resume_only = false
	_modal.visible = false
	_backdrop.visible = false
	lobby.set_locked(false)
	if was != "" and is_instance_valid(_opener) and _opener.is_visible_in_tree():
		_opener.grab_focus()
	game.on_modal_changed()


func open_resume() -> void:
	_resume_only = true
	open("pause")


func _clear_modal() -> void:
	_modal_content = null
	for child in _modal_body.get_children():
		_modal_body.remove_child(child)
		child.queue_free()
	_modal.reset_size()


func _title(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_color", AMBER)
	_modal_body.add_child(l)
	return l


func _scroll(height: float) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.custom_minimum_size = Vector2(0, height)
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_modal_body.add_child(s)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	s.add_child(box)
	return box


func _build_settings(height: float) -> void:
	_title("SETELAN")
	var box := _scroll(height)
	var s: Dictionary = game.profile.data["settings"]
	for row in [["cam_distance", "Jarak kamera", 14.0, 28.0, 1.0], ["master", "Volume utama", 0.0, 1.0, 0.05], ["music", "Musik", 0.0, 1.0, 0.05],
			["effects", "Efek", 0.0, 1.0, 0.05], ["camera_shake", "Guncangan kamera", 0.0, 1.0, 0.05],
			["touch_opacity", "Transparansi tombol", 0.2, 1.0, 0.05], ["ui_scale", "Skala UI", 0.8, 1.4, 0.05]]:
		var h := HBoxContainer.new()
		box.add_child(h)
		var l := Label.new()
		l.text = row[1]
		l.custom_minimum_size = Vector2(240, 40)
		h.add_child(l)
		var slider := HSlider.new()
		slider.min_value = row[2]
		slider.max_value = row[3]
		slider.step = row[4]
		slider.value = s[row[0]]
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.custom_minimum_size = Vector2(200, 40)
		h.add_child(slider)
		var value := Label.new()
		value.custom_minimum_size = Vector2(60, 0)
		value.text = str(s[row[0]])
		h.add_child(value)
		var key: String = row[0]
		slider.value_changed.connect(func(v: float):
			s[key] = v
			value.text = str(snappedf(v, 0.05))
			game.apply_settings())
	for row in [["reduce_flashes", "Kurangi kilatan dan animasi"], ["left_handed", "Tata letak kidal"], ["left_fire", "Tombol tembak kiri"],
			["floating_stick", "Joystick mengikuti sentuhan"], ["hold_ads", "Tahan untuk membidik"], ["tap_revive", "Revive: ketuk mulai/batal"],
			["high_contrast", "Kontras tinggi"], ["force_touch", "Tampilkan kontrol sentuh (uji di PC)"]]:
		var check := CheckButton.new()
		check.text = row[1]
		check.button_pressed = s[row[0]]
		check.focus_mode = Control.FOCUS_NONE
		check.mouse_filter = Control.MOUSE_FILTER_PASS
		var key: String = row[0]
		check.toggled.connect(func(v: bool):
			s[key] = v
			game.apply_settings())
		box.add_child(check)
	var h := HBoxContainer.new()
	box.add_child(h)
	var l := Label.new()
	l.text = "Preset grafis"
	l.custom_minimum_size = Vector2(240, 40)
	h.add_child(l)
	for preset in ["hemat", "seimbang", "lancar"]:
		_add_button(h, preset.capitalize(), func():
			s["preset"] = preset
			game.apply_settings()
			toast("Preset %s dipakai" % preset))
	var name_edit := LineEdit.new()
	name_edit.text = s["player_name"]
	name_edit.max_length = 16
	name_edit.placeholder_text = "Nama tampilan"
	name_edit.text_changed.connect(func(t: String): s["player_name"] = t)
	box.add_child(name_edit)
	_add_button(box, "Atur posisi tombol sentuh", func(): game.begin_layout_edit())
	_add_button(box, "Kembalikan default", func(): game.reset_settings())
	_add_button(_modal_body, "Terapkan & Kembali", func(): close())


func _build_lan() -> void:
	_title("LAN")
	var status := Label.new()
	status.text = game.connection_status()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_body.add_child(status)
	var ip := LineEdit.new()
	ip.placeholder_text = "IP host, mis. 192.168.1.10"
	ip.text = game.last_ip
	ip.custom_minimum_size = Vector2(0, 48)
	ip.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_URL
	_modal_body.add_child(ip)
	var port := LineEdit.new()
	port.text = str(game.last_port)
	port.placeholder_text = "Port (bawaan %d)" % Cfg.PORT
	port.custom_minimum_size = Vector2(0, 48)
	port.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_modal_body.add_child(port)
	var row := HBoxContainer.new()
	_modal_body.add_child(row)
	_add_button(row, "Buat Sesi", func(): game.host_lan(port.text.to_int()))
	_add_button(row, "Gabung", func(): game.join_lan(ip.text.strip_edges(), port.text.to_int()))
	_add_button(row, "Tempel IP", func(): ip.text = DisplayServer.clipboard_get().strip_edges())
	if game.mode != "solo":
		_add_button(row, "Keluar Sesi", func(): open("leave"))
	_add_button(row, "Periksa IP", func(): status.text = game.connection_status())
	_add_button(row, "Batal", func(): close())


func begin_edit() -> void:
	close()
	_edit_bar.visible = true


func end_edit() -> void:
	_edit_bar.visible = false
