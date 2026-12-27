extends "res://scripts/cemetery.gd"
## Peta Neraka. Denah, jalan, titik bangkit, dan semua modelnya sendiri; yang dipakai bersama
## pemakaman hanya art style, navigasi, dan jumlah titik bangkit per kelompok (agar seimbang).
## Cahaya dan masker tanahnya dipanggang terpisah: tools/bake_arena.gd -- hell.

const Kit := preload("res://scripts/ui/model_kit.gd")

## Lingkaran pemanggilan tempat iblis muncul.
const RIFTS := [
	{"id": "north", "wave": 1, "spots": [[-25.0, -18.0], [-8.0, -18.5], [-4.0, -14.0], [4.5, -20.0], [6.0, -10.5], [26.0, -19.0]]},
	{"id": "south", "wave": 1, "spots": [[-25.0, 18.5], [-9.0, 18.0], [-4.5, 21.0], [4.5, 21.0], [9.0, 18.0], [26.0, 18.5]]},
	{"id": "east", "wave": 5, "spots": [[13.0, 1.0], [20.0, -1.0], [26.0, -3.0], [26.0, -15.0], [26.0, 9.0]]},
	{"id": "west", "wave": 10, "spots": [[-13.0, 1.0], [-20.0, -1.0], [-26.0, 3.0], [-26.0, -15.0], [-26.0, 11.0]]},
]
## Gerbang taring pada tebing: x, z, arah hadap.
const ARCHES := [[0.0, -24.3, 0.0], [0.0, 24.3, PI], [30.3, 5.0, -PI / 2], [-30.3, -5.0, PI / 2]]
## Pusat jalan melingkar dan jari-jarinya.
const RING := Vector2(0, -1)
const RING_SIZE := Vector2(9.5, 7.6)
## Jalan setapak berkelok dari lingkaran ke gerbang dan sudut.
const TRAILS := [
	[Vector2(0, -8.6), Vector2(2.2, -14), Vector2(-1.2, -19), Vector2(0, -24)],
	[Vector2(0, 6.6), Vector2(0, 12), Vector2(-1.5, 18), Vector2(0, 24)],
	[Vector2(9.4, 0), Vector2(16, 3.5), Vector2(23, 3), Vector2(30, 5)],
	[Vector2(-9.4, -2), Vector2(-16, -3.5), Vector2(-23, -6), Vector2(-30, -5)],
	[Vector2(-6.8, -6.4), Vector2(-10, -12), Vector2(-9.5, -17), Vector2(-16, -20)],
	[Vector2(6.8, 4.4), Vector2(9.5, 10), Vector2(8, 15), Vector2(16, 19)],
]
## Rumpun kristal (penghalang rendah: peluru lewat di atasnya).
const CRYSTALS := [[-23.0, -11.0], [-25.0, -8.5], [-12.0, -20.5], [-10.0, -6.5], [-6.5, 9.5], [-12.5, 6.0], [-22.0, 4.5], [-24.0, 7.0],
	[-8.0, 14.0], [-12.0, 20.5], [7.0, -15.0], [12.0, -5.5], [15.5, -3.5], [23.0, 14.0], [11.0, 6.5], [7.5, 12.0], [13.0, 20.5], [23.5, -5.5],
	[-21.0, 20.0], [21.0, -20.0]]
## Obor roh: x, z.
const TORCHES := [[-10.5, 3.2], [10.8, -2.8], [-3.6, -10.6], [3.6, 8.6], [-20.0, -8.0], [20.0, 6.0], [-5.0, 16.0], [4.5, -17.0], [-27.5, -1.5], [27.5, 1.5]]


func _init() -> void:
	zone_defs = RIFTS
	locked = ARCHES


func _ready() -> void:
	_ground()
	_cliffs()
	_heart()
	_titan_skull()
	_wyrm()
	_soul_tree()
	_claw_portal()
	_crystals()
	_torches()
	_circles_of_summoning()
	_arches()
	_bones()
	_abyss()
	_walk.append(Rect2(-30, -24, 60, 48))
	_build_grid()
	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-40), deg_to_rad(122), 0)
	sun.light_energy = 1.25
	sun.light_color = Color("ffb08a")
	sun.shadow_enabled = false
	add_child(sun)
	_glows()
	_embers()


func path_gap(p: Vector2) -> float:
	var gap := absf(((p - RING) / RING_SIZE).length() - 1.0) * RING_SIZE.y - 1.25
	for trail in TRAILS:
		for i in trail.size() - 1:
			gap = minf(gap, p.distance_to(Geometry2D.get_closest_point_to_segment(p, trail[i], trail[i + 1])) - 1.15)
	return gap


# --- Bahan dan bentuk dasar --------------------------------------------------

static func _obsidian() -> Material:
	return Kit.mat(Color("3a2234"), 0.35, 0.4)


## Batu hangus polos: tekstur batu pemakaman berlumut hijau, tidak cocok untuk Neraka.
static func _rock() -> Material:
	return Kit.mat(Color("4a1d20"), 0.9)


static func _ash() -> Material:
	return Kit.mat(Color("2b121d"), 0.9)


static func _blood() -> Material:
	return Kit.mat(Color("8a1622"), 0.8)


static func _bone() -> Material:
	return Kit.mat(Color("e8d3b0"), 0.8)


static func _ivory() -> Material:
	return Kit.mat(Color("b89a7c"), 0.8)


static func _wood() -> Material:
	return Kit.mat(Color("2c1426"), 0.9)


static func _fire() -> Material:
	return Kit.mat(Color("ff6a14"), 0.5, 0.0, "", 2.4)


static func _ember() -> Material:
	return Kit.mat(Color("b8380c"), 0.6, 0.0, "", 0.9)


static func _gold() -> Material:
	return Kit.mat(Color("ffd23f"), 0.5, 0.0, "", 3.0)


static func _ruby() -> Material:
	return Kit.mat(Color("ff1f4a"), 0.4, 0.0, "", 1.6)


static func _violet() -> Material:
	return Kit.mat(Color("c04cff"), 0.4, 0.0, "", 1.8)


static func _spirit() -> Material:
	return Kit.mat(Color("5ff5d8"), 0.4, 0.0, "", 2.2)


## Batang antara dua titik (r2 ~ 0 = duri). Hemat segitiga.
static func _limb(n: Node3D, a: Vector3, b: Vector3, r1: float, r2: float, m: Material, sides := 6) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = r1
	c.top_radius = r2
	c.height = a.distance_to(b) + minf(r1, r2)
	c.radial_segments = sides
	c.rings = 0
	c.cap_bottom = false
	c.cap_top = r2 > 0.03
	var node := MeshInstance3D.new()
	node.mesh = c
	node.material_override = m
	node.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5)
	n.add_child(node)


## Batang melengkung lewat beberapa titik, menipis dari r1 ke r2.
static func _curve(n: Node3D, pts: Array, r1: float, r2: float, m: Material, sides := 6) -> void:
	var count := pts.size() - 1
	for i in count:
		_limb(n, pts[i], pts[i + 1], lerpf(r1, r2, float(i) / count), lerpf(r1, r2, float(i + 1) / count), m, sides)


static func _orb(n: Node3D, pos: Vector3, radius: float, m: Material, scale := Vector3.ONE, sides := 8, rings := 4) -> void:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = sides
	s.rings = rings
	Kit.node(n, s, m, pos, Vector3.ZERO, scale)


## Permata dua ujung: satu kristal bersegi.
static func _gem(n: Node3D, at: Vector3, r: float, tall: float, m: Material, sides := 5) -> void:
	_limb(n, at, at + Vector3(0, tall * 0.5, 0), r, 0.004, m, sides)
	_limb(n, at, at - Vector3(0, tall * 0.5, 0), r, 0.004, m, sides)


static func _lava(size: Vector2) -> PlaneMesh:
	var plane := PlaneMesh.new()
	plane.size = size
	plane.material = Look.lava()
	return plane


static func _disc(r: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = 0.02
	c.radial_segments = 20
	c.rings = 0
	c.cap_bottom = false
	c.material = Look.lava()
	return c


static func _chain(n: Node3D, a: Vector3, b: Vector3, sag: float, m: Material) -> void:
	var links := int(a.distance_to(b) / 0.34) + 2
	for i in links:
		var t := (i + 0.5) / links
		var p := a.lerp(b, t) + Vector3(0, -sin(t * PI) * sag, 0)
		var q := a.lerp(b, t + 0.6 / links) + Vector3(0, -sin((t + 0.6 / links) * PI) * sag, 0)
		_limb(n, p, q, 0.06 if i % 2 else 0.085, 0.06 if i % 2 else 0.085, m, 4)


func _round_solid(x: float, z: float, r: float, h: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = h
	Build.body(self, shape, Vector3(x, h / 2.0, z), Build.WORLD)
	_circles.append(Vector3(x, z, r))


func _near_rift(p: Vector2, room: float) -> bool:
	for def in RIFTS:
		for at in def["spots"]:
			if p.distance_to(Vector2(at[0], at[1])) < 1.3 + room:
				return true
	return false


## Titik acak di batuan: bukan di jalan, lingkaran pemanggilan, atau penghalang.
func _spot(rng: RandomNumberGenerator) -> Vector3:
	for i in 30:
		var p := Vector2(rng.randf_range(-28.0, 28.0), rng.randf_range(-22.0, 22.0))
		var free := not _near_rift(p, 0.2) and path_gap(p) > 0.3
		for r in _rects:
			free = free and not r.grow(0.3).has_point(p)
		for c in _circles:
			free = free and p.distance_to(Vector2(c.x, c.y)) > c.z + 0.5
		if free:
			return Vector3(p.x, 0, p.y)
	return Vector3(28.5, 0, 22.5)


# --- Tanah dan tebing --------------------------------------------------------

func _ground() -> void:
	_collider(Vector3(60, 0.4, 48), Vector3(0, -0.2, 0))
	var plane := PlaneMesh.new()
	plane.size = Vector2(96, 84)
	_place(plane).material_override = Look.hell_ground()
	Look.hell_ground().render_priority = 1


## Tebing batu hangus bergerigi: bongkah berpuncak patah, bukan kerucut seragam.
func _cliffs() -> void:
	_collider(Vector3(61.2, 5.0, 0.6), Vector3(0, 2.5, -24.3))
	_collider(Vector3(61.2, 5.0, 0.6), Vector3(0, 2.5, 24.3))
	_collider(Vector3(0.6, 5.0, 48), Vector3(30.3, 2.5, 0))
	_collider(Vector3(0.6, 5.0, 48), Vector3(-30.3, 2.5, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 666
	for side in 4:
		var n := Node3D.new()
		var half := 30.6 if side < 2 else 24.0
		var edge := 24.8 if side < 2 else 30.8
		var u := -half
		while u < half:
			var out := edge + rng.randf_range(-0.1, 0.5)
			var p := Vector3(u, 0, -out if side == 0 else out)
			if side > 1:
				p = Vector3(out if side == 2 else -out, 0, u)
			var gap := false
			for a in ARCHES:
				gap = gap or Vector2(p.x, p.z).distance_to(Vector2(a[0], a[1])) < 3.9
			u += rng.randf_range(1.3, 1.9)
			if gap:
				continue
			# Sisi selatan (depan kamera atas) lebih rendah agar tidak menutupi pandangan.
			var tall := rng.randf_range(0.6, 1.2) if side == 1 else rng.randf_range(1.0, 2.7)
			var r := rng.randf_range(0.9, 1.25)
			var lean := Vector3(rng.randf_range(-0.3, 0.3), tall * 0.7, rng.randf_range(-0.3, 0.3))
			var rock: Material = _rock() if rng.randf() < 0.55 else _ash()
			_limb(n, p, p + lean, r, r * 0.55, rock, 5)
			# Puncak patah: dua taji miring berbeda tinggi.
			for k in 2:
				var from := p + lean + Vector3(rng.randf_range(-0.3, 0.3), -0.1, rng.randf_range(-0.3, 0.3))
				_limb(n, from, from + Vector3(rng.randf_range(-0.5, 0.5), tall * rng.randf_range(0.2, 0.55), rng.randf_range(-0.5, 0.5)), r * 0.42, 0.04, rock, 4)
			# Retakan menyala di kaki tebing.
			if rng.randf() < 0.3:
				var inward := Vector3(0, 0, 1) if side == 0 else Vector3(0, 0, -1) if side == 1 else Vector3(-1 if side == 2 else 1, 0, 0)
				var foot := p + inward * r * 0.93
				_limb(n, foot + Vector3(-0.15, 0.05, 0), foot + Vector3(0.12, tall * 0.45, 0), 0.07, 0.01, _ember(), 4)
		_place(Cemetery.finish(n))


# --- Landmark ----------------------------------------------------------------

## Tengah arena: Mata Neraka, bola mata raksasa dirantai ke empat cakar di atas sumur lahar.
func _heart() -> void:
	var at := Vector2(0, -1)
	_round_solid(at.x, at.y, 3.2, 5.5)
	var n := Node3D.new()
	for i in 14:
		var a := TAU * i / 14.0
		var out := Vector3(cos(a), 0, sin(a))
		_limb(n, out * 2.8, out * 2.95 + Vector3(0, 0.85 + 0.25 * (i % 3), 0), 0.72, 0.34, _rock() if i % 2 else _ash(), 5)
		if i % 2:
			_limb(n, out * 2.6 + Vector3(0, 0.7, 0), out * 2.0 + Vector3(0, 1.35, 0), 0.17, 0.0, _bone(), 5)
	var mid := Vector3(0, 3.5, 0)
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4.0
		var out := Vector3(cos(a), 0, sin(a))
		_curve(n, [out * 2.8 + Vector3(0, 0.5, 0), out * 3.35 + Vector3(0, 2.4, 0), out * 2.9 + Vector3(0, 4.3, 0), out * 1.7 + Vector3(0, 5.3, 0)], 0.42, 0.09, _obsidian(), 7)
		_limb(n, out * 2.9 + Vector3(0, 4.3, 0), out * 3.5 + Vector3(0, 5.0, 0), 0.14, 0.0, _blood(), 5)
		_chain(n, out * 2.8 + Vector3(0, 4.25, 0), mid + out * 1.15 + Vector3(0, 0.25, 0), 0.45, _ivory())
	# Bola mata: daging merah gelap, iris menyala di depan dan belakang, pupil celah, kelopak berduri.
	_orb(n, mid, 1.25, _bone(), Vector3.ONE, 18, 11)
	for face in [-1.0, 1.0]:
		_orb(n, mid + Vector3(0, 0, face * 0.98), 0.62, _ember(), Vector3(1.0, 1.0, 0.55), 14, 8)
		_orb(n, mid + Vector3(0, 0, face * 1.22), 0.42, _gold(), Vector3(1.0, 1.0, 0.45), 12, 7)
		_orb(n, mid + Vector3(0, 0, face * 1.38), 0.34, _wood(), Vector3(0.28, 1.0, 0.35), 10, 6)
		for lid in [-1.0, 1.0]:
			var rim := [mid + Vector3(-1.2, lid * 0.1, face * 0.45), mid + Vector3(-0.65, lid * 0.82, face * 1.05), mid + Vector3(0, lid * 0.98, face * 1.12), mid + Vector3(0.65, lid * 0.82, face * 1.05), mid + Vector3(1.2, lid * 0.1, face * 0.45)]
			_curve(n, rim, 0.2, 0.2, _blood(), 7)
			for k in 3:
				var from: Vector3 = rim[k + 1]
				_limb(n, from, from + Vector3((k - 1) * 0.22, lid * 0.5, face * 0.12), 0.09, 0.0, _obsidian(), 4)
		for side in [-1.0, 1.0]:
			_curve(n, [mid + Vector3(side * 1.18, 0.15, face * 0.5), mid + Vector3(side * 0.95, 0.3, face * 0.86), mid + Vector3(side * 0.68, 0.14, face * 1.06)], 0.035, 0.012, _blood(), 4)
	# Urat menjuntai ke sumur.
	for i in 3:
		var x := (i - 1) * 0.45
		_curve(n, [mid + Vector3(x, -1.1, 0), mid + Vector3(x * 1.8, -1.9, 0.25 - 0.25 * i), Vector3(x * 2.2, 0.6, 0.1)], 0.19, 0.07, _blood())
	_building(Cemetery.finish(n), at, 7.0, 7.0, 5.0)
	_place(_disc(2.65), Vector3(at.x, 0.45, at.y))


## Barat laut: tengkorak raksasa purba setengah terkubur, mulutnya menyala.
func _titan_skull() -> void:
	var at := Vector2(-17, -11.5)
	_round_solid(at.x, at.y, 3.6, 5.0)
	var n := Node3D.new()
	_orb(n, Vector3(0, 2.55, -0.5), 2.45, _bone(), Vector3(1.12, 0.95, 1.05), 18, 10)
	_orb(n, Vector3(0, 1.75, 1.05), 1.55, _bone(), Vector3(1.25, 0.72, 0.9), 14, 8)
	for side in [-1.0, 1.0]:
		_orb(n, Vector3(side * 1.0, 2.55, 1.62), 0.78, _wood(), Vector3(1.15, 0.95, 0.55), 12, 6)
		_orb(n, Vector3(side * 1.0, 2.45, 2.02), 0.3, _spirit(), Vector3(1.0, 1.0, 0.5), 10, 5)
		_curve(n, [Vector3(side * 0.25, 3.0, 2.1), Vector3(side * 1.1, 3.45, 2.0), Vector3(side * 2.05, 3.05, 1.45)], 0.3, 0.22, _ivory())
		_curve(n, [Vector3(side * 2.05, 3.5, -0.4), Vector3(side * 3.35, 4.1, -0.7), Vector3(side * 3.85, 3.0, -0.2), Vector3(side * 3.4, 1.8, 0.9), Vector3(side * 2.9, 1.9, 1.9)], 0.7, 0.04, _blood(), 8)
		_limb(n, Vector3(side * 1.9, 1.7, 0.5), Vector3(side * 2.3, 0.2, 1.6), 0.42, 0.28, _bone())
		_limb(n, Vector3(side * 0.16, 1.75, 2.45), Vector3(side * 0.34, 1.35, 2.4), 0.2, 0.0, _wood(), 4)
	# Gigi atas, rahang bawah di tanah, dan lidah api.
	for i in 7:
		var x := -1.5 + i * 0.5
		var z := 2.45 - absf(x) * 0.28
		_limb(n, Vector3(x, 1.25, z), Vector3(x, 0.55 - 0.15 * (i % 2), z + 0.05), 0.2, 0.0, _ivory(), 5)
		_limb(n, Vector3(x * 1.05, 0.2, z + 0.55), Vector3(x * 1.05, 0.75 + 0.2 * ((i + 1) % 2), z + 0.5), 0.17, 0.0, _ivory(), 5)
	_curve(n, [Vector3(-2.3, 0.2, 1.6), Vector3(-1.3, 0.14, 2.75), Vector3(0, 0.14, 3.0), Vector3(1.3, 0.14, 2.75), Vector3(2.3, 0.2, 1.6)], 0.26, 0.26, _bone())
	_orb(n, Vector3(0, 0.65, 1.55), 0.75, _fire(), Vector3(1.6, 0.6, 0.7), 10, 5)
	_curve(n, [Vector3(0.2, 4.85, 0.2), Vector3(-0.15, 4.5, 1.0), Vector3(0.25, 4.0, 1.55), Vector3(0.0, 3.4, 2.02)], 0.09, 0.03, _fire(), 4)
	_building(Cemetery.finish(n), at, 7.6, 6.4, 5.0)


## Timur laut: kerangka naga menyembul dari tanah; lengkung rusuk tebalnya menjadi penghalang.
func _wyrm() -> void:
	var spine := [Vector3(8.5, 0, -18.0), Vector3(11.5, 0, -16.2), Vector3(14.5, 0, -14.2), Vector3(17.5, 0, -12.2)]
	var ribs := Node3D.new()
	var high := [1.3, 2.1, 2.7, 2.9]
	var along := Vector3(3.0, 0, 2.0).normalized()
	var across := Vector3(-along.z, 0, along.x)
	var crest: Array = [Vector3(6.4, -0.1, -19.4)]
	for i in spine.size():
		var c: Vector3 = spine[i]
		var h: float = high[i]
		_round_solid(c.x, c.z, 0.75, 1.2)
		crest.append(c + Vector3(0, h, 0))
		# Sepasang rusuk melengkung tebal mengurung bongkah batu di tengahnya.
		for side in [-1.0, 1.0]:
			_curve(ribs, [c + Vector3(0, h, 0), c + across * side * 0.95 + Vector3(0, h * 1.05, 0), c + across * side * 1.6 + Vector3(0, h * 0.62, 0), c + across * side * 1.45 + Vector3(0, h * 0.2, 0), c + across * side * 0.85 + Vector3(0, -0.05, 0)], 0.34, 0.09, _bone(), 7)
		_limb(ribs, c, c + Vector3(0, h * 0.8, 0), 0.75, 0.2, _ash(), 5)
	crest.append(Vector3(19.6, 2.3, -10.9))
	crest.append(Vector3(21.0, 1.9, -10.6))
	_curve(ribs, crest, 0.2, 0.5, _ivory(), 8)
	# Ruas tulang punggung berduri di sepanjang lengkungnya.
	for i in crest.size() - 1:
		for k in 3:
			var p: Vector3 = (crest[i] as Vector3).lerp(crest[i + 1], (k + 0.5) / 3.0)
			var r := 0.26 + 0.035 * i
			_orb(ribs, p, r, _bone(), Vector3(1.15, 0.9, 1.15))
			_limb(ribs, p + Vector3(0, r * 0.6, 0), p - along * 0.35 + Vector3(0, r + 0.5, 0), r * 0.5, 0.0, _blood(), 5)
	_place(Cemetery.finish(ribs))
	var at := Vector2(21.0, -10.0)
	_round_solid(at.x, at.y, 2.2, 3.2)
	var n := Node3D.new()
	_orb(n, Vector3(0, 1.8, -0.6), 1.25, _bone(), Vector3(1.0, 0.85, 1.1), 14, 8)
	_limb(n, Vector3(0, 1.75, 0.0), Vector3(0, 0.95, 2.6), 0.95, 0.42, _bone(), 7)
	_limb(n, Vector3(0, 0.45, 0.0), Vector3(0, 0.15, 2.3), 0.6, 0.28, _ivory(), 6)
	for side in [-1.0, 1.0]:
		_orb(n, Vector3(side * 0.82, 2.15, 0.25), 0.36, _wood(), Vector3(0.7, 0.9, 1.0))
		_orb(n, Vector3(side * 0.96, 2.15, 0.33), 0.17, _gold())
		_curve(n, [Vector3(side * 0.7, 2.6, -0.8), Vector3(side * 1.35, 3.25, -1.7), Vector3(side * 1.25, 3.5, -2.9)], 0.3, 0.02, _blood(), 7)
		_limb(n, Vector3(side * 1.0, 1.55, -0.6), Vector3(side * 2.1, 1.9, -1.4), 0.22, 0.0, _ivory(), 5)
		_orb(n, Vector3(side * 0.2, 1.25, 2.45), 0.11, _wood())
		for k in 4:
			var z := 0.7 + k * 0.5
			var y := 1.3 - k * 0.18
			_limb(n, Vector3(side * (0.62 - k * 0.08), y, z), Vector3(side * (0.6 - k * 0.08), y - 0.55, z + 0.05), 0.11, 0.0, _ivory(), 4)
	_building(Cemetery.finish(n), at, 4.8, 5.4, 3.6)


## Barat daya: Pohon Jiwa berpilin dengan wajah menjerit dan lentera arwah.
func _soul_tree() -> void:
	var at := Vector2(-17.0, 12.0)
	_round_solid(at.x, at.y, 2.2, 5.0)
	var n := Node3D.new()
	for strand in 3:
		var pts := []
		for k in 7:
			var a := TAU * strand / 3.0 + k * 0.75
			var r := 0.75 - k * 0.07
			pts.append(Vector3(cos(a) * r, k * 0.72, sin(a) * r))
		_curve(n, pts, 0.75, 0.22, _wood(), 7)
		var root := TAU * strand / 3.0
		_curve(n, [Vector3(cos(root) * 0.6, 0.7, sin(root) * 0.6), Vector3(cos(root) * 1.7, 0.35, sin(root) * 1.7), Vector3(cos(root + 0.5) * 2.7, 0.02, sin(root + 0.5) * 2.7)], 0.42, 0.04, _wood())
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var start := Vector3(out.x * 0.3, 3.3 + (i % 3) * 0.5, out.z * 0.3)
		var elbow := start + out * 1.4 + Vector3(0, 0.75, 0)
		var tip := elbow + out * 1.3 + side * 0.6 + Vector3(0, 0.15 - (i % 2) * 0.5, 0)
		_curve(n, [start, elbow, tip], 0.26, 0.05, _wood(), 5)
		_limb(n, elbow, elbow + side * 0.8 + Vector3(0, 0.75, 0), 0.11, 0.0, _wood(), 4)
		# Arwah terperangkap tergantung di ujung dahan.
		var hang := elbow.lerp(tip, 0.6)
		var soul := hang + Vector3(0, -1.0, 0)
		_limb(n, hang, soul, 0.025, 0.025, _ivory(), 4)
		_gem(n, soul + Vector3(0, -0.25, 0), 0.2, 0.62, _spirit())
		_limb(n, soul + Vector3(0, 0.02, 0), soul + Vector3(0, -0.14, 0), 0.24, 0.24, _obsidian(), 5)
	# Wajah pada batang, menghadap depan.
	for side in [-1.0, 1.0]:
		_orb(n, Vector3(side * 0.36, 2.35, 0.82), 0.2, _spirit(), Vector3(1.0, 0.65, 0.6))
		_limb(n, Vector3(side * 0.1, 2.55, 0.9), Vector3(side * 0.7, 2.85, 0.72), 0.13, 0.03, _wood(), 5)
	_orb(n, Vector3(0, 1.5, 0.95), 0.34, _spirit(), Vector3(0.85, 1.35, 0.45))
	for side in [-1.0, 1.0]:
		_limb(n, Vector3(side * 0.16, 2.0, 1.1), Vector3(side * 0.1, 1.68, 1.12), 0.07, 0.0, _wood(), 4)
		_limb(n, Vector3(side * 0.14, 1.0, 1.08), Vector3(side * 0.09, 1.3, 1.1), 0.07, 0.0, _wood(), 4)
	_building(Cemetery.finish(n), at, 6.0, 6.0, 5.0)


## Tenggara: Portal Cakar, dua tangan iblis raksasa mengapit pusaran.
func _claw_portal() -> void:
	var at := Vector2(17.5, 12.0)
	_solid(at, 7.4, 1.8, 5.0)
	var n := Node3D.new()
	for side in [-1.0, 1.0]:
		var wrist := Vector3(side * 3.1, 1.3, 0)
		_limb(n, Vector3(side * 3.3, 0, 0), wrist, 0.95, 0.6, _blood(), 8)
		_orb(n, wrist + Vector3(-side * 0.05, 0.3, 0), 0.68, _blood(), Vector3(0.95, 1.15, 0.9), 10, 6)
		# Tiga jari melengkung membentuk lingkaran, plus ibu jari ke bawah.
		for f in 3:
			var z := (f - 1) * 0.55
			var reach: float = [0.85, 1.0, 0.8][f]
			var joint := Vector3(side * 3.35, 2.6 + reach * 0.5, z)
			var tip := Vector3(side * (1.9 - reach * 0.9), 4.0 + reach * 0.55, z * 0.6)
			_curve(n, [wrist + Vector3(0, 0.6, z * 0.7), joint, Vector3(side * 2.45, 3.6 + reach * 0.75, z * 0.85), tip], 0.33, 0.14, _blood())
			_limb(n, tip, tip + Vector3(-side * 0.65, -0.4, 0), 0.14, 0.0, _ivory(), 5)
			_orb(n, joint, 0.33, _blood())
		_curve(n, [wrist, Vector3(side * 2.1, 1.2, 0.1), Vector3(side * 1.55, 0.6, 0.15)], 0.3, 0.13, _blood())
		_limb(n, wrist + Vector3(side * 0.5, 0.2, 0), wrist + Vector3(side * 1.25, 0.9, 0), 0.22, 0.0, _obsidian(), 5)
		_limb(n, wrist + Vector3(0, -0.35, 0), wrist + Vector3(0, -0.1, 0), 0.72, 0.72, _obsidian(), 8)
		for k in 6:
			var a := TAU * k / 6.0
			_gem(n, wrist + Vector3(cos(a) * 0.74, -0.22, sin(a) * 0.74), 0.09, 0.34, _fire(), 4)
	# Cincin rune mengitari pusaran dan mata penjaga di puncak.
	var centre := Vector3(0, 2.45, 0)
	for i in 18:
		var a := TAU * i / 18.0
		var b := TAU * (i + 1) / 18.0
		_limb(n, centre + Vector3(cos(a), sin(a), 0) * 2.0, centre + Vector3(cos(b), sin(b), 0) * 2.0, 0.17, 0.17, _obsidian(), 6)
		if i % 3 == 0:
			_gem(n, centre + Vector3(cos(a), sin(a), 0) * 2.32, 0.16, 0.5, _violet())
	_orb(n, Vector3(0, 4.95, 0), 0.5, _bone(), Vector3(1.35, 0.85, 0.7), 12, 6)
	for face in [-1.0, 1.0]:
		_orb(n, Vector3(0, 4.95, face * 0.32), 0.27, _gold(), Vector3(1.2, 1.0, 0.5))
		_orb(n, Vector3(0, 4.95, face * 0.45), 0.13, _wood(), Vector3(0.45, 1.7, 0.4))
	_building(Cemetery.finish(n), at, 8.0, 2.4, 5.2)
	var swirl := QuadMesh.new()
	swirl.size = Vector2(3.0, 3.0)
	swirl.material = Look.lava()
	_place(swirl, Vector3(at.x, 2.45, at.y + 0.02))
	_place(swirl, Vector3(at.x, 2.45, at.y - 0.02), PI)


# --- Hiasan ------------------------------------------------------------------

func _crystals() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1313
	var n := Node3D.new()
	for i in CRYSTALS.size():
		var p := Vector3(CRYSTALS[i][0], 0, CRYSTALS[i][1])
		var tint: Material = [_ruby(), _violet(), _fire()][i % 3]
		_limb(n, p, p + Vector3(0, 0.25, 0), 0.62, 0.42, _rock(), 6)
		for k in 5:
			var a := TAU * k / 5.0 + rng.randf()
			var lean := Vector3(cos(a) * 0.42, 0, sin(a) * 0.42) if k > 0 else Vector3.ZERO
			var tall := 1.35 if k == 0 else rng.randf_range(0.45, 0.85)
			var base := p + lean * 0.35 + Vector3(0, 0.15, 0)
			var neck := base + lean * 0.7 + Vector3(0, tall * 0.7, 0)
			var r := 0.2 if k == 0 else 0.12
			_limb(n, base, neck, r, r * 0.85, tint if k % 2 == 0 else _obsidian(), 5)
			_limb(n, neck, neck + (neck - base).normalized() * tall * 0.3, r * 0.85, 0.0, tint, 5)
		_rects.append(Rect2(p.x - 0.45, p.z - 0.45, 0.9, 0.9))
		_collider(Vector3(0.9, 0.9, 0.9), p + Vector3(0, 0.45, 0))
	_place(Cemetery.finish(n))


## Obor roh: tulang punggung melingkar menjepit bola api melayang.
func _torches() -> void:
	var n := Node3D.new()
	for data in TORCHES:
		var p := Vector3(data[0], 0, data[1])
		_limb(n, p, p + Vector3(0, 0.22, 0), 0.34, 0.2, _rock(), 6)
		var pts := []
		for k in 7:
			var a := k * 0.9
			pts.append(p + Vector3(sin(a) * 0.16, 0.2 + k * 0.26, cos(a) * 0.16 - 0.16))
		_curve(n, pts, 0.11, 0.07, _ivory(), 5)
		var top: Vector3 = p + Vector3(0, 2.34, 0)
		for side in [-1.0, 1.0]:
			_curve(n, [pts[6], top + Vector3(side * 0.34, -0.28, 0), top + Vector3(side * 0.36, 0.14, 0), top + Vector3(side * 0.14, 0.42, 0)], 0.075, 0.01, _ivory(), 5)
		_gem(n, top, 0.19, 0.66, _fire())
		_gem(n, top, 0.11, 0.4, _gold())
	_place(Cemetery.finish(n))


## Lingkaran pemanggilan: cincin dan bintang lima menyala rata di tanah.
func _circles_of_summoning() -> void:
	for def in RIFTS:
		var n := Node3D.new()
		for at in def["spots"]:
			var p := Vector3(at[0], 0.04, at[1])
			for ring in [[1.35, 0.05, _ember()], [1.05, 0.028, _blood()]]:
				for i in 16:
					var a := TAU * i / 16.0
					var b := TAU * (i + 1) / 16.0
					_limb(n, p + Vector3(cos(a), 0, sin(a)) * ring[0], p + Vector3(cos(b), 0, sin(b)) * ring[0], ring[1], ring[1], ring[2], 4)
			for i in 5:
				var a := TAU * i / 5.0 - PI / 2
				var b := TAU * (i + 2) / 5.0 - PI / 2
				_limb(n, p + Vector3(cos(a), 0, sin(a)) * 1.05, p + Vector3(cos(b), 0, sin(b)) * 1.05, 0.028, 0.028, _ember(), 4)
				var tip := p + Vector3(cos(a), 0, sin(a)) * 1.55
				_limb(n, tip, tip + Vector3(cos(a) * 0.22, 0.42, sin(a) * 0.22), 0.11, 0.0, _obsidian(), 4)
		_place(Cemetery.finish(n, false))
		var zone = GraveZone.new()
		zone.idle_tone = Color(1.0, 0.38, 0.05)
		zone.warn_tone = Color(1.0, 0.95, 0.55)
		zone.setup(def["id"], def["wave"], def["spots"])
		add_child(zone)
		zones.append(zone)


## Gerbang: dua taring raksasa bertemu, segel menyala, dan rantai.
func _arches() -> void:
	for data in ARCHES:
		var n := Node3D.new()
		var gate := Node3D.new()
		gate.position = Vector3(data[0], 0, data[1])
		gate.rotation.y = data[2]
		n.add_child(gate)
		for side in [-1.0, 1.0]:
			_curve(gate, [Vector3(side * 3.4, 0, 0), Vector3(side * 3.6, 2.0, 0), Vector3(side * 2.5, 3.8, 0), Vector3(side * 0.35, 4.55, 0)], 0.85, 0.08, _ivory(), 8)
			_limb(gate, Vector3(side * 3.4, 0, 0.3), Vector3(side * 4.1, 1.5, 0.1), 0.6, 0.05, _rock(), 5)
			_chain(gate, Vector3(side * 3.2, 2.6, 0.15), Vector3(-side * 2.6, 0.4, 0.15), 0.35, _obsidian())
			for k in 4:
				var from := Vector3(side * [3.55, 3.3, 2.5, 1.4][k], [1.4, 2.7, 3.8, 4.35][k], 0)
				_limb(gate, from, from + Vector3(side * [0.9, 0.8, 0.55, 0.2][k], [0.35, 0.65, 0.85, 0.9][k], 0), 0.24, 0.0, _obsidian(), 4)
		var seal := Vector3(0, 1.9, 0.25)
		for side in [-1.0, 1.0]:
			_chain(gate, seal + Vector3(side * 0.75, 0.7, 0), Vector3(side * 1.9, 4.0, 0.1), 0.05, _ivory())
			_chain(gate, seal + Vector3(side * 0.95, -0.3, 0), Vector3(side * 3.45, 0.9, 0.3), 0.15, _ivory())
		for i in 14:
			var a := TAU * i / 14.0
			var b := TAU * (i + 1) / 14.0
			_limb(gate, seal + Vector3(cos(a), sin(a), 0), seal + Vector3(cos(b), sin(b), 0), 0.11, 0.11, _fire(), 5)
		_gem(gate, seal, 0.55, 1.7, _violet(), 6)
		_orb(gate, Vector3(0, 4.55, 0), 0.34, _ruby())
		_place(Cemetery.finish(n))


## Tulang berserakan dan bebatuan kecil.
func _bones() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var n := Node3D.new()
	for i in 60:
		var p := _spot(rng)
		var a := rng.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		match i % 3:
			0:    # rusuk patah mencuat
				for k in 3:
					var base := p + out * (k - 1) * 0.28
					_curve(n, [base, base + Vector3(-out.z * 0.14, 0.26, out.x * 0.14), base + Vector3(-out.z * 0.42, 0.3, out.x * 0.42)], 0.05, 0.01, _bone(), 4)
			1:    # batu runcing
				_limb(n, p, p + out * 0.16 + Vector3(0, rng.randf_range(0.25, 0.55), 0), 0.2, 0.0, _obsidian(), 4)
				_limb(n, p + out * 0.26, p + out * 0.4 + Vector3(0, 0.18, 0), 0.12, 0.0, _ash(), 4)
			2:    # tulang panjang
				_limb(n, p + Vector3(0, 0.05, 0) - out * 0.3, p + Vector3(0, 0.05, 0) + out * 0.3, 0.045, 0.045, _bone(), 5)
				_orb(n, p + Vector3(0, 0.05, 0) + out * 0.33, 0.09, _bone(), Vector3.ONE, 6, 2)
	_place(Cemetery.finish(n, false))


## Di luar tebing: gunung api, tangan terantai muncul dari lautan lahar, dan batu melayang.
func _abyss() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2207
	for data in [[-41.0, -34.0, 9.0], [-13.0, -37.0, 6.5], [16.0, -38.0, 11.0], [43.0, -27.0, 7.0], [-44.0, 6.0, 8.0], [44.0, 14.0, 9.5]]:
		var n := Node3D.new()
		var p := Vector3(data[0], 0, data[1])
		var h: float = data[2]
		_limb(n, p, p + Vector3(0, h, 0), h * 0.85, h * 0.2, _rock(), 9)
		_orb(n, p + Vector3(0, h, 0), h * 0.19, _fire(), Vector3(1.0, 0.35, 1.0), 9, 4)
		# Lelehan tebal dan pendek dari bibir kawah, menempel di lereng.
		for i in 7:
			var a := TAU * i / 7.0 + rng.randf_range(-0.2, 0.2)
			var out := Vector3(cos(a), 0, sin(a))
			var drop := rng.randf_range(0.12, 0.34)
			_limb(n, p + out * h * 0.19 + Vector3(0, h * 1.0, 0), p + out * h * (0.2 + 0.65 * drop) + Vector3(0, h * (1.0 - drop), 0), h * 0.055, h * 0.008, _ember(), 5)
		_place(Cemetery.finish(n, false))
	for data in [[-35.0, -14.0, 0.6], [35.5, -6.0, -0.5], [-34.0, 17.0, -0.3], [20.0, -30.0, 0.2]]:
		var n := Node3D.new()
		var p := Vector3(data[0], 0, data[1])
		_limb(n, p, p + Vector3(0, 3.0, 0), 1.1, 0.75, _blood(), 7)
		for f in 4:
			var x := (f - 1.5) * 0.6
			var tip := p + Vector3(x * 1.7, 5.3 - absf(f - 1.5) * 0.3, data[2])
			_curve(n, [p + Vector3(x * 0.6, 3.0, 0), p + Vector3(x * 1.4, 4.4, -data[2]), tip], 0.33, 0.14, _blood(), 6)
			_limb(n, tip, tip + Vector3(0, 0.55, data[2]), 0.14, 0.0, _obsidian(), 4)
		_limb(n, p + Vector3(0, 2.2, 0), p + Vector3(0, 2.6, 0), 1.0, 1.0, _obsidian(), 8)
		_chain(n, p + Vector3(0, 2.4, 0), p + Vector3(data[2] * 8.0, 0.1, 3.0), 0.4, _obsidian())
		_place(Cemetery.finish(n))
	for i in 14:
		var n := Node3D.new()
		var side := i % 3
		var p := Vector3(rng.randf_range(-34, 34), rng.randf_range(2.0, 6.0), rng.randf_range(-33, -28))
		if side > 0:
			p = Vector3(rng.randf_range(33, 40) * (1 if side == 1 else -1), p.y, rng.randf_range(-22, 22))
		var s := rng.randf_range(0.7, 1.7)
		_limb(n, p, p - Vector3(0, s * 1.8, 0), s, 0.05, _ash(), 6)
		_limb(n, p, p + Vector3(0, s * 0.35, 0), s, s * 0.6, _rock(), 6)
		_gem(n, p + Vector3(0, s * 0.9, 0), s * 0.25, s * 1.2, _violet() if i % 2 else _ruby())
		_place(Cemetery.finish(n, false))


## Pendar lembut pada obor, jantung, dan portal.
func _glows() -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = Look.halo()
	m.albedo_color = Color(1.0, 0.36, 0.06, 0.55)
	m.disable_fog = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2.4, 2.4)
	quad.material = m
	var list: Array = []
	for t in TORCHES:
		list.append(Transform3D(Basis(), Vector3(t[0], 2.34, t[1])))
	_scatter(quad, list)
	foliage.pop_back()


## Bara beterbangan pelan di seluruh arena.
func _embers() -> void:
	var dot := QuadMesh.new()
	dot.size = Vector2(0.07, 0.07)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = Look.halo()
	dot.material = m
	var p := CPUParticles3D.new()
	p.mesh = dot
	p.amount = 120
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(29, 0.3, 23)
	p.direction = Vector3(0.3, 1, 0.1)
	p.spread = 25.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.8
	p.scale_amount_min = 0.7
	p.scale_amount_max = 2.0
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.8, 0.2, 0.0))
	fade.set_color(1, Color(1.0, 0.15, 0.02, 0.0))
	fade.add_point(0.2, Color(1.0, 0.6, 0.12, 1.0))
	fade.add_point(0.7, Color(1.0, 0.3, 0.05, 0.8))
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position.y = 0.2
	p.set_meta("no_bake", true)
	add_child(p)
	foliage.append(p)
