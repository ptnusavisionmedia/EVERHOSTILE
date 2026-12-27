extends Node3D
## Efek tempur. Tiap jenis efek adalah satu MultiMesh berkapasitas tetap (satu
## draw call), jadi menembak terus tidak membuat node atau objek baru.

## Kecepatan peluru di layar. Damage tetap langsung; ini cukup pelan supaya modelnya terlihat.
const TRACER_SPEED := 75.0
const LEAD := 0.8             # peluru sudah sejauh ini di depan laras pada gambar pertama

## Senjata: [kekuatan, warna, gelembung di jejak, unsur].
const STYLE := {
	"pistol": [0.9, Color(0.04, 0.66, 0.98), 2, "water"],
	"shotgun": [1.65, Color(0.18, 0.74, 0.95), 1, "water"],
	"rifle": [1.05, Color(0.0, 0.82, 0.62), 3, "water"],
	"minigun": [1.3, Color(0.14, 0.34, 1.0), 1, "water"],
	"classic_pistol": [0.8, Color(1.0, 0.56, 0.14), 0, "lead"],
	"classic_shotgun": [1.55, Color(1.0, 0.5, 0.12), 0, "lead"],
	"classic_rifle": [1.0, Color(1.0, 0.6, 0.18), 0, "lead"],
	"classic_minigun": [1.25, Color(1.0, 0.42, 0.1), 0, "lead"],
	"undead_pistol": [1.0, Color(0.42, 1.0, 0.14), 0, "ecto"],
	"undead_shotgun": [1.75, Color(0.72, 1.0, 0.30), 0, "bone"],
	"undead_rifle": [1.05, Color(0.62, 0.28, 1.0), 0, "raven"],
	"undead_minigun": [1.3, Color(0.40, 0.95, 0.16), 0, "soul"],
	"demon_pistol": [1.0, Color(1.0, 0.42, 0.08), 0, "hell"],
	"demon_shotgun": [1.75, Color(1.0, 0.22, 0.14), 0, "hell"],
	"demon_rifle": [1.05, Color(1.0, 0.12, 0.26), 0, "hell"],
	"demon_minigun": [1.3, Color(1.0, 0.55, 0.12), 0, "hell"],
}
const FOAM := Color(0.86, 0.97, 1.0)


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
	var fresh := PackedByteArray()   # 1 = tempatnya di MultiMesh perlu ditulis ulang
	var on_land := Callable()
	var modelled := false      # model Blender: umur dikirim ke shader (vfx_burst.gdshader)
	var _next := 0

	func setup(mesh: Mesh, material: Material, count: int) -> void:
		capacity = count
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = modelled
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
		fresh.resize(count)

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
		fresh[i] = 1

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
					fresh[i] = 1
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
			# Yang diam (noda, kilau) tidak dikirim ulang ke GPU tiap frame.
			var first := fresh[i] == 1
			fresh[i] = 0
			if first or grow != 0.0 or gravity != 0.0 or v != Vector3.ZERO:
				var scale3 := size[i] * (1.0 + grow * age)
				var basis: Basis
				if align and v.length_squared() > 0.01:
					var forward := v.normalized()
					var side := Vector3(forward.z, 0.0, -forward.x)
					side = side.normalized() if side.length_squared() > 0.001 else Vector3.RIGHT
					basis = Basis(side * scale3.x, forward.cross(side) * scale3.y, forward * scale3.z)
				elif spin[i] == 0.0:
					basis = Basis.from_scale(scale3)
				else:
					basis = Basis(Vector3.UP, spin[i]) * Basis.from_scale(scale3)
				multimesh.set_instance_transform(i, Transform3D(basis, p))
			if modelled:
				multimesh.set_instance_custom_data(i, Color(age, spin[i], 0, 0))
				if first:
					multimesh.set_instance_color(i, Color.WHITE)
			elif fade and age > 0.44:
				var color := tint[i]
				color.a *= (1.0 - age) * 1.8
				multimesh.set_instance_color(i, color)
			elif first:
				multimesh.set_instance_color(i, tint[i])
			i += 1
		multimesh.visible_instance_count = used


## Pita peluru. CPU hanya menulis satu instance saat ditembakkan; gerak, belokan dan
## hilangnya dihitung shader, jadi ratusan peluru tidak menambah kerja tiap frame.
class Ribbons extends MultiMeshInstance3D:
	const COUNT := 256
	var clock := 0.0
	var shown := 0             # total yang pernah ditembakkan
	var _next := 0
	var _until := 0.0

	func setup(mesh: Mesh, shader: Shader) -> void:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = COUNT
		mm.visible_instance_count = 0
		multimesh = mm
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("speed", TRACER_SPEED)
		material_override = m
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		custom_aabb = AABB(Vector3(-100, -5, -100), Vector3(400, 20, 200))
		clear()

	func clear() -> void:
		for i in COUNT:
			multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO))
		multimesh.visible_instance_count = 0
		_next = 0
		_until = 0.0

	func emit(from: Vector3, bend: Vector3, goal: Vector3, tail: float, length: float, width: float, color: Color, delay := 0.0) -> void:
		multimesh.set_instance_transform(_next, Transform3D(Basis(bend - from, goal - from, Vector3(clock + delay, length, width)), from))
		multimesh.set_instance_color(_next, Color(color.r, color.g, color.b, tail))
		_next = (_next + 1) % COUNT
		shown += 1
		multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, _next if _next > 0 else COUNT)
		_until = maxf(_until, clock + delay + (goal.distance_to(from) * 1.2 + tail + length) / TRACER_SPEED + 0.05)

	func step(delta: float) -> void:
		clock += delta
		if multimesh.visible_instance_count == 0:
			return
		if clock > _until:
			# Semua sudah sampai: tidak ada yang digambar, mulai lagi dari awal.
			multimesh.visible_instance_count = 0
			_next = 0
			return
		material_override.set_shader_parameter("clock", clock)


## Peluru satu jenis senjata: model Blender yang ditekuk shader mengikuti jalurnya.
class Bolts extends MultiMeshInstance3D:
	const COUNT := 48
	var used := 0
	var shown := 0             # total yang pernah ditembakkan
	var _ends := PackedFloat32Array()   # waktu tiap peluru selesai; tempat kosong terdepan dipakai lagi
	var _clock := 0.0

	func setup(mesh: Mesh, color: Color) -> void:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = COUNT
		_ends.resize(COUNT)
		for i in COUNT:
			mm.set_instance_color(i, Color.WHITE)
		mm.visible_instance_count = 0
		multimesh = mm
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/vfx_bolt.gdshader")
		m.set_shader_parameter("speed", TRACER_SPEED)
		var glow := color.srgb_to_linear()
		m.set_shader_parameter("tint", Vector3(glow.r, glow.g, glow.b))
		material_override = m
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		custom_aabb = AABB(Vector3(-100, -5, -100), Vector3(400, 20, 200))

	func clear() -> void:
		used = 0
		_ends.fill(0.0)
		multimesh.visible_instance_count = 0

	func emit(from: Vector3, bend: Vector3, goal: Vector3, tail: float, size: float, spin: float, delay: float) -> void:
		var i := 0
		while i < COUNT - 1 and _ends[i] > _clock:
			i += 1
		multimesh.set_instance_transform(i, Transform3D(Basis(bend - from, goal - from, Vector3(_clock + delay, 0, 0)), from))
		multimesh.set_instance_custom_data(i, Color(tail, size, spin, 0))
		_ends[i] = _clock + delay + (goal.distance_to(from) * 1.2 + tail + size * 2.4) / TRACER_SPEED + 0.03
		shown += 1
		used = maxi(used, i + 1)
		multimesh.visible_instance_count = used

	func step(delta: float) -> void:
		_clock += delta
		if used == 0:
			return
		while used > 0 and _ends[used - 1] <= _clock:
			used -= 1
		multimesh.visible_instance_count = used
		material_override.set_shader_parameter("clock", _clock)


var low := false             # preset hemat
var reduce_flashes := false
## Anggaran hiasan: setelah sekian efek dalam satu frame, atau saat partikel sudah banyak,
## efek berikutnya memakai versi ringkas. Tembakan biasa tidak pernah mencapainya.
const BUDGET := 6
const CROWDED := 180
var _spent := 0
var _crowded := false
var paused := false
var near := 1.0               # ukuran efek laras; diperkecil untuk tembakan sendiri di first person

var _tracers: Ribbons
var _bolts := {}            # senjata -> Bolts
var _bursts := {}           # unsur -> Layer model Blender
var _later: Array = []      # hantaman tembok yang menunggu pelurunya sampai: [detik, titik, arah, senjata]
var _digging: Array = []    # kubur yang masih menyemburkan tanah: [detik, titik, raja]
var _glows: Layer
var _sparks: Layer
var _smoke: Layer
var _drops: Layer
var _bubbles: Layer
var _slashes: Layer         # sabetan sabit Raja Kubur
var _chips: Layer           # selongsong peluru, pecahan tulang, bulu
var _element := "water"     # unsur tembakan terakhir, untuk zombie yang mati
var _blood: Layer
var _stains: Layer
var _rings: Layer
var _blobs: MultiMeshInstance3D
## Kilatan menerangi sekitar lewat dua uniform global, bukan lampu (lihat arena.gdshaderinc).
const FLASH := [&"flash_a", &"flash_b"]
var _light_at := [Vector3.ZERO, Vector3.ZERO]
var _light_time := [0.0, 0.0]
var _light_next := 0
var _layers: Array = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	# Tetesan air dan darah: bulir lonjong, bukan kotak.
	var bead := SphereMesh.new()
	bead.radius = 0.5
	bead.height = 1.0
	bead.radial_segments = 6
	bead.rings = 2
	var soft := _radial(1.0)
	var disc := _radial(2.6)
	# Air memakai campuran biasa, bukan tambah cahaya, supaya birunya tetap terbaca di batu terang.
	_tracers = Ribbons.new()
	_tracers.setup(_strip_mesh(10), preload("res://shaders/water_bolt.gdshader"))
	add_child(_tracers)
	_layers.append(_tracers)
	for weapon in STYLE:
		var bolts := Bolts.new()
		bolts.setup(load("res://assets/vfx/bolt_%s.res" % weapon), STYLE[weapon][1])
		add_child(bolts)
		_layers.append(bolts)
		_bolts[weapon] = bolts
	var bloom := ShaderMaterial.new()
	bloom.shader = preload("res://shaders/vfx_burst.gdshader")
	for element in ["water", "lead", "fire", "ecto", "bone", "raven", "soul", "hell"]:
		var layer := Layer.new()
		layer.modelled = true
		layer.align = true
		layer.setup(load("res://assets/vfx/burst_%s.res" % element), bloom, 24)
		add_child(layer)
		_layers.append(layer)
		_bursts[element] = layer
	_glows = _layer(_flat_quad(), _material(true, soft, true), 110)
	_sparks = _layer(box, _material(true), 220)
	_sparks.align = true
	_sparks.gravity = 14.0
	_sparks.drag = 2.0
	_sparks.floor_y = 0.03
	_sparks.bounce = 0.35
	_smoke = _layer(_flat_quad(), _material(false, soft, true), 120)
	_smoke.grow = 2.4
	_smoke.drag = 2.2
	# Gelembung naik pelan lalu pecah.
	_bubbles = _layer(_flat_quad(), _material(false, _bubble_texture(), true), 90)
	_bubbles.gravity = -1.6
	_bubbles.drag = 1.5
	_bubbles.fade = false
	_slashes = _layer(_crescent_mesh(), _material(true), 8)
	_slashes.grow = 0.18
	_chips = _layer(box, _material(false), 110)
	_chips.align = true
	_chips.gravity = 12.0
	_chips.floor_y = 0.03
	_chips.bounce = 0.4
	_chips.fade = false
	_drops = _layer(bead, _material(false), 220)
	_drops.align = true
	_drops.gravity = 13.0
	_drops.floor_y = 0.05
	_drops.fade = false
	_drops.on_land = func(at: Vector3):
		if not low and _rng.randf() < 0.16:
			_rings.emit(at + Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(0.09, 1, 0.09), Color(0.7, 0.94, 1.0, 0.5), 0.35)
	_blood = _layer(bead, _material(false), 200)
	_blood.align = true
	_blood.gravity = 13.0
	_blood.floor_y = 0.055
	_blood.fade = false
	_stains = _layer(_floor_quad(), _material(false, disc), 90)
	_stains.fade = true
	_blood.on_land = func(at: Vector3):
		if _rng.randf() < 0.22:
			_stain(at, _rng.randf_range(0.12, 0.3), Color(0.28, 0.01, 0.01, 0.8), 9.0)
	_rings = _layer(_floor_quad(), _material(false, _ring_texture()), 40)
	_rings.grow = 3.0
	# First person: butiran yang lewat tepat di depan mata memudar, tidak menutup layar.
	for layer in [_glows, _sparks, _smoke, _bubbles, _chips, _drops, _blood]:
		var m: StandardMaterial3D = layer.material_override
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		m.distance_fade_min_distance = 1.3
		m.distance_fade_max_distance = 3.6

	# Bayangan bulat murah untuk karakter.
	_blobs = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _floor_quad()
	mm.instance_count = 80
	mm.visible_instance_count = 0
	_blobs.multimesh = mm
	var shade := _material(false, _radial(2.2))
	shade.albedo_color = Color(0, 0, 0, 0.6)
	_blobs.material_override = shade
	_blobs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blobs.custom_aabb = AABB(Vector3(-100, -5, -100), Vector3(400, 20, 200))
	add_child(_blobs)


func _layer(mesh: Mesh, material: Material, count: int) -> Layer:
	var layer := Layer.new()
	layer.setup(mesh, material, count)
	add_child(layer)
	_layers.append(layer)
	return layer


func _material(additive: bool, texture: Texture2D = null, billboard := false) -> StandardMaterial3D:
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
	if billboard:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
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


## Gelembung: dinding tipis, isi hampir bening, satu titik pantulan.
func _bubble_texture() -> ImageTexture:
	var n := 32
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var at := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0) / (n / 2.0)
			var d := at.length()
			var a := clampf(1.0 - absf(d - 0.78) * 6.5, 0.0, 1.0) * 0.9 + (0.14 if d < 0.8 else 0.0)
			a = maxf(a, clampf(1.0 - (at - Vector2(-0.3, -0.34)).length() * 5.0, 0.0, 1.0))
			img.set_pixel(x, y, Color(1, 1, 1, minf(a, 1.0)))
	return ImageTexture.create_from_image(img)


## Bidang datar sepanjang Z; UV.y = 1 di ujung depan. `parts` > 1 supaya bisa melengkung.
func _strip_mesh(parts := 1) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in parts:
		for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var uv := Vector2(c.x, (i + c.y) / parts)
			st.set_color(Color.WHITE)
			st.set_uv(uv)
			st.add_vertex(Vector3(uv.x - 0.5, 0, uv.y - 0.5))
	return st.commit()


## Sabit datar menghadap +Z: tajam di tepi luar, memudar ke dalam dan ke ujung.
func _crescent_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 18
	for i in steps:
		var corner: Array = []
		for k in [i, i + 1]:
			var t: float = float(k) / steps
			var a := lerpf(-1.25, 1.25, t)
			var body := sin(t * PI)
			var d := Vector3(sin(a), 0, cos(a))
			corner.append([d * (1.0 - 0.42 * body), 0.0])
			corner.append([d, body])
		for c in [0, 1, 3, 0, 3, 2]:
			st.set_color(Color(1, 1, 1, corner[c][1]))
			st.add_vertex(corner[c][0])
	return st.commit()


## Kuad tegak; bahannya memutar kuad ini ke arah kamera, dari atas maupun first person.
func _flat_quad() -> ArrayMesh:
	return _quads([[Vector3(0.5, 0, 0), Vector3(0, 0.5, 0)]])


func _floor_quad() -> ArrayMesh:
	return _quads([[Vector3(0.5, 0, 0), Vector3(0, 0, -0.5)]])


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
	_spent = 0
	_crowded = _drops.used + _blood.used + _smoke.used + _bubbles.used + _sparks.used + _chips.used > CROWDED
	if paused:
		return
	for layer in _layers:
		layer.step(delta)
	for i in range(_later.size() - 1, -1, -1):
		var hit: Array = _later[i]
		hit[0] -= delta
		if hit[0] <= 0.0:
			_later.remove_at(i)
			impact(hit[1], hit[2], hit[3])
	for i in range(_digging.size() - 1, -1, -1):
		var dig: Array = _digging[i]
		dig[0] -= delta
		if dig[0] <= 0.0:
			_digging.remove_at(i)
			_dirt(dig[1], dig[2], 0.6)
	for i in FLASH.size():
		if _light_time[i] > 0.0:
			_light_time[i] = maxf(0.0, _light_time[i] - delta)
			_set_flash(i)


func clear() -> void:
	_later.clear()
	_digging.clear()
	for layer in _layers:
		layer.clear()
	for i in FLASH.size():
		_light_time[i] = 0.0
		_set_flash(i)
	_blobs.multimesh.visible_instance_count = 0


## Dipanggil sekali saat masuk arena agar shader sudah terkompilasi sebelum tembakan pertama.
func warm_up(at: Vector3) -> void:
	var hidden := at + Vector3(0, -1.5, 0)
	_tracers.emit(hidden, hidden + Vector3(0, 0, 0.1), hidden + Vector3(0, 0, 0.2), 0.0, 0.1, 0.05, Color.WHITE)
	for weapon in _bolts:
		_bolts[weapon].emit(hidden, hidden + Vector3(0, 0, 0.1), hidden + Vector3(0, 0, 0.2), 0.0, 0.05, 0.0, 0.0)
	for layer in _layers:
		if not layer is Layer:
			continue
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


func _lean() -> bool:
	_spent += 1
	return low or _crowded or _spent > BUDGET


## Zombie bangkit: bongkah tanah terlempar, debu, dan cincin hijau dari dalam kubur.
func grave_burst(at: Vector3, big := false) -> void:
	_dirt(at, big, 1.0)
	_rings.emit(at + Vector3(0, 0.09, 0), Vector3.ZERO, Vector3(0.55, 1, 0.55) * (1.8 if big else 1.0), Color(0.4, 1.0, 0.35, 0.7), 0.6)
	_glows.emit(at + Vector3(0, 0.35, 0), Vector3(0, 0.6, 0), Vector3.ONE * (2.6 if big else 1.6), Color(0.3, 0.9, 0.3, 0.4), 0.45)
	_digging.append([0.55 if not big else 0.9, at, big])


func _dirt(at: Vector3, big: bool, amount: float) -> void:
	var lean := _lean()
	var s := 1.6 if big else 1.0
	for i in int((5 if lean else 14) * amount * (2 if big else 1)):
		var a := _rng.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var size := _rng.randf_range(0.05, 0.12) * s
		var shade := _rng.randf_range(0.7, 1.15)
		_chips.emit(at + out * _rng.randf_range(0.15, 0.55) * s + Vector3(0, 0.08, 0), out * _rng.randf_range(0.5, 2.0) + Vector3(0, _rng.randf_range(2.0, 4.6) * s, 0),
			Vector3.ONE * size, Color(0.34 * shade, 0.19 * shade, 0.2 * shade), _rng.randf_range(0.6, 1.1))
	for i in 2 if lean else int(6 * amount):
		var a := TAU * i / 6.0 + _rng.randf()
		var out := Vector3(cos(a), 0, sin(a))
		_smoke.emit(at + out * 0.4 * s + Vector3(0, 0.2, 0), out * _rng.randf_range(0.5, 1.2) + Vector3(0, 0.5, 0), Vector3.ONE * 0.34 * s, Color(0.42, 0.3, 0.38, 0.5), _rng.randf_range(0.6, 1.0))


## Percikan air yang jatuh ke tanah.
func _splash(at: Vector3, push: Vector3, count: int, color: Color) -> void:
	for i in count:
		var s := _rng.randf_range(0.028, 0.05) * near
		_drops.emit(at, push * _rng.randf_range(0.6, 3.2) + Vector3(_rng.randf_range(-1.6, 1.6), _rng.randf_range(1.0, 3.4), _rng.randf_range(-1.6, 1.6)),
			Vector3(s, s, s * 2.4), Color(color.lerp(FOAM, _rng.randf() * 0.7), 0.85), 0.9)


func _bubble(at: Vector3, size := 0.1) -> void:
	_bubbles.emit(at + Vector3(_rng.randf_range(-0.14, 0.14), _rng.randf_range(-0.1, 0.1), _rng.randf_range(-0.14, 0.14)),
		Vector3(_rng.randf_range(-0.4, 0.4), 0.2, _rng.randf_range(-0.4, 0.4)), Vector3.ONE * size * _rng.randf_range(0.7, 1.7),
		Color(0.75, 0.96, 1.0, 0.85), _rng.randf_range(0.35, 0.85))


func _scatter(amount: float) -> Vector3:
	return Vector3(_rng.randf_range(-amount, amount), _rng.randf_range(-amount * 0.5, amount), _rng.randf_range(-amount, amount))


## Pecahan tulang yang memantul di tanah.
func _bones(at: Vector3, push: Vector3, count: int) -> void:
	for i in count:
		var s := _rng.randf_range(0.03, 0.055) * near
		_chips.emit(at, push * _rng.randf_range(0.5, 3.0) + _scatter(1.8) + Vector3(0, 1.4, 0), Vector3(s, s * 0.7, s * 2.8),
			Color(1.0, _rng.randf_range(0.86, 0.96), _rng.randf_range(0.62, 0.80), 1.0), _rng.randf_range(0.4, 0.8))


## Hiasan khas tiap unsur di satu titik: `push` arah lemparannya.
func _burst(element: String, at: Vector3, push: Vector3, count: int, color: Color) -> void:
	match element:
		"water":
			_splash(at, push, count, color)
		"lead":
			for i in count:
				_sparks.emit(at, push * _rng.randf_range(1.0, 4.0) + _scatter(2.4), Vector3(0.03, 0.03, _rng.randf_range(0.12, 0.3)) * near, Color(1.0, _rng.randf_range(0.6, 0.9), 0.3), _rng.randf_range(0.1, 0.26))
		"fire":
			for i in count:
				_sparks.emit(at, push * _rng.randf_range(0.8, 3.6) + _scatter(1.6) + Vector3(0, 1.0, 0), Vector3(0.04, 0.04, 0.12) * near, Color(1.0, _rng.randf_range(0.14, 0.42), 0.03), _rng.randf_range(0.25, 0.6))
		"bone":
			_bones(at, push, count)
		"raven":
			# Bulu berputar jatuh.
			for i in count:
				var s := _rng.randf_range(0.05, 0.08) * near
				_chips.emit(at, push * _rng.randf_range(0.4, 2.2) + _scatter(1.6) + Vector3(0, 1.0, 0), Vector3(s, 0.008, s * 3.2),
					Color(0.62, 0.36, 1.0, 1.0) if i % 3 == 0 else Color(0.24, 0.15, 0.50, 1.0), _rng.randf_range(0.5, 0.9))
		"hell":
			# Bara neraka meloncat ke atas.
			for i in count:
				_sparks.emit(at, push * _rng.randf_range(0.6, 3.2) + _scatter(1.4) + Vector3(0, 2.0, 0), Vector3(0.035, 0.035, 0.18) * near,
					Color(1.0, 0.16, 0.10) if i % 3 == 2 else Color(1.0, _rng.randf_range(0.42, 0.78), 0.08), _rng.randf_range(0.2, 0.5))
		"ecto", "soul":
			for i in count:
				_glows.emit(at + _scatter(0.12), push * _rng.randf_range(0.3, 1.6) + _scatter(0.7) + Vector3(0, 0.8, 0), Vector3.ONE * _rng.randf_range(0.14, 0.26) * near,
					Color(0.62, 0.25, 1.0, 0.55) if i % 3 == 2 else Color(color, 0.6), _rng.randf_range(0.2, 0.45))


## Model semburan sesuai unsur; terbuka ke arah `way`.
func _bloom(element: String, at: Vector3, way: Vector3, size: float, duration: float) -> void:
	_bursts[element].emit(at, way * 0.2, Vector3.ONE * size, Color.WHITE, duration, _rng.randf() * TAU)


## Semburan di mulut laras.
func fire(weapon: String, muzzle: Vector3, dir: Vector3) -> void:
	if not STYLE.has(weapon):
		return
	var lean := _lean()
	var power: float = STYLE[weapon][0] * near
	var color: Color = STYLE[weapon][1]
	var element: String = STYLE[weapon][3]
	var kind := Cfg.kind(weapon)
	_element = element
	var side := dir.cross(Vector3.UP).normalized()
	var spray := kind == "shotgun"
	if not reduce_flashes:
		_bloom(element, muzzle, dir, 0.36 * power * _rng.randf_range(0.85, 1.15), 0.11)
		_glows.emit(muzzle + dir * 0.15, Vector3.ZERO, Vector3.ONE * 1.1 * power, Color(color, 0.36), 0.07)
		if not low:
			_flash_light(muzzle + dir * 0.25 + Vector3(0, 0.25, 0))
	if element == "lead":
		# Selongsong terlempar ke samping.
		var big := (1.35 if spray else 1.0) * near
		_chips.emit(muzzle - dir * 0.35, side * _rng.randf_range(1.2, 2.4) + Vector3(0, _rng.randf_range(1.6, 2.8), 0) - dir * _rng.randf_range(0.0, 0.6),
			Vector3(0.035, 0.035, 0.09) * big, Color("c73a2a") if spray else Color("e0ac45"), _rng.randf_range(0.8, 1.2))
	if lean:
		if element != "lead":
			_burst(element, muzzle, dir, 1, color)
		return
	if element != "lead":
		_burst(element, muzzle, dir * 1.3, 7 if spray else 2, color)
	if weapon == "undead_shotgun":
		# Napas kubur melebar dari rahang.
		for i in 9:
			var t := _rng.randf()
			_glows.emit(muzzle + dir * (0.2 + t * 0.5), dir * _rng.randf_range(1.5, 9.0) + side * _rng.randf_range(-1.7, 1.7) + Vector3(0, 0.5, 0),
				Vector3.ONE * _rng.randf_range(0.4, 0.85) * near, Color(0.30 + t * 0.35, 1.0, 0.10, 0.5), _rng.randf_range(0.18, 0.4))
	if near < 1.0:
		return                # tembakan sendiri di first person: tanpa asap di depan mata
	var puff: Color = {"water": Color(0.66, 0.86, 0.95, 0.24), "lead": Color(0.7, 0.7, 0.72, 0.22), "ecto": Color(0.35, 0.62, 0.18, 0.28),
		"bone": Color(0.86, 0.80, 0.66, 0.36), "raven": Color(0.30, 0.16, 0.55, 0.32), "soul": Color(0.30, 0.55, 0.16, 0.3), "hell": Color(0.30, 0.07, 0.05, 0.34)}[element]
	for i in (3 if spray else 1):
		_smoke.emit(muzzle + dir * 0.15, dir * _rng.randf_range(0.8, 2.2) + Vector3(_rng.randf_range(-0.4, 0.4), 0.35, _rng.randf_range(-0.4, 0.4)),
			Vector3.ONE * 0.15 * power, puff, _rng.randf_range(0.3, 0.5))
	if spray and element != "lead":
		_rings.emit(Vector3(muzzle.x, 0.09, muzzle.z) + dir * 0.4, dir * 2.0, Vector3(0.45, 1, 0.45), Color(color.lerp(Color.WHITE, 0.4), 0.5), 0.28)


func _flash_light(at: Vector3) -> void:
	_light_next = (_light_next + 1) % FLASH.size()
	_light_at[_light_next] = at
	_light_time[_light_next] = 0.07
	_set_flash(_light_next)


func _set_flash(i: int) -> void:
	var at: Vector3 = _light_at[i]
	RenderingServer.global_shader_parameter_set(FLASH[i], Vector4(at.x, at.y, at.z, _light_time[i] / 0.07 * 1.3))


## Peluru hias minigun: rapat di sekitar peluru asli, tanpa damage.
func spray(weapon: String, from: Vector3, dir: Vector3, reach: float) -> void:
	var color: Color = STYLE[weapon][1]
	for i in (1 if _lean() else 3):
		var way := dir.rotated(Vector3.UP, deg_to_rad(_rng.randf_range(-1.6, 1.6)))
		var far := minf(reach, _rng.randf_range(5.0, 11.0))
		if far < 1.0:
			return
		var goal := from + way * far
		_tracers.emit(from, (from + goal) * 0.5, goal, 0.0, minf(far * 0.6, _rng.randf_range(1.4, 3.2)), _rng.randf_range(0.1, 0.2),
			color.lerp(Color.WHITE, _rng.randf_range(0.0, 0.35)))


## Ukuran dan putaran model peluru tiap jenis senjata.
const BOLT := {"pistol": [1.35, 14.0], "shotgun": [1.25, 20.0], "rifle": [1.35, 18.0], "minigun": [1.5, 16.0]}


func _bolt(weapon: String, from: Vector3, bend: Vector3, goal: Vector3, tail: float, delay: float) -> void:
	var look: Array = BOLT[Cfg.kind(weapon)]
	# Jari, rahang, gagak, dan tengkorak tetap tegak, tidak berputar.
	_bolts[weapon].emit(from, bend, goal, tail, look[0], 0.0 if Cfg.family(weapon) == "undead" else look[1], delay)


## Peluru melesat dari laras ke titik akhir; bentuknya mengikuti unsur senjata.
## `bend` dan `goal` diisi bila peluru berbelok mengejar zombie sebelum sampai ke `to`.
func tracer(weapon: String, from: Vector3, to: Vector3, bend := Vector3.ZERO, goal := Vector3.ZERO) -> void:
	var delta := to - from
	var distance := delta.length()
	if distance < 0.5 or not STYLE.has(weapon):
		return
	var dir := delta / distance
	var kind := Cfg.kind(weapon)
	var color: Color = STYLE[weapon][1]
	var element: String = STYLE[weapon][3]
	var lean := _lean()
	var born := -LEAD / TRACER_SPEED
	if bend == Vector3.ZERO:
		_bolt(weapon, from, (from + to) * 0.5, to, 0.0, born)
	else:
		_bolt(weapon, from, bend, goal, to.distance_to(goal), born)
	var streak := minf(distance * 0.75, {"shotgun": 3.2, "rifle": 8.0}.get(kind, 5.5))
	var width: float = {"shotgun": 0.13, "minigun": 0.18, "rifle": 0.13}.get(kind, 0.15)
	if element == "lead":
		streak *= 0.6
		width *= 0.6
	elif element == "bone":
		width *= 1.5
	# Satu pita cahaya menyusul di belakang peluru.
	born += 0.012
	if bend == Vector3.ZERO:
		_tracers.emit(from, (from + to) * 0.5, to, 0.0, streak, width, color, born)
	else:
		# Pita dibuat panjang supaya lengkungnya terbaca.
		_tracers.emit(from, bend, goal, to.distance_to(goal), maxf(streak, from.distance_to(goal) * 0.9), width, color, born)
	if lean:
		return
	for i in int(STYLE[weapon][2]):
		_bubble(from + dir * _rng.randf_range(0.6, minf(distance, 9.0)), 0.1)
	if element in ["ecto", "raven", "soul", "hell"] and _rng.randf() < 0.6:
		var at := from + dir * _rng.randf_range(0.8, minf(distance, 8.0))
		_glows.emit(at, Vector3(0, 0.5, 0), Vector3.ONE * _rng.randf_range(0.16, 0.3), Color(color, 0.5), 0.3)


## Peluru pengejar keluar searah laras (`face`), lalu menikung halus ke badan zombie dan lurus
## ke titik akhir. Hanya tampilan; `clear` = jarak bebas di depan laras.
func swerve(from: Vector3, goal: Vector3, end: Vector3, face: Vector3, clear: float) -> Array:
	var bend := from + face * minf(from.distance_to(goal) * 0.5, clear)
	return [[from, bend, goal], [goal, (goal + end) * 0.5, end]]


## Satu peluru melewati beberapa ruas berurutan tanpa terputus.
func snake(weapon: String, pieces: Array) -> void:
	if not STYLE.has(weapon):
		return
	var color: Color = STYLE[weapon][1]
	var element: String = STYLE[weapon][3]
	var width := 0.18 if Cfg.kind(weapon) == "minigun" else 0.14
	if element == "lead":
		width *= 0.6
	elif element == "bone":
		width *= 1.5
	# Pita dibuat panjang supaya tikungannya terbaca.
	var whole := 0.0
	for p in pieces.slice(0, maxi(1, pieces.size() - 1)):
		whole += p[0].distance_to(p[2])
	var streak := clampf(whole * 0.9, 4.0, 14.0)
	var gone := -LEAD
	for p in pieces:
		var bend: Vector3 = p[1] - p[0]
		var goal: Vector3 = p[2] - p[0]
		if goal.length() < 0.05:
			continue
		_bolt(weapon, p[0], p[1], p[2], 0.0, gone / TRACER_SPEED)
		_tracers.emit(p[0], p[1], p[2], 0.0, streak, width, color, gone / TRACER_SPEED + 0.012)
		# Rumus panjang yang sama dengan water_bolt.gdshader.
		gone += (bend.length() + (goal - bend).length() + 2.0 * goal.length()) / 3.0


## Peluru pecah di batu, tanah atau besi.
## `wait`: detik sampai model pelurunya tiba di sana.
func impact(at: Vector3, incoming: Vector3, weapon := "pistol", wait := 0.0) -> void:
	if wait > 0.02:
		if _later.size() < 64:
			_later.append([wait, at, incoming, weapon])
		return
	var back := -incoming.normalized()
	var lean := _lean()
	var color: Color = STYLE[weapon][1]
	var element: String = STYLE[weapon][3]
	_burst(element, at, back, 2 if lean else 7, color)
	if element != "lead":
		for i in (1 if lean else 3):
			var v := back * _rng.randf_range(1.0, 3.5) + Vector3(_rng.randf_range(-2.0, 2.0), _rng.randf_range(0.5, 3.0), _rng.randf_range(-2.0, 2.0))
			_sparks.emit(at, v, Vector3(0.03, 0.03, _rng.randf_range(0.12, 0.26)), color.lerp(Color.WHITE, 0.25), _rng.randf_range(0.12, 0.26))
	_bloom(element, at, back, 0.5 if element in ["bone", "soul"] else 0.42, 0.2)
	_glows.emit(at + back * 0.08, Vector3.ZERO, Vector3.ONE * (0.8 if element == "bone" else 0.55), Color(color, 0.5), 0.08)
	if lean:
		return
	_smoke.emit(at + back * 0.1, back * 1.0 + Vector3(0, 0.6, 0), Vector3.ONE * 0.2,
		{"water": Color(0.7, 0.88, 0.96, 0.34), "bone": Color(0.84, 0.78, 0.64, 0.4), "raven": Color(0.35, 0.15, 0.5, 0.34), "ecto": Color(0.35, 0.6, 0.2, 0.34), "soul": Color(0.35, 0.6, 0.2, 0.34), "hell": Color(0.34, 0.09, 0.06, 0.4)}.get(element, Color(0.5, 0.47, 0.44, 0.34)), 0.42)
	if _rng.randf() < 0.3:
		if element == "water":
			_bubble(at + back * 0.15)
		_stain(at + back * 0.3, _rng.randf_range(0.4, 0.7), Color(0.01, 0.03, 0.05, 0.5) if element == "water" else Color(0.03, 0.02, 0.02, 0.55), 3.5)


## Peluru kena zombie.
func blood(at: Vector3, incoming: Vector3, head := false, weapon := "pistol") -> void:
	var forward := incoming.normalized()
	var lean := _lean()
	var element: String = STYLE[weapon][3]
	var count := (3 if lean else 7) + (5 if head else 0)
	for i in count:
		var v := forward * _rng.randf_range(0.8, 4.0) + Vector3(_rng.randf_range(-1.4, 1.4), _rng.randf_range(0.2, 3.0), _rng.randf_range(-1.4, 1.4))
		var s := _rng.randf_range(0.04, 0.072)
		_blood.emit(at, v, Vector3(s, s, s * 2.6), Color(0.28, _rng.randf_range(0.62, 0.95), 0.05, 1.0), 0.8)
	_glows.emit(at, Vector3.ZERO, Vector3.ONE * (1.1 if head else 0.75), Color(0.45, 1.0, 0.15, 0.5), 0.09)
	_bloom(element, at - forward * 0.25, -forward, 0.55 if head else 0.4, 0.18)
	if lean:
		return
	if element != "lead":
		_burst(element, at, forward, 3, FOAM if element == "water" else STYLE[weapon][1])
	# Air menguap saat mengenai zombie.
	var wet := element == "water"
	_smoke.emit(at, forward * 0.6 + Vector3(0, 1.1 if wet else 0.4, 0), Vector3.ONE * 0.2, Color(0.8, 0.88, 0.92, 0.34) if wet else Color(0.35, 0.62, 0.18, 0.4), _rng.randf_range(0.3, 0.5))


## Zombie mati: pecah jadi cipratan lendir hijau dan kepulan ungu, meninggalkan genangan lendir.
func death(at: Vector3, big := false) -> void:
	var chest := at + Vector3(0, 1.0, 0)
	var scale_up := 1.8 if big else 1.0
	for i in (6 if low else 20):
		var v := Vector3(_rng.randf_range(-2.0, 2.0), _rng.randf_range(1.5, 6.0), _rng.randf_range(-2.0, 2.0))
		var s := _rng.randf_range(0.03, 0.06) * scale_up
		_sparks.emit(chest, v, Vector3(s, s, s * 3.5), Color(0.72, 1.0, _rng.randf_range(0.1, 0.4), 1.0), _rng.randf_range(0.35, 0.8))
	for i in (2 if low else 6):
		var v := Vector3(_rng.randf_range(-2.0, 2.0), _rng.randf_range(0.5, 3.0), _rng.randf_range(-2.0, 2.0))
		var s := _rng.randf_range(0.05, 0.09) * scale_up
		_blood.emit(chest, v, Vector3(s, s, s * 2.0), Color(0.30, _rng.randf_range(0.62, 0.95), 0.05, 1.0), 1.0)
	var eye := get_viewport().get_camera_3d()
	var near: float = 1.0 if eye == null else clampf(eye.global_position.distance_to(chest) / 6.0, 0.2, 1.0)
	_glows.emit(chest, Vector3.ZERO, Vector3.ONE * 2.2 * scale_up * near, Color(0.50, 1.0, 0.20, 0.55 * near), 0.2)
	if not low:
		for i in 4:
			_smoke.emit(chest + Vector3(_rng.randf_range(-0.3, 0.3), 0, _rng.randf_range(-0.3, 0.3)), Vector3(0, _rng.randf_range(0.8, 1.6), 0),
				Vector3.ONE * 0.35 * scale_up, Color(0.72, 0.8, 0.85, 0.32) if i % 2 == 1 and _element == "water" else Color(0.42, 0.30, 0.62, 0.6), _rng.randf_range(0.5, 0.9))
		if _element == "water":
			for i in 3:
				_bubble(chest, 0.09 * scale_up)
		elif _element != "lead":
			_burst(_element, chest, Vector3.UP, 5, Color(0.5, 1.0, 0.25))
	_stain(at, 1.5 * scale_up * _rng.randf_range(0.8, 1.2), Color(0.10, 0.36, 0.06, 0.85), 12.0)
	_stain(at, 0.7 * scale_up, Color(0.45, 0.85, 0.12, 0.75), 2.5)


## Hantaman Raja Zombie: cincin debu dan puing.
func slam(at: Vector3) -> void:
	_rings.emit(at + Vector3(0, 0.08, 0), Vector3.ZERO, Vector3(1.6, 1, 1.6), Color(1.0, 0.45, 0.2, 0.85), 0.45)
	for i in (8 if low else 26):
		var a := _rng.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		_smoke.emit(at + out * _rng.randf_range(0.3, 2.2) + Vector3(0, 0.2, 0), out * 2.0 + Vector3(0, 0.6, 0), Vector3.ONE * 0.45, Color(0.45, 0.4, 0.34, 0.5), 0.8)
		_sparks.emit(at + out, out * _rng.randf_range(2.0, 6.0) + Vector3(0, _rng.randf_range(2.0, 5.0), 0), Vector3(0.06, 0.06, 0.12), Color(0.8, 0.6, 0.4, 1.0), 0.6)


# --- Skill senjata tahap 4 (dipanggil skills.gd) -------------------------------

## Semburan ke belakang saat roket keluar dari tabungnya.
func backblast(at: Vector3, back: Vector3) -> void:
	_glows.emit(at, Vector3.ZERO, Vector3.ONE * 0.9, Color(1.0, 0.5, 0.12, 0.7), 0.09)
	_burst("lead", at, back, 2 if low else 5, Color.WHITE)
	for i in (1 if low else 3):
		_smoke.emit(at + back * 0.3, back * _rng.randf_range(1.5, 3.5) + _scatter(0.4), Vector3.ONE * 0.24, Color(0.66, 0.64, 0.62, 0.42), _rng.randf_range(0.4, 0.7))


## Asap di belakang roket yang terbang.
func trail(at: Vector3) -> void:
	_glows.emit(at, Vector3.ZERO, Vector3.ONE * 0.5, Color(1.0, 0.42, 0.08, 0.6), 0.07)
	if not low:
		_smoke.emit(at, _scatter(0.25), Vector3.ONE * 0.17, Color(0.7, 0.68, 0.66, 0.4), _rng.randf_range(0.35, 0.55))


## Roket meledak: kilat, bola api, serpihan, debu, dan bekas hangus.
func explode(at: Vector3, radius: float) -> void:
	_element = "fire"
	var mid := at + Vector3(0, 0.5, 0)
	_bloom("fire", at + Vector3(0, 0.15, 0), Vector3.UP, radius * 0.85, 0.42)
	_bloom("lead", at + Vector3(0, 0.15, 0), Vector3.UP, radius * 1.05, 0.26)
	if not reduce_flashes:
		_glows.emit(mid, Vector3.ZERO, Vector3.ONE * radius * 1.7, Color(1.0, 0.86, 0.6, 0.85), 0.07)
		if not low:
			_flash_light(mid + Vector3(0, 0.6, 0))
	for i in (4 if low else 9):
		var out := _scatter(1.0)
		_glows.emit(mid + out * 0.35, out * _rng.randf_range(1.0, 3.0) + Vector3(0, 1.0, 0), Vector3.ONE * _rng.randf_range(0.6, 1.25), Color(1.0, _rng.randf_range(0.16, 0.42), 0.02, 0.6), _rng.randf_range(0.16, 0.36))
	for i in (6 if low else 18):
		var a := _rng.randf() * TAU
		_sparks.emit(mid, Vector3(cos(a), 0, sin(a)) * _rng.randf_range(2.5, 8.0) + Vector3(0, _rng.randf_range(2.0, 7.0), 0), Vector3(0.04, 0.04, _rng.randf_range(0.14, 0.32)), Color(1.0, _rng.randf_range(0.45, 0.8), 0.2), _rng.randf_range(0.3, 0.6))
	for i in (0 if low else 6):
		# Pecahan batu dan tanah.
		var s := _rng.randf_range(0.05, 0.1)
		_chips.emit(at + Vector3(0, 0.15, 0), _scatter(3.6) + Vector3(0, _rng.randf_range(3.0, 6.0), 0), Vector3(s, s * 0.8, s * 1.4), Color(0.24, 0.21, 0.19), _rng.randf_range(0.7, 1.2))
	for i in (2 if low else 6):
		var a := TAU * i / 6.0 + _rng.randf()
		_smoke.emit(at + Vector3(cos(a) * 0.5, 0.5, sin(a) * 0.5), Vector3(cos(a), 0.9, sin(a)) * _rng.randf_range(0.8, 1.8), Vector3.ONE * _rng.randf_range(0.4, 0.6), Color(0.13, 0.11, 0.1, 0.6), _rng.randf_range(0.6, 1.0))
	_rings.emit(at + Vector3(0, 0.09, 0), Vector3.ZERO, Vector3(radius * 0.55, 1, radius * 0.55), Color(1.0, 0.72, 0.42, 0.8), 0.3)
	_stain(at, radius * 0.85, Color(0.02, 0.015, 0.012, 0.8), 8.0)


## Tanah hangus di titik jatuh sinar neraka.
func scorch(at: Vector3, size: float) -> void:
	_element = "fire"
	for i in (2 if low else 5):
		var a := _rng.randf() * TAU
		_sparks.emit(at + Vector3(0, 0.1, 0), Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.8, 3.4) + Vector3(0, _rng.randf_range(2.0, 6.0), 0),
			Vector3(0.04, 0.04, 0.2), Color(1.0, _rng.randf_range(0.3, 0.75), 0.06), _rng.randf_range(0.2, 0.55))
	_glows.emit(at + Vector3(0, 0.25, 0), Vector3(0, 1.2, 0), Vector3.ONE * size * _rng.randf_range(1.0, 1.6), Color(1.0, 0.34, 0.04, 0.55), 0.18)
	if _rng.randf() < 0.3:
		_stain(at, size * _rng.randf_range(1.0, 1.5), Color(0.05, 0.01, 0.005, 0.7), 4.0)
		if not low:
			_smoke.emit(at + Vector3(0, 0.3, 0), Vector3(0, 1.1, 0), Vector3.ONE * 0.35, Color(0.18, 0.06, 0.05, 0.45), 0.7)


## Matahari hitam meledak: segel api terbuka, bola cahaya, dan dua gelombang kejut.
func nova(at: Vector3, radius: float) -> void:
	explode(at, radius)
	_element = "hell"
	_bloom("hell", at + Vector3(0, 0.2, 0), Vector3.UP, radius * 0.9, 0.6)
	if not reduce_flashes:
		_glows.emit(at + Vector3(0, 1.2, 0), Vector3.ZERO, Vector3.ONE * radius * 2.0, Color(1.0, 0.24, 0.06, 0.6), 0.22)
	for i in (10 if low else 28):
		var a := TAU * i / 28.0
		_sparks.emit(at + Vector3(0, 0.6, 0), Vector3(cos(a), 0, sin(a)) * _rng.randf_range(7.0, 12.0) + Vector3(0, _rng.randf_range(1.0, 5.0), 0),
			Vector3(0.05, 0.05, 0.35), Color(1.0, 0.14, 0.1) if i % 3 == 0 else Color(1.0, 0.68, 0.14), _rng.randf_range(0.3, 0.6))
	for grow in [0.35, 0.62]:
		_rings.emit(at + Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(radius * grow, 1, radius * grow), Color(1.0, 0.34, 0.1, 0.85), 0.55)


## Semburan air melingkar saat kraken muncul dan saat tentakel menghantam.
func plunge(at: Vector3, radius: float) -> void:
	_element = "water"
	_bloom("water", at + Vector3(0, 0.1, 0), Vector3.UP, radius * 0.95, 0.6)
	for i in (14 if low else 40):
		var a := _rng.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var s := _rng.randf_range(0.04, 0.09)
		_drops.emit(at + out * radius * _rng.randf_range(0.25, 0.95) + Vector3(0, 0.15, 0), out * _rng.randf_range(0.5, 3.0) + Vector3(0, _rng.randf_range(3.0, 7.5), 0), Vector3(s, s, s * 3.0), Color(Color(0.1, 0.55, 0.8).lerp(FOAM, _rng.randf()), 0.9), 1.2)
	for i in (3 if low else 9):
		var a := TAU * i / 9.0
		_smoke.emit(at + Vector3(cos(a), 0, sin(a)) * radius * 0.6 + Vector3(0, 0.4, 0), Vector3(cos(a) * 1.2, 1.6, sin(a) * 1.2), Vector3.ONE * 0.5, Color(0.72, 0.9, 0.98, 0.4), _rng.randf_range(0.5, 0.8))
	for grow in [0.3, 0.5]:
		_rings.emit(at + Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(radius * grow, 1, radius * grow), Color(0.72, 0.95, 1.0, 0.75), 0.5)


## Buih dan percikan selama pusaran berputar.
func churn(at: Vector3, radius: float) -> void:
	var a := _rng.randf() * TAU
	var out := Vector3(cos(a), 0, sin(a))
	var spot := at + out * radius * _rng.randf_range(0.3, 1.0) + Vector3(0, 0.15, 0)
	_splash(spot, out.cross(Vector3.UP) * 1.2, 1 if low else 3, Color(0.12, 0.6, 0.85))
	if not low:
		_bubble(spot, 0.13)


## Tanah merekah: gumpalan tanah, tulang, dan api kubur menyembur ke atas.
func unearth(at: Vector3, radius: float) -> void:
	_element = "soul"
	_bloom("ecto", at + Vector3(0, 0.1, 0), Vector3.UP, radius * 0.9, 0.5)
	if not reduce_flashes:
		_glows.emit(at + Vector3(0, 0.5, 0), Vector3.ZERO, Vector3.ONE * radius * 1.8, Color(0.45, 1.0, 0.15, 0.55), 0.14)
	for i in (3 if low else 9):
		var a := TAU * i / 9.0
		clods(at + Vector3(cos(a), 0, sin(a)) * radius * 0.7, 0.7)
	_rings.emit(at + Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(radius * 0.45, 1, radius * 0.45), Color(0.62, 1.0, 0.30, 0.8), 0.45)


## Gumpalan tanah saat sebuah tangan menembus permukaan.
func clods(at: Vector3, size: float) -> void:
	for i in (2 if low else 6):
		var a := _rng.randf() * TAU
		var s := _rng.randf_range(0.07, 0.15) * size
		_chips.emit(at + Vector3(cos(a), 0.4, sin(a)) * 0.35 * size, Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.8, 2.4) + Vector3(0, _rng.randf_range(2.4, 5.0), 0), Vector3(s, s * 0.8, s * 1.2),
			Color(0.34, 0.19, 0.38, 1.0) if i % 3 else Color(1.0, 0.92, 0.72, 1.0), _rng.randf_range(0.6, 1.0))
	_smoke.emit(at + Vector3(0, 0.3, 0), Vector3(0, 0.9, 0), Vector3.ONE * 0.5 * size, Color(0.44, 0.28, 0.50, 0.5), _rng.randf_range(0.5, 0.8))


## Bara dan arwah naik dari retakan selama skill berjalan.
func embers(at: Vector3, radius: float) -> void:
	for i in (1 if low else 2):
		var a := _rng.randf() * TAU
		var far := radius * sqrt(_rng.randf())
		_glows.emit(at + Vector3(cos(a) * far, 0.15, sin(a) * far), Vector3(0, _rng.randf_range(1.2, 2.6), 0), Vector3.ONE * _rng.randf_range(0.16, 0.34),
			Color(0.45, 1.0, 0.18, 0.6) if i == 0 else Color(0.66, 0.28, 1.0, 0.55), _rng.randf_range(0.4, 0.8))


## Tebasan sabit Raja Kubur: sabit cahaya selebar retakan dan percikan tulang.
func reap(from: Vector3, way: Vector3, radius: float) -> void:
	var yaw := atan2(way.x, way.z)
	var wide := radius * 1.05
	var mid := from + Vector3(0, 1.15, 0)
	_slashes.emit(mid, way * 2.0, Vector3(wide, 1, wide), Color(0.42, 1.0, 0.16, 0.9), 0.30, yaw)
	_slashes.emit(mid + Vector3(0, 0.12, 0), way * 2.0, Vector3(wide * 0.93, 1, wide * 0.93), Color(0.62, 0.25, 1.0, 0.7), 0.24, yaw)
	for i in (3 if low else 10):
		var out := way.rotated(Vector3.UP, _rng.randf_range(-1.1, 1.1))
		_sparks.emit(mid + out * wide * _rng.randf_range(0.6, 1.0), out.cross(Vector3.UP) * _rng.randf_range(2.0, 7.0) + Vector3(0, 1.5, 0), Vector3(0.04, 0.04, 0.3), Color(0.7, 1.0, 0.35), _rng.randf_range(0.2, 0.45))
	_bones(mid + way * wide * 0.6, Vector3.UP, 2 if low else 8)


## Cahaya arwah kecil.
func wisp(at: Vector3, size: float) -> void:
	_glows.emit(at + _scatter(0.05), Vector3(0, 0.35, 0), Vector3.ONE * size * _rng.randf_range(0.8, 1.2), Color(0.58, 0.22, 1.0, 0.5) if _rng.randf() < 0.35 else Color(0.42, 1.0, 0.18, 0.5), 0.24)


func _stain(at: Vector3, diameter: float, color: Color, duration: float) -> void:
	var p := Vector3(at.x, 0.05 + _rng.randf() * 0.012, at.z)
	_stains.emit(p, Vector3.ZERO, Vector3(diameter, 1, diameter * _rng.randf_range(0.65, 1.0)), color, duration, _rng.randf() * TAU)


func active_count() -> int:
	var total := 0
	for layer in _layers:
		total += layer.used
	return total
