extends CanvasLayer
## Menggambar arena 3D ke layar terpisah beresolusi terbatas lalu membesarkannya,
## sehingga teks dan tombol tetap tajam. Skala 3D bawaan Godot tidak dipakai karena
## di renderer Compatibility justru jauh lebih lambat (diukur 29 -> 70 ms).

const Finish := preload("res://shaders/finish.gdshader")
const WINDOW := 1.5            # lama satu kali pengukuran (detik)

var source: Camera3D           # kamera permainan yang ditiru
var lines := 1080              # tinggi gambar 3D paling besar
var auto := true               # turunkan resolusi sendiri bila frame terlambat
var scale_now := 1.0
var min_scale := 0.6        # batas penurunan resolusi otomatis

var _view: SubViewport
var _camera: Camera3D
var _rect: TextureRect
var _material: ShaderMaterial
var _active := false
var _time := 0.0
var _frames := 0
var _before := 0.0             # rata-rata frame sebelum resolusi terakhir diturunkan


func setup(camera: Camera3D) -> void:
	source = camera
	layer = -100
	process_priority = 100     # setelah kamera permainan bergerak
	_view = SubViewport.new()
	_view.world_3d = camera.get_world_3d()
	_view.gui_disable_input = true
	_view.positional_shadow_atlas_size = 0
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_camera = Camera3D.new()
	_view.add_child(_camera)
	_camera.current = true
	_rect = TextureRect.new()
	_rect.texture = _view.get_texture()
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.visible = false
	_material = ShaderMaterial.new()
	_material.shader = Finish
	_rect.material = _material
	add_child(_rect)
	get_viewport().disable_3d = true


## msaa: hanya untuk preset Tinggi; preset lain cukup dihaluskan shader finish.
func configure(max_lines: int, vignette: bool, msaa: bool, smooth_edges: bool) -> void:
	if max_lines != lines:
		scale_now = 1.0
		_before = 0.0
		auto = true
	lines = max_lines
	# Seimbang dan Tinggi mengutamakan ketajaman: paling rendah sekitar 940 garis dari 1080.
	min_scale = 0.8 if max_lines >= 1080 and not OS.has_feature("mobile") else 0.85
	_view.msaa_3d = Viewport.MSAA_4X if msaa else Viewport.MSAA_DISABLED
	_material.set_shader_parameter("dark", 0.22 if vignette else 0.0)
	_material.set_shader_parameter("smooth_edges", 1.0 if smooth_edges else 0.0)


## Di lobby arena tidak digambar sama sekali.
func set_active(value: bool) -> void:
	if value == _active:
		return
	_active = value
	_rect.visible = value
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if value else SubViewport.UPDATE_DISABLED
	_time = -2.0               # abaikan detik-detik pertama
	_frames = 0


func size_3d() -> Vector2i:
	return _view.size


func _process(delta: float) -> void:
	if not _active or source == null:
		return
	var window := get_viewport().get_visible_rect().size
	var pixels := float(get_window().size.y)
	var height := maxi(180, roundi(minf(lines, pixels) * scale_now / 2.0) * 2)
	var want := Vector2i(maxi(180, roundi(height * window.x / maxf(1.0, window.y) / 2.0) * 2), height)
	if _view.size != want:
		_view.size = want
	_camera.global_transform = source.global_transform
	_camera.fov = source.fov
	_camera.h_offset = source.h_offset
	_camera.v_offset = source.v_offset
	if auto:
		_adapt(delta)


func _adapt(delta: float) -> void:
	_time += delta
	if _time <= 0.0:
		return
	_frames += 1
	if _time < WINDOW:
		return
	var average := _time / _frames
	_time = 0.0
	_frames = 0
	var target := 1.0 / float(Engine.max_fps if Engine.max_fps > 0 else 60)
	if _before > 0.0 and average > _before * 0.96:
		# Resolusi bukan penyebabnya; kembalikan dan jangan menurunkan lagi.
		scale_now = minf(1.0, scale_now / 0.87)
		auto = false
		return
	_before = 0.0
	if average > target * 1.12 and scale_now * 0.87 >= min_scale:
		_before = average
		scale_now *= 0.87
		_time = -0.3
