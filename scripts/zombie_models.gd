extends RefCounted
## Model zombie kartun buatan kode: warga, pelari, ksatria, dan Raja Zombie.
## Kepala, tangan, dan sepatu sengaja besar supaya siluetnya terbaca dari kamera atas.
## Menghadap -Z. Tiap bagian dipanggang sekali per jenis dan dipakai bersama.

const Kit := preload("res://scripts/ui/model_kit.gd")


# Satu material untuk badan dan satu untuk bara: draw call tiap zombie tetap sedikit.
static func _skin(color: Color) -> StandardMaterial3D:
	return Kit.mat(color, 0.6)


static func _iron(color: Color) -> StandardMaterial3D:
	return Kit.mat(color, 0.6)


static func _fire(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _fires.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_fires[key] = m
	return _fires[key]


static var _fires := {}


# Versi hemat segitiga: puluhan zombie tampil sekaligus.
static func _limb(parent: Node3D, a: Vector3, b: Vector3, r1: float, r2: float, material: Material) -> void:
	var dir := b - a
	var cyl := CylinderMesh.new()
	cyl.bottom_radius = r1
	cyl.top_radius = r2
	cyl.height = dir.length()
	cyl.radial_segments = 6 if maxf(r1, r2) > 0.05 else 4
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
	s.radial_segments = 8 if radius > 0.15 else (6 if radius > 0.06 else 5)
	s.rings = 4 if radius > 0.15 else (3 if radius > 0.06 else 2)
	Kit.node(parent, s, material, pos, Vector3.ZERO, scale)


static func _rod(parent: Node3D, radius: float, length: float, pos: Vector3, material: Material) -> void:
	_limb(parent, pos - Vector3(0, 0, length * 0.5), pos + Vector3(0, 0, length * 0.5), radius, radius, material)


## Rangkaian ruas meruncing.
static func _chain(n: Node3D, points: Array, from: float, to: float, material: Material) -> void:
	var count := points.size() - 1
	for i in count:
		_limb(n, points[i], points[i + 1], lerpf(from, to, float(i) / count), maxf(0.004, lerpf(from, to, float(i + 1) / count)), material)


static func _box(n: Node3D, size: Vector3, pos: Vector3, color: Color, rot := Vector3.ZERO) -> void:
	var b := BoxMesh.new()
	b.size = size
	Kit.node(n, b, _skin(color), pos, rot)


static func _bake(n: Node3D) -> ArrayMesh:
	var mesh := Kit.bake(n)
	n.free()
	return mesh


## Kaki bercelana robek dan sepatu besar; satu lutut terlihat. Pangkal paha di titik asal.
static func _leg(thick: float, pants: Color, skin: Color, shoe: Color) -> Node3D:
	var n := Node3D.new()
	var knee := Vector3(0, -0.34, -0.05)
	var foot := Vector3(0, -0.7, 0.02)
	_limb(n, Vector3(0, 0.03, 0), knee, thick * 1.25, thick * 1.05, _skin(pants))
	_ball(n, knee, thick * 1.02, _skin(pants.lightened(0.15)))
	_limb(n, knee, Vector3(0, -0.55, 0.0), thick * 1.0, thick * 1.2, _skin(pants))
	_limb(n, Vector3(0, -0.5, 0), foot, thick * 0.7, thick * 0.62, _skin(skin))
	_ball(n, Vector3(0, -0.72, -0.05), thick * 1.15, _skin(shoe), Vector3(1.0, 0.72, 1.7))
	return n


## Lengan berlengan baju robek, siku menonjol, dan tangan besar berjari tiga.
static func _arm(thick: float, sleeve: Color, skin: Color, nail: Color) -> Node3D:
	var n := Node3D.new()
	var elbow := Vector3(0, -0.29, 0.03)
	var hand := Vector3(0, -0.58, -0.02)
	_ball(n, Vector3.ZERO, thick * 1.45, _skin(sleeve))
	_limb(n, Vector3.ZERO, Vector3(0, -0.2, 0.02), thick * 1.3, thick * 1.55, _skin(sleeve))
	_limb(n, Vector3(0, -0.14, 0.01), elbow, thick * 0.95, thick * 0.85, _skin(skin))
	_ball(n, elbow, thick * 0.92, _skin(skin))
	_limb(n, elbow, hand, thick * 0.85, thick * 0.95, _skin(skin))
	_ball(n, hand, thick * 1.35, _skin(skin), Vector3(1.0, 0.9, 0.75))
	for i in 3:
		var x := (i - 1) * thick * 0.85
		_limb(n, hand + Vector3(x, -0.03, -0.01), hand + Vector3(x * 1.25, -0.14, -0.05), thick * 0.42, thick * 0.34, _skin(skin))
		_limb(n, hand + Vector3(x * 1.25, -0.13, -0.045), hand + Vector3(x * 1.3, -0.2, -0.09), thick * 0.34, 0.004, _skin(nail))
	return n


## Kepala besar dengan mata tidak sama besar, alis marah, dan rahang menganga bergigi.
static func _face(n: Node3D, at: Vector3, r: float, skin: Color, glow: Color) -> void:
	_ball(n, at, r, _skin(skin), Vector3(1.0, 1.06, 0.96))
	_ball(n, at + Vector3(0, -0.62, -0.18) * r, r * 0.74, _skin(skin), Vector3(1.0, 0.75, 1.0))
	for side in [-1.0, 1.0]:
		var big := 1.22 if side < 0.0 else 0.92
		var eye := at + Vector3(side * 0.40, 0.12, -0.84) * r
		_ball(n, eye, r * 0.27 * big, _skin(skin.darkened(0.55)), Vector3(1.15, 1.1, 0.5))
		_ball(n, eye + Vector3(0, 0, -0.10) * r, r * 0.215 * big, _fire(glow), Vector3(1.0, 1.0, 0.55))
		_ball(n, eye + Vector3(side * -0.03, -0.01, -0.215) * r, r * 0.075, _fire(Color("5a0f2e")), Vector3(1.0, 1.3, 0.6))
		_limb(n, eye + Vector3(side * 0.30, 0.32, 0.02) * r, eye + Vector3(side * -0.24, 0.20, -0.14) * r, r * 0.075, r * 0.095, _skin(skin.darkened(0.45)))
		_ball(n, at + Vector3(side * 0.98, -0.05, 0.05) * r, r * 0.2, _skin(skin.darkened(0.12)), Vector3(0.5, 1.2, 0.8))
	# Mulut gelap dan gigi jarang.
	_ball(n, at + Vector3(0, -0.62, -0.74) * r, r * 0.36, _skin(Color("5b1536")), Vector3(1.25, 0.75, 0.55))
	for i in 4:
		var x := (i - 1.5) * 0.19
		_limb(n, at + Vector3(x, -0.40, -0.92) * r, at + Vector3(x, -0.58 - 0.05 * (i % 2), -0.96) * r, r * 0.085, r * 0.05, _skin(Color("fff3cf")))
	for x in [-0.18, 0.14]:
		_limb(n, at + Vector3(x, -0.86, -0.88) * r, at + Vector3(x, -0.68, -0.94) * r, r * 0.08, r * 0.045, _skin(Color("fff3cf")))


## Otak merah muda yang terbuka di atas kepala.
static func _brain(n: Node3D, at: Vector3, r: float) -> void:
	for p in [Vector3(-0.28, 0.86, -0.12), Vector3(0.26, 0.90, -0.06), Vector3(-0.20, 0.86, 0.34), Vector3(0.26, 0.82, 0.38)]:
		_ball(n, at + p * r, r * 0.36, _skin(Color("ff7fb0")), Vector3(1.0, 0.85, 1.0))


static func _stitch(n: Node3D, from: Vector3, to: Vector3, count: int, size: float, color: Color) -> void:
	_limb(n, from, to, size * 0.28, size * 0.28, _skin(color))
	var side := (to - from).cross(Vector3.FORWARD).normalized() * size
	for i in count:
		var p := from.lerp(to, (i + 0.5) / count)
		_limb(n, p - side, p + side, size * 0.24, size * 0.24, _skin(color))


## {"upper","leg","arm"} dan opsional "arm_l".
static func parts(kind: String) -> Dictionary:
	match kind:
		"runner":
			return _runner()
		"armored":
			return _knight()
		"crusher":
			return _king()
	return _citizen()


## Zombie warga: kemeja jingga robek, dasi miring, otak terlihat.
static func _citizen() -> Dictionary:
	var skin := Color("b6e84a")
	var shirt := Color("ff7a2f")
	var dark := Color("b8431f")
	var u := Node3D.new()
	Kit.node(u, Kit.loft([[-0.08, 0.17, 0.13, 0.0], [0.08, 0.17, 0.13, 0.0], [0.36, 0.23, 0.16, -0.01], [0.54, 0.24, 0.16, 0.0], [0.64, 0.11, 0.1, 0.0]], 10), _skin(shirt))
	Kit.node(u, Kit.loft([[-0.12, 0.18, 0.14, 0.0], [-0.02, 0.18, 0.14, 0.0]], 8), _skin(Color("3b57b8")))
	# Ujung baju bergerigi.
	for i in 7:
		var a := TAU * i / 7.0
		_limb(u, Vector3(sin(a) * 0.15, 0.02, cos(a) * 0.115), Vector3(sin(a) * 0.19, -0.13 - 0.05 * (i % 2), cos(a) * 0.15), 0.06, 0.012, _skin(shirt if i % 2 else dark))
	# Lubang di baju: kulit dan rusuk terlihat.
	_ball(u, Vector3(0.09, 0.2, -0.115), 0.085, _skin(skin), Vector3(1.0, 1.2, 0.5))
	for i in 3:
		_limb(u, Vector3(0.03, 0.15 + i * 0.05, -0.155), Vector3(0.15, 0.16 + i * 0.05, -0.14), 0.014, 0.012, _skin(Color("fff3cf")))
	_limb(u, Vector3(-0.01, 0.6, -0.12), Vector3(-0.05, 0.27, -0.185), 0.03, 0.055, _skin(Color("e62f5c")))
	_limb(u, Vector3(0, 0.6, 0), Vector3(0, 0.74, -0.02), 0.085, 0.08, _skin(skin))
	var at := Vector3(0, 0.88, -0.03)
	_face(u, at, 0.225, skin, Color("fff36b"))
	_brain(u, at, 0.225)
	return {"upper": _bake(u), "leg": _bake(_leg(0.082, Color("3f63d6"), skin, Color("6b3a2a"))), "arm": _bake(_arm(0.066, shirt, skin, Color("6a4fb0")))}


## Pelari: kurus, jaket kuning-merah muda, rambut jabrik, ikat kepala.
static func _runner() -> Dictionary:
	var skin := Color("5fe3c0")
	var vest := Color("ff4f8f")
	var trim := Color("ffd93b")
	var hair := Color("ffa51f")
	var u := Node3D.new()
	Kit.node(u, Kit.loft([[-0.08, 0.13, 0.1, 0.0], [0.1, 0.12, 0.09, 0.0], [0.38, 0.2, 0.14, -0.01], [0.55, 0.19, 0.13, 0.0], [0.64, 0.09, 0.08, 0.0]], 10), _skin(vest))
	Kit.node(u, Kit.loft([[0.24, 0.175, 0.13, -0.005], [0.33, 0.2, 0.147, -0.01]], 10), _skin(trim))
	Kit.node(u, Kit.loft([[-0.14, 0.15, 0.12, 0.0], [0.0, 0.14, 0.11, 0.0]], 8), _skin(Color("3a2f8f")))
	_limb(u, Vector3(0, 0.58, 0), Vector3(0, 0.74, -0.04), 0.07, 0.065, _skin(skin))
	var at := Vector3(0, 0.87, -0.05)
	_face(u, at, 0.205, skin, Color("ffe34a"))
	Kit.node(u, Kit.loft([[0.915, 0.207, 0.2, -0.05], [0.985, 0.196, 0.19, -0.05]], 10), _skin(trim))
	for p in [[-0.12, 0.0, -0.2, 0.05], [0.0, -0.05, 0.0, -0.02], [0.12, 0.0, 0.2, 0.05], [-0.07, 0.11, -0.11, 0.2], [0.07, 0.11, 0.12, 0.22], [0.0, 0.16, 0.0, 0.34]]:
		_limb(u, at + Vector3(p[0], 0.12, p[1] + 0.02), at + Vector3(p[2], 0.33, p[3] + 0.05), 0.085, 0.006, _skin(hair))
	return {"upper": _bake(u), "leg": _bake(_leg(0.064, Color("3a2f8f"), skin, Color("ffd93b"))), "arm": _bake(_arm(0.054, vest, skin, hair))}


## Ksatria zombie: zirah biru berlis emas, helm terbuka berjambul, gada berduri.
static func _knight() -> Dictionary:
	var iron := Color("4f8fe0")
	var shade := Color("2f5bb0")
	var gold := Color("ffc23d")
	var skin := Color("a5dc52")
	var plume := Color("ff3f5c")
	var u := Node3D.new()
	Kit.node(u, Kit.loft([[-0.06, 0.2, 0.15, 0.0], [0.1, 0.2, 0.15, 0.0], [0.4, 0.32, 0.22, -0.01], [0.58, 0.32, 0.2, 0.0], [0.67, 0.15, 0.12, 0.0]], 10), _iron(iron))
	Kit.node(u, Kit.loft([[-0.2, 0.27, 0.21, 0.0], [0.03, 0.21, 0.16, 0.0]], 8), _iron(shade))
	Kit.node(u, Kit.loft([[0.0, 0.215, 0.165, 0.0], [0.075, 0.215, 0.165, 0.0]], 10), _iron(gold))
	Kit.node(u, Kit.rbox(Vector3(0.06, 0.42, 0.05), 0.01), _iron(gold), Vector3(0, 0.36, -0.215), Vector3(-0.12, 0, 0))
	Kit.node(u, Kit.rbox(Vector3(0.24, 0.06, 0.05), 0.01), _iron(gold), Vector3(0, 0.44, -0.222), Vector3(-0.1, 0, 0))
	for side in [-1.0, 1.0]:
		_ball(u, Vector3(side * 0.38, 0.62, 0), 0.19, _iron(iron), Vector3(1.1, 0.85, 1.1))
		_ball(u, Vector3(side * 0.38, 0.55, 0), 0.19, _iron(gold), Vector3(1.14, 0.45, 1.14))
		_limb(u, Vector3(side * 0.42, 0.74, 0), Vector3(side * 0.56, 0.95, 0), 0.06, 0.004, _iron(gold))
	var at := Vector3(0, 0.88, -0.03)
	_face(u, at, 0.2, skin, Color("ff7a3a"))
	# Helm: menutup atas, belakang, dan pipi; wajah tetap terlihat.
	_ball(u, at + Vector3(0, 0.075, 0.035), 0.225, _iron(iron), Vector3(1.04, 0.95, 1.0))
	Kit.node(u, Kit.loft([[0.955, 0.236, 0.232, 0.0], [1.0, 0.232, 0.228, 0.0]], 12), _iron(gold))
	for side in [-1.0, 1.0]:
		Kit.node(u, Kit.rbox(Vector3(0.05, 0.24, 0.2), 0.015), _iron(shade), at + Vector3(side * 0.2, -0.06, -0.03))
	for i in 5:
		var a := -0.7 + i * 0.5
		_ball(u, at + Vector3(0, 0.12 + cos(a) * 0.22, 0.04 + sin(a) * 0.26), 0.085, _skin(plume), Vector3(0.6, 1.1, 1.1))
	var club := _arm(0.09, iron, skin, Color("6a4fb0"))
	var bare := _arm(0.09, iron, skin, Color("6a4fb0"))
	for arm in [club, bare]:
		Kit.node(arm, Kit.loft([[-0.5, 0.115, 0.115, -0.01], [-0.33, 0.13, 0.13, 0.02]], 8), _iron(shade))
		Kit.node(arm, Kit.loft([[-0.36, 0.137, 0.137, 0.015], [-0.32, 0.137, 0.137, 0.02]], 8), _iron(gold))
	_limb(club, Vector3(0, -0.58, 0.14), Vector3(0, -0.64, -0.52), 0.035, 0.045, _skin(Color("a35a34")))
	_ball(club, Vector3(0, -0.65, -0.62), 0.15, _iron(Color("8d84c9")))
	for d in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD]:
		_limb(club, Vector3(0, -0.65, -0.62) + d * 0.12, Vector3(0, -0.65, -0.62) + d * 0.25, 0.05, 0.004, _iron(Color("fff3cf")))
	return {"upper": _bake(u), "leg": _bake(_leg(0.1, iron, shade, shade)), "arm": _bake(club), "arm_l": _bake(bare)}


## Raja Zombie: perut besar berjahitan, jubah merah, mahkota emas.
static func _king() -> Dictionary:
	var skin := Color("b45cf0")
	var pale := Color("d58cff")
	var robe := Color("e0264f")
	var gold := Color("ffc628")
	var u := Node3D.new()
	Kit.node(u, Kit.loft([[-0.12, 0.27, 0.23, -0.01], [0.06, 0.39, 0.34, -0.03], [0.26, 0.42, 0.35, -0.03], [0.5, 0.42, 0.27, 0.0], [0.66, 0.34, 0.21, 0.02], [0.74, 0.16, 0.13, 0.0]], 14), _skin(skin))
	_ball(u, Vector3(0, 0.18, -0.17), 0.28, _skin(pale), Vector3(1.0, 1.0, 0.75))
	_stitch(u, Vector3(-0.09, 0.36, -0.355), Vector3(0.1, 0.05, -0.375), 4, 0.05, Color("4a1470"))
	Kit.node(u, Kit.loft([[-0.2, 0.34, 0.3, -0.01], [-0.04, 0.345, 0.3, -0.01]], 12), _skin(Color("3a2f8f")))
	Kit.node(u, Kit.loft([[-0.06, 0.365, 0.32, -0.015], [0.02, 0.385, 0.335, -0.02]], 14), _iron(gold))
	_ball(u, Vector3(0, -0.02, -0.35), 0.085, _fire(Color("ffe85a")), Vector3(1.1, 1.0, 0.5))
	# Jubah berkerah bulu putih.
	Kit.node(u, Kit.loft([[-0.62, 0.46, 0.11, 0.33], [0.0, 0.46, 0.1, 0.33], [0.66, 0.36, 0.09, 0.2]], 12), _skin(robe))
	for i in 9:
		var a := PI * i / 8.0
		_ball(u, Vector3(cos(a) * 0.40, 0.69 - 0.05 * absf(cos(a)), 0.05 + sin(a) * 0.18), 0.095, _skin(Color("fff3dc")))
	var at := Vector3(0, 0.95, -0.08)
	_face(u, at, 0.27, skin, Color("ff4a5c"))
	for side in [-1.0, 1.0]:
		_limb(u, at + Vector3(side * 0.12, -0.21, -0.23), at + Vector3(side * 0.16, 0.0, -0.30), 0.04, 0.004, _skin(Color("fff3cf")))
	# Mahkota.
	Kit.node(u, Kit.loft([[1.09, 0.225, 0.225, -0.06], [1.2, 0.245, 0.245, -0.06]], 14), _iron(gold))
	for i in 7:
		var a := TAU * i / 7.0
		var d := Vector3(sin(a), 0, -cos(a))
		_limb(u, Vector3(0, 1.17, -0.06) + d * 0.225, Vector3(0, 1.36, -0.06) + d * 0.27, 0.075, 0.006, _iron(gold))
		_ball(u, Vector3(0, 1.145, -0.06) + d * 0.238, 0.036, _fire(Color("ff4a7d") if i % 2 else Color("5af0ff")))
	return {"upper": _bake(u), "leg": _bake(_leg(0.145, Color("3a2f8f"), skin, Color("7a3a24"))), "arm": _bake(_arm(0.135, robe, skin, Color("fff3cf")))}
