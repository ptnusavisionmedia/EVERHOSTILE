extends SubViewportContainer
## Jendela 3D kecil dengan dunia sendiri: model berputar, bisa diseret.

var spin := 0.0             # radian per detik
var sway := 0.0             # ayunan bolak-balik
var draggable := false
var viewport: SubViewport
var pivot: Node3D
var camera: Camera3D
var reduce_motion := false
var still := false          # gambar diam: digambar sekali, diulang bila ukuran berubah

var _base_yaw := 0.0
var _time := 0.0
var _dragging := false


func _init(background := Color(0, 0, 0, 0)) -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = background.a == 0.0
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.gui_disable_input = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(viewport)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = background
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("9fb0c4")
	e.ambient_light_energy = 0.75
	# Pantulan langit agar logam tidak tampak hitam.
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("9a9ea6")
	sky_material.sky_horizon_color = Color("c9bba6")
	sky_material.ground_bottom_color = Color("1a1d22")
	sky_material.ground_horizon_color = Color("6b5540")
	sky.sky_material = sky_material
	e.sky = sky
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 1.4
	env.environment = e
	viewport.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-0.7, 0.6, 0)
	key.light_color = Color("fff1dc")
	key.light_energy = 1.3
	viewport.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation = Vector3(-0.3, -2.3, 0)
	rim.light_color = Color("ff9a3c")
	rim.light_energy = 0.9
	viewport.add_child(rim)
	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(0.1, -0.5, 0)
	fill.light_color = Color("9fc4ff")
	fill.light_energy = 0.5
	viewport.add_child(fill)
	pivot = Node3D.new()
	viewport.add_child(pivot)
	camera = Camera3D.new()
	viewport.add_child(camera)


## Untuk gambar kecil yang tidak bergerak; tidak membebani GPU tiap frame.
func freeze() -> void:
	still = true
	resized.connect(_redraw)
	visibility_changed.connect(_redraw, CONNECT_DEFERRED)   # setelah container memulihkan modenya
	_redraw()


func _redraw() -> void:
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func look(from: Vector3, at: Vector3, fov := 35.0) -> void:
	camera.fov = fov
	camera.transform = Transform3D(Basis.looking_at(at - from), from)


func show_model(model: Node3D, yaw := 0.0) -> void:
	for child in pivot.get_children():
		pivot.remove_child(child)
		child.queue_free()
	pivot.add_child(model)
	_base_yaw = yaw
	_time = 0.0
	pivot.rotation.y = yaw


func enable_drag() -> void:
	draggable = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_DRAG


func _gui_input(event: InputEvent) -> void:
	if not draggable:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		_base_yaw += event.relative.x * 0.012
		pivot.rotation.y = _base_yaw


func _process(delta: float) -> void:
	if still or not is_visible_in_tree() or reduce_motion or _dragging:
		return
	_time += delta
	_base_yaw += spin * delta
	pivot.rotation.y = _base_yaw + sin(_time * 0.7) * sway
