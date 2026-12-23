extends Node3D
## Efek tempur. Tiap jenis efek adalah satu MultiMesh berkapasitas tetap (satu
## draw call), jadi menembak terus tidak membuat node atau objek baru.

const TRACER_SPEED := 120.0


## Satu jenis partikel. Data disimpan dalam array paralel; yang mati ditukar ke ujung.
class Layer extends MultiMeshInstance3D:
	var capacity := 0
	var used := 0
	var gravity := 0.0
	var drag := 0.0
	var grow := 0.0            # pertambahan skala selama hidup (0.5 = +50%)
	var floor_y := -100.0      # batas pantul/berhenti
	var bounce := 0.0
	var align := false         # ikut arah gerak
	var fade := true
	var pos := PackedVector3Array()
	var vel := PackedVector3Array()
	var size := PackedVector3Array()
	var life := PackedFloat32Array()
	var span := PackedFloat32Array()
	var spin := PackedFloat32Array()
	var tint := PackedColorArray()
	var on_land := Callable()
	var _next := 0

	func setup(mesh: Mesh, material: Material, count: int) -> void:
		capacity = count
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = count
		mm.visible_instance_count = 0
		multimesh = mm
		material_override = material
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		custom_aabb = AABB(Vector3(-100, -5, -100), Vector3(400, 20, 200))
		for array in [pos, vel, size]:
			array.resize(count)
		life.resize(count)
		span.resize(count)
		spin.resize(count)
		tint.resize(count)

	func emit(at: Vector3, velocity: Vector3, scale3: Vector3, color: Color, duration: float, angle := 0.0) -> void:
		var i := used
		if used >= capacity:
			# Penuh: timpa bergiliran.
			i = _next
			_next = (_next + 1) % capacity
		else:
			used += 1
		pos[i] = at
		vel[i] = velocity
		size[i] = scale3
		tint[i] = color
		life[i] = duration
		span[i] = duration
		spin[i] = angle

	func clear() -> void:
		used = 0
		multimesh.visible_instance_count = 0

	func step(delta: float) -> void:
		if used == 0:
			if multimesh.visible_instance_count != 0:
				multimesh.visible_instance_count = 0
			return
		var i := 0
		while i < used:
			life[i] -= delta
			if life[i] <= 0.0:
				used -= 1
				if i != used:
					pos[i] = pos[used]
					vel[i] = vel[used]
					size[i] = size[used]
					tint[i] = tint[used]
					life[i] = life[used]
					span[i] = span[used]
					spin[i] = spin[used]
				continue
			var v := vel[i]
			var p := pos[i]
			if v != Vector3.ZERO or gravity != 0.0:
				v.y -= gravity * delta
				if drag > 0.0:
					v *= maxf(0.0, 1.0 - drag * delta)
				p += v * delta
				if p.y < floor_y:
					p.y = floor_y
					if on_land.is_valid():
						on_land.call(p)
						life[i] = 0.0001
					v = Vector3(v.x * 0.5, -v.y * bounce, v.z * 0.5)
					if absf(v.y) < 0.4:
						v = Vector3.ZERO
				vel[i] = v
				pos[i] = p
			var age := 1.0 - life[i] / span[i]
			var scale3 := size[i] * (1.0 + grow * age)
			var basis: Basis
			if align and v.length_squared() > 0.01:
				var forward := v.normalized()
				var side := Vector3.UP.cross(forward)
				side = side.normalized() if side.length_squared() > 0.001 else Vector3.RIGHT
				basis = Basis(side, forward.cross(side), forward)
			else:
				basis = Basis(Vector3.UP, spin[i])
			basis = basis * Basis.from_scale(scale3)
			multimesh.set_instance_transform(i, Transform3D(basis, p))
			var color := tint[i]
			if fade:
				color.a *= minf(1.0, (1.0 - age) * 1.8)
			multimesh.set_instance_color(i, color)
			i += 1
		multimesh.visible_instance_count = used


var low := false             # preset hemat
var reduce_flashes := false
var paused := false

var _tracers: Layer
var _flashes: Layer
var _glows: Layer
var _sparks: Layer
var _smoke: Layer
var _casings: Layer
var _blood: Layer
var _stains: Layer
var _rings: Layer
var _blobs: MultiMeshInstance3D
var _lights: Array[OmniLight3D] = []
var _light_time := PackedFloat32Array([0.0, 0.0, 0.0])
var _light_next := 0
var _layers: Array = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var soft := _radial(1.0)
	var disc := _radial(2.6)
	# Jejak peluru: balok tipis bergradasi, menyala.
	_tracers = _layer(box, _material(true), 96)
	_tracers.align = true
	_tracers.fade = false
	_flashes = _layer(_star_mesh(), _material(true), 24)
	_flashes.grow = 0.5
	_glows = _layer(_flat_quad(), _material(true, soft, true), 40)
	_sparks = _layer(box, _material(true), 220)
	_sparks.align = true
	_sparks.gravity = 14.0
	_sparks.drag = 2.0
	_sparks.floor_y = 0.03
	_sparks.bounce = 0.35
	_smoke = _layer(_flat_quad(), _material(false, soft, true), 70)
	_smoke.grow = 2.4
	_smoke.drag = 2.2
	var brass := StandardMaterial3D.new()
	brass.vertex_color_use_as_albedo = true
	brass.metallic = 0.8
	brass.roughness = 0.35
	brass.emission_enabled = true
	brass.emission = Color("6b4a14")
	_casings = _layer(box, brass, 90)
	_casings.gravity = 12.0
	_casings.floor_y = 0.03
	_casings.bounce = 0.4
	_casings.fade = false
	_blood = _layer(box, _material(false), 200)
	_blood.align = true
	_blood.gravity = 13.0
	_blood.floor_y = 0.055
	_blood.fade = false
	_stains = _layer(_floor_quad(), _material(false, disc), 90)
	_stains.fade = true
	_blood.on_land = func(at: Vector3):
		if _rng.randf() < 0.22:
			_stain(at, _rng.randf_range(0.12, 0.3), Color(0.28, 0.01, 0.01, 0.8), 9.0)
	_rings = _layer(_floor_quad(), _material(false, _ring_texture()), 8)
	_rings.grow = 3.0

	# Bayangan bulat murah untuk karakter.
	_blobs = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _floor_quad()
	mm.instance_count = 64
	mm.visible_instance_count = 0
	_blobs.multimesh = mm
	var shade := _material(false, _radial(2.2))
	shade.albedo_color = Color(0, 0, 0, 0.6)
	_blobs.material_override = shade
	_blobs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blobs.custom_aabb = AABB(Vector3(-100, -5, -100), Vector3(400, 20, 200))
	add_child(_blobs)

	for i in 3:
		var light := OmniLight3D.new()
		light.light_color = Color("ffb45a")
		light.omni_range = 5.5
		light.omni_attenuation = 1.3
		light.light_energy = 0.0
		light.visible = false
		add_child(light)
		_lights.append(light)


func _layer(mesh: Mesh, material: Material, count: int) -> Layer:
	var layer := Layer.new()
	layer.setup(mesh, material, count)
	add_child(layer)
	_layers.append(layer)
	return layer


func _material(additive: bool, texture: Texture2D = null, billboard_free := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.disable_fog = additive
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if texture != null:
		m.albedo_texture = texture
	if billboard_free:
		m.no_depth_test = false
	return m


## Bulatan lembut; semakin besar `edge`, semakin tegas tepinya.
func _radial(edge: float) -> ImageTexture:
	var n := 48
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0).length() / (n / 2.0)
			img.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - d) * edge, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _ring_texture() -> ImageTexture:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0).length() / (n / 2.0)
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - absf(d - 0.75) * 5.0, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


## Kuad menghadap kamera atas (kemiringan kamera tetap).
func _flat_quad() -> ArrayMesh:
	var tilt := Basis(Vector3.RIGHT, -deg_to_rad(TopDown.PITCH))
	return _quads([[tilt.x * 0.5, tilt.y * 0.5]])


func _floor_quad() -> ArrayMesh:
	return _quads([[Vector3(0.5, 0, 0), Vector3(0, 0, -0.5)]])


## Kilatan laras: lidah api memanjang ke +Z dengan sayap pendek dan inti terang.
func _star_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := Color(1.0, 0.45, 0.05, 0.0)
	var core := Color(1.0, 0.96, 0.75, 1.0)
	var points := [Vector3(0, 0, 1.0), Vector3(0.16, 0, 0.24), Vector3(0.46, 0, 0.3), Vector3(0.2, 0, 0.06), Vector3(0.14, 0, -0.04),
		Vector3(-0.14, 0, -0.04), Vector3(-0.2, 0, 0.06), Vector3(-0.46, 0, 0.3), Vector3(-0.16, 0, 0.24)]
	for plane in [Basis.IDENTITY, Basis(Vector3.BACK, PI / 2)]:
		for i in points.size():
			st.set_color(core)
			st.add_vertex(plane * Vector3(0, 0, 0.12))
			st.set_color(tip)
			st.add_vertex(plane * points[i])
			st.set_color(tip)
			st.add_vertex(plane * points[(i + 1) % points.size()])
	return st.commit()


func _quads(list: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pair in list:
		var a: Vector3 = pair[0]
		var b: Vector3 = pair[1]
		var corners := [-a - b, a - b, a + b, -a + b]
		var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for i in [0, 2, 1, 0, 3, 2]:
			st.set_color(Color.WHITE)
			st.set_uv(uvs[i])
			st.set_normal(Vector3.UP)
			st.add_vertex(corners[i])
	return st.commit()


func _process(delta: float) -> void:
	if paused:
		return
	for layer in _layers:
		layer.step(delta)
	for i in _lights.size():
		if _light_time[i] > 0.0:
			_light_time[i] -= delta
			_lights[i].light_energy = maxf(0.0, _light_time[i] / 0.07) * 2.6
			_lights[i].visible = _light_time[i] > 0.0


func clear() -> void:
	for layer in _layers:
		layer.clear()
	for i in _lights.size():
		_light_time[i] = 0.0
		_lights[i].visible = false
	_blobs.multimesh.visible_instance_count = 0


## Dipanggil sekali saat masuk arena agar shader sudah terkompilasi sebelum tembakan pertama.
func warm_up(at: Vector3) -> void:
	var hidden := at + Vector3(0, -1.5, 0)
	for layer in _layers:
		layer.emit(hidden, Vector3.ZERO, Vector3.ONE * 0.05, Color(0, 0, 0, 0.02), 0.2)
	_flash_light(hidden)


## Bayangan karakter; `list` berisi Vector4(x, y, z, diameter).
func set_blobs(list: Array) -> void:
	var mm := _blobs.multimesh
	var count := mini(list.size(), mm.instance_count)
	for i in count:
		var v: Vector4 = list[i]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(v.w, 1, v.w)), Vector3(v.x, v.y + 0.065, v.z)))
	mm.visible_instance_count = count


## Kilatan, asap dan selongsong di mulut laras.
func fire(weapon: String, muzzle: Vector3, dir: Vector3) -> void:
	var power: float = {"pistol": 0.8, "shotgun": 1.55, "rifle": 1.0, "minigun": 1.25}.get(weapon, 0.0)
	if power == 0.0:
		return
	var yaw := atan2(dir.x, dir.z)
	var side := dir.cross(Vector3.UP).normalized()
	if not reduce_flashes:
		var length := 0.75 * power * _rng.randf_range(0.8, 1.2)
		_flashes.emit(muzzle, Vector3.ZERO, Vector3(0.55 * power, 0.55 * power, length), Color.WHITE, 0.05, yaw)
		_glows.emit(muzzle + dir * 0.15, Vector3.ZERO, Vector3.ONE * 1.3 * power, Color(1.0, 0.55, 0.15, 0.55), 0.06)
		if not low:
			_flash_light(muzzle + dir * 0.25 + Vector3(0, 0.25, 0))
	if not low:
		for i in (3 if weapon == "shotgun" else 1):
			_smoke.emit(muzzle + dir * 0.15, dir * _rng.randf_range(0.6, 1.8) + Vector3(_rng.randf_range(-0.3, 0.3), 0.5, _rng.randf_range(-0.3, 0.3)),
				Vector3.ONE * 0.16 * power, Color(0.7, 0.7, 0.72, 0.22), _rng.randf_range(0.35, 0.6))
	var brass := Color("c73a2a") if weapon == "shotgun" else Color("e0ac45")
	var shell := Vector3(0.035, 0.035, 0.09) * (1.35 if weapon == "shotgun" else 1.0)
	_casings.emit(muzzle - dir * 0.35, side * _rng.randf_range(1.2, 2.4) + Vector3(0, _rng.randf_range(1.6, 2.8), 0) - dir * _rng.randf_range(0.0, 0.6),
		shell, brass, _rng.randf_range(1.0, 1.6), _rng.randf() * TAU)


func _flash_light(at: Vector3) -> void:
	_light_next = (_light_next + 1) % _lights.size()
	_lights[_light_next].global_position = at
	_lights[_light_next].light_energy = 2.6
	_lights[_light_next].visible = true
	_light_time[_light_next] = 0.07


## Peluru terlihat melesat dari laras ke titik akhir.
func tracer(weapon: String, from: Vector3, to: Vector3) -> void:
	var delta := to - from
	var distance := delta.length()
	if distance < 0.5:
		return
	var dir := delta / distance
	var streak := minf(distance * 0.6, 1.6 if weapon == "shotgun" else 3.2)
	var width := 0.085 if weapon == "minigun" else 0.065
	var duration := maxf(0.018, (distance - streak) / TRACER_SPEED)
	var start := from + dir * streak * 0.5
	var color := Color(1.0, 0.62, 0.2, 0.95) if weapon != "minigun" else Color(1.0, 0.45, 0.15, 0.95)
	_tracers.emit(start, dir * TRACER_SPEED, Vector3(width, width, streak), color, duration)
	_tracers.emit(start, dir * TRACER_SPEED, Vector3(width * 0.4, width * 0.4, streak * 0.8), Color(1.0, 0.97, 0.8, 1.0), duration)


## Peluru kena batu, tanah atau besi.
func impact(at: Vector3, incoming: Vector3) -> void:
	var back := -incoming.normalized()
	for i in (3 if low else 8):
		var v := (back * _rng.randf_range(1.0, 4.0) + Vector3(_rng.randf_range(-2.5, 2.5), _rng.randf_range(0.5, 3.5), _rng.randf_range(-2.5, 2.5)))
		_sparks.emit(at, v, Vector3(0.035, 0.035, _rng.randf_range(0.14, 0.34)), Color(1.0, _rng.randf_range(0.6, 0.9), 0.3, 1.0), _rng.randf_range(0.12, 0.3))
	_glows.emit(at + back * 0.08, Vector3.ZERO, Vector3.ONE * 0.5, Color(1.0, 0.7, 0.3, 0.6), 0.07)
	if not low:
		_smoke.emit(at + back * 0.1, back * 0.9 + Vector3(0, 0.5, 0), Vector3.ONE * 0.22, Color(0.55, 0.52, 0.48, 0.35), 0.5)


## Peluru kena iblis.
func blood(at: Vector3, incoming: Vector3, head := false) -> void:
	var forward := incoming.normalized()
	var count := (3 if low else 7) + (5 if head else 0)
	for i in count:
		var v := forward * _rng.randf_range(0.8, 4.0) + Vector3(_rng.randf_range(-1.4, 1.4), _rng.randf_range(0.2, 3.0), _rng.randf_range(-1.4, 1.4))
		var s := _rng.randf_range(0.04, 0.072)
		_blood.emit(at, v, Vector3(s, s, s * 2.6), Color(_rng.randf_range(0.55, 0.8), 0.02, 0.02, 1.0), 0.8)
	_glows.emit(at, Vector3.ZERO, Vector3.ONE * (1.1 if head else 0.75), Color(1.0, 0.08, 0.05, 0.75), 0.09)
	if not low:
		_smoke.emit(at, forward * 0.7, Vector3.ONE * 0.22, Color(0.4, 0.02, 0.02, 0.45), 0.3)


## Iblis mati: terbakar jadi bara dan abu, meninggalkan bekas hangus.
func death(at: Vector3, big := false) -> void:
	var chest := at + Vector3(0, 1.0, 0)
	var scale_up := 1.8 if big else 1.0
	for i in (6 if low else 20):
		var v := Vector3(_rng.randf_range(-2.0, 2.0), _rng.randf_range(1.5, 6.0), _rng.randf_range(-2.0, 2.0))
		var s := _rng.randf_range(0.03, 0.06) * scale_up
		_sparks.emit(chest, v, Vector3(s, s, s * 3.5), Color(1.0, _rng.randf_range(0.25, 0.7), 0.05, 1.0), _rng.randf_range(0.35, 0.8))
	for i in (2 if low else 6):
		var v := Vector3(_rng.randf_range(-2.0, 2.0), _rng.randf_range(0.5, 3.0), _rng.randf_range(-2.0, 2.0))
		var s := _rng.randf_range(0.05, 0.09) * scale_up
		_blood.emit(chest, v, Vector3(s, s, s * 2.0), Color(_rng.randf_range(0.3, 0.5), 0.02, 0.01, 1.0), 1.0)
	_glows.emit(chest, Vector3.ZERO, Vector3.ONE * 2.2 * scale_up, Color(1.0, 0.35, 0.06, 0.75), 0.22)
	if not low:
		for i in 4:
			_smoke.emit(chest + Vector3(_rng.randf_range(-0.3, 0.3), 0, _rng.randf_range(-0.3, 0.3)), Vector3(0, _rng.randf_range(0.8, 1.6), 0),
				Vector3.ONE * 0.35 * scale_up, Color(0.12, 0.09, 0.09, 0.6), _rng.randf_range(0.5, 0.9))
	_stain(at, 1.5 * scale_up * _rng.randf_range(0.8, 1.2), Color(0.04, 0.015, 0.01, 0.85), 12.0)
	_stain(at, 0.7 * scale_up, Color(0.55, 0.14, 0.02, 0.7), 2.5)


## Hantaman raja iblis: cincin debu dan puing.
func slam(at: Vector3) -> void:
	_rings.emit(at + Vector3(0, 0.08, 0), Vector3.ZERO, Vector3(1.6, 1, 1.6), Color(1.0, 0.45, 0.2, 0.85), 0.45)
	for i in (8 if low else 26):
		var a := _rng.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		_smoke.emit(at + out * _rng.randf_range(0.3, 2.2) + Vector3(0, 0.2, 0), out * 2.0 + Vector3(0, 0.6, 0), Vector3.ONE * 0.45, Color(0.45, 0.4, 0.34, 0.5), 0.8)
		_sparks.emit(at + out, out * _rng.randf_range(2.0, 6.0) + Vector3(0, _rng.randf_range(2.0, 5.0), 0), Vector3(0.06, 0.06, 0.12), Color(0.8, 0.6, 0.4, 1.0), 0.6)


func _stain(at: Vector3, diameter: float, color: Color, duration: float) -> void:
	var p := Vector3(at.x, 0.05 + _rng.randf() * 0.012, at.z)
	_stains.emit(p, Vector3.ZERO, Vector3(diameter, 1, diameter * _rng.randf_range(0.65, 1.0)), color, duration, _rng.randf() * TAU)


func active_count() -> int:
	var total := 0
	for layer in _layers:
		total += layer.used
	return total
