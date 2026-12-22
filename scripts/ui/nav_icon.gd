extends Control
## Ikon menu samping yang digambar lewat kode, dengan label di bawahnya.

var kind := "home"
var title := ""
var selected := false


func _init(icon_kind: String, text: String) -> void:
	kind = icon_kind
	title = text
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func set_selected(value: bool) -> void:
	selected = value
	queue_redraw()


func _draw() -> void:
	var color := Color("ffae38") if selected else Color("e5e9ee")
	var c := Vector2(size.x * 0.5, size.y * 0.38)
	var s := minf(size.x, size.y) / 80.0
	var pts := func(list: Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p in list:
			out.append(c + p * s)
		return out
	match kind:
		"home":
			draw_colored_polygon(pts.call([Vector2(-18, -2), Vector2(0, -18), Vector2(18, -2), Vector2(12, -2), Vector2(12, 14), Vector2(3, 14), Vector2(3, 3), Vector2(-3, 3), Vector2(-3, 14), Vector2(-12, 14), Vector2(-12, -2)]), color)
		"weapons":
			draw_colored_polygon(pts.call([Vector2(-23, -8), Vector2(12, -8), Vector2(14, -5), Vector2(23, -8), Vector2(23, 4), Vector2(12, 1), Vector2(6, 1), Vector2(8, 12), Vector2(1, 12), Vector2(-2, 1), Vector2(-7, 1), Vector2(-11, 13), Vector2(-17, 11), Vector2(-13, 1), Vector2(-23, -1)]), color)
		"training":
			for r in [17.0, 10.0]:
				draw_arc(c, r * s, 0, TAU, 32, color, 3.0 * s, true)
			draw_circle(c, 3.5 * s, color)
			for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(c + d * 13.0 * s, c + d * 22.0 * s, color, 3.0 * s, true)
		"records":
			draw_colored_polygon(pts.call([Vector2(-11, -17), Vector2(11, -17), Vector2(9, -3), Vector2(3, 3), Vector2(3, 10), Vector2(10, 12), Vector2(10, 16), Vector2(-10, 16), Vector2(-10, 12), Vector2(-3, 10), Vector2(-3, 3), Vector2(-9, -3)]), color)
			for side in [-1.0, 1.0]:
				draw_arc(c + Vector2(side * 11.0, -10.0) * s, 6.0 * s, 0, TAU, 20, color, 2.5 * s, true)
	var font := get_theme_default_font()
	draw_string(font, Vector2(0, size.y - 9.0), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, color)
