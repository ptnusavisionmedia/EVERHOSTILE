extends Control
## Crosshair, hitmarker, panah ancaman dan ring revive.

var show_crosshair := false
var hit_time := 0.0
var hit_kind := "hit"
var arrows: Array = []        # sudut layar, 0 = depan
var hurt_time := 0.0
var progress := -1.0
var reduce_flashes := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func mark(kind: String) -> void:
	hit_kind = kind
	hit_time = 0.18 if kind != "kill" else 0.3


func _process(delta: float) -> void:
	hit_time = maxf(0.0, hit_time - delta)
	hurt_time = maxf(0.0, hurt_time - delta)
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var aim := get_local_mouse_position() if show_crosshair else c
	if hurt_time > 0.0:
		var alpha := hurt_time * (0.25 if reduce_flashes else 0.6)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.85, 0.1, 0.1, alpha), false, 36.0)
	if show_crosshair:
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(aim + d * 6, aim + d * 14, Color(0, 0, 0, 0.7), 4.0)
			draw_line(aim + d * 6, aim + d * 14, Color("e5e7e8"), 2.0)
	if hit_time > 0.0:
		var color := Color("d93636") if hit_kind == "kill" else (Color("ffd23a") if hit_kind == "head" else Color.WHITE)
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(aim + d * 8, aim + d * 18, color, 3.0)
	for angle in arrows:
		var dir := Vector2.UP.rotated(angle)
		var tip := c + dir * 150.0
		var side := dir.orthogonal() * 16.0
		draw_colored_polygon(PackedVector2Array([tip + dir * 24.0, tip + side, tip - side]), Color("d93636"))
	if progress >= 0.0:
		draw_arc(c, 44.0, -PI / 2, -PI / 2 + TAU * clampf(progress, 0.0, 1.0), 48, Color("a3d69c"), 8.0)
