extends RefCounted
## Sistem desain antarmuka: warna, huruf, panel, tombol, dan ikon yang dipakai semua layar.

const AMBER := Color("f0b43c")
const RED := Color("ec5a4a")
const GREEN := Color("9fd45a")
const WHITE := Color("fff9ec")
const SOFT := Color("cfc3ae")
const DARK := Color("2a1806")
## Garis tinta UI dan dasar kotak kecil di HUD.
const INK := Color("120e0c")
const COAL := Color("2b2420")
const GOLD := Color("d9a441")
## Warna kelangkaan tiap keluarga senjata.
const FAMILY := {"classic": Color("b4bcc2"), "sea": Color("2fc4c0"), "undead": Color("9be03a")}

const REGULAR := preload("res://assets/fonts/BarlowSemiCondensed-Medium.ttf")
const BOLD := preload("res://assets/fonts/BarlowSemiCondensed-Bold.ttf")
const TITLE := preload("res://assets/fonts/Cinzel.ttf")
## Tepi kosong berisi bayangan pada tekstur.
const PADS := {"panel": 12.0, "cta": 8.0, "cta_hover": 8.0}

## Tebal bibir bawah tiap gambar (tools/blender/ui.py).
const LIPS := {"btn": 4.0, "btn_hover": 4.0, "btn_on": 5.0, "btn_pick": 3.0, "btn_off": 3.0, "btn_danger": 4.0, "cta": 6.0, "cta_hover": 6.0, "glass": 2.0}

static var _fonts := {}
static var _art := {}


## Gambar antarmuka hasil Blender (tools/blender/ui.py). Berkasnya lebih rapat daripada ukuran
## logikanya; ukuran logika dipakai untuk tata letak dan tepi 9-potong, pikselnya tetap tajam.
static func art(name: String, wide := 192, tall := 0) -> Texture2D:
	if not _art.has(name):
		var size := Vector2i(wide, tall if tall > 0 else wide)
		var image: Image = (load("res://assets/ui/%s.png" % name) as Texture2D).get_image()
		if image == null or image.is_empty():      # tanpa tampilan (tes)
			image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		var texture := ImageTexture.create_from_image(image)
		texture.set_size_override(size)
		_art[name] = texture
	return _art[name]


static func _draw_art(on: CanvasItem, name: String, c: Vector2, half: float, tint: Color, logical := 100) -> void:
	if on.texture_filter != CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS:
		on.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	on.draw_texture_rect(art(name, logical), Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0), false, tint)


## Huruf ukir untuk judul dan nama. Tanda yang tidak ada di Cinzel diambil dari Barlow.
static func title_font(spacing := 1) -> Font:
	var key := "title%d" % spacing
	if not _fonts.has(key):
		var f := FontVariation.new()
		f.base_font = TITLE
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
		f.fallbacks = [font(true)]
		f.spacing_glyph = spacing
		_fonts[key] = f
	return _fonts[key]


## Huruf teks dan angka. Tanda yang tidak ada di Barlow diambil dari huruf bawaan.
static func font(bold := false, spacing := 0) -> Font:
	var key := "%s%d" % [bold, spacing]
	if not _fonts.has(key):
		var f := FontVariation.new()
		f.base_font = BOLD if bold else REGULAR
		f.fallbacks = [ThemeDB.fallback_font]
		f.spacing_glyph = spacing
		_fonts[key] = f
	return _fonts[key]


static func box(kind: String, content := 10.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = art(kind, 64 if kind == "focus" else 192)
	var pad: float = PADS.get(kind, 0.0)
	s.set_texture_margin_all(18.0 + pad)
	s.set_expand_margin_all(pad)
	s.set_content_margin_all(content)
	# Bibir bawah tombol bukan bagian mukanya: tulisan dinaikkan ke tengah muka.
	var lift: float = minf(LIPS.get(kind, 0.0) * 0.5, content)
	s.content_margin_top -= lift
	s.content_margin_bottom += lift
	return s


static func flat(color: Color, content := 0.0, radius := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(content)
	return s


static var _chips := {}


## Kotak kecil berbingkai untuk HUD yang digambar langsung. Yang terpilih berbingkai emas;
## warna tepi lain (misalnya warna teman satu tim) digaris di atasnya.
static func chip(on: CanvasItem, r: Rect2, color := Color(COAL, 0.88), _radius := 4, border := 2, line := INK) -> void:
	var lit: bool = line.is_equal_approx(AMBER) or color.is_equal_approx(Color("7d5423"))
	var key := "%s%.2f" % [lit, color.a]
	if not _chips.has(key):
		var s := StyleBoxTexture.new()
		s.texture = art("chip_on" if lit else "chip", 64)
		s.set_texture_margin_all(10.0)
		s.modulate_color = Color(1, 1, 1, color.a)
		_chips[key] = s
	if on.texture_filter != CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS:
		on.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	on.draw_style_box(_chips[key], r)
	if border > 0 and not lit and line.s > 0.3 and line.v > 0.4:
		on.draw_rect(r.grow(-1.0), line, false, 1.5)


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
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
	t.set_color("font_disabled_color", "Button", Color("8f8575"))
	var ring := box("focus")
	for pair in [["normal", "btn"], ["hover", "btn_hover"], ["pressed", "btn_down"], ["disabled", "btn_off"]]:
		t.set_stylebox(pair[0], "Button", box(pair[1]))
	t.set_stylebox("focus", "Button", ring)
	# Sakelar: baris polos dengan garis tipis.
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		t.set_stylebox(state, "CheckButton", flat(Color(1, 1, 1, 0.16 if state.begins_with("hover") else 0.08), 10))
	t.set_stylebox("focus", "CheckButton", ring)
	t.set_font("font", "CheckButton", font())
	t.set_font_size("font_size", "CheckButton", 16)
	t.set_color("font_pressed_color", "CheckButton", WHITE)
	t.set_color("font_hover_pressed_color", "CheckButton", WHITE)
	for side in ["", "_mirrored"]:
		t.set_icon("checked" + side, "CheckButton", art("toggle_on", 46, 26))
		t.set_icon("unchecked" + side, "CheckButton", art("toggle_off", 46, 26))
	t.set_stylebox("panel", "PanelContainer", box("panel", 20))
	var field := flat(Color("16120f"), 12)
	field.border_color = INK
	field.set_border_width_all(2)
	var field_on: StyleBoxFlat = field.duplicate()
	field_on.border_color = AMBER
	t.set_stylebox("normal", "LineEdit", field)
	t.set_stylebox("focus", "LineEdit", field_on)
	t.set_color("font_placeholder_color", "LineEdit", Color("8f8575"))
	var groove := flat(INK, 0.0, 4)
	groove.content_margin_top = 4
	groove.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", groove)
	t.set_stylebox("grabber_area", "HSlider", flat(AMBER, 0.0, 4))
	t.set_stylebox("grabber_area_highlight", "HSlider", flat(AMBER.lightened(0.2), 0.0, 4))
	for state in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(state, "HSlider", art("knob", 20))
	var rail := flat(Color(1, 1, 1, 0.06))
	rail.content_margin_left = 3
	rail.content_margin_right = 3
	t.set_stylebox("scroll", "VScrollBar", rail)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(state, "VScrollBar", flat(Color(1, 1, 1, 0.3) if state == "grabber" else AMBER, 0, 3))
	t.set_stylebox("panel", "TooltipPanel", box("glass", 8))
	return t


## Beri tombol gaya tertentu: "" normal, "slim" tipis tembus pandang, "on" kuning penuh, "pick" perunggu bertepi emas (terpilih).
static func paint(b: Button, look: String) -> void:
	for state in ["normal", "hover"]:
		if look == "":
			b.remove_theme_stylebox_override(state)
		elif look == "slim":
			b.add_theme_stylebox_override(state, box("glass" if state == "normal" else "btn_hover", 8.0))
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
const GUN_WIDE := {"pistol": 50.0, "shotgun": 80.0, "rifle": 90.0, "minigun": 84.0}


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


## Ikon timbul berwarna gading; `color` mewarnainya. `r` = jari-jari isi ikon.
static func icon(on: CanvasItem, kind: String, c: Vector2, r: float, color: Color) -> void:
	var name: String = {"heal": "health", "upgrade2": "upgrade", "coop": "records"}.get(kind, kind)
	_draw_art(on, "icons/" + name, c, r * 1.25, color)


## Tombol bergambar saja: ikon di tengah, tanpa tulisan.
static func iconize(b: Button, name: String, px := 30, tint := Color.WHITE) -> void:
	b.text = ""
	b.icon = load("res://assets/ui/%s.png" % name)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.add_theme_constant_override("icon_max_width", px)
	for state in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		b.add_theme_color_override(state, tint)


static func coin(on: CanvasItem, c: Vector2, r: float) -> void:
	_draw_art(on, "icons/coin", c, r * 1.16, Color.WHITE)


static func skull(on: CanvasItem, c: Vector2, r: float, bone: Color, _hole: Color) -> void:
	_draw_art(on, "icons/skull", c, r, bone)


## Token undead: koin hijau berbingkai emas dengan wajah tengkorak bermata hijau.
static func token(on: CanvasItem, c: Vector2, r: float) -> void:
	_draw_art(on, "icons/token", c, r * 1.18, Color.WHITE)




## Permata belah ketupat; gambarnya 32 piksel dengan jari-jari isi 12.
static func gem(on: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	var size := Vector2.ONE * r * 32.0 / 12.0
	on.draw_texture_rect(art("orn_gem", 32), Rect2(c - size * 0.5, size), false, color)


## Dua siku kecil di sudut berlawanan; sisanya dibiarkan bersih supaya panel tidak ramai.
static func ornate(panel: Control, tint := GOLD) -> void:
	panel.set_meta("tint", tint)
	panel.draw.connect(func(): _ornament(panel, panel.get_meta("tint")))


static func _ornament(on: Control, tint: Color) -> void:
	var r := Rect2(Vector2.ZERO, on.size).grow(-4.0)
	if r.size.x < 60.0 or r.size.y < 30.0:
		return
	for side in [1.0, -1.0]:
		var c := r.position + Vector2(5, 5) if side > 0.0 else r.end - Vector2(5, 5)
		on.draw_polyline(PackedVector2Array([c + Vector2(0, 13) * side, c, c + Vector2(13, 0) * side]), tint, 2.0)


## Garis pembatas dengan permata di tengah.
static func divider(parent: Node, tint := GOLD) -> Control:
	var line := Control.new()
	line.custom_minimum_size.y = 12
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.draw.connect(func():
		var c := line.size * 0.5
		for side in [-1.0, 1.0]:
			line.draw_line(c + Vector2(side * 12, 0), c + Vector2(side * (c.x - 4), 0), Color(tint, 0.45), 1.5)
			line.draw_circle(c + Vector2(side * 14, 0), 2.0, tint, true, -1.0, true)
		gem(line, c, 4.0, tint))
	parent.add_child(line)
	return line


## Batang kemajuan bertepi tinta.
static func meter(parent: Node, tint: Color, tall := 10.0) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = tall
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := flat(Color("0e0b09"), 0.0, 5)
	back.border_color = INK
	back.set_border_width_all(2)
	bar.add_theme_stylebox_override("background", back)
	fill(bar, tint)
	parent.add_child(bar)
	return bar


static func fill(bar: ProgressBar, tint: Color) -> void:
	var s := flat(tint, 0.0, 4)
	s.border_color = tint.lightened(0.5)
	s.border_width_top = 3
	s.set_expand_margin_all(-2.0)
	bar.add_theme_stylebox_override("fill", s)


## Angka tahap di dalam permata.
static func numeral(on: CanvasItem, c: Vector2, tier: int, tint: Color) -> void:
	gem(on, c, 13.0, tint)
	gem(on, c, 8.5, COAL)
	var words: String = ["I", "II", "III", "IV"][tier - 1]
	on.draw_string_outline(font(true, 0), c + Vector2(-14, 5), words, HORIZONTAL_ALIGNMENT_CENTER, 28, 13, 5, INK)
	on.draw_string(font(true, 0), c + Vector2(-14, 5), words, HORIZONTAL_ALIGNMENT_CENTER, 28, 13, WHITE)
