extends CanvasLayer
## HUD tempur, dashboard lobby, toast dan semua panel modal.

const UI := preload("res://scripts/ui/ui_kit.gd")
const TouchScript := preload("res://scripts/ui/touch.gd")
const Reticle := preload("res://scripts/ui/reticle.gd")
const CombatPanel := preload("res://scripts/ui/combat_panel.gd")
const ResultsPanel := preload("res://scenes/ResultsPanel.tscn")
const MobileHUD := preload("res://scenes/MobileHUD.tscn")
const Fit := preload("res://scripts/ui/fit.gd")
const LobbyScreen := preload("res://scenes/ui/LobbyScreen.tscn")

const AMBER := UI.AMBER
const WHITE := UI.WHITE
const GREEN := UI.GREEN

var game
var safe_area: Control
var reticle
var touch
var modal_name := ""
var settings_tab := "general"

var _labels := {}
var combat_panel: Control
var lobby: Control
var _backdrop: ColorRect
var _skip_button: Button
var _upgrade_button: Button
var _health_button: Button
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
var _toast_message = ""
var _edit_bar: HBoxContainer
var _resume_only := false


func setup(owner_game) -> void:
	game = owner_game


func _ready() -> void:
	layer = 10
	safe_area = Control.new()
	safe_area.name = "SafeArea"
	safe_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_area.theme = UI.theme()
	add_child(safe_area)
	_down = ColorRect.new()
	_down.color = Color(0.75, 0.05, 0.25, 0.32)
	_down.set_anchors_preset(Control.PRESET_FULL_RECT)
	_down.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_down.visible = false
	safe_area.add_child(_down)
	reticle = Reticle.new()
	safe_area.add_child(reticle)
	combat_panel = CombatPanel.new()
	safe_area.add_child(combat_panel)
	_make_label("banner", Control.PRESET_CENTER_TOP, Vector2(-400, 48), Vector2(800, 24), 16, HORIZONTAL_ALIGNMENT_CENTER, AMBER)
	# Pesan singkat tampil dalam pil yang selebar teksnya.
	var note := _make_label("toast", Control.PRESET_CENTER_TOP, Vector2(0, 82), Vector2.ZERO, 14, HORIZONTAL_ALIGNMENT_CENTER)
	note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var pill := UI.box("glass", 4)
	pill.content_margin_left = 14
	pill.content_margin_right = 14
	note.add_theme_stylebox_override("normal", pill)
	note.visible = false
	_make_label("prompt", Control.PRESET_CENTER, Vector2(-300, 70), Vector2(600, 40), 20, HORIZONTAL_ALIGNMENT_CENTER, GREEN)
	_make_label("center", Control.PRESET_CENTER, Vector2(-450, -130), Vector2(900, 40), 24, HORIZONTAL_ALIGNMENT_CENTER)
	_make_label("wave", Control.PRESET_CENTER_TOP, Vector2(-320, 8), Vector2(640, 40), 28, HORIZONTAL_ALIGNMENT_CENTER)
	_upgrade_button = _add_button(safe_area, "", func(): game.upgrade_weapon())
	_upgrade_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_upgrade_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_upgrade_button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_upgrade_button.offset_bottom = -12
	_upgrade_button.custom_minimum_size = Vector2(0, 38)
	_upgrade_button.add_theme_font_size_override("font_size", 15)
	UI.paint(_upgrade_button, "on")
	_upgrade_button.focus_mode = Control.FOCUS_NONE
	_upgrade_button.visible = false
	# Upgrade HP menempel di tepi kiri, jauh dari tengah pandangan.
	_health_button = _add_button(safe_area, "", func(): game.upgrade_health())
	_health_button.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_health_button.grow_vertical = Control.GROW_DIRECTION_BOTH
	_health_button.offset_left = 12
	_health_button.custom_minimum_size = Vector2(0, 44)
	_health_button.add_theme_font_size_override("font_size", 15)
	_health_button.focus_mode = Control.FOCUS_NONE
	_health_button.visible = false
	_skip_button = _add_button(safe_area, "", func(): game.toggle_rush())
	_skip_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_skip_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_skip_button.offset_right = -12
	_skip_button.offset_top = 46
	_skip_button.custom_minimum_size = Vector2(0, 28)
	_skip_button.add_theme_font_size_override("font_size", 13)
	_paint_skip(false)
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.visible = false
	_return_button = _add_button(safe_area, "hud.back", func(): game.stop_watching())
	_return_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_return_button.position = Vector2(16, 16)
	_return_button.visible = false
	lobby = LobbyScreen.instantiate()
	lobby.game = game
	safe_area.add_child(lobby)
	lobby.action.connect(game.menu_action)
	touch = MobileHUD.instantiate()
	safe_area.add_child(touch)
	add_to_group(Txt.LIVE)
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
	_overlay_cancel = _add_button(row, "lobby.unready", func(): game.toggle_ready())
	_add_button(_edit_bar, "edit.done", func(): game.end_layout_edit(false))
	_add_button(_edit_bar, "edit.reset", func(): game.end_layout_edit(true))
	get_viewport().size_changed.connect(func():
		game.fit_screen()
		update_safe_area())
	update_safe_area()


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
	l.add_theme_color_override("font_shadow_color", Color(UI.INK, 0.9))
	l.add_theme_constant_override("shadow_outline_size", 6)
	if id != "toast":
		l.add_theme_font_override("font", UI.font(false, 1))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_area.add_child(l)
	_labels[id] = l
	return l


func _add_button(parent: Node, key: String, action: Callable) -> Button:
	var b := Button.new()
	if key != "":
		Txt.bind(b, key)
	b.custom_minimum_size = Vector2(120, 48)
	b.pressed.connect(func():
		game.audio.play("tick", "UI")
		action.call())
	parent.add_child(b)
	return b


func update_safe_area() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var window := Vector2(get_window().size)
	var rect: Rect2 = Fit.safe(vp, window)
	safe_area.position = rect.position
	safe_area.size = rect.size
	lobby.bleed(rect.position.x, rect.position.y, vp.x - rect.end.x, vp.y - rect.end.y)
	if _backdrop:
		_backdrop.offset_left = -rect.position.x
		_backdrop.offset_top = -rect.position.y
		_backdrop.offset_right = vp.x - rect.end.x
		_backdrop.offset_bottom = vp.y - rect.end.y
	if touch:
		lobby.min_touch = clampf(42.0 * Fit.unit(window, vp), 48.0, 64.0) if Fit.handheld() else 48.0
		lobby._relayout()
	if touch:
		touch.safe = Rect2(Vector2.ZERO, rect.size)
		touch.queue_redraw()


# --- Pembaruan HUD ----------------------------------------------------------

## Pesan berupa [kunci, isi] atau teks biasa seperti nama pemain.
func toast(message, duration: float = 3.0) -> void:
	_toast_message = message
	_labels["toast"].text = Txt.say(message)
	_toast_time = duration


## Pesan yang masih tampil ikut berganti bahasa.
func retranslate() -> void:
	if _toast_time > 0.0:
		_labels["toast"].text = Txt.say(_toast_message)


func set_text(id: String, text: String) -> void:
	_labels[id].text = text


func refresh(info: Dictionary) -> void:
	var delta: float = info["delta"]
	_toast_time -= delta
	if _toast_time <= 0.0:
		_labels["toast"].text = ""
	_labels["toast"].visible = _toast_time > 0.0 and info.get("menu") == null and _labels["toast"].text != ""
	if _labels["toast"].visible:
		_labels["toast"].reset_size()
		_labels["toast"].position.x = (safe_area.size.x - _labels["toast"].size.x) * 0.5
	for id in ["wave", "banner", "prompt", "center"]:
		_labels[id].text = info.get(id, "")
	var combat: bool = info.get("combat", false)
	var touching: bool = touch.enabled
	if touching:
		combat_panel.keep_out = touch.TOP_ROW.filter(func(id): return touch.shown.get(id, false)).map(func(id): return touch.rect_of(id))
		combat_panel.dock = touch.dock()
	combat_panel.feed(info.get("panel", {}) if combat and modal_name == "" else {}, touching, delta)
	if combat:
		_labels["wave"].text = ""
	_down.visible = info.get("down", false)
	# Hanya muncul saat koinnya cukup; di layar sentuh tombolnya ada di kontrol sentuh.
	_upgrade_button.visible = info.get("upgrade_ok", false) and modal_name == "" and not touching
	_upgrade_button.text = info.get("upgrade", "")
	var health: Dictionary = info.get("health", {})
	_health_button.visible = not health.is_empty() and modal_name == "" and not touching
	if _health_button.visible:
		_health_button.text = Txt.t("hud.heal" if health["full"] else "hud.health", [health["price"]])
		_health_button.modulate.a = 1.0 if health["ok"] else 0.55
	_skip_button.visible = info.has("rush") and modal_name == "" and not touching
	var rush: bool = info.get("rush", false)
	_skip_button.text = Txt.t("hud.skip_stop" if rush else "hud.skip")
	if rush != _skip_button.get_meta("on"):
		_paint_skip(rush)
	if modal_name != "":
		for id in ["prompt", "center"]:
			_labels[id].text = ""
	reticle.show_crosshair = info.get("crosshair", false) and modal_name == "" and not touching
	reticle.first_person = info.get("fps", false) and modal_name == ""
	reticle.lock = info.get("lock", Vector3.ZERO)
	reticle.arrows = info.get("arrows", [])
	reticle.progress = info.get("progress", -1.0)
	reticle.danger = combat and info.get("hp", 100) <= 30 and info.get("hp", 0) > 0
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
		touch.refresh()


## Tombol skip kecil di bawah kotak koin; perunggu bertepi emas selama menyala.
func _paint_skip(on: bool) -> void:
	_skip_button.set_meta("on", on)
	for state in ["normal", "hover", "pressed"]:
		var s := UI.box("btn_pick" if on else ("btn_hover" if state == "hover" else "glass"), 4)
		s.content_margin_left = 12
		s.content_margin_right = 12
		_skip_button.add_theme_stylebox_override(state, s)


# --- Panel modal -------------------------------------------------------------

func _build_modal() -> void:
	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.05, 0.04, 0.035, 0.66)
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.visible = false
	safe_area.add_child(_backdrop)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_area.add_child(center)
	_modal = PanelContainer.new()
	_modal.visible = false
	_modal.add_theme_stylebox_override("panel", UI.box("panel", 30))
	center.add_child(_modal)
	_modal_body = VBoxContainer.new()
	_modal_body.add_theme_constant_override("separation", 12)
	_modal.add_child(_modal_body)


func open(panel: String) -> void:
	if modal_name == "":
		_opener = get_viewport().gui_get_focus_owner()
	var again := modal_name == panel
	_clear_modal()
	modal_name = panel
	_modal.visible = true
	_backdrop.visible = true
	# Layar pendek (HP): panel memakai hampir seluruh tinggi layar dan jaraknya dirapatkan.
	# Layar biasa menyisakan ruang di atas untuk bilah hitung mundur.
	var short := safe_area.size.y < 520.0
	var height := safe_area.size.y - 30.0 if short else minf(600.0, safe_area.size.y - 160.0)
	_modal.add_theme_stylebox_override("panel", UI.box("panel", 16 if short else 30))
	_modal_body.add_theme_constant_override("separation", 8 if short else 12)
	_modal.custom_minimum_size = Vector2(minf(720.0, safe_area.size.x - 40.0), 0)
	match panel:
		"results":
			_modal_content = ResultsPanel.instantiate()
			_modal_content.setup(game, short)
			_modal_body.add_child(_modal_content)
		"settings":
			_build_settings(height, short)
		"lan":
			_build_lan()
		"leave":
			_title("leave.title")
			_text("leave.host" if game.mode == "host" else "leave.client")
			_add_button(_modal_body, "leave.yes", func(): game.go_solo(["lan.back_solo"]))
			_add_button(_modal_body, "cancel", func(): close())
		"pause":
			_title("pause.title")
			UI.paint(_add_button(_modal_body, "pause.resume", func(): close()), "on")
			if not _resume_only:
				_add_button(_modal_body, "settings", func(): open("settings"))
				_add_button(_modal_body, "pause.lan", func(): open("lan"))
				_add_button(_modal_body, "pause.lobby", func(): game.leave_to_lobby())
				_add_button(_modal_body, "pause.quit", func(): open("quit"))
		"quit":
			_title("quit.title")
			_add_button(_modal_body, "quit.yes", func(): game.quit_game())
			_add_button(_modal_body, "cancel", func(): close())
	if not again and not game.profile.data["settings"]["reduce_flashes"]:
		_modal.modulate.a = 0.0
		_modal.create_tween().tween_property(_modal, "modulate:a", 1.0, 0.16)
	_focus_first.call_deferred()
	game.on_modal_changed()


func _focus_first() -> void:
	var owner_now := get_viewport().gui_get_focus_owner()
	if modal_name == "" or (owner_now != null and _modal_body.is_ancestor_of(owner_now)):
		return
	for b in _modal_body.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and b.focus_mode != Control.FOCUS_NONE:
			b.grab_focus()
			return


func resume_only() -> bool:
	return _resume_only


func _text(key: String) -> Label:
	var l := Label.new()
	l.text = Txt.t(key)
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


func _title(key: String) -> Label:
	var l := Label.new()
	l.text = Txt.t(key)
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_font_override("font", UI.title_font())
	l.add_theme_color_override("font_color", WHITE)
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


const SETTINGS := {
	"general": ["language", "player_name", "preset", "ui_scale"],
	"audio": ["master", "music", "effects"],
	"view": ["camera_view", "cam_distance", "fov", "camera_shake", "reduce_flashes", "high_contrast"],
	"controls": ["look_sensitivity", "hold_ads", "tap_revive", "touch_opacity", "left_handed", "left_fire", "force_touch", "layout"],
}
const RANGES := {"fov": [60.0, 100.0, 1.0], "look_sensitivity": [0.1, 3.0, 0.05], "cam_distance": [14.0, 28.0, 1.0], "touch_opacity": [0.2, 1.0, 0.05], "ui_scale": [0.8, 1.4, 0.05]}


func _build_settings(height: float, short: bool) -> void:
	if not short:
		_title("set.title")
	var tabs := HBoxContainer.new()
	_modal_body.add_child(tabs)
	for id in SETTINGS:
		var b := _add_button(tabs, "", func():
			settings_tab = id
			open("settings"))
		var art: String = {"general": "settings", "audio": "audio", "view": "view", "controls": "gamepad"}[id]
		UI.iconize(b, "icons/" + art, 28)
		Txt.bind(b, "set.tab_" + id, "tooltip_text")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if id == settings_tab:
			UI.paint(b, "on")
			b.grab_focus.call_deferred()
	var box := _scroll(height - 146.0 if short else minf(height - 210.0, 340.0))
	for key: String in SETTINGS[settings_tab]:
		_setting(box, key)
	var foot := HBoxContainer.new()
	_modal_body.add_child(foot)
	for pair in [["set.reset", func(): game.reset_settings()], ["set.apply", func(): close()]]:
		_add_button(foot, pair[0], pair[1]).size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Satu baris pengaturan: label di kiri, kendali di kanan.
func _setting(box: Node, key: String) -> void:
	var s: Dictionary = game.profile.data["settings"]
	if key == "layout":
		_add_button(box, "set.layout", func(): game.begin_layout_edit())
		return
	if s[key] is bool:
		var check := CheckButton.new()
		check.text = Txt.t("set." + key)
		check.button_pressed = s[key]
		check.custom_minimum_size = Vector2(0, 48)
		check.focus_mode = Control.FOCUS_NONE
		check.mouse_filter = Control.MOUSE_FILTER_PASS
		check.toggled.connect(func(v: bool):
			s[key] = v
			game.apply_settings())
		box.add_child(check)
		return
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UI.flat(Color(1, 1, 1, 0.08), 10))
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(frame)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	frame.add_child(h)
	var l := UI.text(h, Txt.t("set." + ("name" if key == "player_name" else key)), 16, WHITE)
	l.custom_minimum_size = Vector2(230, 40)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	match key:
		"language":
			for code in Txt.LANGS:
				_choice(h, "", code == Txt.lang, func(): game.set_language(code))
				var flag: Button = h.get_child(-1)
				UI.iconize(flag, "flags/" + code, 46)
				flag.tooltip_text = Txt.LANGS[code]
		"preset":
			for preset in ["hemat", "lancar", "seimbang", "tinggi"]:
				_choice(h, Txt.t("set." + preset), s["preset"] == preset, func():
					s["preset"] = preset
					game.apply_settings()
					toast(["set.preset_used", [["set." + preset]]])
					open("settings"))
		"camera_view":
			for id in ["top", "fps"]:
				_choice(h, Txt.t("set.view_" + id), s["camera_view"] == id, func():
					game.set_camera_view(id)
					open("settings"))
		"player_name":
			var edit := LineEdit.new()
			edit.text = s["player_name"]
			edit.max_length = 16
			edit.placeholder_text = Txt.t("set.name")
			edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			edit.text_changed.connect(func(t: String): s["player_name"] = t)
			h.add_child(edit)
		_:
			var limits: Array = RANGES.get(key, [0.0, 1.0, 0.05])
			var slider := HSlider.new()
			slider.min_value = limits[0]
			slider.max_value = limits[1]
			slider.step = limits[2]
			slider.value = s[key]
			slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			slider.custom_minimum_size = Vector2(200, 40)
			h.add_child(slider)
			var show_value := func(v: float) -> String:
				match key:
					"cam_distance":
						return "%d m" % int(v)
					"fov":
						return "%d°" % int(v)
				return "%d%%" % int(round(v * 100.0))
			var value := UI.text(h, show_value.call(s[key]), 18, UI.AMBER, true)
			value.custom_minimum_size = Vector2(60, 40)
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			slider.value_changed.connect(func(v: float):
				s[key] = v
				value.text = show_value.call(v)
				game.apply_settings())


func _choice(parent: Node, text: String, on: bool, action: Callable) -> void:
	var b := _add_button(parent, "", action)
	b.text = text
	b.custom_minimum_size = Vector2(80, 48)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if on:
		UI.paint(b, "on")


func _build_lan() -> void:
	_title("lan.title")
	var status := Label.new()
	status.text = game.connection_status()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_body.add_child(status)
	var ip := LineEdit.new()
	ip.placeholder_text = Txt.t("lan.ip_hint")
	ip.text = game.last_ip
	ip.custom_minimum_size = Vector2(0, 48)
	ip.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_URL
	_modal_body.add_child(ip)
	var port := LineEdit.new()
	port.text = str(game.last_port)
	port.placeholder_text = Txt.t("lan.port_hint", [Cfg.PORT])
	port.custom_minimum_size = Vector2(0, 48)
	port.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_modal_body.add_child(port)
	var row := HBoxContainer.new()
	_modal_body.add_child(row)
	row.add_theme_constant_override("separation", 6)
	_add_button(row, "lan.create", func(): game.host_lan(port.text.to_int()))
	_add_button(row, "lan.join", func(): game.join_lan(ip.text.strip_edges(), port.text.to_int()))
	_add_button(row, "lan.paste", func(): ip.text = DisplayServer.clipboard_get().strip_edges())
	if game.mode != "solo":
		_add_button(row, "lobby.leave", func(): open("leave"))
	_add_button(row, "lan.check", func(): status.text = game.connection_status())
	_add_button(row, "cancel", func(): close())
	for b in row.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.x = 90


func begin_edit() -> void:
	close()
	_edit_bar.visible = true


func end_edit() -> void:
	_edit_bar.visible = false
