extends RefCounted
## Model pemakaman buatan kode: kapel gotik, mausoleum, kubah makam, nisan,
## pagar besi, pohon mati, lentera. Semua berdiri di y = 0.

const Kit := preload("res://scripts/ui/model_kit.gd")

static var _cache := {}


## Bahan bertekstur (lihat tools/make_textures.py).
static func surface(kind: String) -> Material:
	return Look.surface(kind)


static func iron() -> Material:
	return Kit.mat(Color("5a48a8"), 0.5, 0.8)


static func gold() -> Material:
	return Kit.mat(Color("ffc23d"), 0.35, 0.85)


static func glass() -> Material:
	return Kit.mat(Color("ffb534"), 0.3, 0.0, "", 1.6)


static func flame() -> Material:
	return Kit.mat(Color("ffe07a"), 0.5, 0.0, "", 3.0)


static func _box(n: Node3D, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO, radius := 0.03) -> void:
	if radius > 0.0 and minf(size.x, minf(size.y, size.z)) >= 0.2:
		Kit.node(n, Kit.rbox(size, radius), m, pos, rot)
	else:
		var box := BoxMesh.new()
		box.size = size
		Kit.node(n, box, m, pos, rot)


## Bola hemat segitiga untuk hiasan kecil.
static func _blob(n: Node3D, pos: Vector3, radius: float, m: Material, scale := Vector3.ONE) -> void:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 8
	s.rings = 3
	Kit.node(n, s, m, pos, Vector3.ZERO, scale)


static func _cyl(n: Node3D, r1: float, r2: float, h: float, pos: Vector3, m: Material, sides := 16, rot := Vector3.ZERO) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = r1
	c.top_radius = r2
	c.height = h
	c.radial_segments = sides
	c.rings = 0
	# Batang tipis: tutup ujungnya tidak terlihat.
	c.cap_top = maxf(r1, r2) > 0.05
	c.cap_bottom = false
	Kit.node(n, c, m, pos, rot)


## `ink`: beri garis tinta di sekeliling benda padat.
static func finish(builder: Node3D, ink := true) -> ArrayMesh:
	var mesh := Kit.bake(builder)
	builder.free()
	return Look.outline(mesh) if ink else mesh


static func _paint(hex: String) -> Material:
	return Kit.mat(Color(hex), 0.9)


## Labu ukir bercahaya, menghadap +Z.
static func pumpkin(n: Node3D, pos: Vector3, s: float, yaw: float) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = yaw
	g.scale = Vector3.ONE * s
	n.add_child(g)
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		_blob(g, Vector3(sin(a) * 0.13, 0.2, cos(a) * 0.13), 0.2, _paint("ff8a24" if i % 2 else "f2701c"), Vector3(0.85, 1.0, 0.85))
	_cyl(g, 0.045, 0.03, 0.14, Vector3(0, 0.43, 0), _paint("4fae5c"), 6, Vector3(0.2, 0, 0.25))
	for side in [-1.0, 1.0]:
		_cyl(g, 0.055, 0.0, 0.09, Vector3(side * 0.085, 0.265, 0.292), flame(), 3, Vector3(-0.1, 0, 0))
	for i in 5:
		_box(g, Vector3(0.05, 0.045 if i % 2 else 0.075, 0.03), Vector3((i - 2) * 0.05, 0.14 + absf(i - 2) * 0.016, 0.312 - absf(i - 2) * 0.012), flame(), Vector3.ZERO, 0.0)


## Jendela lengkung lancip; bidangnya menghadap +Z.
static func _arch(n: Node3D, pos: Vector3, w: float, h: float, yaw: float) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = yaw
	n.add_child(holder)
	for data in [[w + 0.22, h + 0.2, 0.08, surface("marble"), 0.0], [w, h, 0.04, glass(), 0.05]]:
		var hw: float = data[0] / 2.0
		var hh: float = data[1]
		var points := [Vector2(-hw, 0), Vector2(hw, 0), Vector2(hw, hh * 0.66), Vector2(hw * 0.6, hh * 0.87), Vector2(0, hh), Vector2(-hw * 0.6, hh * 0.87), Vector2(-hw, hh * 0.66)]
		var turn := Node3D.new()
		turn.rotation.y = PI / 2
		turn.position.z = data[4]
		holder.add_child(turn)
		Kit.node(turn, Kit.profile(points, data[2], 0.01), data[3])
	_box(holder, Vector3(0.035, h * 0.92, 0.03), Vector3(0, h * 0.46, 0.08), iron())
	for i in 3:
		_box(holder, Vector3(w, 0.03, 0.03), Vector3(0, h * (0.18 + i * 0.22), 0.08), iron())
	_box(holder, Vector3(w + 0.34, 0.09, 0.18), Vector3(0, -0.04, 0.03), surface("marble"))


static func cross(n: Node3D, pos: Vector3, s: float, m: Material) -> void:
	_box(n, Vector3(0.12, 0.8, 0.1) * s, pos + Vector3(0, 0.4 * s, 0), m)
	_box(n, Vector3(0.46, 0.12, 0.1) * s, pos + Vector3(0, 0.56 * s, 0), m)


static func _roof(n: Node3D, length: float, depth: float, base: float, rise: float) -> void:
	var half := depth / 2.0
	Kit.node(n, Kit.profile([Vector2(-half, base), Vector2(half, base), Vector2(0, base + rise)], length - 0.3, 0.02), surface("brick"))
	var slope := atan2(rise, half)
	var run := Vector2(half, rise).length() + 0.25
	for side in [-1.0, 1.0]:
		_box(n, Vector3(length + 0.25, 0.12, run), Vector3(0, base + rise / 2.0 + 0.07, side * half / 2.0 + side * 0.06), surface("slate"), Vector3(side * slope, 0, 0), 0.0)
	_box(n, Vector3(length + 0.35, 0.14, 0.2), Vector3(0, base + rise + 0.1, 0), surface("stone_dark"))


## Kapel gotik 9.6 x 6.0 m.
static func chapel() -> ArrayMesh:
	var n := Node3D.new()
	var wall := surface("brick")
	var trim := surface("stone")
	_box(n, Vector3(9.6, 0.35, 6.0), Vector3(0, 0.175, 0), surface("stone_dark"), Vector3.ZERO, 0.06)
	_box(n, Vector3(8.8, 2.5, 5.2), Vector3(0, 1.55, 0), wall, Vector3.ZERO, 0.05)
	_box(n, Vector3(9.1, 0.2, 5.5), Vector3(0, 2.86, 0), trim, Vector3.ZERO, 0.04)
	_roof(n, 8.9, 5.5, 2.95, 1.55)
	for side in [-1.0, 1.0]:
		# Penopang dan jendela sisi panjang.
		for x in [-4.3, -2.15, 0.0, 2.15, 4.3]:
			_box(n, Vector3(0.36, 2.2, 0.4), Vector3(x, 1.4, side * 2.75), trim)
			_box(n, Vector3(0.42, 0.14, 0.52), Vector3(x, 2.54, side * 2.75), surface("stone_dark"), Vector3(side * 0.5, 0, 0))
			_cyl(n, 0.13, 0.0, 0.55, Vector3(x, 3.2, side * 2.72), trim, 6)
		for x in [-3.22, -1.08, 1.08, 3.22]:
			_arch(n, Vector3(x, 0.95, side * 2.62), 0.62, 1.45, 0.0 if side > 0 else PI)
		# Ujung: pintu dan jendela bundar.
		_arch(n, Vector3(side * 4.42, 0.35, -1.6), 0.5, 1.5, side * PI / 2)
		_arch(n, Vector3(side * 4.42, 0.35, 1.6), 0.5, 1.5, side * PI / 2)
		var door := Node3D.new()
		door.position = Vector3(side * 4.43, 0.35, 0)
		door.rotation.y = PI / 2
		n.add_child(door)
		var points := [Vector2(-0.7, 0), Vector2(0.7, 0), Vector2(0.7, 1.45), Vector2(0.4, 1.95), Vector2(0, 2.15), Vector2(-0.4, 1.95), Vector2(-0.7, 1.45)]
		Kit.node(door, Kit.profile(points, 0.1, 0.02), Kit.mat(Color("c4633a"), 0.7, 0.0, "wood"))
		for i in 2:
			_box(n, Vector3(0.14, 0.07, 1.3), Vector3(side * 4.46, 0.75 + i * 0.75, 0), iron())
		Kit.rod(n, 0.42, 0.1, Vector3(side * 4.36, 3.45, 0), trim, Vector3(0, 0, PI / 2), 24)
		Kit.rod(n, 0.3, 0.12, Vector3(side * 4.38, 3.45, 0), glass(), Vector3(0, 0, PI / 2), 24)
		for i in 4:
			_box(n, Vector3(0.13, 0.62, 0.035), Vector3(side * 4.4, 3.45, 0), trim, Vector3(i * PI / 4, 0, 0), 0.0)
		_box(n, Vector3(0.6, 0.18, 1.9), Vector3(side * 4.55, 0.09, 0), trim)
	# Menara lonceng.
	var tx := -2.9
	_box(n, Vector3(1.7, 2.3, 1.7), Vector3(tx, 3.9, 0), wall, Vector3.ZERO, 0.05)
	_box(n, Vector3(1.95, 0.16, 1.95), Vector3(tx, 5.1, 0), trim)
	for side in [-1.0, 1.0]:
		_arch(n, Vector3(tx, 4.2, side * 0.87), 0.42, 0.75, 0.0 if side > 0 else PI)
		_arch(n, Vector3(tx + side * 0.87, 4.2, 0), 0.42, 0.75, side * PI / 2)
	_cyl(n, 1.35, 0.0, 2.0, Vector3(tx, 6.15, 0), surface("slate"), 4, Vector3(0, PI / 4, 0))
	cross(n, Vector3(tx, 7.05, 0), 0.9, gold())
	cross(n, Vector3(4.3, 4.55, 0), 0.8, trim)
	return finish(n)


## Mausoleum keluarga, lebar 4.2 m, panjang 8.4 m, pintu di sisi +Z.
static func mausoleum(variant: int) -> ArrayMesh:
	var key := "maus%d" % variant
	if _cache.has(key):
		return _cache[key]
	var n := Node3D.new()
	var wall := surface("brick" if variant % 2 else "stone")
	var trim := surface("marble")
	_box(n, Vector3(4.2, 0.22, 8.4), Vector3(0, 0.11, 0), surface("stone_dark"), Vector3.ZERO, 0.05)
	_box(n, Vector3(3.8, 0.2, 8.0), Vector3(0, 0.32, 0), surface("stone"), Vector3.ZERO, 0.05)
	_box(n, Vector3(3.4, 2.3, 6.4), Vector3(0, 1.55, -0.6), wall, Vector3.ZERO, 0.06)
	for y in [0.56, 2.62]:
		_box(n, Vector3(3.56, 0.14, 6.56), Vector3(0, y, -0.6), trim)
	# Serambi bertiang.
	for x in [-1.55, -0.62, 0.62, 1.55]:
		_box(n, Vector3(0.42, 0.14, 0.42), Vector3(x, 0.48, 3.35), trim)
		_cyl(n, 0.155, 0.125, 2.0, Vector3(x, 1.53, 3.35), trim, 18)
		for i in 8:
			var a := TAU * i / 8.0
			_cyl(n, 0.022, 0.018, 1.9, Vector3(x + cos(a) * 0.14, 1.53, 3.35 + sin(a) * 0.14), trim, 5)
		_box(n, Vector3(0.4, 0.14, 0.4), Vector3(x, 2.6, 3.35), trim)
	_box(n, Vector3(3.9, 0.3, 7.5), Vector3(0, 2.84, -0.1), trim, Vector3.ZERO, 0.05)
	for i in 15:
		_box(n, Vector3(0.12, 0.1, 0.1), Vector3(-1.75 + i * 0.25, 2.72, 3.68), trim, Vector3.ZERO, 0.0)
	var turn := Node3D.new()
	turn.rotation.y = PI / 2
	turn.position.z = -0.1
	n.add_child(turn)
	Kit.node(turn, Kit.profile([Vector2(-2.0, 2.99), Vector2(2.0, 2.99), Vector2(0, 3.85)], 7.4, 0.03), surface("slate"))
	for z in [3.63, -3.83]:
		var face := Node3D.new()
		face.rotation.y = PI / 2
		face.position.z = z
		n.add_child(face)
		Kit.node(face, Kit.profile([Vector2(-1.8, 3.03), Vector2(1.8, 3.03), Vector2(0, 3.76)], 0.14, 0.02), trim)
	cross(n, Vector3(0, 3.78, 3.55), 0.85, surface("stone"))
	# Pintu besi dan jendela.
	_box(n, Vector3(1.3, 1.95, 0.08), Vector3(0, 1.4, 2.62), trim)
	_box(n, Vector3(1.04, 1.78, 0.08), Vector3(0, 1.32, 2.66), Kit.mat(Color("2a1c50"), 0.6, 0.6))
	for i in 7:
		_box(n, Vector3(0.03, 1.7, 0.03), Vector3(-0.45 + i * 0.15, 1.32, 2.72), iron())
	_box(n, Vector3(1.0, 0.05, 0.04), Vector3(0, 1.5, 2.73), gold())
	_box(n, Vector3(1.5, 0.28, 0.05), Vector3(0, 2.44, 2.64), Kit.mat(Color("ffc23d"), 0.8))
	for side in [-1.0, 1.0]:
		for z in [-2.4, -0.4, 1.4]:
			_arch(n, Vector3(side * 1.72, 1.05, z), 0.4, 1.0, side * PI / 2)
		# Guci dan lentera di tangga.
		_cyl(n, 0.08, 0.2, 0.3, Vector3(side * 1.8, 0.57, 3.9), surface("stone_dark"), 14)
		Kit.ball(n, Vector3(side * 1.8, 0.82, 3.9), 0.16, surface("stone_dark"))
		_box(n, Vector3(0.14, 0.24, 0.14), Vector3(side * 0.88, 1.75, 2.75), glass())
		_box(n, Vector3(0.2, 0.05, 0.2), Vector3(side * 0.88, 1.9, 2.75), iron())
	_box(n, Vector3(1.8, 0.12, 0.5), Vector3(0, 0.06, 4.0), surface("stone"))
	_cache[key] = finish(n)
	return _cache[key]


static func _angel(n: Node3D, base: Vector3, m: Material) -> void:
	Kit.node(n, Kit.loft([[0.0, 0.26, 0.22, 0.0], [0.3, 0.2, 0.17, 0.0], [0.62, 0.12, 0.1, 0.0], [0.82, 0.15, 0.11, 0.0], [0.95, 0.08, 0.07, 0.0]]), m, base)
	Kit.ball(n, base + Vector3(0, 1.06, 0.02), 0.1, m)
	for side in [-1.0, 1.0]:
		Kit.limb(n, base + Vector3(side * 0.13, 0.85, 0), base + Vector3(side * 0.04, 0.66, 0.17), 0.045, 0.03, m)
		var wing := Node3D.new()
		wing.position = base + Vector3(side * 0.08, 0.6, -0.12)
		wing.rotation = Vector3(0, side * (PI / 2 - 0.45), 0)
		n.add_child(wing)
		Kit.node(wing, Kit.profile([Vector2(0, 0), Vector2(side * -0.2, 0.55), Vector2(side * -0.62, 0.8), Vector2(side * -0.5, 0.35), Vector2(side * -0.38, 0.05), Vector2(side * -0.2, -0.2)], 0.045, 0.012), m)


## Kubah makam bundar berjari-jari 2.4 m dengan patung malaikat.
static func rotunda() -> ArrayMesh:
	if _cache.has("rotunda"):
		return _cache["rotunda"]
	Kit.coarse = true
	var n := Node3D.new()
	var stone := surface("stone")
	var marble := surface("marble")
	_cyl(n, 2.4, 2.4, 0.22, Vector3(0, 0.11, 0), surface("stone_dark"), 32)
	_cyl(n, 2.22, 2.22, 0.2, Vector3(0, 0.32, 0), stone, 32)
	_cyl(n, 1.45, 1.45, 2.2, Vector3(0, 1.52, 0), surface("brick"), 24)
	for i in 10:
		var a := TAU * i / 10.0
		var p := Vector3(sin(a) * 1.98, 0, cos(a) * 1.98)
		_cyl(n, 0.19, 0.19, 0.12, p + Vector3(0, 0.48, 0), marble, 14)
		_cyl(n, 0.14, 0.11, 2.0, p + Vector3(0, 1.5, 0), marble, 14)
		_cyl(n, 0.12, 0.19, 0.16, p + Vector3(0, 2.56, 0), marble, 14)
		if i % 2 == 0:
			var b := a + TAU / 20.0
			_arch(n, Vector3(sin(b) * 1.43, 0.75, cos(b) * 1.43), 0.36, 1.15, b)
	_cyl(n, 2.25, 2.25, 0.28, Vector3(0, 2.76, 0), marble, 32)
	_cyl(n, 2.36, 2.36, 0.1, Vector3(0, 2.93, 0), stone, 32)
	Kit.node(n, Kit.loft([[2.96, 1.95, 1.95, 0.0], [3.35, 1.82, 1.82, 0.0], [3.75, 1.45, 1.45, 0.0], [4.05, 0.92, 0.92, 0.0], [4.22, 0.3, 0.3, 0.0]], 28), surface("slate"))
	for i in 8:
		var a := TAU * i / 8.0
		Kit.limb(n, Vector3(sin(a) * 1.97, 2.98, cos(a) * 1.97), Vector3(sin(a) * 1.47, 3.76, cos(a) * 1.47), 0.04, 0.04, stone)
		Kit.limb(n, Vector3(sin(a) * 1.47, 3.76, cos(a) * 1.47), Vector3(sin(a) * 0.3, 4.23, cos(a) * 0.3), 0.04, 0.03, stone)
	_cyl(n, 0.34, 0.28, 0.3, Vector3(0, 4.35, 0), marble, 16)
	_angel(n, Vector3(0, 4.5, 0), marble)
	_cache["rotunda"] = finish(n)
	Kit.coarse = false
	return _cache["rotunda"]


## Nisan tunggal, menghadap +Z. Ditambahkan ke builder agar bisa digabung.
static func headstone(n: Node3D, pos: Vector3, style: int, yaw: float, tilt: float) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation = Vector3(tilt * 0.6, yaw, tilt)
	n.add_child(h)
	var stone := surface("stone" if style % 3 else "stone_dark")
	var carve := Kit.mat(Color("5a4aa0"), 0.95)
	match style % 5:
		0, 1:
			# Kepala bulat atau lancip.
			var top := 0.98 if style % 5 == 0 else 1.1
			var turn := Node3D.new()
			turn.rotation.y = PI / 2
			h.add_child(turn)
			var shape := [Vector2(-0.34, 0.1), Vector2(0.34, 0.1), Vector2(0.34, 0.72), Vector2(0.24, 0.9), Vector2(0, top), Vector2(-0.24, 0.9), Vector2(-0.34, 0.72)]
			Kit.node(turn, Kit.profile(shape, 0.15, 0.025), stone)
			_box(h, Vector3(0.82, 0.14, 0.28), Vector3(0, 0.07, 0), surface("stone_dark"))
			cross(h, Vector3(0, 0.56, 0.08), 0.36, carve)
			for i in 3:
				_box(h, Vector3(0.42 - i * 0.07, 0.028, 0.012), Vector3(0, 0.46 - i * 0.09, 0.078), carve, Vector3.ZERO, 0.0)
		2:
			# Salib batu.
			_box(h, Vector3(0.55, 0.16, 0.4), Vector3(0, 0.08, 0), surface("stone_dark"))
			_box(h, Vector3(0.38, 0.14, 0.28), Vector3(0, 0.22, 0), stone)
			cross(h, Vector3(0, 0.28, 0), 1.15, stone)
		3:
			# Salib Celtic.
			_box(h, Vector3(0.5, 0.18, 0.36), Vector3(0, 0.09, 0), surface("stone_dark"))
			cross(h, Vector3(0, 0.16, 0), 1.2, stone)
			var ring := TorusMesh.new()
			ring.inner_radius = 0.15
			ring.outer_radius = 0.22
			ring.rings = 16
			ring.ring_segments = 6
			Kit.node(h, ring, stone, Vector3(0, 0.83, 0), Vector3(PI / 2, 0, 0), Vector3(1, 0.6, 1))
		4:
			# Obelisk kecil.
			_box(h, Vector3(0.6, 0.3, 0.6), Vector3(0, 0.15, 0), surface("stone_dark"))
			_cyl(h, 0.27, 0.16, 0.9, Vector3(0, 0.75, 0), stone, 4, Vector3(0, PI / 4, 0))
			_cyl(h, 0.18, 0.0, 0.22, Vector3(0, 1.31, 0), stone, 4, Vector3(0, PI / 4, 0))


## Gundukan atau lempeng kubur di depan nisan (bisa dilangkahi).
static func grave(n: Node3D, pos: Vector3, style: int, yaw: float) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = yaw
	n.add_child(g)
	if style % 3 == 0:
		_box(g, Vector3(0.86, 0.08, 1.7), Vector3(0, 0.04, 1.05), surface("stone_dark"), Vector3.ZERO, 0.03)
		_box(g, Vector3(0.68, 0.06, 1.5), Vector3(0, 0.1, 1.05), surface("marble" if style % 2 else "stone"), Vector3.ZERO, 0.025)
		cross(g, Vector3.ZERO, 0.001, iron())
		_box(g, Vector3(0.07, 0.012, 0.6), Vector3(0, 0.137, 0.95), surface("stone_dark"), Vector3.ZERO, 0.0)
		_box(g, Vector3(0.34, 0.012, 0.07), Vector3(0, 0.138, 0.82), surface("stone_dark"), Vector3.ZERO, 0.0)
	else:
		_blob(g, Vector3(0, 0.0, 1.05), 0.5, surface("soil"), Vector3(0.78, 0.2, 1.6))
		for side in [-0.47, 0.47]:
			_box(g, Vector3(0.1, 0.1, 1.7), Vector3(side, 0.04, 1.05), surface("stone"))
		if style % 4 == 1:
			# Bunga layu.
			for i in 5:
				var p := Vector3(-0.14 + i * 0.07, 0.14, 0.45 + (i % 2) * 0.09)
				_blob(g, p, 0.05, Kit.mat([Color("ff4f7d"), Color("fff0c8"), Color("b06bff")][i % 3], 0.9))
				_box(g, Vector3(0.012, 0.012, 0.16), p + Vector3(0, -0.02, 0.08), Kit.mat(Color("3bab6a"), 0.9))


static func candles(n: Node3D, pos: Vector3, count: int) -> void:
	for i in count:
		var p := pos + Vector3(cos(i * 2.4) * 0.11 * (i % 3), 0, sin(i * 2.4) * 0.11 * (i % 3))
		var tall := 0.1 + 0.05 * (i % 3)
		_cyl(n, 0.032, 0.03, tall, p + Vector3(0, tall / 2.0, 0), Kit.mat(Color("fff0d0"), 0.7), 8)
		_cyl(n, 0.02, 0.0, 0.07, p + Vector3(0, tall + 0.035, 0), flame(), 5)


static func fence_bar(n: Node3D, a: Vector3, b: Vector3, thick: float) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(thick, a.distance_to(b) + thick * 0.5, thick)
	var node := MeshInstance3D.new()
	node.mesh = box
	node.material_override = iron()
	node.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5)
	n.add_child(node)


## Pagar besi tempa sepanjang sumbu X lokal.
static func fence(n: Node3D, from: Vector3, to: Vector3, base: float, height: float) -> void:
	var dir := to - from
	var length := dir.length()
	var holder := Node3D.new()
	holder.position = (from + to) / 2.0
	holder.rotation.y = atan2(-dir.z, dir.x)
	n.add_child(holder)
	for y in [base + 0.12, base + height - 0.18]:
		_box(holder, Vector3(length, 0.05, 0.05), Vector3(0, y, 0), iron(), Vector3.ZERO, 0.0)
	var count := int(length / 0.24)
	for i in count + 1:
		var x := -length / 2.0 + i * length / maxf(1.0, count)
		_cyl(holder, 0.018, 0.018, height, Vector3(x, base + height / 2.0, 0), iron(), 5)
		_cyl(holder, 0.038, 0.0, 0.12, Vector3(x, base + height + 0.05, 0), iron(), 4)


static func pillar(n: Node3D, pos: Vector3, height: float) -> void:
	_box(n, Vector3(0.66, 0.2, 0.66), pos + Vector3(0, 0.1, 0), surface("stone_dark"))
	_box(n, Vector3(0.52, height, 0.52), pos + Vector3(0, height / 2.0, 0), surface("brick"))
	_box(n, Vector3(0.68, 0.14, 0.68), pos + Vector3(0, height + 0.06, 0), surface("stone"))
	_blob(n, pos + Vector3(0, height + 0.3, 0), 0.18, surface("stone"))


static func _stick(n: Node3D, a: Vector3, b: Vector3, r1: float, r2: float) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = r1
	c.top_radius = r2
	c.height = a.distance_to(b)
	c.radial_segments = 6
	c.rings = 0
	c.cap_bottom = false
	var node := MeshInstance3D.new()
	node.mesh = c
	node.material_override = surface("bark")
	node.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5)
	n.add_child(node)


static func _branch(n: Node3D, rng: RandomNumberGenerator, from: Vector3, dir: Vector3, length: float, radius: float, depth: int) -> void:
	var mid := from + dir * length * 0.5 + Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.05, 0.1), rng.randf_range(-0.12, 0.12)) * length
	var end := from + dir * length
	_stick(n, from, mid, radius, radius * 0.78)
	_stick(n, mid, end, radius * 0.78, radius * 0.55)
	if depth <= 0:
		return
	for i in 3 if depth > 1 else 2:
		var side := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.0, 0.9), rng.randf_range(-1, 1))
		var next := (dir * 0.7 + side.normalized()).normalized()
		_branch(n, rng, mid.lerp(end, rng.randf_range(0.2, 1.0)), next, length * rng.randf_range(0.55, 0.75), radius * 0.5, depth - 1)


## Pohon bengkok dengan akar. `leafy`: bertajuk gumpalan daun merah muda atau ungu.
static func dead_tree(variant: int, leafy := false) -> ArrayMesh:
	var key := "tree%d%s" % [variant, leafy]
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + variant * 17
	var n := Node3D.new()
	_branch(n, rng, Vector3.ZERO, Vector3(rng.randf_range(-0.15, 0.15), 1, rng.randf_range(-0.15, 0.15)).normalized(), 2.6, 0.36, 2 if leafy else 3)
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf()
		_stick(n, Vector3(0, 0.3, 0), Vector3(cos(a) * 0.75, 0.0, sin(a) * 0.75), 0.17, 0.05)
	if leafy:
		var tone: Array = [["c93a8c", "f0609f", "ff93b5"], ["6a3cc9", "9558e6", "c188ff"], ["d8483f", "ff7a4a", "ffb35c"]][variant % 3]
		for i in 13:
			var a := i * 2.4
			var r := 0.35 + 1.25 * sqrt(float(i % 7) / 7.0)
			var high := 2.7 + (i % 5) * 0.34 - r * 0.28
			var puff := SphereMesh.new()
			puff.radius = rng.randf_range(0.62, 0.95)
			puff.height = puff.radius * 1.7
			puff.radial_segments = 10
			puff.rings = 5
			Kit.node(n, puff, _paint(tone[clampi(int((high - 2.4) / 0.6), 0, 2)]), Vector3(cos(a) * r, high, sin(a) * r))
	_cache[key] = finish(n)
	return _cache[key]


static func lantern_post(n: Node3D, pos: Vector3, yaw: float) -> void:
	var p := Node3D.new()
	p.position = pos
	p.rotation.y = yaw
	n.add_child(p)
	_cyl(p, 0.16, 0.1, 0.3, Vector3(0, 0.15, 0), iron(), 10)
	_cyl(p, 0.055, 0.04, 2.3, Vector3(0, 1.4, 0), iron(), 8)
	Kit.limb(p, Vector3(0, 2.45, 0), Vector3(0.42, 2.55, 0), 0.025, 0.02, iron())
	_box(p, Vector3(0.2, 0.28, 0.2), Vector3(0.42, 2.34, 0), glass())
	for x in [-0.105, 0.105]:
		for z in [-0.105, 0.105]:
			_box(p, Vector3(0.025, 0.3, 0.025), Vector3(0.42 + x, 2.34, z), iron(), Vector3.ZERO, 0.0)
	_cyl(p, 0.19, 0.02, 0.14, Vector3(0.42, 2.56, 0), iron(), 4, Vector3(0, PI / 4, 0))


static func skull(n: Node3D, pos: Vector3, s: float, yaw: float) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = yaw
	g.scale = Vector3.ONE * s
	n.add_child(g)
	var bone := _paint("e8d9b4")
	_blob(g, Vector3(0, 0.13, 0), 0.12, bone, Vector3(1.0, 0.95, 1.05))
	_box(g, Vector3(0.11, 0.06, 0.09), Vector3(0, 0.035, 0.05), bone, Vector3.ZERO, 0.0)
	for side in [-1.0, 1.0]:
		_blob(g, Vector3(side * 0.045, 0.13, 0.108), 0.028, iron())


static func bone(n: Node3D, a: Vector3, b: Vector3) -> void:
	Kit.limb(n, a, b, 0.022, 0.022, _paint("e8d9b4"))
	for p in [a, b]:
		_blob(n, p, 0.04, _paint("e8d9b4"))


## Patung malaikat di atas tumpuan batu, dengan lilin di kakinya.
static func statue(n: Node3D, pos: Vector3, yaw: float) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = yaw
	n.add_child(g)
	_box(g, Vector3(0.9, 0.2, 0.9), Vector3(0, 0.1, 0), surface("stone_dark"))
	_box(g, Vector3(0.62, 0.85, 0.62), Vector3(0, 0.6, 0), surface("stone"))
	_box(g, Vector3(0.78, 0.14, 0.78), Vector3(0, 1.09, 0), surface("marble"))
	cross(g, Vector3(0, 0.34, 0.33), 0.55, surface("stone_dark"))
	Kit.coarse = true
	_angel(g, Vector3(0, 1.16, 0), surface("marble"))
	Kit.coarse = false


## Nisan sederhana untuk kejauhan: satu bahan, puluhan segitiga saja.
static func far_stone(n: Node3D, pos: Vector3, style: int, yaw: float, tilt: float) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation = Vector3(tilt * 0.6, yaw, tilt)
	n.add_child(h)
	var stone := surface("stone")
	_box(h, Vector3(0.78, 0.14, 0.3), Vector3(0, 0.07, 0), stone, Vector3.ZERO, 0.0)
	match style:
		0:
			cross(h, Vector3(0, 0.1, 0), 1.2, stone)
		1:
			_box(h, Vector3(0.6, 0.72, 0.16), Vector3(0, 0.48, 0), stone, Vector3.ZERO, 0.0)
			_box(h, Vector3(0.42, 0.42, 0.155), Vector3(0, 0.83, 0), stone, Vector3(0, 0, PI / 4), 0.0)
		2:
			_cyl(h, 0.27, 0.14, 1.15, Vector3(0, 0.66, 0), stone, 4, Vector3(0, PI / 4, 0))
			_cyl(h, 0.19, 0.0, 0.24, Vector3(0, 1.35, 0), stone, 4, Vector3(0, PI / 4, 0))


## Kubur terbongkar tempat zombie bangkit: liang gelap, tepi batu pecah, gundukan tanah,
## papan peti patah, dan nisan retak di kepalanya (z = -1.2). Titik bangkit ada di `pos`.
static func open_grave(n: Node3D, pos: Vector3, rng: RandomNumberGenerator, style: int) -> void:
	var g := Node3D.new()
	g.position = pos
	n.add_child(g)
	_box(g, Vector3(1.0, 0.024, 1.8), Vector3(0, 0.012, 0), _paint("1c0f2e"), Vector3.ZERO, 0.0)
	_box(g, Vector3(0.66, 0.028, 1.4), Vector3(0, 0.014, 0.05), _paint("1c0f2e"), Vector3.ZERO, 0.0)
	# Tepi batu yang pecah.
	for side in [-1.0, 1.0]:
		var z := -0.9
		while z < 0.85:
			var long := rng.randf_range(0.28, 0.5)
			_box(g, Vector3(rng.randf_range(0.11, 0.18), rng.randf_range(0.07, 0.14), long - 0.04), Vector3(side * rng.randf_range(0.55, 0.62), 0.045, z + long / 2.0),
				surface("stone_dark"), Vector3(0, rng.randf_range(-0.25, 0.25), side * rng.randf_range(0.0, 0.3)), 0.0)
			z += long
	# Gundukan dan bongkah tanah galian.
	for side in [-1.0, 1.0]:
		_blob(g, Vector3(side * 0.82, -0.02, rng.randf_range(-0.3, 0.4)), 0.34, surface("soil"), Vector3(0.75, 0.55, rng.randf_range(1.4, 2.0)))
	for i in 9:
		var a := TAU * i / 9.0 + rng.randf()
		var at := Vector3(cos(a) * rng.randf_range(0.6, 1.05), 0.03, sin(a) * rng.randf_range(0.95, 1.35))
		_blob(g, at, rng.randf_range(0.05, 0.11), surface("soil"), Vector3(1.0, 0.7, 1.0))
	# Papan peti yang patah, mencuat dari liang.
	var wood := Kit.mat(Color("b5582f"), 0.85, 0.0, "wood")
	_box(g, Vector3(0.2, 0.05, 0.75), Vector3(-0.34, 0.1, 0.55), wood, Vector3(0.32, rng.randf_range(0.1, 0.4), 0.1), 0.0)
	_box(g, Vector3(0.16, 0.05, 0.55), Vector3(0.36, 0.09, 0.62), wood, Vector3(0.2, rng.randf_range(-0.5, -0.1), -0.2), 0.0)
	headstone(g, Vector3(0, 0, -1.2), style, rng.randf_range(-0.14, 0.14), rng.randf_range(0.06, 0.15) * (1.0 if style % 2 else -1.0))
	# Retakan menjalar ke tanah sekitar.
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf_range(-0.3, 0.3)
		var from := Vector3(cos(a) * 0.66, 0.012, sin(a) * 1.02)
		var mid := from + Vector3(cos(a + 0.5), 0, sin(a + 0.5)) * 0.24
		for part in [[from, mid, 0.04], [mid, mid + Vector3(cos(a - 0.3), 0, sin(a - 0.3)) * 0.24, 0.022]]:
			var dir: Vector3 = part[1] - part[0]
			_box(g, Vector3(dir.length(), 0.012, part[2]), (part[0] + part[1]) / 2.0, _paint("1c0f2e"), Vector3(0, atan2(-dir.z, dir.x), 0), 0.0)
	match style % 4:
		0:
			skull(g, Vector3(0.86, 0.14, -0.5), 1.0, rng.randf_range(-1.0, 1.0))
		1:
			# Sekop tertancap di gundukan.
			Kit.limb(g, Vector3(-0.86, 0.14, 0.3), Vector3(-1.0, 1.0, 0.45), 0.028, 0.028, wood)
			_box(g, Vector3(0.22, 0.26, 0.04), Vector3(-0.84, 0.16, 0.28), surface("stone_dark"), Vector3(0.18, 0, 0.16), 0.0)
			_box(g, Vector3(0.22, 0.05, 0.05), Vector3(-1.0, 1.01, 0.45), wood, Vector3.ZERO, 0.0)
		2:
			bone(g, Vector3(0.7, 0.06, 0.75), Vector3(1.0, 0.06, 0.5))
			bone(g, Vector3(0.75, 0.07, 0.5), Vector3(0.95, 0.05, 0.8))
		3:
			bone(g, Vector3(-0.75, 0.06, -0.7), Vector3(-0.95, 0.06, -0.4))


## Gerbang besi terkunci selebar 5.4 m pada bukaan tembok; +Z menghadap ke dalam arena.
static func locked_gate(n: Node3D) -> void:
	for x in [-2.95, 2.95]:
		pillar(n, Vector3(x, 0, 0), 2.8)
		_box(n, Vector3(0.2, 0.28, 0.2), Vector3(x, 2.2, 0.36), glass())
		_box(n, Vector3(0.28, 0.06, 0.28), Vector3(x, 2.38, 0.36), iron(), Vector3.ZERO, 0.0)
	_box(n, Vector3(5.4, 0.16, 0.5), Vector3(0, 0.08, 0), surface("stone_dark"))
	fence(n, Vector3(-2.7, 0, 0), Vector3(2.7, 0, 0), 0.1, 2.3)
	for i in 12:
		var a := PI - PI * i / 12.0
		var b := PI - PI * (i + 1) / 12.0
		for lift in [3.0, 3.35]:
			fence_bar(n, Vector3(cos(a) * 2.7, lift + sin(a) * 0.9, 0), Vector3(cos(b) * 2.7, lift + sin(b) * 0.9, 0), 0.08)
		fence_bar(n, Vector3(cos(a) * 2.7, 3.0 + sin(a) * 0.9, 0), Vector3(cos(a) * 2.7, 3.35 + sin(a) * 0.9, 0), 0.04)
	cross(n, Vector3(0, 4.25, 0), 0.8, iron())
	skull(n, Vector3(0, 3.55, 0.08), 2.2, 0.0)
	# Rantai dan gembok.
	for i in 9:
		var t := (i - 4) / 4.0
		var ring := TorusMesh.new()
		ring.inner_radius = 0.05
		ring.outer_radius = 0.085
		ring.rings = 8
		ring.ring_segments = 4
		Kit.node(n, ring, iron(), Vector3(t * 0.62, 1.12 - (1.0 - t * t) * 0.2, 0.09), Vector3(PI / 2 if i % 2 else 0.35, 0, t * -0.6))
	_box(n, Vector3(0.22, 0.24, 0.1), Vector3(0, 0.76, 0.12), surface("stone"))
	_box(n, Vector3(0.05, 0.09, 0.02), Vector3(0, 0.74, 0.18), iron(), Vector3.ZERO, 0.0)
