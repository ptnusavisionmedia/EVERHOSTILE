extends Control
## Crosshair, hitmarker, panah ancaman dan ring revive.

var show_crosshair := false
var first_person := false    # bidik di tengah layar
var lock := Vector3.ZERO     # zombie yang dikejar peluru: x, y layar dan setengah lebar tanda
var hit_time := 0.0
var hit_kind := "hit"
var arrows: Array = []        # sudut layar, 0 = depan
var hurt_time := 0.0
var progress := -1.0
var reduce_flashes := false
var danger := false           # HP kritis
var _edge: GradientTexture2D
var _was_busy := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Merah lembut dari tepi layar, bening di tengah.
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.70, 1.0])
	g.colors = PackedColorArray([Color(0.95, 0.08, 0.28, 0.0), Color(0.95, 0.08, 0.28, 1.0)])
	_edge = GradientTexture2D.new()
	_edge.gradient = g
	_edge.fill = GradientTexture2D.FILL_RADIAL
	_edge.fill_from = Vector2(0.5, 0.5)
	_edge.fill_to = Vector2(1.0, 1.0)
	_edge.width = 96
	_edge.height = 96


func mark(kind: String) -> void:
	hit_kind = kind
	hit_time = 0.18 if kind != "kill" else 0.3


func _process(delta: float) -> void:
	hit_time = maxf(0.0, hit_time - delta)
	hurt_time = maxf(0.0, hurt_time - delta)
	var busy := show_crosshair or first_person or lock.z > 0.0 or hit_time > 0.0 or hurt_time > 0.0 or danger or progress >= 0.0 or not arrows.is_empty()
	if busy or _was_busy:
		queue_redraw()
	_was_busy = busy


func _draw() -> void:
	var c := size / 2.0
	var aim := get_local_mouse_position() if show_crosshair and not first_person else c
	var red := hurt_time * (0.5 if reduce_flashes else 1.0)
	if danger:
		red = maxf(red, 0.35 if reduce_flashes else 0.4 + 0.12 * sin(Time.get_ticks_msec() * 0.006))
	if red > 0.0:
		draw_texture_rect(_edge, Rect2(Vector2.ZERO, size), false, Color(1, 1, 1, minf(red, 0.85)))
	if lock.z > 0.0:
		_draw_lock()
	if show_crosshair or first_person:
		# Kotak polos digabung dalam satu gambar; lingkaran halus mahal bila dibangun tiap frame.
		for grow in [1.0, 0.0]:
			var ink := Color("120e0c") if grow > 0.0 else Color("f3f5f7")
			for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				var half := Vector2(3, 1) if d.x != 0.0 else Vector2(1, 3)
				draw_rect(Rect2(aim + d * 11.0 - half, half * 2.0).grow(grow), ink)
		draw_rect(Rect2(aim - Vector2(1.5, 1.5), Vector2(3, 3)), Color("f0b43c"))
	if hit_time > 0.0:
		var color := Color("ff3f64") if hit_kind == "kill" else (Color("f0b43c") if hit_kind == "head" else Color.WHITE)
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(aim + d * 8, aim + d * 18, color, 3.0)
	for angle in arrows:
		var dir := Vector2.UP.rotated(angle)
		var tip := c + dir * minf(150.0, size.y * 0.27)
		var side := dir.orthogonal() * 16.0
		draw_polyline(PackedVector2Array([tip + side, tip + dir * 16.0, tip - side]), Color("120e0c"), 11.0)
		draw_polyline(PackedVector2Array([tip + side, tip + dir * 16.0, tip - side]), Color("ec5a4a"), 5.0)
	if progress >= 0.0:
		draw_arc(c, 44.0, 0, TAU, 48, Color(0, 0, 0, 0.5), 8.0)
		draw_arc(c, 44.0, -PI / 2, -PI / 2 + TAU * clampf(progress, 0.0, 1.0), 48, Color("9fd45a"), 8.0)


## Empat siku tipis di sekeliling zombie yang sedang dikejar peluru.
func _draw_lock() -> void:
	var at := (get_global_transform().affine_inverse() * Vector2(lock.x, lock.y))
	var arm := lock.z * 0.4
	for d in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var corner: Vector2 = at + d * Vector2(lock.z, lock.z * 1.25)
		var line := PackedVector2Array([corner - Vector2(d.x * arm, 0), corner, corner - Vector2(0, d.y * arm)])
		draw_polyline(line, Color(0, 0, 0, 0.5), 4.0)
		draw_polyline(line, Color("ff6a3c"), 2.0)
