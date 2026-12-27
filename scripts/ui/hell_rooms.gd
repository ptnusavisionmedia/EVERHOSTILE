extends RefCounted
## Ruang lobby saat peta Neraka dipilih: beranda, ruang senjata, lorong latihan, aula rekor.
## Bentuk dasarnya dipinjam dari scripts/hell.gd supaya lobby dan arena terasa satu tempat.
## Tiap ruang berpusat di (0, 0, 0): {root, env, target, cups}.

const Kit := preload("res://scripts/ui/model_kit.gd")
const Cemetery := preload("res://scripts/cemetery_kit.gd")
const Rooms := preload("res://scripts/ui/rooms.gd")
const Hell := preload("res://scripts/hell.gd")

const FLOOR := -0.14


static func open(id: String) -> Dictionary:
	match id:
		"home": return _home()
		"weapons": return _weapons()
		"training": return _training()
	return _records()


# --- Alat ---------------------------------------------------------------------

static func _env(fog_begin: float, fog_end: float) -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("230407")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c4745a")
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color("6e1410")
	e.fog_depth_begin = fog_begin
	e.fog_depth_end = fog_end
	return e


static func _made(root: Node3D, env: Environment, target: Node3D = null, cups: Array = []) -> Dictionary:
	return {"root": root, "env": env, "target": target, "cups": cups}


## Gabungkan kumpulan bentuk menjadi satu mesh dan pasang di `root`.
static func _add(root: Node3D, n: Node3D, pos := Vector3.ZERO, ink := true) -> MeshInstance3D:
	return _place(root, Cemetery.finish(n, ink), pos)


static func _place(root: Node3D, mesh: Mesh, pos := Vector3.ZERO, yaw := 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.rotation.y = yaw
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Look.dress(node)
	root.add_child(node)
	return node


## Ambil satu landmark dari arena Neraka sebagai pajangan. `anchor` = letaknya di arena.
static func _landmark(root: Node3D, method: String, anchor: Vector2, pos: Vector3, scale: float, yaw := 0.0) -> void:
	var maker = Hell.new()
	maker.call(method)
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = yaw
	holder.scale = Vector3.ONE * scale
	root.add_child(holder)
	for child in maker.get_children():
		if child is MeshInstance3D:
			# Disalin sebagai mesh biasa: pajangan tidak perlu memudar seperti bangunan arena.
			_place(holder, child.mesh, child.position - Vector3(anchor.x, 0, anchor.y), child.rotation.y)
	maker.free()


static func _floor(root: Node3D, size: Vector2, at: Vector3) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.position = at
	node.material_override = Look.hell_ground()
	root.add_child(node)


static func _sky(root: Node3D) -> void:
	var dome := SphereMesh.new()
	dome.radius = 90.0
	dome.height = 180.0
	dome.radial_segments = 24
	dome.rings = 12
	var sky := Look._shader("night_sky", true)
	sky.set_shader_parameter("hell", 1.0)
	sky.set_shader_parameter("moon_way", Vector3(-0.17, 0.175, -0.97))
	dome.material = sky
	var node := MeshInstance3D.new()
	node.mesh = dome
	root.add_child(node)


## Batu lobby: merah gelap polos (tekstur arena berlumut tampak pucat di cahaya lobby).
static func _rock() -> Material:
	return Kit.mat(Color("47161c"), 0.9)


static func _ash() -> Material:
	return Kit.mat(Color("2a0f1a"), 0.9)


## Lempeng bundar setebal `deep` dari `at` ke arah `way` (Hell._limb terlalu panjang untuk lempeng).
static func _disc(n: Node3D, at: Vector3, way: Vector3, bottom: float, top: float, deep: float, m: Material, sides := 20) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = bottom
	c.top_radius = top
	c.height = deep
	c.radial_segments = sides
	c.rings = 0
	var node := MeshInstance3D.new()
	node.mesh = c
	node.material_override = m
	node.transform = Transform3D(Basis(Quaternion(Vector3.UP, way)), at + way * deep * 0.5)
	n.add_child(node)


static func _crystals(n: Node3D, at: Vector3, s: float, m: Material) -> void:
	Hell._limb(n, at, at + Vector3(0, 0.18, 0) * s, 0.45 * s, 0.3 * s, _rock())
	for k in 5:
		var a := TAU * k / 5.0 + 0.4
		var lean := Vector3(cos(a), 0, sin(a)) * (0.28 if k > 0 else 0.0) * s
		var tall := (1.05 if k == 0 else 0.45 + 0.08 * k) * s
		var base := at + lean * 0.5 + Vector3(0, 0.1 * s, 0)
		var neck := base + lean * 0.8 + Vector3(0, tall * 0.7, 0)
		Hell._limb(n, base, neck, 0.14 * s, 0.12 * s, m if k % 2 == 0 else Hell._obsidian(), 5)
		Hell._limb(n, neck, neck + (neck - base).normalized() * tall * 0.3, 0.12 * s, 0.0, m, 5)


## Obor roh: tulang punggung melingkar menjepit nyala kristal.
static func _torch(root: Node3D, n: Node3D, p: Vector3, s := 1.0) -> void:
	Hell._limb(n, p, p + Vector3(0, 0.14, 0) * s, 0.24 * s, 0.14 * s, _rock())
	var pts := []
	for k in 7:
		var a := k * 0.9
		pts.append(p + Vector3(sin(a) * 0.1, 0.12 + k * 0.18, cos(a) * 0.1 - 0.1) * s)
	Hell._curve(n, pts, 0.07 * s, 0.045 * s, Hell._ivory(), 5)
	var top: Vector3 = p + Vector3(0, 1.55, 0) * s
	for side in [-1.0, 1.0]:
		Hell._curve(n, [pts[6], top + Vector3(side * 0.22, -0.18, 0) * s, top + Vector3(side * 0.24, 0.09, 0) * s, top + Vector3(side * 0.09, 0.28, 0) * s], 0.05 * s, 0.008, Hell._ivory(), 5)
	Hell._gem(n, top, 0.12 * s, 0.42 * s, Hell._fire())
	Hell._gem(n, top, 0.07 * s, 0.26 * s, Hell._gold())
	Rooms._glow(root, top, 1.3 * s, Color(1.0, 0.36, 0.06, 0.55))


static func _skull(n: Node3D, p: Vector3, s: float, yaw: float) -> void:
	var g := Node3D.new()
	g.position = p
	g.rotation.y = yaw
	g.scale = Vector3.ONE * s
	n.add_child(g)
	Hell._orb(g, Vector3(0, 0.17, 0), 0.17, Hell._bone(), Vector3(1.05, 0.95, 1.0), 10, 6)
	Hell._orb(g, Vector3(0, 0.08, 0.09), 0.1, Hell._bone(), Vector3(1.2, 0.7, 0.9))
	for side in [-1.0, 1.0]:
		Hell._orb(g, Vector3(side * 0.07, 0.17, 0.15), 0.045, Hell._wood())
		Hell._curve(g, [Vector3(side * 0.12, 0.27, 0.02), Vector3(side * 0.24, 0.36, 0.0), Vector3(side * 0.27, 0.48, 0.07)], 0.045, 0.005, Hell._blood(), 5)


static func _spires(n: Node3D, x0: float, x1: float, z: float, low: float, high: float, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var x := x0
	while x < x1:
		var p := Vector3(x, FLOOR, z + rng.randf_range(-0.6, 0.6))
		var tall := rng.randf_range(low, high)
		Hell._limb(n, p, p + Vector3(rng.randf_range(-0.3, 0.3), tall, 0), rng.randf_range(0.6, 0.95), 0.05, _rock() if rng.randf() < 0.6 else _ash(), 5)
		x += rng.randf_range(0.9, 1.5)


## Lengkung dua taring raksasa dengan rantai.
static func _fang_arch(n: Node3D, at: Vector3, s: float) -> void:
	for side in [-1.0, 1.0]:
		Hell._curve(n, [at + Vector3(side * 2.3, 0, 0) * s, at + Vector3(side * 2.45, 1.4, 0) * s, at + Vector3(side * 1.7, 2.6, 0) * s, at + Vector3(side * 0.22, 3.05, 0) * s], 0.42 * s, 0.05 * s, Hell._ivory(), 8)
		Hell._limb(n, at + Vector3(side * 2.3, 0, 0.2) * s, at + Vector3(side * 2.8, 1.0, 0.1) * s, 0.4 * s, 0.03, _rock(), 5)
		Hell._chain(n, at + Vector3(side * 2.1, 2.0, 0.1) * s, at + Vector3(side * 0.6, 0.9, -0.4) * s, 0.3, Hell._obsidian())
	Hell._orb(n, at + Vector3(0, 3.1, 0) * s, 0.22 * s, Hell._ruby())


static func _flow(root: Node3D, size: Vector2, at: Vector3, rot := Vector3.ZERO) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = Look.lava()
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.position = at
	node.rotation = rot
	root.add_child(node)


# --- Ruang --------------------------------------------------------------------

static func _home() -> Dictionary:
	var root := Node3D.new()
	_floor(root, Vector2(60, 34), Vector3(0, FLOOR, -6))
	_sky(root)
	_landmark(root, "_claw_portal", Vector2(17.5, 12.0), Vector3(0, FLOOR, -7.2), 0.82)
	_landmark(root, "_titan_skull", Vector2(-17.0, -11.5), Vector3(-8.6, FLOOR, -9.5), 0.8, 0.45)
	_landmark(root, "_soul_tree", Vector2(-17.0, 12.0), Vector3(8.4, FLOOR, -8.6), 0.85, -0.3)
	_landmark(root, "_heart", Vector2(0.0, -1.0), Vector3(14.5, FLOOR, -15.0), 0.9)
	var n := Node3D.new()
	_spires(n, -22.0, -3.6, -15.5, 1.2, 4.2, 5)
	_spires(n, 3.6, 22.0, -15.5, 1.2, 4.2, 9)
	for data in [[-36.0, -36.0, 9.0], [-12.0, -40.0, 6.0], [20.0, -38.0, 11.0], [40.0, -30.0, 7.0]]:
		var p := Vector3(data[0], FLOOR, data[1])
		var h: float = data[2]
		Hell._limb(n, p, p + Vector3(0, h, 0), h * 0.85, h * 0.2, _ash(), 9)
		Hell._orb(n, p + Vector3(0, h, 0), h * 0.19, Hell._fire(), Vector3(1.0, 0.35, 1.0))
	_add(root, n)
	var near := Node3D.new()
	for data in [[-2.35, -2.5, 1.0], [2.35, -2.5, 1.0], [-6.2, -4.6, 1.25], [6.4, -4.8, 1.25]]:
		_torch(root, near, Vector3(data[0], FLOOR, data[1]), data[2])
	_crystals(near, Vector3(-3.7, FLOOR, -1.7), 0.85, Hell._ruby())
	_crystals(near, Vector3(3.9, FLOOR, -1.9), 0.95, Hell._violet())
	_crystals(near, Vector3(-8.0, FLOOR, -3.0), 1.3, Hell._violet())
	_crystals(near, Vector3(8.4, FLOOR, -3.2), 1.2, Hell._ruby())
	for data in [[-1.75, 0.55, 1.1, 0.5], [-2.15, 0.2, 0.8, 0.9], [1.9, 0.4, 0.95, -0.6], [3.0, -0.7, 0.75, -0.3]]:
		_skull(near, Vector3(data[0], FLOOR, data[1]), data[2], data[3])
	# Lingkaran pemanggilan di bawah panggung karakter.
	for ring in [[1.45, 0.028], [1.14, 0.016]]:
		for i in 32:
			var a := TAU * i / 32.0
			var b := TAU * (i + 1) / 32.0
			Hell._limb(near, Vector3(cos(a) * ring[0], FLOOR + 0.02, sin(a) * ring[0]), Vector3(cos(b) * ring[0], FLOOR + 0.02, sin(b) * ring[0]), ring[1], ring[1], Hell._ember(), 4)
	_add(root, near)
	Rooms._motes(root, Vector3(0, 0.4, -4.0), Vector3(11.0, 0.2, 3.5), Color(1.0, 0.45, 0.08, 1.0), 70, 0.45, 0.02)
	return _made(root, _env(10.0, 46.0))


static func _weapons() -> Dictionary:
	var root := Node3D.new()
	_floor(root, Vector2(18, 14), Vector3(0, FLOOR, -1))
	var n := Node3D.new()
	_fang_arch(n, Vector3(0, FLOOR, -3.0), 1.0)
	# Dinding gua: taring batu berlapis dan stalaktit.
	_spires(n, -8.0, 8.0, -4.6, 2.6, 4.8, 21)
	_spires(n, -8.0, -3.0, -3.0, 1.0, 2.2, 33)
	_spires(n, 3.0, 8.0, -3.0, 1.0, 2.2, 34)
	for i in 15:
		var x := -5.6 + i * 0.8
		Hell._limb(n, Vector3(x, 4.3, -3.6), Vector3(x + 0.1, 3.3 - 0.35 * (i % 3), -3.5), 0.3, 0.0, _rock(), 5)
	for side in [-1.0, 1.0]:
		# Pilar tulang belakang.
		for k in 9:
			Hell._orb(n, Vector3(side * 3.15, FLOOR + 0.18 + k * 0.33, -2.3), 0.22 - k * 0.008, Hell._bone(), Vector3(1.2, 0.7, 1.0))
			Hell._limb(n, Vector3(side * 3.3, FLOOR + 0.18 + k * 0.33, -2.3), Vector3(side * 3.65, FLOOR + 0.34 + k * 0.33, -2.3), 0.07, 0.0, Hell._ivory(), 4)
		_torch(root, n, Vector3(side * 2.35, FLOOR, -1.5), 0.95)
		_skull(n, Vector3(side * 1.75, FLOOR, -0.7), 1.3, -side * 0.6)
		_crystals(n, Vector3(side * 3.0, FLOOR, -0.6), 0.75, Hell._violet() if side < 0 else Hell._ruby())
		Hell._chain(n, Vector3(side * 3.15, 3.0, -2.2), Vector3(side * 0.5, 3.5, -3.0), 0.5, Hell._obsidian())
	_add(root, n)
	_flow(root, Vector2(1.5, 3.4), Vector3(-4.6, 1.4, -3.9))
	_flow(root, Vector2(1.5, 3.4), Vector3(4.6, 1.4, -3.9))
	Rooms._motes(root, Vector3(0, 0.3, -1.6), Vector3(3.6, 0.1, 1.2), Color(1.0, 0.42, 0.1, 1.0), 26, 0.35, 0.012)
	var env := Rooms._light(root, Color("b07868"), Color("a05048"), Color("40100c"), Color("ffd0b0"), Color("ff5a1a"))
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("3c0a08")
	env.fog_depth_begin = 6.0
	env.fog_depth_end = 16.0
	return _made(root, env)


## Lorong jurang lahar; sasarannya perisai tulang yang digantung dan bisa digeser.
static func _training() -> Dictionary:
	var root := Node3D.new()
	_floor(root, Vector2(16, 30), Vector3(0, FLOOR, -8))
	_sky(root)
	var n := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	for side in [-1.0, 1.0]:
		var z := 3.0
		while z > -21.0:
			var p := Vector3(side * rng.randf_range(3.1, 3.7), FLOOR, z)
			var tall := rng.randf_range(1.0, 2.8)
			Hell._limb(n, p, p + Vector3(side * rng.randf_range(0.0, 0.6), tall, 0), rng.randf_range(0.6, 0.85), 0.05, _rock() if rng.randf() < 0.6 else _ash(), 5)
			z -= rng.randf_range(0.9, 1.5)
		for k in 4:
			var z2 := -2.0 - k * 5.0
			_torch(root, n, Vector3(side * 2.15, FLOOR, z2), 0.9)
			_skull(n, Vector3(side * 1.9, FLOOR, z2 - 2.2), 1.1, -side * 0.8)
	for k in 3:
		_fang_arch(n, Vector3(0, FLOOR, -5.0 - k * 6.5), 1.12)
	_spires(n, -9.0, 9.0, -22.0, 2.0, 5.5, 88)
	_add(root, n)
	for side in [-1.0, 1.0]:
		_flow(root, Vector2(0.55, 26.0), Vector3(side * 2.6, FLOOR + 0.012, -10.0), Vector3(-PI / 2, 0, 0))
	# Sasaran: perisai tulang berjari-jari duri, bercincin bara, tinggi tengah 1,29 m.
	var t := Node3D.new()
	var mid := Vector3(0, 1.29, 0)
	Hell._limb(t, Vector3(0, 0, -0.08), Vector3(0, 1.0, -0.08), 0.11, 0.07, Hell._wood())
	Hell._limb(t, Vector3(-0.4, 0.04, -0.08), Vector3(0.4, 0.04, -0.08), 0.07, 0.07, Hell._bone())
	for data in [[0.62, -0.06, Hell._gold()], [0.54, -0.04, Hell._bone()], [0.40, -0.02, Kit.mat(Color("ff2a1a"), 0.6, 0.0, "", 0.8)], [0.25, 0.0, Hell._bone()], [0.11, 0.02, Hell._gold()]]:
		_disc(t, mid + Vector3(0, 0, data[1]), Vector3.BACK, data[0], data[0], 0.02, data[2])
	for i in 10:
		var a := TAU * i / 10.0
		var out := Vector3(cos(a), sin(a), 0)
		Hell._limb(t, mid + out * 0.52, mid + out * 0.78 + Vector3(0, 0, -0.03), 0.06, 0.0, Hell._ivory(), 5)
	for side in [-1.0, 1.0]:
		Hell._curve(t, [mid + Vector3(side * 0.2, 0.5, -0.02), mid + Vector3(side * 0.5, 0.82, -0.02), mid + Vector3(side * 0.34, 1.05, -0.02)], 0.08, 0.008, Hell._blood(), 6)
	var target := _add(root, t, Vector3(0, FLOOR, -6.6))
	Rooms._motes(root, Vector3(0, 0.2, -6.0), Vector3(2.6, 0.1, 8.0), Color(1.0, 0.45, 0.08, 1.0), 40, 0.4, 0.014)
	return _made(root, _env(8.0, 30.0), target)


## Aula takhta: singgasana tanduk di belakang, dua piala tengkorak di atas tumpuan.
static func _records() -> Dictionary:
	var root := Node3D.new()
	_floor(root, Vector2(22, 16), Vector3(0, FLOOR, -1))
	_sky(root)
	var n := Node3D.new()
	# Undakan dan singgasana.
	for k in 3:
		_disc(n, Vector3(0, FLOOR + k * 0.18, -3.9), Vector3.UP, 2.3 - k * 0.5, 2.15 - k * 0.5, 0.18, _ash() if k % 2 else _rock(), 10)
	var seat := Vector3(0, FLOOR + 0.54, -4.1)
	Hell._limb(n, seat, seat + Vector3(0, 0.62, 0), 0.6, 0.72, Hell._obsidian(), 6)
	Hell._limb(n, seat + Vector3(0, 0.5, -0.45), seat + Vector3(0, 2.9, -0.65), 0.62, 0.08, Hell._obsidian(), 6)
	Hell._gem(n, seat + Vector3(0, 1.85, -0.05), 0.24, 0.8, Hell._ruby(), 6)
	for side in [-1.0, 1.0]:
		Hell._curve(n, [seat + Vector3(side * 0.4, 1.5, -0.55), seat + Vector3(side * 1.35, 2.0, -0.6), seat + Vector3(side * 1.6, 3.0, -0.5), seat + Vector3(side * 1.05, 3.6, -0.3)], 0.3, 0.02, Hell._bone(), 8)
		for k in 3:
			var base := seat + Vector3(side * (0.45 + k * 0.28), 0.6, -0.5)
			Hell._limb(n, base, base + Vector3(side * 0.25, 1.5 - k * 0.3, -0.1), 0.17, 0.0, Hell._blood(), 5)
		_skull(n, seat + Vector3(side * 0.72, 0.62, 0.15), 1.5, side * 0.3)
		_torch(root, n, Vector3(side * 2.9, FLOOR, -2.6), 1.2)
		_crystals(n, Vector3(side * 4.1, FLOOR, -1.6), 1.0, Hell._violet())
		Hell._chain(n, Vector3(side * 4.6, 3.8, -4.2), Vector3(side * 1.3, 3.2, -4.6), 0.6, Hell._obsidian())
		# Tumpuan piala: ruas tulang.
		var base := Vector3(side * 0.95, FLOOR, 0)
		Hell._limb(n, base, base + Vector3(0, 0.12, 0), 0.34, 0.26, _rock(), 8)
		Hell._limb(n, base + Vector3(0, 0.1, 0), base + Vector3(0, 0.62, 0), 0.15, 0.13, Hell._bone(), 8)
		for k in 3:
			Hell._orb(n, base + Vector3(0, 0.22 + k * 0.16, 0), 0.19, Hell._ivory(), Vector3(1.1, 0.45, 1.1))
		Hell._limb(n, base + Vector3(0, 0.6, 0), base + Vector3(0, 0.74, 0), 0.19, 0.3, Hell._obsidian(), 8)
	_spires(n, -12.0, 12.0, -6.8, 2.2, 5.0, 44)
	_add(root, n)
	_flow(root, Vector2(1.3, 4.0), Vector3(-3.9, 1.7, -5.9))
	_flow(root, Vector2(1.3, 4.0), Vector3(3.9, 1.7, -5.9))
	var cups: Array = []
	for i in 2:
		var c := Node3D.new()
		var gold: Material = Hell._gold() if i == 0 else Hell._spirit()
		Hell._limb(c, Vector3(0, 0, 0), Vector3(0, 0.05, 0), 0.17, 0.14, Hell._obsidian(), 10)
		Hell._limb(c, Vector3(0, 0.04, 0), Vector3(0, 0.22, 0), 0.045, 0.035, Hell._ivory())
		_skull(c, Vector3(0, 0.2, 0), 1.25, 0.0)
		Hell._gem(c, Vector3(0, 0.72, 0), 0.07, 0.24, gold)
		var cup := _add(root, c, Vector3(-0.95 + i * 1.9, FLOOR + 0.74, 0))
		cup.name = "Cup%d" % i
		cups.append(cup)
	Rooms._motes(root, Vector3(0, 0.3, -2.0), Vector3(4.0, 0.1, 2.0), Color(1.0, 0.45, 0.1, 1.0), 30, 0.3, 0.014)
	var env := _env(8.0, 28.0)
	return _made(root, env, null, cups)
