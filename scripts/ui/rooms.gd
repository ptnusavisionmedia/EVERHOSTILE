extends RefCounted
## Ruang tertutup lobby: kripta senjata, lorong latihan, dan aula rekor.
## Tiap ruang berpusat di (0, 0, 0) dan hanya satu yang tampil. Bagian diamnya
## digabung menjadi satu mesh dengan satu perintah gambar per bahan.
## Hasilnya disimpan di assets/rooms oleh tools/bake_rooms.gd; jalankan lagi alat itu
## setelah mengubah berkas ini.

const Kit := preload("res://scripts/ui/model_kit.gd")
const Cemetery := preload("res://scripts/cemetery_kit.gd")

const FLOOR := -0.14
const BAKED := "res://assets/rooms/%s.scn"
const NAMES := ["crypt", "gallery", "hall"]


## Mulai memuat berkas ruang di latar belakang. Tanpa layar (server, tes) ruang dimuat saat dibuka:
## server grafis tiruannya tidak aman dipakai dua thread sekaligus dan bisa merusak mesh lain.
static func prepare() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for id in NAMES:
		if ResourceLoader.exists(BAKED % id):
			ResourceLoader.load_threaded_request(BAKED % id)


static func ready_to_open(id: String) -> bool:
	return ResourceLoader.load_threaded_get_status(BAKED % id) != ResourceLoader.THREAD_LOAD_IN_PROGRESS


## Ruang siap pakai: {root, env, target, cups}. Dibuat dari kode bila berkas jadinya tidak ada.
static func open(id: String) -> Dictionary:
	var root: Node3D
	if ResourceLoader.exists(BAKED % id):
		var waiting := ResourceLoader.load_threaded_get_status(BAKED % id) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
		var scene: PackedScene = ResourceLoader.load_threaded_get(BAKED % id) if waiting else load(BAKED % id)
		root = scene.instantiate()
	else:
		root = make(id)
	return {"root": root, "env": root.get_meta("env"), "target": root.get_node_or_null("Target"),
		"cups": [root.get_node_or_null("Cup0"), root.get_node_or_null("Cup1")] if id == "hall" else []}


static func make(id: String) -> Node3D:
	match id:
		"crypt": return crypt()
		"gallery": return gallery()
	return hall()


# --- Alat bantu -------------------------------------------------------------

static func _tex(kind: String) -> Material:
	return Look.surface(kind)


static func _paint(hex: String) -> Material:
	return Kit.mat(Color(hex), 0.9)


static func _metal(hex: String) -> Material:
	return Kit.mat(Color(hex), 0.3, 0.8)


static func _bronze() -> Material: return _metal("e08a4a")
static func _brass() -> Material: return _metal("ffc64a")
static func _gold() -> Material: return _metal("ffcc33")
static func _iron() -> Material: return _metal("7468b8")


static func _box(n: Node3D, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO, radius := 0.02) -> void:
	Cemetery._box(n, size, pos, m, rot, radius)


static func _group(n: Node3D, pos: Vector3, yaw := 0.0) -> Node3D:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = yaw
	n.add_child(g)
	return g


static func _ring(n: Node3D, pos: Vector3, radius: float, thick: float, m: Material, rot := Vector3.ZERO, sides := 40, squash := 1.0) -> void:
	var t := TorusMesh.new()
	t.inner_radius = radius - thick
	t.outer_radius = radius + thick
	t.rings = sides
	t.ring_segments = 8
	Kit.node(n, t, m, pos, rot, Vector3(1, squash, 1))


static func _turned(n: Node3D, rings: Array, pos: Vector3, m: Material, sides := 20, rot := Vector3.ZERO, scale := Vector3.ONE) -> void:
	var full: Array = []
	for r in rings:
		full.append([r[0], r[1], r[1], 0.0])
	Kit.node(n, Kit.loft(full, sides), m, pos, rot, scale)


## Bidang yang dibagi kotak-kotak supaya cahaya per titik sudut tetap halus.
static func _plane(n: Node3D, size: Vector2, pos: Vector3, m: Material, rot := Vector3.ZERO, step := 0.45) -> void:
	var p := PlaneMesh.new()
	p.size = size
	p.subdivide_width = maxi(0, int(size.x / step) - 1)
	p.subdivide_depth = maxi(0, int(size.y / step) - 1)
	Kit.node(n, p, m, pos, rot)


## Permukaan dari fungsi f(u, v) dengan u dan v 0..1; sisi depannya menghadap `eye`.
static func _sheet(f: Callable, nu: int, nv: int, eye: Vector3) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var index := PackedInt32Array()
	for j in nv + 1:
		for i in nu + 1:
			var a := float(i) / nu
			var b := float(j) / nv
			var p: Vector3 = f.call(a, b)
			var normal: Vector3 = (f.call(a + 0.01, b) - f.call(a - 0.01, b)).cross(f.call(a, b + 0.01) - f.call(a, b - 0.01)).normalized()
			v.append(p)
			n.append(normal if normal.dot(eye - p) > 0.0 else -normal)
	for j in nv:
		for i in nu:
			var k := j * (nu + 1) + i
			for t in [[k, k + 1, k + nu + 2], [k, k + nu + 2, k + nu + 1]]:
				var face := (v[t[2]] - v[t[0]]).cross(v[t[1]] - v[t[0]])
				if face.dot(n[t[0]]) < 0.0:
					t = [t[0], t[2], t[1]]
				index.append_array(PackedInt32Array(t))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Langit-langit lengkung sepanjang sumbu Z.
static func _vault(n: Node3D, half: float, spring: float, rise: float, z0: float, z1: float, m: Material) -> void:
	var f := func(u: float, v: float) -> Vector3:
		return Vector3(-cos(u * PI) * half, spring + sin(u * PI) * rise, lerpf(z0, z1, v))
	Kit.node(n, _sheet(f, 18, int((z1 - z0) / 0.6), Vector3(0, spring - 1.0, (z0 + z1) * 0.5)), m)


## Rusuk lengkung dari batu potong.
static func _rib(n: Node3D, half: float, spring: float, rise: float, z: float, size: Vector2, m: Material, count := 13) -> void:
	for i in count:
		var a := PI * (i + 0.5) / count
		var p := Vector3(-cos(a) * (half - size.x * 0.4), spring + sin(a) * (rise - size.x * 0.4), z)
		var along := Vector2(sin(a) * half, cos(a) * rise)
		var stone := size.x * (1.25 if i == count / 2 else 1.0)
		_box(n, Vector3(along.length() * PI / count * 1.01, stone, size.y), p, m, Vector3(0, 0, atan2(along.y, along.x)), 0.025)


static func _column(n: Node3D, pos: Vector3, height: float, r: float, shaft: Material, trim: Material) -> void:
	_box(n, Vector3(r * 3.0, 0.16, r * 3.0), pos + Vector3(0, 0.08, 0), shaft)
	_turned(n, [[0.16, r * 1.42], [0.22, r * 1.46], [0.27, r * 1.3], [0.32, r * 1.12]], pos, trim)
	var rings: Array = []
	for i in 9:
		var t := i / 8.0
		rings.append([0.32 + t * (height - 0.86), r * (1.0 - t * 0.16)])
	_turned(n, rings, pos, shaft, 24)
	var top := pos + Vector3(0, height - 0.54, 0)
	_turned(n, [[0.0, r * 0.86], [0.04, r * 1.0], [0.08, r * 0.88], [0.2, r * 1.0], [0.34, r * 1.45], [0.38, r * 1.5]], top, trim)
	_box(n, Vector3(r * 3.1, 0.16, r * 3.1), top + Vector3(0, 0.46, 0), shaft)


## Pendar lampu; satu node per lampu, selalu menghadap kamera.
static func _glow(root: Node3D, pos: Vector3, size: float, color: Color) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = Look.halo()
	m.albedo_color = color
	q.material = m
	_place(root, q, pos)


## Berkas cahaya miring dari jendela, memudar ke bawah.
static func _beam(root: Node3D, from: Vector3, to: Vector3, wide0: float, wide1: float, color: Color) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 7:
		var t := i / 6.0
		var p := from.lerp(to, t)
		var w := lerpf(wide0, wide1, t)
		tool.set_color(Color(1, 1, 1, pow(1.0 - t, 1.6)))
		tool.set_uv(Vector2(0, 0.5))
		tool.add_vertex(p - Vector3(w, 0, 0))
		tool.set_color(Color(1, 1, 1, pow(1.0 - t, 1.6)))
		tool.set_uv(Vector2(1, 0.5))
		tool.add_vertex(p + Vector3(w, 0, 0))
	var mesh := tool.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.3, Color(1, 1, 1, 0.75))
	g.add_point(0.5, Color(1, 1, 1, 1))
	g.add_point(0.7, Color(1, 1, 1, 0.75))
	var ramp := GradientTexture1D.new()
	ramp.width = 64
	ramp.gradient = g
	m.albedo_texture = ramp
	m.albedo_color = color
	mesh.surface_set_material(0, m)
	_place(root, mesh, Vector3.ZERO)


static func _place(root: Node3D, mesh: Mesh, pos: Vector3, rot := Vector3.ZERO, scale := 1.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.transform = Transform3D(Basis.from_euler(rot).scaled_local(Vector3.ONE * scale), pos)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	return node


static func _motes(root: Node3D, pos: Vector3, extents: Vector3, color: Color, amount: int, rise: float, size := 0.009) -> void:
	var dot := QuadMesh.new()
	dot.size = Vector2.ONE * size * 2.0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = Look.halo()
	m.albedo_color = color
	dot.material = m
	var p := CPUParticles3D.new()
	p.mesh = dot
	p.amount = amount
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.position = pos
	p.direction = Vector3(0.2, 1, 0)
	p.spread = 60.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = rise * 0.4
	p.initial_velocity_max = rise
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.6
	root.add_child(p)


## Pasang bahan ruang pada mesh gabungan: tekstur batu -> bahan ruang, warna polos -> cat atau logam.
static func dress(mesh: ArrayMesh, setup: Dictionary, floor_kind := "", floor_extra := {}) -> void:
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i)
		if m.has_meta("kind"):
			var kind: String = m.get_meta("kind")
			var all := setup.duplicate()
			if kind == floor_kind:
				all.merge(floor_extra, true)
			mesh.surface_set_material(i, Look.room(kind, all))
		elif m is StandardMaterial3D and m.vertex_color_use_as_albedo:
			mesh.surface_set_material(i, Look.room("", setup, m.metallic > 0.5))


## lamps: [[letak, jangkauan, warna, getar], ...]
static func _setup(lamps: Array, extra: Dictionary) -> Dictionary:
	var at: Array = []
	var color: Array = []
	for i in 8:
		var l: Array = lamps[i] if i < lamps.size() else [Vector3.ZERO, 1.0, Color.BLACK, 0.0]
		at.append(Vector4(l[0].x, l[0].y, l[0].z, l[1]))
		color.append(Vector4(l[2].r, l[2].g, l[2].b, l[3]))
	var out := {"lamps": lamps.size(), "lamp_at": at, "lamp_color": color}
	out.merge(extra)
	return out


## Lingkungan dan lampu sungguhan, hanya untuk benda berbahan standar (senjata pajangan).
static func _light(root: Node3D, ambient: Color, top: Color, low: Color, key: Color, rim: Color) -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = ambient
	e.ambient_light_energy = 0.7
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = top
	sm.sky_horizon_color = top.lerp(low, 0.4)
	sm.ground_bottom_color = low.darkened(0.7)
	sm.ground_horizon_color = low
	sky.sky_material = sm
	e.sky = sky
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	for data in [[Vector3(-0.8, 0.55, 0), key, 1.25], [Vector3(-0.3, -2.5, 0), rim, 1.2]]:
		var d := DirectionalLight3D.new()
		d.rotation = data[0]
		d.light_color = data[1]
		d.light_energy = data[2]
		root.add_child(d)
	return e


static func _finish(root: Node3D, n: Node3D, setup: Dictionary, floor_kind := "", floor_extra := {}) -> void:
	var mesh := Look.outline(Kit.bake(n))
	n.free()
	dress(mesh, setup, floor_kind, floor_extra)
	_place(root, mesh, Vector3.ZERO)


# --- Perabot ----------------------------------------------------------------

static func _barrel(n: Node3D, pos: Vector3, s := 1.0, rot := Vector3.ZERO) -> void:
	var g := _group(n, pos)
	g.rotation = rot
	g.scale = Vector3.ONE * s
	_turned(g, [[0.0, 0.25], [0.15, 0.3], [0.36, 0.33], [0.57, 0.3], [0.72, 0.25]], Vector3.ZERO, _tex("planks"), 18)
	for y in [0.08, 0.24, 0.48, 0.64]:
		var r := 0.33 - pow(absf(y - 0.36) / 0.36, 2.0) * 0.08
		_turned(g, [[y - 0.025, r + 0.008], [y + 0.025, r + 0.008]], Vector3.ZERO, _iron(), 18)
	_turned(g, [[0.715, 0.21], [0.73, 0.21]], Vector3.ZERO, _paint("7a4a2c"), 18)


static func _crate(n: Node3D, pos: Vector3, size: Vector3, yaw: float) -> void:
	var g := _group(n, pos, yaw)
	_box(g, size, Vector3(0, size.y * 0.5, 0), _tex("planks"))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_box(g, Vector3(0.07, size.y + 0.02, 0.07), Vector3(x * size.x * 0.5, size.y * 0.5, z * size.z * 0.5), _bronze(), Vector3.ZERO, 0.0)
	for y in [0.03, size.y - 0.03]:
		for z in [-1.0, 1.0]:
			_box(g, Vector3(size.x, 0.07, 0.04), Vector3(0, y, z * (size.z * 0.5 + 0.005)), _bronze(), Vector3.ZERO, 0.0)


static func _chain(n: Node3D, a: Vector3, b: Vector3, m: Material, link := 0.07) -> void:
	var count := maxi(2, int(a.distance_to(b) / (link * 1.35)))
	var turn := Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	for i in count:
		var t := TorusMesh.new()
		t.inner_radius = link * 0.28
		t.outer_radius = link * 0.5
		t.rings = 8
		t.ring_segments = 4
		var node := Kit.node(n, t, m)
		node.transform = Transform3D(turn * Basis(Vector3.UP, i * PI / 2) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(1.0, 1.0, 1.7)), a.lerp(b, (i + 0.5) / count))


static func _skull(n: Node3D, pos: Vector3, yaw: float, s := 1.0) -> void:
	var fine := Kit.coarse
	Kit.coarse = true
	var g := _group(n, pos, yaw)
	g.scale = Vector3.ONE * s
	var bone := _paint("ffeccb")
	var dark := _paint("3a1c4a")
	Kit.ball(g, Vector3(0, 0.115, -0.01), 0.1, bone, Vector3(0.88, 0.95, 1.1))
	_box(g, Vector3(0.11, 0.07, 0.09), Vector3(0, 0.035, 0.05), bone, Vector3.ZERO, 0.0)
	for x in [-1.0, 1.0]:
		Kit.ball(g, Vector3(x * 0.037, 0.1, 0.082), 0.026, dark)
	Kit.ball(g, Vector3(0, 0.062, 0.095), 0.013, dark)
	for i in 5:
		_box(g, Vector3(0.004, 0.026, 0.004), Vector3(-0.036 + i * 0.018, 0.02, 0.096), dark, Vector3.ZERO, 0.0)
	Kit.coarse = fine


static func _coins(n: Node3D, rng: RandomNumberGenerator, pos: Vector3, radius: float, count: int) -> void:
	for i in count:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * radius
		var h := (1.0 - d / radius) * radius * 0.55
		var c := CylinderMesh.new()
		c.top_radius = 0.034
		c.bottom_radius = 0.034
		c.height = 0.009
		c.radial_segments = 9
		c.rings = 0
		Kit.node(n, c, _gold(), pos + Vector3(cos(a) * d, h + 0.006, sin(a) * d), Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5)))
	_turned(n, [[0.0, radius * 0.96], [radius * 0.25, radius * 0.6], [radius * 0.5, radius * 0.12]], pos, _metal("f0a828"), 14)


static func _chest(n: Node3D, rng: RandomNumberGenerator, pos: Vector3, yaw: float) -> void:
	var g := _group(n, pos, yaw)
	_box(g, Vector3(0.8, 0.36, 0.5), Vector3(0, 0.19, 0), _tex("planks"))
	var lid := _group(g, Vector3(0, 0.38, -0.25))
	lid.rotation.x = -1.15
	var f := func(u: float, v: float) -> Vector3:
		return Vector3((v - 0.5) * 0.8, sin(u * PI) * 0.2, 0.25 - cos(u * PI) * 0.25)
	Kit.node(lid, _sheet(f, 8, 2, Vector3(0, 3, 0.25)), _tex("planks"))
	_plane(lid, Vector2(0.8, 0.5), Vector3(0, 0.01, 0.25), _paint("241509"), Vector3(PI, 0, 0))
	for x in [-0.36, 0.0, 0.36]:
		_box(g, Vector3(0.06, 0.38, 0.52), Vector3(x, 0.19, 0), _brass(), Vector3.ZERO, 0.0)
		var band := func(u: float, v: float) -> Vector3:
			return Vector3(x + (v - 0.5) * 0.06, sin(u * PI) * 0.21, 0.25 - cos(u * PI) * 0.26)
		Kit.node(lid, _sheet(band, 8, 1, Vector3(0, 3, 0.25)), _brass())
	_box(g, Vector3(0.14, 0.16, 0.05), Vector3(0, 0.3, 0.265), _gold(), Vector3.ZERO, 0.0)
	_coins(g, rng, Vector3(0, 0.33, 0), 0.24, 60)


static func _lantern(n: Node3D, root: Node3D, pos: Vector3, top: float) -> void:
	_chain(n, pos + Vector3(0, 0.24, 0), Vector3(pos.x, top, pos.z), _iron(), 0.06)
	_turned(n, [[-0.2, 0.05], [-0.18, 0.13], [-0.14, 0.13], [-0.13, 0.1]], pos, _bronze(), 12)
	_turned(n, [[0.13, 0.1], [0.14, 0.14], [0.17, 0.13], [0.24, 0.03]], pos, _bronze(), 12)
	_turned(n, [[-0.13, 0.075], [0.0, 0.095], [0.13, 0.075]], pos, Kit.mat(Color("ffc063"), 0.5, 0.0, "", 2.2), 12)
	for i in 6:
		var a := TAU * i / 6.0
		Kit.limb(n, pos + Vector3(cos(a) * 0.11, -0.14, sin(a) * 0.11), pos + Vector3(cos(a) * 0.11, 0.14, sin(a) * 0.11), 0.009, 0.009, _bronze())
	_glow(root, pos, 1.1, Color(1.0, 0.55, 0.2, 0.55))


## Obor dinding; dinding berada di sisi `side` (-1 kiri, 1 kanan).
static func _torch(n: Node3D, root: Node3D, pos: Vector3, side: float) -> void:
	_box(n, Vector3(0.05, 0.3, 0.14), pos + Vector3(side * 0.2, -0.22, 0), _iron(), Vector3.ZERO, 0.0)
	Kit.limb(n, pos + Vector3(side * 0.19, -0.26, 0), pos + Vector3(0, -0.12, 0), 0.02, 0.02, _iron())
	_turned(n, [[-0.34, 0.025], [-0.14, 0.05], [-0.04, 0.1], [0.0, 0.11]], pos, _iron(), 10)
	_flame(root, pos, 0.32)
	_glow(root, pos + Vector3(0, 0.12, 0), 1.7, Color(1.0, 0.42, 0.12, 0.6))


static func _flame(root: Node3D, pos: Vector3, size: float) -> void:
	var dot := QuadMesh.new()
	dot.size = Vector2(size, size * 1.25)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Look.halo()
	dot.material = m
	var p := CPUParticles3D.new()
	p.mesh = dot
	p.amount = 12
	p.lifetime = 0.6
	p.preprocess = 1.0
	p.position = pos
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = size * 0.16
	p.direction = Vector3.UP
	p.spread = 10.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = size * 1.3
	p.initial_velocity_max = size * 2.2
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 0.75))
	shrink.add_point(Vector2(0.25, 1.0))
	shrink.add_point(Vector2(1, 0.1))
	p.scale_amount_curve = shrink
	var fire := Gradient.new()
	fire.set_color(0, Color(1.0, 0.82, 0.42, 1.0))
	fire.set_color(1, Color(0.7, 0.08, 0.02, 0.0))
	fire.add_point(0.45, Color(1.0, 0.42, 0.09, 0.9))
	p.color_ramp = fire
	root.add_child(p)


# --- Ruang 1: kripta pamer senjata -----------------------------------------------

## Panggung batu di depan gerbang tulang; dinding dan lingkaran bercahayanya dipasang stage3d.gd.
static func crypt() -> Node3D:
	var root := Node3D.new()
	var n := Node3D.new()
	var half := 4.5
	var back := -3.3
	var front := 4.4
	var spring := 2.5
	var rise := 1.5
	var mid := (front + back) * 0.5
	var depth := front - back
	var wall := _tex("brick")
	var stone := _tex("stone")
	var dark := _tex("stone_dark")
	var bone := _paint("ffeccb")
	_plane(n, Vector2(half * 2, depth), Vector3(0, FLOOR, mid), _tex("flag"), Vector3.ZERO, 0.35)
	for side in [-1.0, 1.0]:
		_plane(n, Vector2(spring - FLOOR, depth), Vector3(side * half, (spring + FLOOR) * 0.5, mid), wall, Vector3(0, 0, side * PI / 2), 0.4)
		_plane(n, Vector2(half - 2.2, 4.4), Vector3(side * (half + 2.2) * 0.5, FLOOR + 2.2, back + 0.3), wall, Vector3(PI / 2, 0, 0), 0.35)
	_vault(n, half, spring, rise, back, front, wall)
	_rib(n, half, spring, rise, -1.2, Vector2(0.3, 0.4), stone, 13)
	# Dinding di atas gerbang mengikuti lengkungnya.
	var over := func(u: float, v: float) -> Vector3:
		var a := PI * (1.0 - u)
		return Vector3(cos(a) * 2.25, lerpf(1.25 + sin(a) * 1.5, 4.4, v), back + 0.3)
	Kit.node(n, _sheet(over, 20, 5, Vector3(0, 1.5, 3)), wall)
	# Gerbang: batu potong, rusuk tulang, dan tengkorak raja di puncaknya.
	_rib(n, 2.42, 1.25, 1.62, back + 0.42, Vector2(0.34, 0.5), stone, 15)
	for side in [-1.0, 1.0]:
		_column(n, Vector3(side * 2.32, FLOOR, back + 0.5), 1.45, 0.19, stone, _gold())
		for i in 6:
			var a := PI * (0.06 + i * 0.07)
			var from := Vector3(side * cos(a) * 2.22, 1.25 + sin(a) * 1.46, back + 0.62)
			Kit.node(n, Kit.sweep(Kit.curve([from + Vector3(side * 0.16, 0.1, 0), from + Vector3(0, 0.0, 0.16), from * Vector3(0.86, 1, 1) + Vector3(0, -0.13, 0.12)], 7), [0.045, 0.055, 0.05, 0.042, 0.032, 0.02, 0.003], 7), bone)
	var king := Vector3(0, 2.3, back + 0.7)
	_chain(n, king + Vector3(0, 0.4, 0), king + Vector3(0, 0.75, 0), _gold(), 0.08)
	_skull(n, king, 0.0, 1.9)
	for i in 5:
		var x := (i - 2) * 0.07
		_turned(n, [[0.0, 0.04], [0.15 - absf(x) * 0.4, 0.003]], king + Vector3(x, 0.37 - absf(x) * 0.5, 0.0), _gold(), 6)
	for x in [-1.0, 1.0]:
		Kit.ball(n, king + Vector3(x * 0.07, 0.19, 0.175), 0.03, Kit.mat(Color("8cff3c"), 0.4, 0.0, "", 2.2))
	_glow(root, king + Vector3(0, 0.19, 0.3), 0.9, Color(0.35, 0.9, 0.2, 0.45))
	# Panggung bulat bertangga.
	_turned(n, [[-0.14, 2.2], [-0.07, 2.2], [-0.07, 1.98]], Vector3.ZERO, dark, 40)
	_turned(n, [[-0.07, 1.98], [0.0, 1.98], [0.0, 1.79]], Vector3.ZERO, stone, 40)
	_ring(n, Vector3(0, -0.01, 0), 1.9, 0.022, _gold(), Vector3.ZERO, 48)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 14:
		var a := TAU * (i + 0.5) / 14.0
		var o := Vector3(sin(a), 0, cos(a))
		if i % 2 == 0:
			_skull(n, o * 2.1 + Vector3(0, -0.07, 0), 0.0, 0.95)
		else:
			Cemetery.candles(n, o * 2.1 + Vector3(0, -0.07, 0), 3)
	# Rak tengkorak, guci, dan lilin di dinding belakang; panji di atasnya.
	for side in [-1.0, 1.0]:
		var g := _group(n, Vector3(side * 3.4, 0, back + 0.34))
		for y in [0.35, 1.05]:
			_box(g, Vector3(1.4, 0.56, 0.05), Vector3(0, y + 0.3, 0.01), _paint("2a1650"), Vector3.ZERO, 0.0)
			_box(g, Vector3(1.6, 0.09, 0.42), Vector3(0, y, 0.14), dark)
			for x in [-1.0, 1.0]:
				_box(g, Vector3(0.12, 0.56, 0.2), Vector3(x * 0.74, y + 0.31, 0.08), stone, Vector3.ZERO, 0.0)
			for i in 5:
				var at := Vector3(-0.5 + i * 0.25, y + 0.04, 0.17)
				match (i + int(y * 2.0)) % 3:
					0: _skull(g, at, rng.randf_range(-0.4, 0.4), 1.15)
					1: _jar(g, at, ["8cff3c", "c05cff", "49e6ff"][rng.randi() % 3], 1.0)
					2: Cemetery.candles(g, at, 2)
		_box(g, Vector3(1.7, 0.14, 0.3), Vector3(0, 1.72, 0.1), stone)
		_banner(n, Vector3(side * 3.4, 3.1, back + 0.5), 0.0, 0.9, 0.95)
		# Obor, peti token, tong, dan rantai menggantung.
		_torch(n, root, Vector3(side * (half - 0.32), 1.9, -1.9), side)
		_chain(n, Vector3(side * 1.75, 2.3, -1.9), Vector3(side * 1.75, 3.9, -1.9), _iron(), 0.08)
		_lantern(n, root, Vector3(side * 1.75, 2.2, -1.9), 2.5)
		_crystal(n, Vector3(side * 2.75, FLOOR, -2.1), rng, 1.0)
		_glow(root, Vector3(side * 2.75, FLOOR + 0.4, -1.9), 1.5, Color(0.5, 0.3, 1.0, 0.4))
	_chest(n, rng, Vector3(-2.95, FLOOR, -0.9), 0.75)
	_barrel(n, Vector3(2.95, FLOOR, -1.0), 0.95)
	_skull(n, Vector3(2.95, FLOOR + 0.69, -1.0), -0.6, 1.3)
	_motes(root, Vector3(0, 1.2, -1.8), Vector3(3.0, 1.2, 1.2), Color(0.55, 1.0, 0.4, 0.8), 30, 0.12)
	var setup := _setup([
		[Vector3(-4.0, 2.0, -1.9), 6.5, Color(2.5, 1.5, 0.68), 0.14],
		[Vector3(4.0, 2.0, -1.9), 6.5, Color(2.5, 1.5, 0.68), 0.14],
		[Vector3(0, 1.6, -2.2), 5.0, Color(1.0, 1.7, 0.9), 0.0],
		[Vector3(0, 2.6, 2.2), 9.0, Color(2.5, 2.2, 2.5), 0.0],
	], {"ambient": Color(0.52, 0.44, 0.78), "haze": Color(0.16, 0.08, 0.34), "haze_range": Vector2(8.0, 26.0),
		"bounds": Vector4(half, spring + rise, back, front)})
	_finish(root, n, setup)
	root.set_meta("env", _light(root, Color("8fa0bd"), Color("aab6cc"), Color("4a4038"), Color("fff3e2"), Color("8fb4ff")))
	return root


## Guci kaca berisi cairan menyala, bertutup gabus.
static func _jar(n: Node3D, pos: Vector3, hex: String, s: float) -> void:
	var liquid := Kit.mat(Color(hex), 0.3, 0.0, "", 1.3)
	_turned(n, [[0.0, 0.05 * s], [0.03 * s, 0.085 * s], [0.12 * s, 0.09 * s], [0.18 * s, 0.05 * s], [0.22 * s, 0.045 * s]], pos, liquid, 12)
	_turned(n, [[0.21 * s, 0.055 * s], [0.24 * s, 0.055 * s], [0.28 * s, 0.035 * s]], pos, _paint("b06a3c"), 10)
	_turned(n, [[0.09 * s, 0.093 * s], [0.115 * s, 0.093 * s]], pos, _gold(), 12)


## Gugus kristal ungu bersinar.
static func _crystal(n: Node3D, pos: Vector3, rng: RandomNumberGenerator, s: float) -> void:
	for i in 6:
		var a := TAU * i / 6.0
		var tall := s * (0.75 if i == 0 else rng.randf_range(0.28, 0.5))
		var r := tall * 0.17
		var lean := Vector3(cos(a) * 0.42, 0, sin(a) * 0.42) if i > 0 else Vector3.ZERO
		_turned(n, [[0.0, r * 0.7], [tall * 0.7, r], [tall, 0.004]], pos + lean * 0.4 * s, Kit.mat(Color(["c05cff", "8f6bff", "ff7be0"][i % 3]), 0.2, 0.0, "", 1.2), 6, Vector3(lean.z, 0, -lean.x))


# --- Ruang 2: lorong latihan ----------------------------------------------------

static func gallery() -> Node3D:
	var root := Node3D.new()
	var n := Node3D.new()
	var half := 2.75
	var back := -12.2
	var front := 5.0
	var spring := 2.1
	var rise := 1.5
	var mid := (back + front) * 0.5
	var depth := front - back
	var wall := _tex("brick")
	var trim := _tex("stone")
	_plane(n, Vector2(half * 2, depth), Vector3(0, FLOOR, mid), _tex("flag"), Vector3.ZERO, 0.4)
	_plane(n, Vector2(half * 2, 4.0), Vector3(0, FLOOR + 2.0, back), wall, Vector3(PI / 2, 0, 0))
	for side in [-1.0, 1.0]:
		_plane(n, Vector2(spring - FLOOR, depth), Vector3(side * half, (spring + FLOOR) * 0.5, mid), wall, Vector3(0, 0, side * PI / 2), 0.4)
	_vault(n, half, spring, rise, back, front, wall)
	# Jalur tembak dari papan dengan bingkai kuningan.
	_plane(n, Vector2(1.7, 13.6), Vector3(0, FLOOR + 0.025, -5.0), _tex("planks"), Vector3.ZERO, 0.4)
	for side in [-1.0, 1.0]:
		_box(n, Vector3(0.09, 0.06, 13.6), Vector3(side * 0.88, FLOOR + 0.03, -5.0), _brass(), Vector3.ZERO, 0.0)
	for d in [3.6, 7.2, 10.8]:
		_box(n, Vector3(1.7, 0.012, 0.06), Vector3(0, FLOOR + 0.034, 0.6 - d), _brass(), Vector3.ZERO, 0.0)
		for side in [-1.0, 1.0]:
			_box(n, Vector3(0.09, 0.42, 0.09), Vector3(side * 1.12, FLOOR + 0.21, 0.52 - d), _tex("planks"))
		_box(n, Vector3(0.5, 0.2, 0.05), Vector3(1.3, FLOOR + 0.42, 0.6 - d), _tex("planks"), Vector3(-0.2, 0, 0))
		var sign := Label3D.new()
		sign.text = "%.1f m" % d
		sign.font_size = 64
		sign.pixel_size = 0.0021
		sign.outline_size = 0
		sign.modulate = Color("f4d9a0")
		sign.position = Vector3(1.3, FLOOR + 0.425, 0.632 - d)
		sign.rotation.x = -0.2
		root.add_child(sign)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var bays := [-11.0, -8.3, -5.6, -2.9, -0.2]
	for z in bays:
		_rib(n, half, spring, rise, z, Vector2(0.3, 0.5), trim, 11)
		for side in [-1.0, 1.0]:
			_box(n, Vector3(0.36, spring - FLOOR, 0.5), Vector3(side * (half - 0.16), (spring + FLOOR) * 0.5, z), trim, Vector3.ZERO, 0.03)
			_box(n, Vector3(0.46, 0.24, 0.62), Vector3(side * (half - 0.18), FLOOR + 0.12, z), _tex("stone_dark"))
			_box(n, Vector3(0.46, 0.14, 0.62), Vector3(side * (half - 0.18), spring - 0.02, z), _tex("stone_dark"))
			if z > -11.0:
				_torch(n, root, Vector3(side * (half - 0.58), 1.72, z), side)
	# Relung makam di antara tiang: rak tengkorak, peti, dan lilin.
	for i in 4:
		var z: float = bays[i] + 1.35
		for side in [-1.0, 1.0]:
			var g := _group(n, Vector3(side * half, 0, z), -side * PI / 2)
			for y in [0.35, 1.15]:
				_box(g, Vector3(1.5, 0.62, 0.06), Vector3(0, y + 0.33, 0.02), _paint("2a1650"), Vector3.ZERO, 0.0)
				_box(g, Vector3(1.7, 0.09, 0.4), Vector3(0, y, 0.12), _tex("stone_dark"))
				for x in [-1.0, 1.0]:
					_box(g, Vector3(0.12, 0.62, 0.18), Vector3(x * 0.79, y + 0.34, 0.07), trim, Vector3.ZERO, 0.0)
				_box(g, Vector3(1.7, 0.12, 0.2), Vector3(0, y + 0.7, 0.08), trim, Vector3.ZERO, 0.0)
				var x := -0.6
				while x < 0.62:
					if rng.randf() < 0.74:
						_skull(g, Vector3(x, y + 0.04, 0.14), rng.randf_range(-0.5, 0.5), rng.randf_range(0.95, 1.15))
					else:
						Cemetery.candles(g, Vector3(x, y + 0.04, 0.16), 2)
					x += 0.24
	# Dinding belakang: papan penahan, karung, dan lambang.
	_box(n, Vector3(3.6, 2.3, 0.18), Vector3(0, 1.15 + FLOOR, back + 0.2), _tex("planks"))
	for x in [-1.8, -0.6, 0.6, 1.8]:
		_box(n, Vector3(0.12, 2.4, 0.08), Vector3(x, 1.2 + FLOOR, back + 0.33), _iron(), Vector3.ZERO, 0.0)
	for row in 3:
		for i in 9 - row:
			var p := Vector3((i - (8 - row) * 0.5) * 0.46, FLOOR + 0.11 + row * 0.19, back + 0.62 + rng.randf_range(-0.03, 0.03))
			Kit.node(n, Kit.loft([[-0.1, 0.17, 0.1, 0.0], [-0.06, 0.24, 0.15, 0.0], [0.03, 0.25, 0.16, 0.0], [0.09, 0.19, 0.11, 0.0]], 10), _paint(["f0c07a", "e0a864", "ffd08c"][(i + row) % 3]), p, Vector3(0, rng.randf_range(-0.1, 0.1), 0))
	_barrel(n, Vector3(-1.75, FLOOR, -9.4))
	_barrel(n, Vector3(1.8, FLOOR, -6.7), 0.9)
	_crate(n, Vector3(-1.75, FLOOR, -4.4), Vector3(0.6, 0.5, 0.6), 0.2)
	# Umbul-umbul melintang, kurungan gantung, sasaran besar di dinding, dan meja mesiu.
	var flags := ["ff5fa2", "ffcc33", "7dff3a", "49b6ff", "ff8a3c"]
	for z in [-1.5, -4.3, -7.1]:
		var from := Vector3(-half + 0.25, 2.62, z)
		var last := from
		for i in 11:
			var u := (i + 1) / 11.0
			var next := Vector3(lerpf(-half + 0.25, half - 0.25, u), 2.62 - sin(u * PI) * 0.3, z)
			Kit.limb(n, last, next, 0.012, 0.012, _paint("6a4a2c"))
			var c := (last + next) * 0.5
			var cloth := _group(n, c)
			Kit.node(cloth, Kit.profile([Vector2(-0.17, 0.0), Vector2(0.17, 0.0), Vector2(0.0, -0.36)], 0.012, 0.002), _paint(flags[i % 5]), Vector3.ZERO, Vector3(0, PI / 2, 0))
			last = next
	for side in [-1.0, 1.0]:
		var c := Vector3(side * 1.25, 2.05, -5.0 - side * 1.3)
		_chain(n, c + Vector3(0, 0.36, 0), Vector3(c.x, 3.4, c.z), _iron(), 0.07)
		for y in [-0.3, 0.0, 0.24]:
			_ring(n, c + Vector3(0, y, 0), 0.23 if y < 0.2 else 0.16, 0.014, _iron(), Vector3.ZERO, 18)
		for i in 8:
			var a := TAU * i / 8.0
			Kit.limb(n, c + Vector3(cos(a) * 0.23, -0.3, sin(a) * 0.23), c + Vector3(cos(a) * 0.05, 0.36, sin(a) * 0.05), 0.012, 0.012, _iron())
		_turned(n, [[-0.33, 0.25], [-0.29, 0.25]], c, _iron(), 16)
		_skull(n, c + Vector3(0, -0.29, 0), -side * 0.5, 1.7)
	var goal := Vector3(0, 2.72, back + 0.12)
	for ring in [[0.62, "2a1650"], [0.56, "fff3dc"], [0.43, "f0304c"], [0.3, "fff3dc"], [0.17, "f0304c"], [0.07, "ffe04a"]]:
		Kit.rod(n, ring[0], 0.03, goal, _paint(ring[1]), Vector3(PI / 2, 0, 0), 32)
		goal.z += 0.02
	for side in [-1.0, 1.0]:
		var desk := Vector3(side * 2.05, FLOOR, 0.95)
		_box(n, Vector3(0.95, 0.08, 0.6), desk + Vector3(0, 0.8, 0), _tex("planks"))
		for x in [-0.4, 0.4]:
			for z in [-0.22, 0.22]:
				_box(n, Vector3(0.09, 0.78, 0.09), desk + Vector3(x, 0.39, z), _tex("planks"), Vector3.ZERO, 0.0)
		_crate(n, desk + Vector3(-side * 0.2, 0.84, 0), Vector3(0.32, 0.2, 0.26), 0.15)
		for i in 6:
			_turned(n, [[0.0, 0.03], [0.11, 0.03], [0.17, 0.004]], desk + Vector3(-side * 0.2 - 0.1 + (i % 3) * 0.1, 1.02, -0.05 + (i / 3) * 0.1), _brass(), 8)
		_jar(n, desk + Vector3(side * 0.18, 0.84, 0.05), "8cff3c" if side < 0.0 else "c05cff", 1.1)
		_skull(n, desk + Vector3(side * 0.36, 0.84, -0.08), -side * 0.5, 1.1)
		_banner(n, Vector3(side * (half - 0.36), 2.2, 0.15), 0.0, 0.5, 0.75)
	# Boneka latihan cadangan di pinggir.
	_dummy(n, Vector3(-1.75, FLOOR, -7.0), 0.35, 0.9)
	_dummy(n, Vector3(1.8, FLOOR, -9.6), -0.3, 0.9)

	var lamps := []
	for z in [-0.2, -5.6, -8.3]:
		for side in [-1.0, 1.0]:
			lamps.append([Vector3(side * 1.95, 1.9, z), 6.5, Color(2.5, 1.55, 0.70), 0.14])
	lamps.append([Vector3(0, 2.6, -10.2), 6.0, Color(1.9, 1.6, 1.2), 0.0])
	lamps.append([Vector3(0, 2.2, 2.6), 8.5, Color(2.3, 2.1, 2.0), 0.0])
	var setup := _setup(lamps, {"ambient": Color(0.52, 0.45, 0.72), "haze": Color(0.16, 0.08, 0.34), "haze_range": Vector2(8.0, 30.0),
		"bounds": Vector4(half, spring + rise, back, front)})
	_finish(root, n, setup)
	_motes(root, Vector3(0, 1.0, -4.0), Vector3(2.0, 1.0, 4.5), Color(1.0, 0.5, 0.15, 0.9), 36, 0.22, 0.007)
	# Sasaran utama bisa bergerak, jadi mesh sendiri dengan bahan ruang yang sama.
	var t := Node3D.new()
	_dummy(t, Vector3.ZERO, 0.0, 1.0)
	var mesh := Look.outline(Kit.bake(t))
	t.free()
	dress(mesh, setup)
	var target := _place(root, mesh, Vector3(0, FLOOR + 0.03, -6.6))
	var env := _light(root, Color("8d7f86"), Color("c49a6a"), Color("5b4030"), Color("ffe2bc"), Color("ff8a3c"))
	target.name = "Target"
	root.set_meta("env", env)
	return root


## Boneka zombie kayu dengan lingkaran sasaran di dada, tinggi sekitar 2 m.
static func _dummy(n: Node3D, pos: Vector3, yaw: float, s: float) -> void:
	var g := _group(n, pos, yaw)
	g.scale = Vector3.ONE * s
	var wood := _tex("planks")
	_box(g, Vector3(0.9, 0.09, 0.12), Vector3(0, 0.045, 0), wood)
	_box(g, Vector3(0.12, 0.09, 0.8), Vector3(0, 0.05, 0), wood)
	_box(g, Vector3(0.1, 0.8, 0.1), Vector3(0, 0.45, -0.03), wood)
	for x in [-1.0, 1.0]:
		Kit.limb(g, Vector3(x * 0.32, 0.07, -0.03), Vector3(0, 0.55, -0.03), 0.025, 0.025, _iron())
	var turn := _group(g, Vector3.ZERO, PI / 2)
	# Badan berbahu lebar dari papan tebal, dicat seperti zombie warga.
	var body := [Vector2(-0.2, 0.68), Vector2(0.2, 0.68), Vector2(0.27, 1.02), Vector2(0.43, 1.2), Vector2(0.47, 1.42), Vector2(0.38, 1.53), Vector2(0.12, 1.57), Vector2(-0.12, 1.57), Vector2(-0.38, 1.53), Vector2(-0.47, 1.42), Vector2(-0.43, 1.2), Vector2(-0.27, 1.02)]
	var shirt := _paint("ff7a2f")
	var skin := _paint("a9e04a")
	Kit.node(turn, Kit.profile(body, 0.09, 0.015), shirt)
	var face := Vector3(0, 1.80, 0)
	Kit.ball(g, face, 0.24, skin, Vector3(1.0, 1.04, 0.55))
	for x in [-1.0, 1.0]:
		var big := 1.25 if x < 0.0 else 0.9
		Kit.ball(g, face + Vector3(x * 0.095, 0.03, 0.115), 0.066 * big, _paint("fff36b"), Vector3(1.0, 1.0, 0.4))
		Kit.ball(g, face + Vector3(x * 0.09, 0.025, 0.142), 0.024, _paint("5a0f2e"), Vector3(1.0, 1.0, 0.5))
		_box(g, Vector3(0.13, 0.032, 0.03), face + Vector3(x * 0.1, 0.125, 0.115), _paint("5c8a2a"), Vector3(0, 0, x * 0.3), 0.0)
		Kit.ball(g, face + Vector3(x * 0.08, 0.215, 0.0), 0.085, _paint("ff7fb0"), Vector3(1.0, 0.75, 0.9))
		# Tangan terjulur ke depan.
		Kit.limb(g, Vector3(x * 0.42, 1.42, 0.02), Vector3(x * 0.40, 1.36, 0.42), 0.055, 0.05, skin)
		Kit.limb(g, Vector3(x * 0.43, 1.43, -0.02), Vector3(x * 0.41, 1.39, 0.2), 0.075, 0.085, shirt)
		Kit.ball(g, Vector3(x * 0.40, 1.355, 0.46), 0.075, skin)
	_box(g, Vector3(0.2, 0.075, 0.03), face + Vector3(0, -0.115, 0.115), _paint("5b1536"), Vector3.ZERO, 0.0)
	for i in 4:
		_box(g, Vector3(0.03, 0.035, 0.02), face + Vector3(-0.066 + i * 0.044, -0.098, 0.135), _paint("fff3cf"), Vector3.ZERO, 0.0)
	var z := 0.046
	for ring in [[0.27, "fff3dc"], [0.215, "f0304c"], [0.155, "fff3dc"], [0.1, "f0304c"], [0.045, "ffe04a"]]:
		Kit.rod(g, ring[0], 0.008, Vector3(0, 1.26, z), _paint(ring[1]), Vector3(PI / 2, 0, 0), 28)
		z += 0.006
	for y in [0.78, 1.5]:
		_box(g, Vector3(0.44 if y < 1.0 else 0.7, 0.05, 0.11), Vector3(0, y, 0), _iron(), Vector3.ZERO, 0.0)


# --- Ruang 3: aula rekor ----------------------------------------------------------

static func hall() -> Node3D:
	var root := Node3D.new()
	var n := Node3D.new()
	var half := 5.4
	var back := -6.6
	var front := 5.0
	var tall := 5.4
	var mid := (back + front) * 0.5
	var depth := front - back
	var marble := _tex("marble")
	_plane(n, Vector2(half * 2, depth), Vector3(0, FLOOR, mid), _tex("tiles"), Vector3.ZERO, 0.35)
	_plane(n, Vector2(half * 2, tall + 1.8), Vector3(0, FLOOR + tall * 0.5 + 0.9, back), _tex("stone"), Vector3(PI / 2, 0, 0), 0.4)
	for side in [-1.0, 1.0]:
		_plane(n, Vector2(tall, depth), Vector3(side * half, FLOOR + tall * 0.5, mid), _tex("stone"), Vector3(0, 0, side * PI / 2))
		_box(n, Vector3(0.2, 0.4, depth), Vector3(side * (half - 0.08), FLOOR + 0.2, mid), marble)
	_vault(n, half, FLOOR + tall, 1.6, back, front, _tex("stone_dark"))
	_box(n, Vector3(half * 2, 0.4, 0.2), Vector3(0, FLOOR + 0.2, back + 0.08), marble)
	_box(n, Vector3(half * 2, 0.24, 0.3), Vector3(0, FLOOR + tall - 0.3, back + 0.12), marble)
	_box(n, Vector3(half * 2, 0.06, 0.34), Vector3(0, FLOOR + tall - 0.44, back + 0.14), _gold(), Vector3.ZERO, 0.0)

	# Barisan tiang marmer dengan kepala emas dan panji di sela-selanya.
	for z in [-5.2, -2.9, -0.6]:
		_rib(n, half, FLOOR + tall, 1.6, z, Vector2(0.34, 0.4), marble)
		for side in [-1.0, 1.0]:
			_column(n, Vector3(side * 3.75, FLOOR, z), tall, 0.27, marble, _gold())
			_box(n, Vector3(half - 3.6, 0.26, 0.4), Vector3(side * (half + 3.6) * 0.5, FLOOR + tall + 0.1, z), marble)
	for z in [-4.05, -1.75]:
		for side in [-1.0, 1.0]:
			_banner(n, Vector3(side * (half - 0.35), 4.3, z), -side * PI / 2, 1.15, 2.7)
	# Panggung bertangga dan karpet merah.
	for i in 3:
		_box(n, Vector3(5.4 - i * 0.5, 0.14, 1.9 - i * 0.32), Vector3(0, FLOOR + 0.07 + i * 0.14, back + 0.95 - i * 0.16), marble)
		_box(n, Vector3(5.42 - i * 0.5, 0.025, 0.03), Vector3(0, FLOOR + 0.13 + i * 0.14, back + 1.9 - i * 0.32), _gold(), Vector3.ZERO, 0.0)
	var carpet := func(w: float, lift: float) -> Callable:
		var path := PackedVector2Array([Vector2(front, FLOOR), Vector2(back + 1.93, FLOOR), Vector2(back + 1.92, FLOOR + 0.14), Vector2(back + 1.61, FLOOR + 0.14), Vector2(back + 1.60, FLOOR + 0.28), Vector2(back + 1.29, FLOOR + 0.28), Vector2(back + 1.28, FLOOR + 0.42), Vector2(back + 0.4, FLOOR + 0.42)])
		return func(u: float, v: float) -> Vector3:
			var t := clampf(v, 0.0, 1.0) * 36.0
			var a: Vector2
			if t <= 22.0:
				a = path[0].lerp(path[1], t / 22.0)
			else:
				var k := mini(5, int((t - 22.0) / 2.0))
				a = path[k + 1].lerp(path[k + 2], clampf((t - 22.0 - k * 2.0) / (2.0 if k < 5 else 4.0), 0.0, 1.0))
			return Vector3((u - 0.5) * w, a.y + lift, a.x + lift)
	Kit.node(n, _sheet(carpet.call(1.5, 0.012), 4, 36, Vector3(0, 6, 3)), _paint("ffcc33"))
	Kit.node(n, _sheet(carpet.call(1.3, 0.018), 4, 36, Vector3(0, 6, 3)), _paint("e0355c"))

	# Jendela kaca patri.
	var stained := StandardMaterial3D.new()
	stained.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stained.albedo_texture = load(Look.TEX % "stained")
	stained.albedo_color = Color.WHITE
	for data in [[0.0, 1.75, 3.7, 1.15], [-2.35, 1.05, 2.75, 1.3], [2.35, 1.05, 2.75, 1.3]]:
		var x: float = data[0]
		var w: float = data[1]
		var h: float = data[2]
		var y0: float = data[3]
		var fan := SurfaceTool.new()
		fan.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rim: Array = [Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0)]
		var arch := h - w * 0.75
		for i in 9:
			rim.append(Vector2(w * 0.5 * cos(PI / 2 * i / 8.0) , arch + w * 0.75 * pow(sin(PI / 2 * i / 8.0), 0.9)))
		for i in range(7, -1, -1):
			rim.append(Vector2(-w * 0.5 * cos(PI / 2 * i / 8.0), arch + w * 0.75 * pow(sin(PI / 2 * i / 8.0), 0.9)))
		for i in rim.size():
			for q in [Vector2(0, h * 0.45), rim[(i + 1) % rim.size()], rim[i]]:
				fan.set_uv(Vector2(q.x / w + 0.5, 1.0 - q.y / h))
				fan.add_vertex(Vector3(x + q.x, y0 + q.y, back + 0.1))
		var pane := fan.commit()
		pane.surface_set_material(0, stained)
		_place(root, pane, Vector3.ZERO)
		for ring in [[0.13, 0.11, marble], [0.05, 0.045, _gold()]]:
			var path := PackedVector3Array()
			var radii: Array = []
			for i in range(1, rim.size() + 1):
				var q: Vector2 = rim[i % rim.size()]
				var out := Vector2(signf(q.x) * ring[0] * 0.8 if absf(q.x) > 0.01 else 0.0, 0.0 if q.y < arch else ring[0] * 0.8 * (q.y - arch) / (w * 0.75))
				path.append(Vector3(x + q.x + out.x, y0 + q.y + out.y, back + 0.1))
				radii.append(ring[1])
			Kit.node(n, Kit.sweep(path, radii, 8), ring[2])
		_box(n, Vector3(w + 0.5, 0.16, 0.36), Vector3(x, y0 - 0.08, back + 0.14), marble)
	# Patung malaikat dan anglo di kiri kanan panggung.
	for side in [-1.0, 1.0]:
		var base := Vector3(side * 3.1, FLOOR, back + 0.75)
		_box(n, Vector3(0.7, 0.5, 0.7), base + Vector3(0, 0.25, 0), _tex("stone_dark"))
		var statue := _group(n, base + Vector3(0, 0.5, 0))
		statue.scale = Vector3.ONE * 1.6
		Cemetery._angel(statue, Vector3.ZERO, marble)
		var b := Vector3(side * 2.55, FLOOR, -2.4)
		for i in 3:
			var a := TAU * i / 3.0
			Kit.limb(n, b + Vector3(cos(a) * 0.26, 0, sin(a) * 0.26), b + Vector3(cos(a) * 0.1, 0.62, sin(a) * 0.1), 0.02, 0.025, _bronze())
			Kit.limb(n, b + Vector3(cos(a) * 0.1, 0.62, sin(a) * 0.1), b + Vector3(cos(a) * 0.24, 1.0, sin(a) * 0.24), 0.025, 0.02, _bronze())
		_turned(n, [[0.86, 0.06], [0.9, 0.2], [1.0, 0.31], [1.1, 0.36], [1.13, 0.38], [1.14, 0.33]], b, _bronze(), 20)
		_flame(root, b + Vector3(0, 1.16, 0), 0.62)
		_glow(root, b + Vector3(0, 1.4, 0), 2.6, Color(1.0, 0.45, 0.13, 0.55))
	# Alas piala: marmer berhias emas, dengan koin di kakinya.
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for x in [-0.95, 0.95]:
		var p := Vector3(x, FLOOR, 0)
		_turned(n, [[0.0, 0.5], [0.1, 0.5], [0.13, 0.46], [0.17, 0.4]], p, _tex("stone_dark"), 8, Vector3(0, PI / 8, 0))
		_turned(n, [[0.17, 0.36], [0.4, 0.33], [0.62, 0.33]], p, marble, 8, Vector3(0, PI / 8, 0))
		_turned(n, [[0.62, 0.36], [0.66, 0.42], [0.72, 0.42], [0.74, 0.38]], p, _tex("stone_dark"), 8, Vector3(0, PI / 8, 0))
		for y in [0.185, 0.605]:
			_turned(n, [[y - 0.018, 0.372], [y + 0.018, 0.372]], p, _gold(), 8, Vector3(0, PI / 8, 0))
		_coins(n, rng, p + Vector3(signf(x) * 0.62, 0, 0.2), 0.27, 60)
		_coins(n, rng, p + Vector3(signf(x) * 0.95, 0, -0.35), 0.2, 34)
		# Tengkorak penjaga dan lilin mengapit alas piala.
		_skull(n, p + Vector3(signf(x) * 0.5, 0, 0.5), signf(x) * 0.4, 1.4)
		Cemetery.candles(n, p + Vector3(-signf(x) * 0.42, 0, 0.42), 5)
	# Kepala zombie di papan kayu berbingkai emas, di antara tiang.
	for side in [-1.0, 1.0]:
		for data in [[-4.05, "a9e04a", "ff7fb0"], [-1.75, "8fd0a8", "ffcc33"]]:
			var g := _group(n, Vector3(side * (half - 0.12), 1.35, data[0]), -side * PI / 2)
			_turned(g, [[0.0, 0.46], [0.05, 0.46], [0.08, 0.4]], Vector3.ZERO, _gold(), 24, Vector3(PI / 2, 0, 0))
			_turned(g, [[0.05, 0.38], [0.1, 0.36]], Vector3.ZERO, _tex("planks"), 24, Vector3(PI / 2, 0, 0))
			_trophy_head(g, Vector3(0, 0.0, 0.26), data[1], data[2])
		# Lemari kaca berisi tulang naga dan kristal di kiri kanan karpet.
		var stand := Vector3(side * 2.35, FLOOR, 0.35)
		_turned(n, [[0.0, 0.36], [0.08, 0.36], [0.12, 0.28], [0.6, 0.25], [0.66, 0.34], [0.72, 0.34]], stand, marble, 8)
		_turned(n, [[0.655, 0.345], [0.69, 0.345]], stand, _gold(), 8)
		_crystal(n, stand + Vector3(0, 0.7, 0), rng, 0.95)
		_glow(root, stand + Vector3(0, 1.1, 0.1), 1.5, Color(0.6, 0.35, 1.0, 0.4))
	# Lilin melayang.
	for i in 16:
		var at := Vector3(rng.randf_range(-2.6, 2.6), rng.randf_range(2.35, 3.7), rng.randf_range(-4.6, -1.0))
		at.x += signf(at.x) * 1.0
		Cemetery._cyl(n, 0.034, 0.03, 0.24, at, _paint("fff0cc"), 8)
		Cemetery._cyl(n, 0.026, 0.0, 0.11, at + Vector3(0, 0.18, 0), Cemetery.flame(), 5)
	# Lampu gantung.
	for z in [-3.9]:
		var c := Vector3(0, 4.55, z)
		_chain(n, c + Vector3(0, 0.55, 0), Vector3(0, 6.6, z), _gold(), 0.1)
		_ring(n, c, 0.95, 0.035, _gold(), Vector3.ZERO, 40)
		_ring(n, c + Vector3(0, 0.28, 0), 0.5, 0.025, _gold(), Vector3.ZERO, 30)
		_turned(n, [[-0.2, 0.02], [-0.1, 0.1], [0.05, 0.06], [0.5, 0.04], [0.56, 0.08]], c, _gold(), 12)
		for i in 10:
			var a := TAU * i / 10.0
			var o := Vector3(cos(a), 0, sin(a))
			Kit.limb(n, c + o * 0.05, c + o * 0.95, 0.012, 0.012, _gold())
			Cemetery._cyl(n, 0.028, 0.026, 0.17, c + o * 0.95 + Vector3(0, 0.11, 0), _paint("e6dcc0"), 8)
			Cemetery._cyl(n, 0.022, 0.0, 0.09, c + o * 0.95 + Vector3(0, 0.24, 0), Cemetery.flame(), 5)
		_glow(root, c + Vector3(0, 0.15, 0), 3.4, Color(1.0, 0.62, 0.28, 0.35))
	_beam(root, Vector3(0, 4.2, back + 0.3), Vector3(0.5, FLOOR, -1.2), 0.8, 1.7, Color(0.75, 0.62, 0.45, 0.16))
	for side in [-1.0, 1.0]:
		_beam(root, Vector3(side * 2.35, 3.6, back + 0.3), Vector3(side * 2.0, FLOOR, -1.8), 0.5, 1.1, Color(0.42, 0.55, 0.85, 0.15))
	_motes(root, Vector3(0, 1.9, -2.2), Vector3(3.2, 1.7, 2.4), Color(1.0, 0.82, 0.5, 0.7), 44, 0.07)
	var setup := _setup([
		[Vector3(-2.55, 1.6, -2.2), 7.0, Color(3.1, 1.95, 0.90), 0.12],
		[Vector3(2.55, 1.6, -2.2), 7.0, Color(3.1, 1.95, 0.90), 0.12],
		[Vector3(0, 4.3, -3.9), 8.0, Color(3.0, 2.0, 1.1), 0.0],
		[Vector3(0, 3.0, back + 1.2), 7.0, Color(1.1, 1.2, 1.7), 0.0],
		[Vector3(0, 3.4, 2.6), 10.0, Color(3.2, 2.8, 2.3), 0.0],
	], {"ambient": Color(0.56, 0.50, 0.76), "haze": Color(0.18, 0.10, 0.38), "haze_range": Vector2(8.0, 34.0),
		"bounds": Vector4(half, FLOOR + tall + 1.6, back, front)})
	_finish(root, n, setup, "tiles", {"mirror": true, "mirror_tex": load(Look.TEX % "stained"), "mirror_rect": Vector4(0, 1.15 + 1.85, 0.875, 1.85), "mirror_color": Color(0.9, 0.9, 0.9)})
	var env := _light(root, Color("8f8896"), Color("d8b98a"), Color("5b4634"), Color("ffeccd"), Color("7fa0ff"))
	for i in 2:
		var cup := _trophy(i == 1)
		dress(cup, setup)
		_place(root, cup, Vector3(-0.95 + i * 1.9, FLOOR + 0.74, 0)).name = "Cup%d" % i
	root.set_meta("env", env)
	return root


## Kepala zombie kartun untuk pajangan.
static func _trophy_head(g: Node3D, face: Vector3, skin: String, brain: String) -> void:
	Kit.ball(g, face, 0.24, _paint(skin), Vector3(1.0, 1.06, 0.8))
	for x in [-1.0, 1.0]:
		Kit.ball(g, face + Vector3(x * 0.09, 0.04, 0.165), 0.07 if x < 0.0 else 0.052, _paint("fff36b"), Vector3(1.0, 1.0, 0.45))
		Kit.ball(g, face + Vector3(x * 0.085, 0.035, 0.196), 0.024, _paint("5a0f2e"), Vector3(1.0, 1.0, 0.5))
		Kit.ball(g, face + Vector3(x * 0.24, 0.0, 0.0), 0.06, _paint(skin), Vector3(0.6, 1.0, 0.7))
		Kit.ball(g, face + Vector3(x * 0.075, 0.215, 0.02), 0.09, _paint(brain), Vector3(1.0, 0.75, 1.0))
	_box(g, Vector3(0.2, 0.08, 0.04), face + Vector3(0, -0.12, 0.165), _paint("5b1536"), Vector3.ZERO, 0.0)
	for i in 4:
		_box(g, Vector3(0.03, 0.036, 0.02), face + Vector3(-0.066 + i * 0.044, -0.1, 0.19), _paint("fff3cf"), Vector3.ZERO, 0.0)


## Panji ungu berlambang tengkorak bermahkota, menggantung dari tiang emas.
static func _banner(n: Node3D, pos: Vector3, yaw: float, w: float, h: float) -> void:
	var g := _group(n, pos, yaw)
	Kit.limb(g, Vector3(-w * 0.62, 0, 0), Vector3(w * 0.62, 0, 0), 0.03, 0.03, _gold())
	for x in [-1.0, 1.0]:
		Kit.ball(g, Vector3(x * w * 0.65, 0, 0), 0.06, _gold())
	var cloth := func(width: float, drop: float, lift: float) -> Callable:
		return func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * width
			var tip := 0.3 * (1.0 - absf(u - 0.5) * 2.0)
			return Vector3(x, -v * (drop + tip * v), 0.02 + lift + sin(u * 11.0) * 0.035 * v)
	Kit.node(g, _sheet(cloth.call(w, h, 0.0), 14, 10, Vector3(0, -1, 9)), _paint("ffcc33"))
	Kit.node(g, _sheet(cloth.call(w * 0.88, h * 0.965, 0.03), 14, 10, Vector3(0, -1, 9)), _paint("7a3fe0"))
	# Tengkorak bermahkota.
	var k := w * 0.42
	var c := Vector3(0, -h * 0.5, 0.075)
	var bone := _paint("ffeccb")
	var hole := _paint("35106e")
	Kit.ball(g, c + Vector3(0, 0.12, 0) * k, 0.4 * k, bone, Vector3(1.0, 0.92, 0.12))
	_box(g, Vector3(0.42 * k, 0.34 * k, 0.03), c + Vector3(0, -0.28, 0) * k, bone, Vector3.ZERO, 0.0)
	for x in [-1.0, 1.0]:
		Kit.ball(g, c + Vector3(x * 0.16 * k, 0.08 * k, 0.045 * k), 0.12 * k, hole, Vector3(1.0, 1.0, 0.15))
	for x in [-0.1, 0.0, 0.1]:
		_box(g, Vector3(0.035 * k, 0.18 * k, 0.012), c + Vector3(x * k, -0.36 * k, 0.018), hole, Vector3.ZERO, 0.0)
	for x in [-0.26, 0.0, 0.26]:
		Kit.node(g, Kit.profile([Vector2(-0.14 * k, 0.0), Vector2(0.14 * k, 0.0), Vector2(0.0, 0.34 * k if x == 0.0 else 0.26 * k)], 0.02, 0.003), _paint("ffcc33"), c + Vector3(x * k, 0.44 * k, 0.01), Vector3(0, PI / 2, 0))


## Piala besar: Solo emas dengan kristal laut, co-op perak bertatah emas dengan rantai mutiara.
static func _trophy(coop: bool) -> ArrayMesh:
	var n := Node3D.new()
	var body := _metal("c4d8ff") if coop else _gold()
	var trim := _gold() if coop else _metal("ffd98a")
	var gem := Kit.mat(Color("49e6ff") if not coop else Color("ff9a5a"), 0.2, 0.0, "", 1.4)
	_turned(n, [[0.0, 0.25], [0.07, 0.25], [0.09, 0.22]], Vector3.ZERO, _paint("5a3aa8"), 8)
	_turned(n, [[0.09, 0.2], [0.12, 0.2], [0.16, 0.13], [0.21, 0.055], [0.27, 0.04], [0.3, 0.075], [0.33, 0.085], [0.36, 0.075], [0.39, 0.045], [0.43, 0.06]], Vector3.ZERO, body, 28)
	_turned(n, [[0.42, 0.05], [0.46, 0.13], [0.53, 0.21], [0.63, 0.26], [0.75, 0.28], [0.88, 0.285], [0.96, 0.3], [0.985, 0.32], [1.0, 0.315]], Vector3.ZERO, body, 36)
	_turned(n, [[0.945, 0.302], [0.965, 0.315], [0.985, 0.325], [1.005, 0.315]], Vector3.ZERO, trim, 36)
	_ring(n, Vector3(0, 0.73, 0), 0.282, 0.014, trim, Vector3.ZERO, 36)
	_ring(n, Vector3(0, 0.33, 0), 0.083, 0.012, trim, Vector3.ZERO, 24)
	_ring(n, Vector3(0, 0.12, 0), 0.2, 0.012, trim, Vector3.ZERO, 32)
	# Kelopak timbul di bawah mangkuk dan permata di sekelilingnya.
	for i in 10:
		var a := TAU * i / 10.0
		var o := Vector3(cos(a), 0, sin(a))
		Kit.node(n, Kit.sweep(Kit.curve([Vector3(0, 0.45, 0) + o * 0.1, Vector3(0, 0.52, 0) + o * 0.2, Vector3(0, 0.62, 0) + o * 0.256, Vector3(0, 0.69, 0) + o * 0.272], 7), [0.012, 0.026, 0.034, 0.034, 0.028, 0.018, 0.003], 7), trim)
		Kit.ball(n, Vector3(0, 0.84, 0) + o * 0.287, 0.022, gem if i % 2 == 0 else trim)
	for side in [-1.0, 1.0]:
		var path := Kit.curve([Vector3(side * 0.26, 0.6, 0), Vector3(side * 0.42, 0.6, 0), Vector3(side * 0.5, 0.78, 0), Vector3(side * 0.44, 0.98, 0), Vector3(side * 0.34, 0.96, 0), Vector3(side * 0.36, 0.87, 0)], 22)
		var radii: Array = []
		for i in 22:
			radii.append(0.024 * (1.0 - absf(i / 21.0 - 0.35) * 0.8))
		Kit.node(n, Kit.sweep(path, radii, 9), trim)
		Kit.ball(n, Vector3(side * 0.36, 0.87, 0), 0.026, trim)
	# Tutup dengan puncak.
	_turned(n, [[1.0, 0.3], [1.04, 0.27], [1.09, 0.18], [1.12, 0.08], [1.15, 0.045]], Vector3.ZERO, body, 32)
	if coop:
		for i in 5:
			var a := TAU * i / 5.0
			Kit.limb(n, Vector3(0, 1.17, 0), Vector3(cos(a) * 0.13, 1.24 + sin(a * 2.0) * 0.02, sin(a) * 0.13), 0.022, 0.006, trim)
		Kit.ball(n, Vector3(0, 1.21, 0), 0.055, gem)
	else:
		for x in [-1.0, 0.0, 1.0]:
			Kit.limb(n, Vector3(x * 0.07, 1.2, 0), Vector3(x * 0.085, 1.34 if x == 0.0 else 1.3, 0), 0.012, 0.012, trim)
			_turned(n, [[0.0, 0.026], [0.06, 0.002]], Vector3(x * 0.085, 1.34 if x == 0.0 else 1.3, 0), trim, 6)
		Kit.limb(n, Vector3(-0.07, 1.2, 0), Vector3(0.07, 1.2, 0), 0.012, 0.012, trim)
		Kit.limb(n, Vector3(0, 1.13, 0), Vector3(0, 1.22, 0), 0.016, 0.014, trim)
		Kit.ball(n, Vector3(0, 1.16, 0), 0.035, gem)
	var mesh := Look.outline(Kit.bake(n))
	n.free()
	return mesh
