extends RefCounted
## Sistem desain antarmuka: warna, huruf, panel, tombol, dan ikon yang dipakai semua layar.

const AMBER := Color("ffd03a")
const RED := Color("ff4f64")
const GREEN := Color("6ff08a")
const WHITE := Color("ffffff")
const SOFT := Color("d6ccff")
const DARK := Color("3a1a08")
## Garis tinta, sama dengan garis di dunia 3D, dan dasar kotak kecil di HUD.
const INK := Color("180b2e")
const PLUM := Color("35227e")
## Warna kelangkaan tiap keluarga senjata.
const FAMILY := {"classic": Color("4aa3ff"), "sea": Color("c06bff"), "arcane": Color("ffb52e")}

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


static func flat(color: Color, content := 0.0, radius := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(content)
	return s


static var _chips := {}


## Kotak kecil bertepi tinta untuk HUD yang digambar langsung.
static func chip(on: CanvasItem, r: Rect2, color := Color(PLUM, 0.88), radius := 8, border := 2, line := INK) -> void:
	var key := "%s%d%d%s" % [color.to_html(), radius, border, line.to_html()]
	if not _chips.has(key):
		var s := flat(color, 0.0, radius)
		s.border_color = line
		s.set_border_width_all(border)
		_chips[key] = s
	on.draw_style_box(_chips[key], r)


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 17
	t.set_color("font_color", "Label", WHITE)
	t.set_color("font_shadow_color", "Label", Color(INK, 0.8))
	t.set_constant("shadow_offset_y", "Label", 2)
	t.set_font("font", "Button", font(false, 1))
	t.set_font_size("font_size", "Button", 18)
	t.set_color("font_outline_color", "Button", INK)
	t.set_constant("outline_size", "Button", 5)
	t.set_color("font_color", "Button", WHITE)
	t.set_color("font_hover_color", "Button", WHITE)
	t.set_color("font_pressed_color", "Button", WHITE)
	t.set_color("font_disabled_color", "Button", Color("a99ed6"))
	var ring := box("focus")
	for pair in [["normal", "btn"], ["hover", "btn_hover"], ["pressed", "btn_down"], ["disabled", "btn_off"]]:
		t.set_stylebox(pair[0], "Button", box(pair[1]))
	t.set_stylebox("focus", "Button", ring)
	# Sakelar: baris polos dengan garis tipis.
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		t.set_stylebox(state, "CheckButton", flat(Color(1, 1, 1, 0.16 if state.begins_with("hover") else 0.08), 10))
	t.set_stylebox("focus", "CheckButton", ring)
	t.set_font("font", "CheckButton", ThemeDB.fallback_font)
	t.set_font_size("font_size", "CheckButton", 16)
	t.set_color("font_pressed_color", "CheckButton", WHITE)
	t.set_color("font_hover_pressed_color", "CheckButton", WHITE)
	for side in ["", "_mirrored"]:
		t.set_icon("checked" + side, "CheckButton", preload("res://assets/ui/toggle_on.png"))
		t.set_icon("unchecked" + side, "CheckButton", preload("res://assets/ui/toggle_off.png"))
	t.set_stylebox("panel", "PanelContainer", box("panel", 20))
	var field := flat(Color("22114f"), 12)
	field.border_color = INK
	field.set_border_width_all(2)
	var field_on: StyleBoxFlat = field.duplicate()
	field_on.border_color = AMBER
	t.set_stylebox("normal", "LineEdit", field)
	t.set_stylebox("focus", "LineEdit", field_on)
	t.set_color("font_placeholder_color", "LineEdit", Color("a99ed6"))
	var groove := flat(INK, 0.0, 4)
	groove.content_margin_top = 4
	groove.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", groove)
	t.set_stylebox("grabber_area", "HSlider", flat(AMBER, 0.0, 4))
	t.set_stylebox("grabber_area_highlight", "HSlider", flat(AMBER.lightened(0.2), 0.0, 4))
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


## Beri tombol gaya tertentu: "" normal, "on" kuning penuh, "pick" merah muda (terpilih).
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
			b.add_theme_color_override(key, DARK if look == "on" else WHITE)
	# Teks gelap di atas kuning tidak memakai garis tinta.
	if look == "on":
		b.add_theme_constant_override("outline_size", 0)
	else:
		b.remove_theme_constant_override("outline_size")


static func text(parent: Node, value: String, size: int, color: Color, bold := false) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bold:
		l.add_theme_font_override("font", font(size >= 24, 1))
		outline(l, size)
	parent.add_child(l)
	return l


## Garis tinta di sekeliling huruf judul dan angka.
static func outline(l: Label, size: int) -> void:
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", clampi(size / 4, 5, 14))


## Lebar siluet tiap kelas. Gambarnya dibuat dari model 3D: tools/make_silhouettes.py.
const GUN_WIDE := {"pistol": 50.0, "shotgun": 80.0, "rifle": 90.0, "minigun": 84.0, "knife": 70.0}


## Dipegang terus: gambar yang dilepas sebelum layar digambar tampil sebagai kotak putih.
static var _guns := {}


static func gun_art(id: String) -> Texture2D:
	if not _guns.has(id):
		_guns[id] = load("res://assets/weapons/icons/%s.png" % id)
	return _guns[id]


static func gun_width(id: String) -> float:
	return GUN_WIDE[Cfg.kind(id)]


## `at` titik kiri siluet; tengahnya 8 satuan di bawah titik itu.
static func gun(on: CanvasItem, at: Vector2, id: String, s: float, color: Color) -> void:
	var art := gun_art(id)
	var size := Vector2(1.0, art.get_height() / float(art.get_width())) * gun_width(id) * s
	if on.texture_filter != CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS:
		on.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	on.draw_texture_rect(art, Rect2(at + Vector2(0, 8.0 * s - size.y * 0.5), size), false, color)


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
		"view":
			on.draw_rect(Rect2(c - Vector2(0.95, 0.5) * r, Vector2(1.9, 1.25) * r), color, false, w)
			on.draw_rect(Rect2(c - Vector2(0.4, 0.82) * r, Vector2(0.8, 0.32) * r), color)
			on.draw_arc(c + Vector2(0, 0.12) * r, r * 0.36, 0, TAU, 24, color, w, true)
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
	on.draw_circle(c, r * 1.12, INK, true, -1.0, true)
	on.draw_circle(c, r * 0.86, Color("ffd83d"), true, -1.0, true)
	on.draw_circle(c, r * 0.58, Color("f59f16"), true, -1.0, true)
