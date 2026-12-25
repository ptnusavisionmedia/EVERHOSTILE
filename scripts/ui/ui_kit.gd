extends RefCounted
## Sistem desain antarmuka: warna, huruf, panel, tombol, dan ikon yang dipakai semua layar.

const AMBER := Color("ffb02e")
const RED := Color("e5484d")
const GREEN := Color("86dd96")
const WHITE := Color("f3f5f7")
const SOFT := Color("a9b4c0")
const DARK := Color("14181d")
## Warna kelangkaan tiap keluarga senjata.
const FAMILY := {"classic": Color("4aa3ff"), "sea": Color("b066ff"), "arcane": Color("ffae2b")}

const REGULAR := preload("res://assets/fonts/Oswald-Regular.ttf")
const BOLD := preload("res://assets/fonts/Oswald-Bold.ttf")
const TEX := {
	"panel": preload("res://assets/ui/panel.png"), "glass": preload("res://assets/ui/glass.png"),
	"btn": preload("res://assets/ui/btn.png"), "btn_hover": preload("res://assets/ui/btn_hover.png"),
	"btn_down": preload("res://assets/ui/btn_down.png"), "btn_off": preload("res://assets/ui/btn_off.png"),
	"btn_on": preload("res://assets/ui/btn_on.png"), "btn_pick": preload("res://assets/ui/btn_pick.png"),
	"focus": preload("res://assets/ui/focus.png"), "cta": preload("res://assets/ui/cta.png"), "cta_hover": preload("res://assets/ui/cta_hover.png"),
}
## Tepi kosong berisi bayangan pada tekstur.
const PADS := {"panel": 12.0, "cta": 8.0, "cta_hover": 8.0}

static var _fonts := {}


## Huruf judul dan angka. Tanda yang tidak ada di Oswald diambil dari huruf bawaan.
static func font(bold := false, spacing := 0) -> Font:
	var key := "%s%d" % [bold, spacing]
	if not _fonts.has(key):
		var f := FontVariation.new()
		f.base_font = BOLD if bold else REGULAR
		f.fallbacks = [ThemeDB.fallback_font]
		f.spacing_glyph = spacing
		if not bold:
			f.variation_embolden = 0.25
		_fonts[key] = f
	return _fonts[key]


static func box(kind: String, content := 10.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = TEX[kind]
	var pad: float = PADS.get(kind, 0.0)
	s.set_texture_margin_all(18.0 + pad)
	s.set_expand_margin_all(pad)
	s.set_content_margin_all(content)
	return s


static func flat(color: Color, content := 0.0, radius := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(content)
	return s


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 17
	t.set_color("font_color", "Label", WHITE)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.65))
	t.set_constant("shadow_offset_y", "Label", 1)
	t.set_font("font", "Button", font(false, 1))
	t.set_font_size("font_size", "Button", 18)
	t.set_color("font_color", "Button", WHITE)
	t.set_color("font_hover_color", "Button", WHITE)
	t.set_color("font_pressed_color", "Button", WHITE)
	t.set_color("font_disabled_color", "Button", SOFT.darkened(0.25))
	var ring := box("focus")
	for pair in [["normal", "btn"], ["hover", "btn_hover"], ["pressed", "btn_down"], ["disabled", "btn_off"]]:
		t.set_stylebox(pair[0], "Button", box(pair[1]))
	t.set_stylebox("focus", "Button", ring)
	# Sakelar: baris polos dengan garis tipis.
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		t.set_stylebox(state, "CheckButton", flat(Color(1, 1, 1, 0.09 if state.begins_with("hover") else 0.045), 10))
	t.set_stylebox("focus", "CheckButton", ring)
	t.set_font("font", "CheckButton", ThemeDB.fallback_font)
	t.set_font_size("font_size", "CheckButton", 16)
	t.set_color("font_pressed_color", "CheckButton", WHITE)
	t.set_color("font_hover_pressed_color", "CheckButton", WHITE)
	for side in ["", "_mirrored"]:
		t.set_icon("checked" + side, "CheckButton", preload("res://assets/ui/toggle_on.png"))
		t.set_icon("unchecked" + side, "CheckButton", preload("res://assets/ui/toggle_off.png"))
	t.set_stylebox("panel", "PanelContainer", box("panel", 20))
	var field := flat(Color(0, 0, 0, 0.45), 12)
	field.border_color = Color(1, 1, 1, 0.16)
	field.set_border_width_all(1)
	var field_on: StyleBoxFlat = field.duplicate()
	field_on.border_color = AMBER
	t.set_stylebox("normal", "LineEdit", field)
	t.set_stylebox("focus", "LineEdit", field_on)
	t.set_color("font_placeholder_color", "LineEdit", SOFT.darkened(0.2))
	var groove := flat(Color(1, 1, 1, 0.14))
	groove.content_margin_top = 2
	groove.content_margin_bottom = 2
	t.set_stylebox("slider", "HSlider", groove)
	t.set_stylebox("grabber_area", "HSlider", flat(AMBER))
	t.set_stylebox("grabber_area_highlight", "HSlider", flat(AMBER.lightened(0.2)))
	for state in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(state, "HSlider", preload("res://assets/ui/knob.png"))
	var rail := flat(Color(1, 1, 1, 0.06))
	rail.content_margin_left = 3
	rail.content_margin_right = 3
	t.set_stylebox("scroll", "VScrollBar", rail)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(state, "VScrollBar", flat(Color(1, 1, 1, 0.3) if state == "grabber" else AMBER, 0, 3))
	t.set_stylebox("panel", "TooltipPanel", box("glass", 8))
	return t


## Beri tombol gaya tertentu: "" normal, "on" amber penuh, "pick" terpilih.
static func paint(b: Button, look: String) -> void:
	for state in ["normal", "hover"]:
		if look == "":
			b.remove_theme_stylebox_override(state)
		else:
			b.add_theme_stylebox_override(state, box("btn_" + look))
	for key in ["font_color", "font_hover_color", "font_focus_color"]:
		if look == "":
			b.remove_theme_color_override(key)
		else:
			b.add_theme_color_override(key, DARK if look == "on" else AMBER)


static func text(parent: Node, value: String, size: int, color: Color, bold := false) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bold:
		l.add_theme_font_override("font", font(size >= 24, 1))
	parent.add_child(l)
	return l


## Siluet senjata tiap kelas: [lebar, bidang-bidang].
const GUNS := {
	# Duri Karang, Kerang Badai, Tombak Leviathan, Pusaran Kraken.
	"pistol": [50.0, [[2, 0, 8, -4, 20, -3, 24, 1, 38, 1, 43, -2, 43, 10, 38, 7, 24, 7, 20, 10, 14, 11, 13, 26, 3, 26, 5, 11, 0, 7],
		[43, -2, 50, -1, 43, 2], [43, 2.5, 50, 4, 43, 5.5], [43, 6, 50, 9, 43, 10], [7, -3, 3, -12, 6, -13, 11, -4]]],
	"shotgun": [78.0, [[0, 4, 16, 1, 22, 3, 22, 10, 14, 11, 2, 17], [22, 3, 44, 3, 60, 1, 78, -5, 78, 17, 60, 11, 44, 9, 22, 9], [22, 3, 22, -4, 27, -9, 34, -9, 38, -4, 37, 3],
		[56, 1, 57, -6, 61, 0.5], [68, -2, 70, -10, 73, -3.5]]],
	"rifle": [92.0, [[0, -5, 12, 4, 12, 8, 0, 18, 5, 7], [12, 4, 28, 2, 40, 2, 40, 11, 36, 11, 33, 21, 27, 21, 28, 10, 12, 8], [40, 4, 70, 5, 70, 8, 40, 9],
		[26, 2, 23, -7, 32, 2], [36, 2, 33, -6, 42, 4], [46, 4, 43, -4, 52, 4.5], [56, 4.5, 54, -2, 61, 5], [70, 4, 76, -1, 88, 0, 78, 3, 78, 5, 92, 6.5, 78, 8, 78, 10, 88, 13, 76, 14, 70, 9]]],
	"minigun": [90.0, [[0, 9, 5, 2, 14, -3, 26, -3, 28, 20, 14, 20, 5, 15], [28, -1, 82, 0, 82, 4, 28, 3], [28, 7, 82, 7, 82, 11, 28, 11], [28, 15, 82, 14, 82, 18, 28, 19],
		[44, -4, 47, -4, 47, 22, 44, 22], [66, -4, 69, -4, 69, 22, 66, 22], [80, -3, 90, -1, 80, 3], [80, 6, 90, 9, 80, 12], [80, 15, 90, 19, 80, 21], [10, -9, 26, -9, 26, -6, 13, -6, 13, -2, 10, -2]]],
	# Pistol, Shotgun, Rifle, Minigun.
	"classic_pistol": [40.0, [[0, 0, 40, 0, 40, 9, 17, 9, 15, 13, 13, 26, 3, 26, 5, 9, 0, 9]]],
	"classic_shotgun": [78.0, [[0, 3, 16, 0, 78, 0, 78, 5, 30, 8, 24, 12, 20, 9, 2, 17], [38, 7, 62, 7, 62, 12, 38, 12]]],
	"classic_rifle": [84.0, [[0, 4, 18, 2, 24, 0, 56, 0, 58, 3, 84, 3, 84, 6, 58, 7, 56, 10, 44, 10, 47, 24, 39, 24, 35, 10, 28, 10, 25, 20, 19, 20, 20, 9, 2, 14], [30, -5, 46, -5, 46, -1, 30, -1]]],
	"classic_minigun": [88.0, [[0, 0, 26, 0, 26, 18, 0, 18], [28, 1, 88, 1, 88, 5, 28, 5], [28, 7, 88, 7, 88, 11, 28, 11], [28, 13, 88, 13, 88, 17, 28, 17], [8, -9, 24, -9, 24, -6, 11, -6, 11, 0, 8, 0], [46, 0, 50, 0, 50, 18, 46, 18]]],
	# Tongkat Petir, Naga Api, Busur Silang Es, Meriam Arwah.
	"arcane_pistol": [50.0, [[1, 0, 8, -4, 20, -4, 25, 0, 36, 1, 36, 6, 25, 7, 20, 10, 13, 11, 12, 26, 3, 26, 5, 11, 0, 7], [38, 1.5, 47, 3.5, 38, 5.5],
		[36, 0, 39, -4, 46, -5, 50, -1, 45, -2, 40, -1], [36, 7, 39, 11, 46, 12, 50, 8, 45, 9, 40, 8], [17, -5, 12, -13, 11, -8, 4, -14, 5, -8, 0, -11, 6, -4]]],
	"arcane_shotgun": [84.0, [[0, 5, 14, 2, 22, 2, 48, 2, 60, 0, 60, 10, 48, 9, 24, 10, 15, 12, 2, 18], [58, 0, 64, -4, 72, -1, 82, 0, 84, 3, 70, 4, 60, 5], [58, 7, 70, 8, 81, 12, 78, 14, 60, 11],
		[62, -3, 52, -8, 42, -15, 48, -6, 57, 0], [72, 4, 74, 8, 75, 4], [77, 3, 79, 8, 80, 3], [28, 2, 25, -4, 34, 2], [38, 2, 35, -4, 44, 2]]],
	"arcane_rifle": [92.0, [[0, 0, 16, 3, 24, 2, 42, 3, 70, 5, 70, 8, 42, 9, 36, 10, 38, 21, 32, 22, 29, 10, 24, 10, 23, 21, 16, 21, 17, 9, 2, 16, 4, 8], [70, 4.5, 80, 3, 92, 6.5, 80, 10, 70, 8.5],
		[72, 5, 70, -3, 60, -10, 65, -3, 67, 5], [72, 8, 70, 16, 60, 23, 65, 16, 67, 8], [22, -6, 36, -6, 36, -1, 22, -1]]],
	"arcane_minigun": [90.0, [[0, 3, 5, -3, 26, -3, 28, 20, 5, 20, 0, 14], [28, 0, 86, 0, 86, 4, 28, 4], [28, 7, 86, 7, 86, 11, 28, 11], [28, 14, 86, 14, 86, 18, 28, 18], [36, -3, 34, -10, 40, -3, 39, 22, 36, 18],
		[50, -3, 48, -10, 54, -3, 53, 22, 50, 18], [64, -3, 62, -10, 68, -3, 67, 22, 64, 18], [82, -2, 90, -6, 86, 2], [82, 20, 90, 24, 86, 16], [8, -9, 24, -9, 24, -6, 11, -6, 11, -2, 8, -2]]],
}


static func gun_width(id: String) -> float:
	return GUNS[id][0]


static func gun(on: CanvasItem, at: Vector2, id: String, s: float, color: Color) -> void:
	for points in GUNS[id][1]:
		_poly(on, points, at, s, color)


static func _poly(on: CanvasItem, points: Array, at: Vector2, s: float, color: Color) -> void:
	var out := PackedVector2Array()
	for i in range(0, points.size(), 2):
		out.append(at + Vector2(points[i], points[i + 1]) * s)
	on.draw_colored_polygon(out, color)


static func _chevron(on: CanvasItem, c: Vector2, dir: Vector2, r: float, color: Color) -> void:
	var side := dir.orthogonal()
	on.draw_polyline(PackedVector2Array([c - dir * r * 0.35 + side * r * 0.7, c + dir * r * 0.35, c - dir * r * 0.35 - side * r * 0.7]), color, r * 0.26, true)


## Ikon garis sederhana di sekitar titik c dengan jari-jari r.
static func icon(on: CanvasItem, kind: String, c: Vector2, r: float, color: Color) -> void:
	var w := maxf(1.5, r * 0.18)
	match kind:
		"fire", "ads":
			on.draw_arc(c, r * 0.72, 0, TAU, 32, color, w, true)
			for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				on.draw_line(c + d * r * (0.5 if kind == "fire" else 0.15), c + d * r, color, w, true)
			if kind == "fire":
				on.draw_circle(c, r * 0.2, color, true, -1.0, true)
		"interact", "heal":
			on.draw_rect(Rect2(c - Vector2(r * 0.26, r * 0.85), Vector2(r * 0.52, r * 1.7)), color)
			on.draw_rect(Rect2(c - Vector2(r * 0.85, r * 0.26), Vector2(r * 1.7, r * 0.52)), color)
		"sprint":
			_chevron(on, c - Vector2(r * 0.35, 0), Vector2.RIGHT, r, color)
			_chevron(on, c + Vector2(r * 0.35, 0), Vector2.RIGHT, r, color)
		"upgrade", "upgrade2":
			_chevron(on, c - Vector2(0, r * 0.35), Vector2.UP, r, color)
			_chevron(on, c + Vector2(0, r * 0.35), Vector2.UP, r, color)
		"upgrade1":
			_chevron(on, c, Vector2.UP, r, color)
		"knife":
			_poly(on, [-9, 3, 4, -9, 10, -11, 8, -4, -4, 8], c, r / 11.0, color)
			on.draw_line(c + Vector2(-0.72, 0.18) * r, c + Vector2(-0.2, 0.8) * r, color, w, true)
			on.draw_line(c + Vector2(-0.5, 0.5) * r, c + Vector2(-0.95, 0.95) * r, color, w * 1.6, true)
		"shop":
			_poly(on, [-8, -3, 8, -3, 10, 10, -10, 10], c, r / 11.0, color)
			on.draw_arc(c + Vector2(0, -r * 0.3), r * 0.42, PI, TAU, 16, color, w, true)
		"skip":
			_poly(on, [-10, -8, 0, 0, -10, 8], c, r / 11.0, color)
			_poly(on, [0, -8, 8, 0, 0, 8], c, r / 11.0, color)
			on.draw_rect(Rect2(c + Vector2(r * 0.74, -r * 0.72), Vector2(w, r * 1.44)), color)
		"stop":
			on.draw_rect(Rect2(c - Vector2(r, r) * 0.6, Vector2(r, r) * 1.2), color)
		"menu":
			for y in [-0.6, 0.0, 0.6]:
				on.draw_line(c + Vector2(-0.8, y) * r, c + Vector2(0.8, y) * r, color, w * 1.2, true)
		"ready":
			on.draw_polyline(PackedVector2Array([c + Vector2(-0.8, 0.05) * r, c + Vector2(-0.2, 0.65) * r, c + Vector2(0.85, -0.6) * r]), color, w * 1.6, true)
		"spec_prev":
			_chevron(on, c, Vector2.LEFT, r, color)
		"spec_next":
			_chevron(on, c, Vector2.RIGHT, r, color)
		"settings":
			on.draw_arc(c, r * 0.5, 0, TAU, 28, color, r * 0.32, true)
			for i in 8:
				var d := Vector2.UP.rotated(i * TAU / 8.0)
				on.draw_line(c + d * r * 0.6, c + d * r, color, r * 0.3, true)


static func coin(on: CanvasItem, c: Vector2, r: float) -> void:
	on.draw_circle(c, r, Color("8a5a12"), true, -1.0, true)
	on.draw_circle(c, r * 0.86, Color("ffc23d"), true, -1.0, true)
	on.draw_circle(c, r * 0.58, Color("e39a1e"), true, -1.0, true)
