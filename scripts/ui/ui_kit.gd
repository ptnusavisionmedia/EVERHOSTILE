extends RefCounted
## Pembantu label dan kartu untuk halaman menu.


static func text(parent: Node, value: String, font: int, color: Color, bold := false) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bold:
		var f := FontVariation.new()
		f.base_font = ThemeDB.fallback_font
		f.variation_embolden = 0.9
		l.add_theme_font_override("font", f)
	parent.add_child(l)
	return l


static func card(color: Color, border := Color("39444d"), width := 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(10)
	box.set_content_margin_all(12)
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 8
	box.shadow_offset = Vector2(0, 4)
	return box
