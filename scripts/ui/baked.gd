extends SubViewport
## Bagian HUD digambar sekali ke satu tekstur, lalu hanya ditempel. Tombol dan panel terdiri
## dari puluhan lingkaran, garis, dan teks; tanpa ini semuanya digambar ulang tiap frame.
## Tiap bagian punya petaknya sendiri, jadi bagian yang berdekatan tidak saling menimpa.

const WIDE := 640.0

var ink := Control.new()       # kanvas tempat melukis
var paint: Callable            # paint(nomor bagian)
var _homes: Array = []         # letak bagian di layar, sudah dibulatkan ke piksel
var _cells: Array = []         # letaknya di tekstur, dalam piksel
var _zoom := 1.0
var _stale := 0


func _init() -> void:
	transparent_bg = true
	disable_3d = true
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	gui_disable_input = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	size = Vector2i(16, 16)
	ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ink)
	ink.draw.connect(_paint)


## Bahan untuk pemilik gambar: isi tekstur sudah dikalikan dengan transparansinya.
static func material() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	return m


## Dipanggil dari _draw() pemiliknya: susun petak, minta lukis ulang, lalu tempel.
func show_on(owner_item: CanvasItem, parts: Array) -> void:
	_zoom = maxf(0.1, owner_item.get_viewport().get_screen_transform().get_scale().y)
	_homes.clear()
	_cells.clear()
	var at := Vector2.ZERO
	var row := 0.0
	var used := Vector2.ONE
	for part: Rect2 in parts:
		var from := (part.position * _zoom).floor()
		var room := (part.end * _zoom).ceil() - from
		if at.x > 0.0 and at.x + room.x > WIDE * _zoom:
			at = Vector2(0, at.y + row + 2.0)
			row = 0.0
		_homes.append(Rect2(from / _zoom, room / _zoom))
		_cells.append(Rect2(at, room))
		at.x += room.x + 2.0
		row = maxf(row, room.y)
		used = used.max(Vector2(at.x, at.y + row))
	var want := Vector2i(used.ceil())
	# Hanya membesar: mengganti ukuran tekstur saat bertarung bisa tersendat.
	if want.x > size.x or want.y > size.y:
		size = Vector2i(maxi(want.x, size.x), maxi(want.y, size.y))
	canvas_transform = Transform2D.IDENTITY.scaled(Vector2.ONE * _zoom)
	oversampling_override = _zoom
	_stale = 1
	var sheet := get_texture()
	for i in _homes.size():
		owner_item.draw_texture_rect_region(sheet, _homes[i], _cells[i])


func _process(_delta: float) -> void:
	if _stale > 0:
		_stale = 0
		ink.queue_redraw()
		render_target_update_mode = SubViewport.UPDATE_ONCE


func _paint() -> void:
	for i in _homes.size():
		ink.draw_set_transform(_cells[i].position / _zoom - _homes[i].position)
		paint.call(i)
