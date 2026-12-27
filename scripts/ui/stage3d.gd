extends "res://scripts/ui/sharp3d.gd"
## Adegan 3D layar penuh di belakang menu. Tiap halaman punya ruang sendiri:
## Beranda di pemakaman, Senjata di ruang pamer, Latihan di lorong tembak, Rekor di aula.
## Saat peta Neraka dipilih keempatnya diganti ruang dari hell_rooms.gd.
## Hanya ruang yang sedang dibuka yang digambar.

const Kit := preload("res://scripts/ui/model_kit.gd")
const Cemetery := preload("res://scripts/cemetery_kit.gd")
const Rooms := preload("res://scripts/ui/rooms.gd")
const HellRooms := preload("res://scripts/ui/hell_rooms.gd")
const Props := preload("res://scripts/ui/props.gd")
const UI := preload("res://scripts/ui/ui_kit.gd")

const AMBER := Color("ffae38")
## halaman -> [posisi kamera, titik pandang, fov, geser gambar ke atas (bagian tinggi layar)]
const Effects := preload("res://scripts/effects.gd")
const SPOTS := {
	"home": [Vector3(0.0, 1.55, 5.3), Vector3(0.0, 1.02, 0.0), 32.0, 0.0],
	"weapons": [Vector3(0.0, 1.75, 3.7), Vector3(0.0, 1.22, 0.0), 40.0, 0.0],
	"training": [Vector3(0.0, 1.62, 4.2), Vector3(0.0, 1.62, -6.0), 42.0, 0.03],
	"records": [Vector3(0.0, 1.75, 4.9), Vector3(0.0, 1.42, 0.0), 40.0, 0.0],
}
const ROOMS := {"weapons": "crypt", "training": "gallery", "records": "hall"}
const GUN_Y := 1.4
const FRONT := PI / 2 - 0.22   # sisi terbaik senjata
const FADE := 0.16
const NEAR := 0.05
const FAR := 120.0
const FLOOR_Y := -0.14
const GUN_AT := Vector3(0.36, 1.38, 3.05)

var camera: Camera3D
var reduce_motion := false
var spot := "home"
var shift_px := 0.0           # geser gambar agar karakter di tengah area kosong
var members := {}             # id -> {root, rig, tag, ...}

const KEPT := ["_rooms", "_into", "_queue", "_show_mats", "_trophies", "_dust", "_bolt", "_splash"]
var _sets := {}              # peta -> ruang yang sedang disimpan

var _world: Node3D
var _env: WorldEnvironment
var _rooms := {}               # halaman -> {root, env, ...}
var _queue := ROOMS.keys()
var _into: Node3D              # ruang yang sedang dibangun
var _shown := ""
var _slide := 0.0              # sisa luncuran kamera saat masuk ruang
var _swap: Tween
var _range_gun: Node3D
var _range_weapon := ""
var _target_z := -6.6
var _target_tilt := 0.0
var _recoil := 0.0
var _bolt: MeshInstance3D
var _bolt_time := 0.0
var _wait := 0.0
var _splash: CPUParticles3D
var _weapon_pivot: Node3D
var _weapon_id := ""
var held := false              # jari atau mouse sedang menahan adegan
var _weapon_yaw := FRONT
var _weapon_pitch := 0.0
var _weapon_spin := 0.0        # sisa putaran setelah dilepas, radian per detik
var _weapon_pop := 0.0         # sisa animasi muncul saat senjata diganti
var _show_mats: Array = []      # bahan ruang pamer yang ikut warna keluarga senjata
var _dust: CPUParticles3D
var _hero_yaw := 0.0
var _trophies: Array = []
var _time := 0.0
var _move: Tween
var _from: Transform3D
var _to: Transform3D
var _extra := 0.0              # mundur bila tim banyak
var _map := "graveyard"        # peta yang sedang ditampilkan ruang-ruang ini
var _team: Array = []
var _range_distance := 6.0


func _init() -> void:
	super()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport.own_world_3d = true
	viewport.gui_disable_input = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://shaders/finish.gdshader")
	finish.set_shader_parameter("punch", 0.3)
	material = finish
	_world = Node3D.new()
	viewport.add_child(_world)
	Rooms.prepare()
	_env = WorldEnvironment.new()
	_world.add_child(_env)
	_weapon_pivot = Node3D.new()
	_weapon_pivot.position = Vector3(0, GUN_Y, 0)
	_range_gun = Node3D.new()
	_range_gun.position = GUN_AT
	_map = Look.map
	_build_home()
	camera = Camera3D.new()
	_world.add_child(camera)
	_to = _spot_transform("home")
	_from = _to
	camera.transform = _to
	_show_room("home")
	show_weapon("classic_pistol")


func _exit_tree() -> void:
	for node in [_weapon_pivot, _range_gun]:
		if node.get_parent() == null:
			node.queue_free()


func _build_home() -> void:
	if _map == "hell":
		var made := HellRooms.open("home")
		_into = made["root"]
		_world.add_child(_into)
		_rooms["home"] = made
	else:
		_into = Node3D.new()
		_world.add_child(_into)
		_rooms["home"] = {"root": _into, "env": _build_light()}
		_build_set()
	_platform(Vector3.ZERO, 0.82)


## Ganti ruang lobby mengikuti peta yang dipilih. Ruang peta yang ditinggalkan disimpan
## tersembunyi, sehingga pindah peta kedua kalinya tidak membangun apa pun.
func set_map(id: String) -> void:
	if id == _map or not Look.MAPS.has(id):
		return
	for node in [_weapon_pivot, _range_gun]:
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
	for member in members.values():
		member["root"].free()
	members.clear()
	var keep := {}
	for key in KEPT:
		keep[key] = get(key)
	for room in _rooms.values():
		room["root"].visible = false
	_sets[_map] = keep
	_map = id
	_shown = ""
	if _sets.has(id):
		for key in KEPT:
			set(key, _sets[id][key])
		_sets.erase(id)
		if _rooms.has("weapons"):
			_rooms["weapons"]["root"].add_child(_weapon_pivot)
			_tint_showroom()
		if _rooms.has("training"):
			_rooms["training"]["root"].add_child(_range_gun)
	else:
		_rooms = {}
		_queue = ROOMS.keys()
		_show_mats = []
		_trophies = []
		_dust = null
		_bolt = null
		_splash = null
		_build_home()
	_show_room(spot)
	set_team(_team)
	if _range_weapon != "":
		var weapon := _range_weapon
		_range_weapon = ""
		set_range(weapon, _range_distance)


## Bangun semua ruang yang belum ada sekarang juga (dipakai selagi layar loading menutupi).
func build_all() -> void:
	for id in _queue.duplicate():
		_build_room(id)


## Bangun satu ruang. Dikerjakan sebentar setelah lobby tampil supaya pindah halaman tidak tersendat.
func _build_room(id: String) -> void:
	if _rooms.has(id):
		return
	_queue.erase(id)
	var made: Dictionary
	match id:
		"home":
			return
		"weapons":
			made = _build_showroom()
			made["root"].add_child(_weapon_pivot)
		"training":
			made = HellRooms.open(id) if _map == "hell" else Rooms.open(ROOMS[id])
			made["root"].add_child(_range_gun)
			_build_shot(made["root"])
		"records":
			made = HellRooms.open(id) if _map == "hell" else Rooms.open(ROOMS[id])
			_trophies = made["cups"]
	made["root"].visible = false
	_world.add_child(made["root"])
	_rooms[id] = made


func _show_room(id: String) -> void:
	_build_room(id)
	_shown = id
	for other in _rooms:
		_rooms[other]["root"].visible = other == id
	_env.environment = _rooms[id]["env"]


func _spot_transform(id: String) -> Transform3D:
	var from: Vector3 = SPOTS[id][0]
	var at: Vector3 = SPOTS[id][1]
	if id == "home":
		from += Vector3(0, _extra * 0.12, _extra)
	return Transform3D(Basis.looking_at(at - from), from)


func set_quality(preset: String) -> void:
	# Layar HP rapat: 900 garis sudah tajam di Seimbang tanpa membuat HP cepat panas.
	lines = {"hemat": 720, "lancar": 900, "seimbang": 1080, "tinggi": 2160}[preset] if OS.has_feature("mobile") else 2160
	viewport.msaa_3d = Viewport.MSAA_4X if preset == "tinggi" else Viewport.MSAA_DISABLED
	(material as ShaderMaterial).set_shader_parameter("smooth_edges", 0.0 if preset == "hemat" else 1.0)


# --- Adegan -----------------------------------------------------------------

## Semua bahan menghitung cahayanya sendiri (kartun), jadi tidak perlu lampu dan bayangan sungguhan.
func _build_light() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("5a2a86")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("7f93c4")
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color("5f42a0")
	e.fog_depth_begin = 9.0
	e.fog_depth_end = 34.0
	return e


func _add(mesh: Mesh, pos := Vector3.ZERO, yaw := 0.0, scale := 1.0) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.rotation.y = yaw
	node.scale = Vector3.ONE * scale
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Look.dress(node)
	_into.add_child(node)


## Latar pemakaman: kapel, mausoleum, kubah makam, pagar, nisan, pohon mati.
func _build_set() -> void:
	var ground := PlaneMesh.new()
	ground.size = Vector2(60, 34)
	ground.subdivide_width = 59     # kolam cahaya dihitung per titik sudut
	ground.subdivide_depth = 33
	ground.material = Look.surface("grass", true)
	_add(ground, Vector3(0, -0.14, -6))
	var path := PlaneMesh.new()
	path.size = Vector2(36, 2.6)
	path.subdivide_width = 47
	path.subdivide_depth = 3
	path.material = Look.surface("cobble", true)
	_add(path, Vector3(0, -0.134, 0.3))
	var walk := PlaneMesh.new()
	walk.size = Vector2(2.6, 7.0)
	walk.subdivide_width = 3
	walk.subdivide_depth = 9
	walk.material = Look.surface("cobble", true)
	_add(walk, Vector3(0, -0.132, -4.5))

	_add(Cemetery.chapel(), Vector3(4.6, -0.14, -17.0), -0.12, 1.0)
	_add(Cemetery.mausoleum(0), Vector3(-9.6, -0.14, -9.5), 0.35, 0.9)
	_add(Cemetery.mausoleum(1), Vector3(-15.0, -0.14, -7.0), 0.55, 0.85)
	_add(Cemetery.rotunda(), Vector3(9.2, -0.14, -8.5), 0.0, 0.85)
	_add(Cemetery.mausoleum(0), Vector3(15.0, -0.14, -7.5), -0.5, 0.85)
	var i := 0
	for p in [Vector3(-6.2, 0, -6.8), Vector3(5.6, 0, -7.4), Vector3(-12.2, 0, -4.2), Vector3(12.6, 0, -4.6), Vector3(-3.6, 0, -12.5), Vector3(4.4, 0, -13.0), Vector3(-18.0, 0, -10.0), Vector3(18.0, 0, -10.5)]:
		_add(Cemetery.dead_tree(i % 3, true), p + Vector3(0, -0.14, 0), i * 1.9, 0.9 + (i % 3) * 0.15)
		i += 1

	var n := Node3D.new()
	# Pagar besi di belakang, terbuka di jalan menuju kapel.
	for part in [[-19.0, -1.6], [1.6, 19.0]]:
		Cemetery.fence(n, Vector3(part[0], 0, -5.3), Vector3(part[1], 0, -5.3), 0.0, 0.85)
		var x: float = part[0]
		while x <= part[1] + 0.1:
			Cemetery.pillar(n, Vector3(x, 0, -5.3), 1.05)
			x += (part[1] - part[0]) / 4.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 88
	for row in [[-3.2, 0.0], [-4.3, 0.55]]:
		var x: float = -16.0 + row[1]
		while x <= 16.0:
			# Jalur kapel dan barisan tim dibiarkan kosong.
			if absf(x) > 3.9:
				var style := rng.randi() % 20
				var p := Vector3(x, -0.12, row[0] + rng.randf_range(-0.2, 0.2))
				Cemetery.headstone(n, p, style, rng.randf_range(-0.15, 0.15), rng.randf_range(-0.08, 0.08) if style % 4 == 0 else 0.0)
				if row[1] == 0.0 and style % 3 == 0:
					Cemetery.grave(n, p, style, 0.0)
					Cemetery.candles(n, p + Vector3(0.4, 0.02, 0.45), 4)
			x += 1.35
	for data in [[-2.0, -2.6, PI], [2.0, -2.6, 0.0], [-6.4, -2.2, 0.0], [6.6, -2.4, PI], [-11.0, -2.0, 0.0], [11.2, -2.0, PI]]:
		Cemetery.lantern_post(n, Vector3(data[0], -0.14, data[1]), data[2])
	Cemetery.candles(n, Vector3(-1.5, -0.1, 0.5), 6)
	Cemetery.candles(n, Vector3(1.55, -0.1, 0.3), 5)
	_add(Cemetery.finish(n))
	_build_gate()
	var n2 := Node3D.new()
	Cemetery.pumpkin(n2, Vector3(-1.95, -0.14, -0.4), 1.15, 0.35)
	Cemetery.pumpkin(n2, Vector3(2.15, -0.14, -0.6), 0.95, -0.3)
	Cemetery.pumpkin(n2, Vector3(2.6, -0.14, -0.2), 0.7, -0.5)
	_add(Cemetery.finish(n2))
	# Langit senja dengan bulan besar di kiri atas.
	var dome := SphereMesh.new()
	dome.radius = 90.0
	dome.height = 180.0
	dome.radial_segments = 24
	dome.rings = 12
	var sky := Look._shader("night_sky", true)
	sky.set_shader_parameter("moon_way", Vector3(-0.17, 0.175, -0.97))
	sky.set_shader_parameter("ground_tone", Vector3(0.40, 0.24, 0.62))
	dome.material = sky
	_add(dome)
	_build_effects()


## Gerbang batu bertengkorak, makam terbuka, kuali ramuan, peti token, dan panji.
func _build_gate() -> void:
	var n := Node3D.new()
	var stone := Look.surface("stone")
	var dark := Look.surface("stone_dark")
	var gate := Vector3(0, 0, -5.3)
	Rooms._rib(n, 1.75, 1.75, 0.95, gate.z, Vector2(0.3, 0.42), stone, 11)
	for side in [-1.0, 1.0]:
		Rooms._column(n, gate + Vector3(side * 1.66, FLOOR_Y, 0), 1.95, 0.2, stone, dark)
		Rooms._banner(n, gate + Vector3(side * 2.45, 1.75, 0.3), 0.0, 0.62, 0.95)
		Rooms._crystal(n, Vector3(side * 2.5, FLOOR_Y, -3.55), _seeded(int(side) + 3), 0.8)
	Rooms._skull(n, gate + Vector3(0, 2.42, 0.2), 0.0, 2.6)
	for x in [-0.2, 0.0, 0.2]:
		Rooms._turned(n, [[0.0, 0.07], [0.3 - absf(x) * 0.5, 0.004]], gate + Vector3(x, 2.95 - absf(x) * 0.25, 0.2), Kit.mat(Color("ffcc33"), 0.3, 0.8), 6)
	# Makam terbuka: tangan zombie meraih keluar.
	var pit := Vector3(-1.45, FLOOR_Y, -2.35)
	Rooms._turned(n, [[0.0, 0.62], [0.1, 0.55], [0.13, 0.42], [0.03, 0.36]], pit, Kit.mat(Color("6b3f74"), 0.9), 14, Vector3.ZERO, Vector3(1.0, 1.0, 1.25))
	Rooms._turned(n, [[0.035, 0.4], [0.045, 0.01]], pit, Kit.mat(Color("7dff3a"), 0.5, 0.0, "", 1.6), 14, Vector3.ZERO, Vector3(1.0, 1.0, 1.25))
	for data in [[Vector3(-0.2, 0, 0.1), 0.62, -0.15], [Vector3(0.2, 0, -0.1), 0.46, 0.25]]:
		_zombie_arm(n, pit + data[0], data[1], data[2])
	# Kuali di atas api hijau.
	var pot := Vector3(1.5, FLOOR_Y, -2.5)
	Props.put(n, "cauldron", pot)
	Rooms._chest(n, _seeded(9), Vector3(1.62, FLOOR_Y, 0.62), -0.7)
	Rooms._skull(n, Vector3(-1.72, FLOOR_Y, 0.85), 0.5, 1.5)
	Rooms._skull(n, Vector3(-2.0, FLOOR_Y, 0.6), 0.9, 1.1)
	_add(Cemetery.finish(n))
	Rooms._glow(_into, pit + Vector3(0, 0.35, 0.1), 2.0, Color(0.3, 0.9, 0.2, 0.4))
	Rooms._glow(_into, pot + Vector3(0, 0.7, 0.1), 1.6, Color(0.35, 0.95, 0.2, 0.45))
	Rooms._motes(_into, pot + Vector3(0, 0.75, 0), Vector3(0.2, 0.05, 0.2), Color(0.55, 1.0, 0.35, 1.0), 12, 0.16, 0.018)


func _seeded(value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = value
	return rng


func _zombie_arm(n: Node3D, at: Vector3, tall: float, lean: float) -> void:
	var g := Props.put(n, "zombie_arm", at, 0.0, Vector3.ONE * (tall / 0.62))
	g.rotation.z = -lean


func _build_effects() -> void:
	# Kunang-kunang melayang.
	var spark := SphereMesh.new()
	spark.radius = 0.014
	spark.height = 0.028
	spark.radial_segments = 4
	spark.rings = 2
	spark.material = Kit.mat(Color("ffe27a"), 0.5, 0.0, "", 3.0)
	var flies := CPUParticles3D.new()
	flies.mesh = spark
	flies.amount = 70
	flies.lifetime = 8.0
	flies.preprocess = 8.0
	flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flies.emission_box_extents = Vector3(13.0, 0.9, 2.5)
	flies.position = Vector3(0, 0.9, -3.0)
	flies.direction = Vector3(1, 0.3, 0)
	flies.spread = 180.0
	flies.gravity = Vector3.ZERO
	flies.initial_velocity_min = 0.05
	flies.initial_velocity_max = 0.22
	flies.scale_amount_min = 0.4
	flies.scale_amount_max = 1.3
	_into.add_child(flies)


static func _box(p: Node3D, size: Vector3, pos: Vector3, material: Material, rot := Vector3.ZERO) -> void:
	var m := BoxMesh.new()
	m.size = size
	Kit.node(p, m, material, pos, rot)


static func _cyl(p: Node3D, radius: float, height: float, pos: Vector3, material: Material) -> void:
	Kit.rod(p, radius, height, pos, material, Vector3.ZERO, 24)


func _platform(at: Vector3, radius: float) -> void:
	var n := Node3D.new()
	_cyl(n, radius * 1.12, 0.07, Vector3(0, -0.11, 0), Kit.mat(Color("5a3fb0"), 0.9))
	_cyl(n, radius, 0.1, Vector3(0, -0.05, 0), Kit.mat(Color("8a68e8"), 0.9))
	for i in 24:
		var a := TAU * i / 24.0
		_box(n, Vector3(0.03, 0.006, radius * 0.16), Vector3(sin(a) * radius * 0.8, 0.003, cos(a) * radius * 0.8), Kit.mat(Color("c9b4ff"), 0.9), Vector3(0, a, 0))
	for data in [[radius * 0.95, 0.018, 2.4], [radius * 0.62, 0.008, 1.2], [radius * 1.1, 0.01, 1.6]]:
		var ring := TorusMesh.new()
		ring.inner_radius = data[0] - data[1]
		ring.outer_radius = data[0] + data[1]
		ring.rings = 64
		ring.ring_segments = 6
		Kit.node(n, ring, Kit.mat(Color("ffcc33"), 0.9), Vector3(0, 0.0 if data[0] < radius else -0.07, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
	var mi := MeshInstance3D.new()
	mi.mesh = Look.outline(Kit.bake(n))
	mi.position = at
	Look.dress(mi)
	n.free()
	_into.add_child(mi)


## Kripta senjata: gerbang dan panggungnya bercahaya dengan warna keluarga senjata.
func _build_showroom() -> Dictionary:
	var made := HellRooms.open("weapons") if _map == "hell" else Rooms.open(ROOMS["weapons"])
	var root: Node3D = made["root"]
	# Bagian 0 adalah dinding bergambar kripta; ruang Neraka punya dindingnya sendiri.
	for i in ([1] if _map == "hell" else [0, 1]):
		var quad := QuadMesh.new()
		quad.size = Vector2(4.9, 3.4) if i == 0 else Vector2(3.6, 3.6)
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/showroom.gdshader")
		m.set_shader_parameter("part", i)
		m.set_shader_parameter("wall", preload("res://assets/brand/armory.jpg"))
		quad.material = m
		_show_mats.append(m)
		var plane := MeshInstance3D.new()
		plane.mesh = quad
		plane.position = Vector3(0, 1.5, -3.2) if i == 0 else Vector3(0, 0.004, 0)
		plane.rotation.x = 0.0 if i == 0 else -PI / 2
		root.add_child(plane)
	var speck := QuadMesh.new()
	speck.size = Vector2(0.014, 0.014)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	speck.material = glow
	_show_mats.append(glow)
	_dust = CPUParticles3D.new()
	_dust.mesh = speck
	_dust.amount = 40
	_dust.lifetime = 5.0
	_dust.preprocess = 5.0
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(2.4, 0.2, 1.2)
	_dust.direction = Vector3.UP
	_dust.spread = 12.0
	_dust.gravity = Vector3.ZERO
	_dust.initial_velocity_min = 0.15
	_dust.initial_velocity_max = 0.45
	_dust.position = Vector3(0, 0.2, -0.4)
	_dust.emitting = not reduce_motion
	root.add_child(_dust)
	_tint_showroom()
	return made


func _tint_showroom() -> void:
	var color: Color = UI.FAMILY[Cfg.family(_weapon_id)] if _weapon_id != "" else AMBER
	for m in _show_mats:
		if m is ShaderMaterial:
			m.set_shader_parameter("accent", Vector3(color.r, color.g, color.b))
		else:
			m.albedo_color = color
	if _dust != null:
		_dust.emitting = not reduce_motion


## Panah air dan percikan untuk halaman Latihan.
func _build_shot(root: Node3D) -> void:
	var strip := QuadMesh.new()
	strip.size = Vector2(1, 1)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/range_bolt.gdshader")
	strip.material = m
	_bolt = MeshInstance3D.new()
	_bolt.mesh = strip
	_bolt.visible = false
	root.add_child(_bolt)
	var drop := SphereMesh.new()
	drop.radius = 0.02
	drop.height = 0.04
	drop.radial_segments = 5
	drop.rings = 3
	drop.material = Kit.mat(Color("7fe9ff"), 0.4, 0.0, "", 1.2)
	_splash = CPUParticles3D.new()
	_splash.mesh = drop
	_splash.amount = 18
	_splash.lifetime = 0.45
	_splash.one_shot = true
	_splash.explosiveness = 1.0
	_splash.emitting = false
	_splash.direction = Vector3(0, 0.5, 1)
	_splash.spread = 60.0
	_splash.initial_velocity_min = 1.0
	_splash.initial_velocity_max = 2.8
	_splash.scale_amount_min = 0.5
	_splash.scale_amount_max = 1.4
	root.add_child(_splash)


# --- Isi yang berubah ---------------------------------------------------------

func show_weapon(id: String) -> void:
	if id == _weapon_id:
		return
	_weapon_id = id
	for child in _weapon_pivot.get_children():
		_weapon_pivot.remove_child(child)
		child.queue_free()
	var model := Models3D.weapon(id)
	model.scale = Vector3.ONE * {"pistol": 3.0, "shotgun": 1.7, "rifle": 1.6, "minigun": 1.6}[Cfg.kind(id)]
	# Model yang tinggi atau panjang dikecilkan supaya tidak terpotong dan tidak masuk ke bawah panel.
	var box := Models3D.weapon_mesh(id).get_aabb()
	model.scale *= minf(1.0, minf(1.4 / box.size.y, 2.2 / box.size.z) / model.scale.y)
	# Berputar di titik tengahnya, jadi tidak keluar layar dari sisi mana pun.
	model.position -= box.get_center() * model.scale
	_weapon_pivot.add_child(model)
	face_front()
	_weapon_pop = 0.0 if reduce_motion else 1.0
	_tint_showroom()


## Halaman Latihan: senjata di tangan dan jarak sasaran.
func set_range(id: String, distance: float) -> void:
	_range_distance = distance
	_target_z = 0.6 - distance
	if id == _range_weapon:
		return
	_range_weapon = id
	for child in _range_gun.get_children():
		_range_gun.remove_child(child)
		child.queue_free()
	var model := Models3D.weapon(id)
	model.scale = Vector3.ONE * {"pistol": 0.8, "shotgun": 0.6, "rifle": 0.56, "minigun": 0.56}[Cfg.kind(id)]
	_range_gun.add_child(model)
	if _splash != null:
		# Jejak dan percikan mengikuti unsur senjata.
		var color: Color = Effects.STYLE[id][1]
		(_bolt.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("tint", Vector3(color.r, color.g, color.b) * 0.8)
		_splash.mesh.surface_set_material(0, Kit.mat(color.lightened(0.45), 0.4, 0.0, "", 1.2))
	_recoil = 0.0


func range_shot() -> void:
	_recoil = 1.0
	_target_tilt = 0.2
	var hit := Vector3(0, FLOOR_Y + 1.29, _target_z + 0.09)
	if _splash == null:
		return
	_splash.position = hit
	_splash.restart()
	var from := GUN_AT + Vector3(-0.05, 0.05, -0.45)
	var along := hit - from
	var side := along.cross((from + hit) * 0.5 - camera.position).normalized()
	_bolt.transform = Transform3D(Basis(side * (0.10 if Cfg.kind(_range_weapon) != "shotgun" else 0.2), along, side.cross(along).normalized()), (from + hit) * 0.5)
	_bolt.visible = true
	_bolt_time = 0.06


## list: [{id, name, ok, me}] ; diri sendiri di tengah, rekan di kiri dan kanan.
func set_team(list: Array) -> void:
	_team = list.duplicate(true)
	var seen := {}
	var others := 0
	for entry in list:
		var id: int = entry["id"]
		seen[id] = true
		if not members.has(id):
			members[id] = _make_member(id, entry.get("weapon", "classic_pistol"), list.size() <= 3 or entry["me"])
		var m: Dictionary = members[id]
		if m["weapon"] != entry.get("weapon", "classic_pistol"):
			# Senjata pilihan berubah: tangan menyesuaikan pegangannya.
			m["weapon"] = entry.get("weapon", "classic_pistol")
			_arm(m)
		var pos := Vector3.ZERO
		var yaw := PI - 0.3
		if not entry["me"]:
			var side := -1.0 if others % 2 == 0 else 1.0
			@warning_ignore("integer_division")
			var rank := others / 2
			pos = Vector3(side * (1.12 + rank * 0.66), 0, -0.55 - rank * 0.42)
			yaw = PI + side * (0.1 + rank * 0.08)
			others += 1
		m["root"].position = pos
		m["base_yaw"] = yaw
		m["me"] = entry["me"]
		var tag: Label3D = m["tag"]
		tag.visible = list.size() > 1
		var full := list.size() > 4
		var shown: String = entry["name"]
		if full and shown.length() > 9:
			shown = shown.left(8) + "…"
		tag.text = "%s%s" % ["✓ " if entry["ok"] else "", shown]
		tag.modulate = Color("9edcaf") if entry["ok"] else Color("f4f5f1")
		# Ketinggian berselang agar nama tidak bertumpuk.
		@warning_ignore("integer_division")
		var level := 0 if entry["me"] else ((others - 1) / 2) % 3 + 1
		tag.position.y = 2.1 + level * 0.15
	for id in members.keys():
		if not seen.has(id):
			members[id]["root"].queue_free()
			members.erase(id)
	var extra := clampf(others * 0.55, 0.0, 3.0)
	if not is_equal_approx(extra, _extra):
		_extra = extra
		if spot == "home":
			go("home")


func _suit(id: int) -> Color:
	return Color.from_hsv(fmod(0.2 + id * 0.17, 1.0), 0.45, 0.55)


## `fine`: model rinci; tim besar memakai model arena untuk rekan supaya tetap ringan.
func _make_member(id: int, weapon: String, fine: bool) -> Dictionary:
	var root := Node3D.new()
	_rooms["home"]["root"].add_child(root)
	var rig := SoldierRig.new()
	root.add_child(rig)
	rig.setup(Models3D.soldier_mesh("soldier" if fine else "soldier_arena"), Look.soldier("soldier"), _suit(id))
	rig.calm = true
	# Bayangan bulat lembut di bawah kaki.
	var blob := QuadMesh.new()
	blob.size = Vector2(1.5, 1.2)
	blob.orientation = PlaneMesh.FACE_Y
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.albedo_texture = Look.halo()
	dark.albedo_color = Color(UI.INK, 0.9)
	blob.material = dark
	var under := MeshInstance3D.new()
	under.mesh = blob
	under.position.y = 0.012
	root.add_child(under)
	var tag := Label3D.new()
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.pixel_size = 0.0022
	tag.font_size = 56
	tag.outline_size = 14
	tag.no_depth_test = true
	root.add_child(tag)
	var made := {"root": root, "rig": rig, "tag": tag, "base_yaw": PI - 0.3, "me": false, "weapon": weapon}
	_arm(made)
	rig.advance(0.0)
	return made


func _arm(m: Dictionary) -> void:
	m["rig"].hold(m["weapon"], Models3D.weapon_mesh(m["weapon"]))


# --- Kamera dan animasi -------------------------------------------------------

func go(id: String, instant := false) -> void:
	var back := SPOTS.keys().find(id) < SPOTS.keys().find(spot)
	spot = id
	if _move and _move.is_running():
		_move.kill()
	if _swap and _swap.is_running():
		_swap.kill()
	if instant or reduce_motion or not is_inside_tree():
		_enter(0.0)
		self_modulate = Color.WHITE
		return
	if _shown == id:
		# Masih di ruang yang sama: kamera menyesuaikan jarak.
		_from = camera.transform
		_to = _spot_transform(id)
		_move = create_tween()
		_move.tween_method(_blend, 0.0, 1.0, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_swap = create_tween()
		_swap.tween_property(self, "self_modulate", Color.WHITE, FADE)
		return
	# Pindah ruang: gelap sebentar, lalu kamera meluncur masuk searah geseran halaman.
	_swap = create_tween()
	_swap.tween_property(self, "self_modulate", Color.BLACK, FADE * self_modulate.r)
	_swap.tween_callback(_enter.bind(-0.9 if back else 0.9))
	_swap.tween_property(self, "self_modulate", Color.WHITE, 0.3)
	_swap.parallel().tween_property(self, "_slide", 0.0, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _enter(slide: float) -> void:
	_show_room(spot)
	_to = _spot_transform(spot)
	camera.transform = _to
	_slide = slide


func _blend(t: float) -> void:
	camera.transform = _from.interpolate_with(_to, t)


## Seret untuk memutar karakter atau senjata. Senjata berputar penuh ke samping dan bisa ditengok dari atas dan bawah.
func drag(relative: Vector2) -> void:
	if spot == "weapons":
		_weapon_yaw += relative.x * 0.012
		_weapon_pitch = clampf(_weapon_pitch + relative.y * 0.008, -1.3, 1.3)
		_weapon_spin = 0.0 if reduce_motion else clampf(lerpf(_weapon_spin, relative.x * 0.6, 0.5), -9.0, 9.0)
	else:
		_hero_yaw += relative.x * 0.012


func face_front() -> void:
	_weapon_yaw = FRONT
	_weapon_pitch = 0.0
	_weapon_spin = 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if not _queue.is_empty():
		_wait += delta
		if _wait > 0.2 and (_map == "hell" or Rooms.ready_to_open(ROOMS[_queue[0]])):
			_wait = 0.0
			_build_room(_queue[0])
	# Gambar digeser di bidang lensa supaya ruang tetap simetris di belakang objeknya.
	var data: Array = SPOTS[_shown]
	var tall: float = 2.0 * NEAR * tan(deg_to_rad(data[2]) * 0.5)
	camera.set_frustum(tall, Vector2(shift_px / maxf(1.0, size.y), -data[3]) * tall, NEAR, FAR)
	camera.h_offset = _slide
	if not reduce_motion:
		_time += delta
	# Senjata berayun pelan di sisi yang dipilih; setelah diseret ia masih berputar sebentar.
	_weapon_spin *= exp(-delta * (9.0 if held else 2.2))
	if not held:
		_weapon_yaw += _weapon_spin * delta
	_weapon_pop = move_toward(_weapon_pop, 0.0, delta * 3.2)
	var pop := _weapon_pop * _weapon_pop
	_weapon_pivot.basis = (Basis(Vector3.RIGHT, _weapon_pitch) * Basis(Vector3.UP, _weapon_yaw + sin(_time * 0.6) * 0.16 - pop * 1.1)).scaled(Vector3.ONE * (1.0 - pop * 0.3))
	if _shown == "weapons":
		_stir(_weapon_pivot, pop)
	_weapon_pivot.position.y = GUN_Y + sin(_time * 1.4) * 0.02
	for cup in _trophies:
		cup.rotation.y = _time * 0.6
	if _shown == "training":
		_animate_range(delta)
	var i := 0
	for id in members:
		var m: Dictionary = members[id]
		var phase := _time * 1.7 + i * 1.3
		m["root"].rotation.y = m["base_yaw"] + (_hero_yaw if m["me"] else 0.0) + sin(phase * 0.3) * 0.03
		var rig: SoldierRig = m["rig"]
		rig.facing = m["root"].rotation.y
		if not reduce_motion and _shown == "home":
			rig.advance(delta)
		i += 1


func _animate_range(delta: float) -> void:
	_recoil = move_toward(_recoil, 0.0, delta * 9.0)
	_target_tilt = move_toward(_target_tilt, 0.0, delta * 1.6)
	_bolt_time -= delta
	if _bolt_time <= 0.0:
		_bolt.visible = false
	var target: Node3D = _rooms["training"]["target"]
	# Sasaran meluncur di rel saat jaraknya diganti.
	target.position.z = _target_z if reduce_motion else lerpf(target.position.z, _target_z, 1.0 - exp(-delta * 9.0))
	target.rotation.x = -_target_tilt
	_range_gun.position = GUN_AT + Vector3(0, sin(_time * 1.5) * 0.006, 0.07 * _recoil)
	_range_gun.rotation = Vector3(0.05 + _recoil * 0.08, 0.10, 0)
	_stir(_range_gun, _recoil)


## Senjata fantasy bereaksi saat menembak dan saat baru muncul.
func _stir(holder: Node3D, fire: float) -> void:
	if holder.get_child_count() > 0:
		SeaWeapons.react(holder.get_child(0).get_child(0), fire, 0.0)
