extends Control
## Tampilan 3D di dalam menu, digambar pada piksel asli layar. SubViewportContainer
## memakai ukuran dalam satuan UI, jadi makin besar UI (di HP) makin buram gambarnya.

var viewport := SubViewport.new()
var lines := 2160            # tinggi gambar 3D paling besar


func _init() -> void:
	viewport.size = Vector2i(16, 16)
	add_child(viewport)
	set_process_internal(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_INTERNAL_PROCESS or what == NOTIFICATION_RESIZED:
		if is_visible_in_tree():
			_fit_pixels()
	elif what == NOTIFICATION_DRAW:
		draw_texture_rect(viewport.get_texture(), Rect2(Vector2.ZERO, size), false)


func _fit_pixels() -> void:
	var zoom := get_viewport().get_screen_transform().get_scale().y
	var tall := size.y * zoom
	if tall < 1.0:
		return
	zoom *= minf(1.0, lines / tall)
	var want := Vector2i((size * zoom).round()).max(Vector2i(2, 2))
	if viewport.size == want:
		return
	viewport.size = want
	# Gambar diam (sekali gambar) perlu digambar ulang pada ukuran barunya.
	if viewport.render_target_update_mode != SubViewport.UPDATE_WHEN_VISIBLE:
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()
