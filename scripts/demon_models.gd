extends RefCounted
## Model iblis buatan kode: imp, anjing neraka, ksatria neraka, raja iblis.
## Menghadap -Z. Tiap bagian dipanggang sekali per jenis dan dipakai bersama.

const Kit := preload("res://scripts/ui/model_kit.gd")


# Satu material untuk badan dan satu untuk bara: draw call tiap iblis tetap sedikit.
static func _skin(color: Color) -> StandardMaterial3D:
	return Kit.mat(color, 0.6)


static func _iron(color: Color) -> StandardMaterial3D:
	return Kit.mat(color.lightened(0.08), 0.6)


static func _fire(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _fires.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_fires[key] = m
	return _fires[key]


static var _fires := {}


# Versi hemat segitiga: puluhan iblis tampil sekaligus.
static func _limb(parent: Node3D, a: Vector3, b: Vector3, r1: float, r2: float, material: Material) -> void:
	var dir := b - a
	var cyl := CylinderMesh.new()
	cyl.bottom_radius = r1
	cyl.top_radius = r2
	cyl.height = dir.length()
	cyl.radial_segments = 7 if maxf(r1, r2) > 0.05 else 5
	cyl.rings = 0
	cyl.cap_top = false
	cyl.cap_bottom = false
	var n := MeshInstance3D.new()
	n.mesh = cyl
	n.material_override = material
	n.transform = Transform3D(Basis(Quaternion(Vector3.UP, dir.normalized())), (a + b) * 0.5)
	parent.add_child(n)


static func _ball(parent: Node3D, pos: Vector3, radius: float, material: Material, scale := Vector3.ONE) -> void:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 9 if radius > 0.06 else 6
	s.rings = 5 if radius > 0.06 else 3
	Kit.node(parent, s, material, pos, Vector3.ZERO, scale)


static func _rod(parent: Node3D, radius: float, length: float, pos: Vector3, material: Material) -> void:
	_limb(parent, pos - Vector3(0, 0, length * 0.5), pos + Vector3(0, 0, length * 0.5), radius, radius, material)


## Rangkaian ruas meruncing: tanduk, ekor, jari sayap.
static func _chain(n: Node3D, points: Array, from: float, to: float, material: Material) -> void:
	var count := points.size() - 1
	for i in count:
		_limb(n, points[i], points[i + 1], lerpf(from, to, float(i) / count), maxf(0.004, lerpf(from, to, float(i + 1) / count)), material)


static func _horns(n: Node3D, base: Vector3, spread: float, size: float, material: Material) -> void:
	for side in [-1.0, 1.0]:
		var root := base + Vector3(side * spread, 0, 0)
		_chain(n, [root, root + Vector3(side * 0.1, 0.09, 0.02) * size, root + Vector3(side * 0.16, 0.21, -0.02) * size,
			root + Vector3(side * 0.13, 0.32, -0.11) * size], 0.052 * size, 0.004, material)


static func _eyes(n: Node3D, center: Vector3, gap: float, radius: float, color: Color) -> void:
	for side in [-1.0, 1.0]:
		_ball(n, center + Vector3(side * gap, 0, 0), radius, _fire(color), Vector3(1.3, 0.8, 0.7))


## Sayap kelelawar; side -1 kiri, 1 kanan. Pangkal di titik asal.
static func _wing(side: float, size: float, membrane: Color, bone: Color) -> Node3D:
	var n := Node3D.new()
	var outline := [Vector2(0.0, 0.05), Vector2(0.28, 0.42), Vector2(0.72, 0.38), Vector2(0.58, 0.16), Vector2(0.62, -0.14),
		Vector2(0.4, -0.02), Vector2(0.3, -0.27), Vector2(0.17, -0.07), Vector2(0.02, -0.16)]
	var points: Array = []
	for p in outline:
		points.append(Vector2(p.x * side * size, p.y * size))
	Kit.node(n, Kit.profile(points, 0.014, 0.003), _skin(membrane), Vector3.ZERO, Vector3(0, PI / 2, 0))
	var elbow := Vector3(side * 0.28, 0.42, 0) * size
	var tip := Vector3(side * 0.72, 0.38, 0) * size
	_chain(n, [Vector3.ZERO, elbow, tip], 0.032 * size, 0.008, _skin(bone))
	for end in [Vector3(0.62, -0.14, 0), Vector3(0.3, -0.27, 0)]:
		_chain(n, [elbow, Vector3(end.x * side, end.y, 0) * size], 0.018 * size, 0.005, _skin(bone))
	_limb(n, elbow, elbow + Vector3(0, 0.11, 0) * size, 0.02 * size, 0.003, _skin(bone.darkened(0.4)))
	return n


## Kaki iblis: lutut ke depan, tumit ke belakang, berkuku.
static func _leg(thick: float, skin: Color, hoof: Color) -> Node3D:
	var n := Node3D.new()
	var knee := Vector3(0, -0.32, -0.11)
	var hock := Vector3(0, -0.58, 0.11)
	_limb(n, Vector3(0, 0.02, 0), knee, thick * 1.25, thick * 0.8, _skin(skin))
	_limb(n, knee, hock, thick * 0.8, thick * 0.55, _skin(skin.darkened(0.15)))
	_limb(n, hock, Vector3(0, -0.74, -0.01), thick * 0.55, thick * 0.7, _skin(skin.darkened(0.25)))
	_ball(n, knee, thick * 0.85, _skin(skin))
	Kit.node(n, Kit.loft([[-0.8, thick * 1.05, thick * 1.5, -0.04], [-0.73, thick * 0.75, thick * 0.9, -0.01]], 8), _iron(hoof))
	return n


static func _arm(thick: float, skin: Color, claw: Color) -> Node3D:
	var n := Node3D.new()
	var elbow := Vector3(0, -0.3, 0.04)
	var hand := Vector3(0, -0.62, -0.02)
	_ball(n, Vector3.ZERO, thick * 1.25, _skin(skin))
	_limb(n, Vector3.ZERO, elbow, thick, thick * 0.75, _skin(skin))
	_limb(n, elbow, hand, thick * 0.85, thick * 0.6, _skin(skin.darkened(0.1)))
	_limb(n, elbow, elbow + Vector3(0, 0.02, 0.14), thick * 0.4, 0.004, _iron(claw))
	_ball(n, hand, thick * 0.9, _skin(skin.darkened(0.2)))
	for i in 3:
		var x := (i - 1) * thick * 0.65
		_chain(n, [hand + Vector3(x, -0.02, -0.02), hand + Vector3(x * 1.3, -0.12, -0.06), hand + Vector3(x * 1.4, -0.19, -0.02)], thick * 0.3, 0.003, _iron(claw))
	return n


static func _tail(n: Node3D, start: Vector3, length: float, thick: float, color: Color) -> void:
	var end := start + Vector3(0.1, -0.35, 0.5) * length
	_chain(n, [start, start + Vector3(0, -0.22, 0.2) * length, start + Vector3(0.04, -0.42, 0.38) * length, end], thick, thick * 0.3, _skin(color))
	_ball(n, end, thick * 1.3, _skin(color.darkened(0.3)), Vector3(0.5, 1.6, 1.0))


static func _bake(n: Node3D) -> ArrayMesh:
	var mesh := Kit.bake(n)
	n.free()
	return mesh


## {"upper","leg","arm"} dan opsional "arm_l", "wing_l", "wing_r".
static func parts(kind: String) -> Dictionary:
	match kind:
		"runner":
			return _hound()
		"armored":
			return _knight()
		"crusher":
			return _lord()
	return _imp()


static func _imp() -> Dictionary:
	var skin := Color("b83a2c")
	var dark := Color("4a1410")
	var bone := Color("e6d3a8")
	var u := Node3D.new()
	Kit.node(u, Kit.loft([[-0.04, 0.13, 0.1, 0.0], [0.1, 0.12, 0.09, 0.0], [0.34, 0.2, 0.14, -0.01], [0.52, 0.23, 0.15, 0.0], [0.64, 0.1, 0.09, 0.0]], 12), _skin(skin))
	Kit.node(u, Kit.loft([[-0.1, 0.12, 0.1, 0.0], [0.08, 0.15, 0.12, 0.0]], 8), _skin(dark))
	for i in 3:
		_limb(u, Vector3(0, 0.22 + i * 0.14, 0.12), Vector3(0, 0.29 + i * 0.14, 0.25), 0.035, 0.003, _skin(dark))
	# Kepala berdagu runcing, telinga panjang, tanduk.
	_ball(u, Vector3(0, 0.82, -0.02), 0.155, _skin(skin), Vector3(1.0, 0.95, 1.0))
	_limb(u, Vector3(0, 0.76, -0.07), Vector3(0, 0.64, -0.15), 0.075, 0.012, _skin(skin.darkened(0.15)))
	for side in [-1.0, 1.0]:
		_limb(u, Vector3(side * 0.13, 0.82, 0.0), Vector3(side * 0.3, 0.92, 0.07), 0.04, 0.003, _skin(skin))
	_horns(u, Vector3(0, 0.93, -0.03), 0.08, 0.85, _skin(bone))
	_eyes(u, Vector3(0, 0.845, -0.158), 0.058, 0.03, Color("ffd21f"))
	_tail(u, Vector3(0, 0.02, 0.1), 1.0, 0.035, skin)
	return {"upper": _bake(u), "leg": _bake(_leg(0.072, skin, Color("24100c"))), "arm": _bake(_arm(0.062, skin, bone)),
		"wing_l": _bake(_wing(-1.0, 0.75, Color("6e1c18"), dark)), "wing_r": _bake(_wing(1.0, 0.75, Color("6e1c18"), dark))}


static func _hound() -> Dictionary:
	var fur := Color("2b1d1b")
	var hide := Color("5a241a")
	var bone := Color("d9c49a")
	var flame := Color("ff6a1a")
	var u := Node3D.new()
	# Badan mendatar: dada besar di depan, pinggang ramping.
	_limb(u, Vector3(0, 0.02, -0.26), Vector3(0, -0.02, 0.32), 0.24, 0.15, _skin(fur))
	_ball(u, Vector3(0, 0.02, -0.24), 0.26, _skin(fur), Vector3(1.0, 1.05, 0.9))
	_ball(u, Vector3(0, -0.02, 0.32), 0.17, _skin(hide))
	# Leher, kepala, moncong.
	_limb(u, Vector3(0, 0.08, -0.36), Vector3(0, 0.27, -0.55), 0.14, 0.11, _skin(hide))
	_ball(u, Vector3(0, 0.3, -0.6), 0.14, _skin(hide))
	_limb(u, Vector3(0, 0.3, -0.66), Vector3(0, 0.24, -0.9), 0.09, 0.05, _skin(fur))
	_limb(u, Vector3(0, 0.2, -0.62), Vector3(0, 0.11, -0.84), 0.06, 0.03, _skin(hide))
	for side in [-1.0, 1.0]:
		_limb(u, Vector3(side * 0.05, 0.22, -0.82), Vector3(side * 0.05, 0.14, -0.85), 0.018, 0.003, _skin(bone))
		_limb(u, Vector3(side * 0.09, 0.39, -0.56), Vector3(side * 0.17, 0.53, -0.47), 0.05, 0.003, _skin(fur))
		# Retakan bara di rusuk.
		for i in 3:
			_limb(u, Vector3(side * 0.22, 0.1, -0.18 + i * 0.13), Vector3(side * 0.19, -0.13, -0.14 + i * 0.13), 0.022, 0.006, _fire(flame))
	_eyes(u, Vector3(0, 0.345, -0.715), 0.07, 0.03, flame)
	# Surai api di punggung.
	for i in 6:
		var z := -0.45 + i * 0.13
		var y := 0.24 - i * 0.022
		_limb(u, Vector3(0, y - 0.05, z), Vector3(0, y + 0.2 - i * 0.015, z + 0.12), 0.055, 0.003, _fire(flame))
	_chain(u, [Vector3(0, 0.02, 0.42), Vector3(0, 0.14, 0.58), Vector3(0, 0.32, 0.68)], 0.05, 0.02, _skin(hide))
	_limb(u, Vector3(0, 0.32, 0.68), Vector3(0, 0.48, 0.72), 0.05, 0.003, _fire(flame))
	# Satu kaki, dipakai untuk keempatnya.
	var leg := Node3D.new()
	_limb(leg, Vector3(0, 0.04, 0), Vector3(0, -0.3, -0.07), 0.095, 0.055, _skin(fur))
	_limb(leg, Vector3(0, -0.3, -0.07), Vector3(0, -0.6, 0.03), 0.055, 0.04, _skin(hide))
	_ball(leg, Vector3(0, -0.63, -0.01), 0.075, _skin(fur), Vector3(1.0, 0.7, 1.4))
	for i in 3:
		_limb(leg, Vector3((i - 1) * 0.04, -0.64, -0.08), Vector3((i - 1) * 0.05, -0.68, -0.16), 0.018, 0.003, _skin(bone))
	var baked := _bake(leg)
	return {"upper": _bake(u), "leg": baked, "arm": baked}


static func _knight() -> Dictionary:
	var iron := Color("596072")
	var edge := Color("8d2a20")
	var skin := Color("7a2e24")
	var bone := Color("cdbb95")
	var ember := Color("ff4a1c")
	var u := Node3D.new()
	Kit.node(u, Kit.loft([[-0.05, 0.18, 0.13, 0.0], [0.12, 0.17, 0.12, 0.0], [0.4, 0.3, 0.2, -0.01], [0.58, 0.31, 0.19, 0.0], [0.66, 0.14, 0.11, 0.0]], 10), _iron(iron))
	Kit.node(u, Kit.loft([[-0.14, 0.22, 0.16, 0.0], [0.06, 0.19, 0.14, 0.0]], 8), _iron(iron.darkened(0.3)))
	Kit.node(u, Kit.rbox(Vector3(0.4, 0.06, 0.05), 0.015), _iron(edge), Vector3(0, 0.05, -0.14))
	_ball(u, Vector3(0, 0.42, -0.2), 0.065, _fire(ember), Vector3(1.0, 1.3, 0.5))
	# Pelindung bahu berduri.
	for side in [-1.0, 1.0]:
		_ball(u, Vector3(side * 0.37, 0.61, 0), 0.17, _iron(iron), Vector3(1.15, 0.85, 1.1))
		_ball(u, Vector3(side * 0.37, 0.69, 0), 0.12, _iron(edge), Vector3(1.1, 0.5, 1.05))
		for i in 2:
			_limb(u, Vector3(side * (0.36 + i * 0.09), 0.7, -0.05 + i * 0.09), Vector3(side * (0.46 + i * 0.13), 0.93 - i * 0.04, -0.03 + i * 0.1), 0.045, 0.003, _skin(bone))
	# Helm tertutup dengan celah mata menyala dan tanduk.
	Kit.node(u, Kit.loft([[0.68, 0.11, 0.12, 0.0], [0.8, 0.165, 0.165, 0.0], [0.94, 0.14, 0.15, 0.0], [1.02, 0.05, 0.06, 0.0]], 10), _iron(iron))
	Kit.node(u, Kit.rbox(Vector3(0.2, 0.034, 0.02), 0.006), _fire(ember), Vector3(0, 0.855, -0.162))
	Kit.node(u, Kit.rbox(Vector3(0.028, 0.15, 0.02), 0.006), _fire(ember), Vector3(0, 0.79, -0.156))
	_horns(u, Vector3(0, 0.93, 0.0), 0.13, 1.15, _skin(bone))
	# Jubah robek.
	for i in 3:
		var x := (i - 1) * 0.17
		_limb(u, Vector3(x, 0.55, 0.19), Vector3(x * 1.3, -0.35 + absf(x) * 0.5, 0.33), 0.09, 0.02, _skin(edge.darkened(0.35)))
	var arm := _arm(0.095, skin, bone)
	Kit.node(arm, Kit.loft([[-0.55, 0.105, 0.105, -0.01], [-0.36, 0.125, 0.125, 0.02]], 8), _iron(iron))
	var sword := _arm(0.095, skin, bone)
	Kit.node(sword, Kit.loft([[-0.55, 0.105, 0.105, -0.01], [-0.36, 0.125, 0.125, 0.02]], 8), _iron(iron))
	# Pedang besar di tangan kanan, mengarah ke depan saat lengan terangkat.
	_rod(sword, 0.03, 0.22, Vector3(0, -0.63, -0.02), _skin(Color("231a16")))
	Kit.node(sword, Kit.rbox(Vector3(0.05, 0.3, 0.05), 0.012), _iron(edge), Vector3(0, -0.63, 0.1))
	Kit.node(sword, Kit.profile([Vector2(-0.64, -0.55), Vector2(-0.67, -1.08), Vector2(-0.63, -1.22), Vector2(-0.57, -1.06), Vector2(-0.59, -0.55)], 0.028, 0.008),
		_iron(Color("aeb6c2")), Vector3(0, 0, 0.56))
	Kit.node(sword, Kit.rbox(Vector3(0.036, 0.5, 0.012), 0.004), _fire(ember), Vector3(0, -0.88, -0.055))
	return {"upper": _bake(u), "leg": _bake(_leg(0.105, iron, Color("1c1d22"))), "arm": _bake(sword), "arm_l": _bake(arm)}


static func _lord() -> Dictionary:
	var skin := Color("6d3274")
	var dark := Color("1e0f24")
	var bone := Color("e2cd9c")
	var core := Color("ff2a55")
	var u := Node3D.new()
	Kit.node(u, Kit.loft([[-0.06, 0.2, 0.15, 0.0], [0.14, 0.19, 0.14, 0.0], [0.4, 0.38, 0.25, -0.01], [0.6, 0.42, 0.24, 0.0], [0.72, 0.17, 0.13, 0.0]], 14), _skin(skin))
	for side in [-1.0, 1.0]:
		_ball(u, Vector3(side * 0.16, 0.48, -0.17), 0.16, _skin(skin.lightened(0.1)), Vector3(1.1, 0.8, 0.6))
		_ball(u, Vector3(side * 0.43, 0.64, 0), 0.19, _skin(skin))
		for i in 3:
			_limb(u, Vector3(side * (0.34 + i * 0.09), 0.77, i * 0.06), Vector3(side * (0.45 + i * 0.14), 1.05 - i * 0.07, i * 0.09), 0.06, 0.003, _skin(bone))
	# Inti api di dada.
	_ball(u, Vector3(0, 0.36, -0.24), 0.095, _fire(core), Vector3(1.0, 1.2, 0.5))
	for side in [-1.0, 1.0]:
		_chain(u, [Vector3(side * 0.06, 0.38, -0.25), Vector3(side * 0.2, 0.5, -0.27), Vector3(side * 0.3, 0.44, -0.2)], 0.022, 0.005, _fire(core))
	Kit.node(u, Kit.loft([[-0.2, 0.25, 0.2, 0.0], [0.08, 0.21, 0.16, 0.0]], 8), _iron(Color("3a2a18")))
	# Kepala bermahkota tanduk.
	_ball(u, Vector3(0, 0.89, -0.04), 0.19, _skin(skin), Vector3(1.0, 1.05, 1.0))
	_limb(u, Vector3(0, 0.82, -0.12), Vector3(0, 0.66, -0.19), 0.11, 0.02, _skin(dark))
	_horns(u, Vector3(0, 0.99, -0.03), 0.13, 1.75, _skin(bone))
	_horns(u, Vector3(0, 1.04, 0.05), 0.06, 0.8, _skin(bone))
	_eyes(u, Vector3(0, 0.92, -0.215), 0.075, 0.038, core)
	_tail(u, Vector3(0, 0.02, 0.15), 1.5, 0.07, skin)
	return {"upper": _bake(u), "leg": _bake(_leg(0.14, skin, Color("16090c"))), "arm": _bake(_arm(0.13, skin, bone)),
		"wing_l": _bake(_wing(-1.0, 1.35, Color("57123a"), dark)), "wing_r": _bake(_wing(1.0, 1.35, Color("57123a"), dark))}
