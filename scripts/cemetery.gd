extends Node3D
## Arena pemakaman 60 x 48 m dengan empat gerbang dan grid navigasi.

const GateScene := preload("res://scenes/Gate.tscn")
const GateScript := preload("res://scripts/gate.gd")
const Cemetery := preload("res://scripts/cemetery_kit.gd")
const Occluder := preload("res://scripts/occluder.gd")
const CELL := 0.5
const CLEARANCE := 0.62
const GATE_DEFS := [
	{"id": "G1", "pos": Vector3(0, 0, -24), "yaw": 0.0, "wave": 1},
	{"id": "G2", "pos": Vector3(0, 0, 24), "yaw": PI, "wave": 1},
	{"id": "G3", "pos": Vector3(30, 0, 6), "yaw": -PI / 2, "wave": 5},
	{"id": "G4", "pos": Vector3(-30, 0, -6), "yaw": PI / 2, "wave": 10},
]

## Jalan batu (x,z lokal); dipakai saat memanggang arena_mask.png.
const PATHS: Array[Rect2] = [Rect2(-29, -7.7, 58, 2.2), Rect2(-29, 5.5, 58, 2.2), Rect2(-1.7, -24, 3.4, 20), Rect2(-1.7, 4, 3.4, 20),
	Rect2(-7.9, -5.5, 1.8, 11), Rect2(6.1, -5.5, 1.8, 11), Rect2(-5, 8.7, 10, 4.2), Rect2(-5.4, -3.6, 10.8, 7.2)]
const LANTERNS := [[-16.0, -5.0, 0.0], [16.0, -5.0, PI], [-16.0, 5.2, 0.0], [16.0, 5.2, PI], [-2.3, 10.0, 0.0], [2.3, -10.0, PI], [-2.3, -18.0, 0.0],
	[2.3, 18.0, PI], [-26.0, -5.0, 0.0], [26.0, -7.8, PI]]

var gates: Array = []
var astar := AStarGrid2D.new()
var sun: DirectionalLight3D
var occluders: Array = []
var foliage: Array = []     # hiasan yang disembunyikan pada grafis hemat
var _rects: Array[Rect2] = []      # penghalang kotak (x,z lokal)
var _circles: Array[Vector3] = []  # x, z, radius
var _walk: Array[Rect2] = []


func _ready() -> void:
	_ground()
	_walls()
	_landmarks()
	_graves()
	_scenery()
	_litter()
	for def in GATE_DEFS:
		var gate = GateScene.instantiate()
		gate.setup(def["id"], def["wave"])
		gate.position = def["pos"]
		gate.rotation.y = def["yaw"]
		add_child(gate)
		gates.append(gate)
		var basis_y := Basis(Vector3.UP, def["yaw"])
		_walk.append(_rot_rect(basis_y, def["pos"], Vector2(0, (1.6 - GateScript.DEPTH) / 2.0), Vector2(GateScript.HALF * 2, GateScript.DEPTH + 1.6)))
		for b in GateScript.BAFFLES:
			_rects.append(_rot_rect(basis_y, def["pos"], Vector2(b.x, b.y), Vector2(b.z, 0.3)))
	_walk.append(Rect2(-30, -24, 60, 48))
	_build_grid()
	# Bulan tanpa bayangan langsung: bayangan bangunan sudah dipanggang di arena_light.png.
	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-40), deg_to_rad(122), 0)
	sun.light_energy = 1.25
	sun.light_color = Color("e4ecff")
	sun.shadow_enabled = false
	add_child(sun)
	_halos()


func _rot_rect(b: Basis, origin: Vector3, center: Vector2, size: Vector2) -> Rect2:
	var c := origin + b * Vector3(center.x, 0, center.y)
	var s := (b * Vector3(size.x, 0, size.y)).abs()
	return Rect2(c.x - s.x / 2, c.z - s.z / 2, s.x, s.z)


func _place(mesh: Mesh, pos := Vector3.ZERO, yaw := 0.0, scale := 1.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.rotation.y = yaw
	node.scale = Vector3.ONE * scale
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Look.dress(node)
	add_child(node)
	return node


func _collider(size: Vector3, pos: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	Build.body(self, shape, pos, Build.WORLD)


func _ground() -> void:
	_collider(Vector3(60, 0.4, 48), Vector3(0, -0.2, 0))
	var plane := PlaneMesh.new()
	plane.size = Vector2(96, 84)
	_place(plane).material_override = Look.ground()
	# Digambar setelah bangunan, jadi piksel yang tertutup tidak dihitung dua kali.
	Look.ground().render_priority = 1
	# Rumpun rumput dibagi per petak supaya yang di luar layar tidak digambar.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var chunks := {}
	for i in 1900:
		var p := Vector2(rng.randf_range(-33, 33), rng.randf_range(-27, 27))
		var on_path := false
		for r in PATHS:
			on_path = on_path or r.grow(0.15).has_point(p)
		if on_path:
			continue
		var key := Vector2i((p / 11.0).floor())
		if not chunks.has(key):
			chunks[key] = []
		var tilt := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.5))
		chunks[key].append(Transform3D(tilt, Vector3(p.x, -0.01, p.y)))
	var tuft := _tuft()
	for key in chunks:
		_scatter(tuft, chunks[key])


## Satu rumpun: 6 helai lebar melengkung.
func _tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf() * 0.6
		var out := Vector3(cos(a), 0, sin(a))
		var wide := Vector3(-out.z, 0, out.x) * 0.034
		var foot := out * rng.randf_range(0.02, 0.06)
		var tall := rng.randf_range(0.17, 0.33)
		var mid := foot + out * 0.04 + Vector3(0, tall * 0.42, 0)
		var tip := foot + out * rng.randf_range(0.12, 0.20) + Vector3(0, tall, 0)
		var shade := Color("36b36c").lerp(Color("b4ea6e"), rng.randf())
		_blade(st, [foot, mid - wide, tip, mid + wide], [0.0, 0.45, 1.0, 0.45], shade, 0.0)
	return _plant(st)


## Helai belah ketupat (dua segitiga); `high` = terang tiap titik, `glow` 1 untuk kelopak yang menyala.
func _blade(st: SurfaceTool, p: Array, high: Array, shade: Color, glow: float) -> void:
	for t in [[0, 1, 2], [0, 2, 3]]:
		for k in t:
			st.set_color(shade)
			st.set_uv(Vector2(glow, high[k]))
			st.set_normal(Vector3.UP)
			st.add_vertex(p[k])


func _plant(st: SurfaceTool) -> ArrayMesh:
	st.index()
	var mesh := st.commit()
	mesh.surface_set_material(0, Look.grass())
	return mesh


## Bunga lima kelopak; warnanya dari tiap salinan.
func _flower() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := Vector3(0.02, 0.24, 0)
	for i in 5:
		var a := TAU * i / 5.0
		var out := Vector3(cos(a), 0.18, sin(a))
		var side := Vector3(-sin(a), 0, cos(a)) * 0.045
		_blade(st, [top, top + out * 0.07 - side, top + out * 0.125, top + out * 0.07 + side], [0.7, 1.0, 1.0, 1.0], Color.WHITE, 0.9)
	for i in 4:
		var a := TAU * i / 4.0
		st.set_color(Color(1.4, 1.1, 0.35))
		var k := Vector3(cos(a), 0, sin(a)) * 0.034
		var next := Vector3(cos(a + TAU / 4), 0, sin(a + TAU / 4)) * 0.034
		for p in [top + Vector3(0, 0.035, 0), top + k + Vector3(0, 0.025, 0), top + next + Vector3(0, 0.025, 0)]:
			st.set_uv(Vector2(0.9, 1.0))
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
	return _plant(st)


## Jamur menyala berpayung bulat.
func _mushroom() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in [[Vector3.ZERO, 0.15, 0.17], [Vector3(0.14, 0, 0.05), 0.09, 0.11]]:
		var at: Vector3 = part[0]
		var r: float = part[1]
		var h: float = part[2]
		for i in 7:
			var a := TAU * i / 7.0
			var b := TAU * (i + 1) / 7.0
			var u := Vector3(cos(a), 0, sin(a))
			var w := Vector3(cos(b), 0, sin(b))
			var rings := [[0.30, 0.0, 0.1], [0.24, h, 0.8], [1.0, h, 0.45], [0.62, h + r * 0.6, 0.9], [0.0, h + r * 0.75, 1.0]]
			for k in 4:
				var low: Array = rings[k]
				var top: Array = rings[k + 1]
				for v in [[u, low], [w, low], [u, top], [w, low], [w, top], [u, top]]:
					st.set_color(Color.WHITE if k > 0 else Color(0.9, 0.85, 1.0))
					st.set_uv(Vector2(0.75 if k > 0 else 0.0, v[1][2]))
					st.set_normal(Vector3.UP)
					st.add_vertex(at + v[0] * r * v[1][0] + Vector3(0, v[1][1], 0))
	return _plant(st)


## Pendar lembut di sekitar lentera: pengganti murah untuk efek glow layar penuh.
func _halos() -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = Look.halo()
	m.albedo_color = Color(1.0, 0.55, 0.2, 0.5)
	m.disable_fog = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2.4, 2.4)
	quad.material = m
	var list: Array = []
	for l in LANTERNS:
		list.append(Transform3D(Basis(), Vector3(l[0], 2.34, l[1]) + Basis(Vector3.UP, l[2]) * Vector3(0.42, 0, 0)))
	_scatter(quad, list)
	foliage.pop_back()


## Tembok bata rendah berpagar besi di sekeliling; collider setinggi 5 m tetap.
func _wall(x0: float, x1: float, z0: float, z1: float) -> void:
	_collider(Vector3(x1 - x0, 5.0, z1 - z0), Vector3((x0 + x1) / 2, 2.5, (z0 + z1) / 2))
	var n := Node3D.new()
	var along_x := x1 - x0 > z1 - z0
	var from := Vector3(x0, 0, (z0 + z1) / 2) if along_x else Vector3((x0 + x1) / 2, 0, z0)
	var to := Vector3(x1, 0, (z0 + z1) / 2) if along_x else Vector3((x0 + x1) / 2, 0, z1)
	var length := from.distance_to(to)
	var mid := (from + to) / 2.0
	var size := Vector3(length, 0.7, 0.46) if along_x else Vector3(0.46, 0.7, length)
	Cemetery._box(n, size, mid + Vector3(0, 0.35, 0), Cemetery.surface("brick"))
	Cemetery._box(n, size * Vector3(1.0 if along_x else 1.25, 0.16, 1.25 if along_x else 1.0), mid + Vector3(0, 0.75, 0), Cemetery.surface("stone"))
	Cemetery.fence(n, from, to, 0.82, 0.8)
	var count := int(length / 4.5)
	for i in count + 1:
		Cemetery.pillar(n, from.lerp(to, float(i) / maxf(1.0, count)), 1.55)
	_place(Cemetery.finish(n))


func _walls() -> void:
	_wall(-30.6, -2.7, -24.6, -24.0)
	_wall(2.7, 30.6, -24.6, -24.0)
	_wall(-30.6, -2.7, 24.0, 24.6)
	_wall(2.7, 30.6, 24.0, 24.6)
	_wall(30.0, 30.6, -24.0, 3.3)
	_wall(30.0, 30.6, 8.7, 24.0)
	_wall(-30.6, -30.0, -24.0, -8.7)
	_wall(-30.6, -30.0, -3.3, 24.0)


func _building(mesh: Mesh, center: Vector2, width: float, depth: float, height: float, yaw := 0.0) -> void:
	var node = Occluder.new()
	node.mesh = mesh
	node.position = Vector3(center.x, 0, center.y)
	node.rotation.y = yaw
	node.setup(Rect2(center.x - width / 2, center.y - depth / 2, width, depth), height)
	add_child(node)
	occluders.append(node)


func _solid(center: Vector2, width: float, depth: float, height: float) -> void:
	_rects.append(Rect2(center.x - width / 2, center.y - depth / 2, width, depth))
	_collider(Vector3(width, height, depth), Vector3(center.x, height / 2, center.y))


## Ukuran dan posisi penghalang sama dengan rancangan arena: rute zombie tidak berubah.
func _landmarks() -> void:
	# A: mausoleum keluarga.
	var i := 0
	for x in [-19.8, -12.0]:
		_solid(Vector2(x, -13.2), 4.2, 8.4, 3.6)
		_building(Cemetery.mausoleum(i), Vector2(x, -13.2), 4.2, 8.4, 3.8)
		i += 1
	# B: kubah makam bermalaikat.
	for x in [12.0, 20.4]:
		var shape := CylinderShape3D.new()
		shape.radius = 2.4
		shape.height = 4.8
		Build.body(self, shape, Vector3(x, 2.4, -13.2), Build.WORLD)
		_circles.append(Vector3(x, -13.2, 2.4))
		_building(Cemetery.rotunda(), Vector2(x, -13.2), 4.8, 4.8, 4.6)
	# C: petak makam keluarga berpagar besi.
	for x in [-19.8, -12.0]:
		_solid(Vector2(x, 13.2), 4.2, 7.2, 2.7)
		_family_plot(Vector3(x, 0, 13.2), int(absf(x)))
	# D: deretan makam batu bertingkat.
	for x in [12.0, 20.4]:
		_solid(Vector2(x, 13.2), 4.2, 7.8, 1.6)
		_tomb_terrace(Vector3(x, 0, 13.2), int(x))
	# E: kapel di tengah.
	_solid(Vector2(0, 0), 9.6, 6.0, 6.0)
	_building(Cemetery.chapel(), Vector2.ZERO, 9.6, 6.0, 5.2)


func _family_plot(at: Vector3, variant: int) -> void:
	var n := Node3D.new()
	Cemetery._box(n, Vector3(4.2, 0.2, 7.2), Vector3(0, 0.1, 0), Cemetery.surface("cobble"))
	var corners := [Vector3(-2.0, 0, -3.5), Vector3(2.0, 0, -3.5), Vector3(2.0, 0, 3.5), Vector3(-2.0, 0, 3.5)]
	for k in 4:
		Cemetery.fence(n, corners[k], corners[(k + 1) % 4], 0.18, 0.75)
		Cemetery.pillar(n, corners[k], 0.95)
	for row in 3:
		for col in 2:
			var p := Vector3(-0.95 + col * 1.9, 0.2, -2.7 + row * 2.2)
			var style := row * 2 + col + variant
			Cemetery.headstone(n, p, style, 0.0, 0.05 if style % 3 == 0 else 0.0)
			if row < 2 or col == 0:
				Cemetery.grave(n, p, style + 1, 0.0)
	Cemetery.candles(n, Vector3(0, 0.2, 2.9), 7)
	_place(Cemetery.finish(n), at)


func _tomb_terrace(at: Vector3, variant: int) -> void:
	var n := Node3D.new()
	Cemetery._box(n, Vector3(4.2, 0.3, 7.8), Vector3(0, 0.15, 0), Cemetery.surface("stone_dark"), Vector3.ZERO, 0.06)
	for row in 3:
		for col in 2:
			var p := Vector3(-1.0 + col * 2.0, 0.3, -2.55 + row * 2.55)
			Cemetery._box(n, Vector3(1.25, 0.62, 2.0), p + Vector3(0, 0.31, 0), Cemetery.surface("stone" if (row + col + variant) % 2 else "brick"), Vector3.ZERO, 0.06)
			Cemetery._box(n, Vector3(1.45, 0.16, 2.2), p + Vector3(0, 0.7, 0), Cemetery.surface("marble"), Vector3(0, 0.0 if (row + col) % 3 else 0.06, 0), 0.05)
			Cemetery._box(n, Vector3(0.16, 0.06, 1.2), p + Vector3(0, 0.81, 0), Cemetery.surface("stone"))
			Cemetery._box(n, Vector3(0.7, 0.06, 0.16), p + Vector3(0, 0.815, -0.25), Cemetery.surface("stone"))
	Cemetery.headstone(n, Vector3(0, 0.3, -3.55), 2, 0.0, 0.0)
	Cemetery.candles(n, Vector3(0, 0.3, 3.4), 6)
	Cemetery.candles(n, Vector3(0.05, 0.3, -1.25), 4)
	_place(Cemetery.finish(n), at)


## Deretan nisan berdiri (penghalang rendah: peluru lewat di atasnya) beserta kuburnya.
func _graves() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1931
	var n := Node3D.new()
	var rows := [[-21.0, -27.0, -8.0], [-21.0, 8.0, 27.0], [18.6, -27.0, -8.0], [18.6, 8.0, 27.0], [-2.6, -27.0, -19.0], [-2.6, 19.0, 27.0]]
	for row in rows:
		var z: float = row[0]
		var x: float = row[1]
		while x <= row[2]:
			var style := rng.randi() % 20
			var tilt := rng.randf_range(-0.09, 0.09) if style % 4 == 0 else 0.0
			var p := Vector3(x, 0, z)
			Cemetery.headstone(n, p, style, rng.randf_range(-0.08, 0.08), tilt)
			Cemetery.grave(n, p, rng.randi() % 12, 0.0)
			if style % 6 == 0:
				Cemetery.candles(n, p + Vector3(0.45, 0, 0.35), 3)
			_rects.append(Rect2(x - 0.3, z - 0.15, 0.6, 0.3))
			_collider(Vector3(0.6, 0.9, 0.25), Vector3(x, 0.45, z))
			x += 2.7
	_place(Cemetery.finish(n))


func _scenery() -> void:
	# Pohon mati di sudut dan di luar tembok.
	var trees := [[-28.2, -22.2], [28.2, -22.2], [-28.2, 22.2], [28.2, 22.2], [-34, -16], [-33, 9], [34, -12], [33.5, 17],
		[-20, -28], [-9, -29.5], [11, -28.5], [23, -29], [-24, 28.5], [-11, 29], [10, 29.5], [21, 28]]
	for i in trees.size():
		var t: Array = trees[i]
		_place(Cemetery.dead_tree(i % 3, i > 3), Vector3(t[0], 0, t[1]), i * 1.7, 0.85 + (i % 4) * 0.1)
	var n := Node3D.new()
	for data in LANTERNS:
		Cemetery.lantern_post(n, Vector3(data[0], 0, data[1]), data[2])
	# Peti mati terbuka, gerobak tanah, dan lubang galian.
	for data in [[-25.0, -16.0, 0.4], [25.5, 14.0, -0.6]]:
		var pit := Vector3(data[0], 0, data[1])
		Cemetery._box(n, Vector3(1.3, 0.03, 2.3), pit + Vector3(0, 0.015, 0), Cemetery.Kit.mat(Color("2a1440"), 1.0), Vector3(0, data[2], 0))
		Cemetery._blob(n, pit + Vector3(1.3, 0, 0), 0.8, Cemetery.surface("soil"), Vector3(0.9, 0.45, 1.3))
		Cemetery._box(n, Vector3(0.8, 0.12, 2.0), pit + Vector3(-1.2, 0.1, 0.2), Cemetery.Kit.mat(Color("c4633a"), 0.8, 0.0, "wood"), Vector3(0, data[2] + 0.5, 0))
	_place(Cemetery.finish(n))


## Hiasan rendah yang bisa dilangkahi: kubur datar, semak, batu, daun gugur.
func _litter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var n := Node3D.new()
	# Kubur datar tambahan di lapangan antara bangunan dan jalan.
	for area in [Rect2(-27, -5, 19, 8), Rect2(8, -5, 19, 8), Rect2(-9, -18.5, 4, 9), Rect2(5, -18.5, 4, 9), Rect2(-9, 8.5, 2.5, 8), Rect2(6.5, 8.5, 2.5, 8)]:
		var x: float = area.position.x + 0.8
		while x < area.end.x:
			var z: float = area.position.y + 0.2
			while z + 1.8 < area.end.y:
				if rng.randf() < 0.55:
					var p := Vector3(x + rng.randf_range(-0.2, 0.2), 0, z + rng.randf_range(-0.2, 0.2))
					var style := rng.randi() % 12
					Cemetery.grave(n, p, style, rng.randf_range(-0.1, 0.1))
					# Plakat nisan rata tanah.
					Cemetery._box(n, Vector3(0.6, 0.1, 0.28), p + Vector3(0, 0.05, 0.02), Cemetery.surface("stone"), Vector3(-0.2, 0, rng.randf_range(-0.1, 0.1)))
				z += 3.4
			x += 2.6
	# Batu pinggir jalan.
	for z in [-6.6, 6.6]:
		var x := -29.0
		while x <= 29.0:
			for side in [-1.22, 1.22]:
				Cemetery._box(n, Vector3(rng.randf_range(0.35, 0.6), 0.09, 0.2), Vector3(x + rng.randf_range(-0.15, 0.15), 0.035, z + side), Cemetery.surface("stone_dark"), Vector3(0, rng.randf_range(-0.2, 0.2), 0))
			x += 0.85
	_place(Cemetery.finish(n, false))
	# Labu ukir di kaki tembok dekat gerbang, di jalur yang memang tidak bisa dilewati.
	var gourds := Node3D.new()
	for data in [[-3.75, -23.65, 0.2, 1.3], [3.8, -23.65, -0.2, 1.0], [4.4, -23.6, -0.3, 0.75], [-3.8, 23.65, PI, 1.0], [3.75, 23.65, PI, 1.35], [-4.4, 23.6, PI, 0.7],
			[29.65, 2.3, -PI / 2, 1.3], [29.65, 9.8, -PI / 2, 1.0], [-29.65, -9.8, PI / 2, 1.3], [-29.65, -2.2, PI / 2, 1.0]]:
		Cemetery.pumpkin(gourds, Vector3(data[0], 0, data[1]), data[3], data[2])
	_place(Cemetery.finish(gourds))
	# Semak bulat di kaki tembok.
	var bush := _bush()
	var bushes: Array = []
	for i in 170:
		var edge := rng.randi() % 4
		var p := Vector3(rng.randf_range(-29, 29), 0.08, (-23.5 if edge == 0 else 23.5) + rng.randf_range(-0.2, 0.2))
		if edge > 1:
			p = Vector3((-29.5 if edge == 2 else 29.5) + rng.randf_range(-0.2, 0.2), 0.08, rng.randf_range(-23, 23))
			if absf(p.z - (-6.0 if edge == 2 else 6.0)) < 3.4:
				continue
		elif absf(p.x) < 3.4:
			continue
		for k in 3:
			bushes.append(Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.6, 1.4)), p + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.25, 0.25))))
	_scatter(bush, bushes, ["2fa565", "45bd6b", "6bd06e", "239073"])
	# Bunga, jamur menyala, dan daun gugur berwarna.
	var flowers: Array = []
	for i in 90:
		var p := _lawn_spot(rng)
		for k in rng.randi_range(2, 5):
			flowers.append(_stand(rng, p + Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6)), 0.8, 1.35))
	_scatter(_flower(), flowers, ["ff5fa2", "ffd23f", "8fe8ff", "ffffff", "c58bff", "ff8a4a"])
	var caps: Array = []
	for i in 80:
		caps.append(_stand(rng, _lawn_spot(rng), 0.8, 1.7))
	_scatter(_mushroom(), caps, ["6ff0f0", "ff9ad8", "c0b4ff"])
	var leaves: Array = []
	for i in 900:
		leaves.append(_stand(rng, Vector3(rng.randf_range(-29, 29), 0.014, rng.randf_range(-23, 23)), 0.8, 1.6))
	_scatter(_leaf(), leaves, ["ff6f9f", "ff9a4a", "d779ff", "ffcf5a"])


func _stand(rng: RandomNumberGenerator, at: Vector3, small: float, big: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(small, big)), at)


## Titik acak di rumput: bukan di jalan dan bukan di dalam bangunan.
func _lawn_spot(rng: RandomNumberGenerator) -> Vector3:
	for i in 20:
		var p := Vector2(rng.randf_range(-28.5, 28.5), rng.randf_range(-22.5, 22.5))
		var free := true
		for r in PATHS:
			free = free and not r.grow(0.7).has_point(p)
		for r in _rects:
			free = free and not r.grow(0.25).has_point(p)
		for c in _circles:
			free = free and p.distance_to(Vector2(c.x, c.y)) > c.z + 0.4
		if free:
			return Vector3(p.x, 0, p.y)
	return Vector3(28.5, 0, 22.5)


## Semak bulat bergradasi: bawah gelap, atas terang.
func _bush() -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radius = 0.30
	ball.height = 0.46
	ball.radial_segments = 7
	ball.rings = 3
	var arrays := ball.get_mesh_arrays()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	for p in arrays[Mesh.ARRAY_VERTEX]:
		colors.append(Color.WHITE)
		uv.append(Vector2(0, snappedf(clampf(p.y / 0.46 + 0.5, 0.0, 1.0), 0.5)))
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, Look.grass())
	return mesh


## Daun gugur berujung lancip dan sedikit terlipat.
func _leaf() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := [Vector3(-0.08, 0, 0), Vector3(-0.03, 0.014, -0.036), Vector3(0.03, 0.012, -0.03), Vector3(0.09, 0.004, 0), Vector3(0.03, 0.012, 0.03), Vector3(-0.03, 0.014, 0.036)]
	for i in range(1, 5):
		for k in [0, i, i + 1]:
			st.set_color(Color.WHITE)
			st.set_uv(Vector2(0.4, 1.0 if i < 3 else 0.5))
			st.set_normal(Vector3.UP)
			st.add_vertex(rim[k])
	return _plant(st)


## Banyak salinan satu mesh dalam satu perintah gambar; `tones` = pilihan warna tiap salinan.
func _scatter(mesh: Mesh, list: Array, tones: Array = ["ffffff"]) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = list.size()
	for i in list.size():
		var tone := Color(tones[(i * 7 + i / 5) % tones.size()] as String)
		multi.set_instance_color(i, tone.darkened((i * 7 % 10) * 0.03))
		multi.set_instance_transform(i, list[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	foliage.append(node)


## First person melihat seluruh peta; rumput dan bunga yang jauh tidak terbaca lagi, jadi dilewati.
func set_far(limited: bool) -> void:
	for node in foliage:
		node.visibility_range_end = 30.0 if limited else 0.0


func set_detail(low: bool) -> void:
	for node in foliage:
		node.visible = not low


## Bangunan yang menutupi salah satu titik (koordinat dunia) dibuat tembus pandang.
func update_occlusion(points: Array) -> void:
	for node in occluders:
		var hidden := false
		for p in points:
			if node.area.has_point(Vector2(p.x - global_position.x, p.z - global_position.z)):
				hidden = true
				break
		node.set_faded(hidden)


# --- Navigasi --------------------------------------------------------------

func _build_grid() -> void:
	astar.region = Rect2i(-84, -72, 168, 144)
	astar.cell_size = Vector2(CELL, CELL)
	astar.offset = Vector2(CELL / 2, CELL / 2)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for ix in range(-84, 84):
		for iz in range(-72, 72):
			var p := Vector2(ix * CELL + CELL / 2, iz * CELL + CELL / 2)
			if not _is_free(p):
				astar.set_point_solid(Vector2i(ix, iz), true)


func _is_free(p: Vector2) -> bool:
	var inside := false
	for r in _walk:
		if r.grow(-CLEARANCE).has_point(p):
			inside = true
			break
	if not inside:
		return false
	for r in _rects:
		if r.grow(CLEARANCE).has_point(p):
			return false
	for c in _circles:
		if p.distance_to(Vector2(c.x, c.y)) < c.z + CLEARANCE:
			return false
	return true


func _cell_of(p: Vector2) -> Vector2i:
	var id := Vector2i(int(floor(p.x / CELL)), int(floor(p.y / CELL)))
	id = id.clamp(astar.region.position, astar.region.end - Vector2i.ONE)
	if not astar.is_point_solid(id):
		return id
	for radius in range(1, 6):
		var best := id
		var best_d := INF
		for dx in range(-radius, radius + 1):
			for dz in range(-radius, radius + 1):
				var c := id + Vector2i(dx, dz)
				if astar.region.has_point(c) and not astar.is_point_solid(c):
					var d := p.distance_squared_to(astar.get_point_position(c))
					if d < best_d:
						best_d = d
						best = c
		if best_d < INF:
			return best
	return id


func clear_line(a: Vector2, b: Vector2) -> bool:
	var dist := a.distance_to(b)
	var steps := int(dist / 0.25) + 1
	for i in range(1, steps):
		var p := a.lerp(b, float(i) / steps)
		var id := Vector2i(int(floor(p.x / CELL)), int(floor(p.y / CELL)))
		if not astar.region.has_point(id) or astar.is_point_solid(id):
			return false
	return true


## Jalur dalam koordinat dunia. Kosong bila tidak terjangkau.
func find_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var a := Vector2(from.x - global_position.x, from.z - global_position.z)
	var b := Vector2(to.x - global_position.x, to.z - global_position.z)
	var out := PackedVector3Array()
	if clear_line(a, b):
		out.append(to)
		return out
	var pts := astar.get_point_path(_cell_of(a), _cell_of(b))
	for i in range(1, pts.size()):
		out.append(Vector3(pts[i].x + global_position.x, 0, pts[i].y + global_position.z))
	if not out.is_empty():
		out.append(to)
	return out


func set_wave(wave: int) -> void:
	for gate in gates:
		gate.set_active(wave >= gate.unlock_wave)
		gate.warning = false


func warn_next(wave: int, value: bool) -> void:
	for gate in gates:
		if gate.unlock_wave == wave:
			gate.warning = value


static func spawn_point(index: int) -> Vector3:
	var xs := [-1.2, 1.2, -3.6, 3.6]
	@warning_ignore("integer_division")
	return Vector3(xs[index % 4], 0.0, 9.6 if (index / 4) % 2 == 0 else 12.0)
