extends CharacterBody3D
## Zombie. Keputusan AI hanya berjalan di host/solo.

const LOOK := {
	"walker": {"skin": Color("7d9a6a"), "cloth": Color("4a4636"), "scale": 1.0, "width": 0.5, "lean": 0.35},
	"runner": {"skin": Color("c2705a"), "cloth": Color("5a2b25"), "scale": 1.03, "width": 0.36, "lean": 0.55},
	"armored": {"skin": Color("8a9a8a"), "cloth": Color("39414a"), "scale": 1.05, "width": 0.62, "lean": 0.12},
	"crusher": {"skin": Color("7a5a86"), "cloth": Color("2b2233"), "scale": 1.4, "width": 0.85, "lean": 0.2},
}

var eid := 0
var type := "walker"
var hp_fraction := 1.0
var state := "exit"          # exit, chase, windup
var target_id := 0
var timer := 0.0
var cooldown := 0.0
var path := PackedVector3Array()
var exit_point := Vector3.ZERO
var path_timer := 0.0
var think_timer := 0.0
var stuck_time := 0.0
var last_pos := Vector3.ZERO
var slam_center := Vector3.ZERO
var net_pos := Vector3.ZERO
var net_yaw := 0.0
var anim := 0                # 0 jalan, 1 bersiap, 2 memukul

var _visual: Node3D
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _ring: MeshInstance3D
var _walk_phase := 0.0
var _prev := Vector3.ZERO
var _flash := 0.0
var _lit := false
var _pieces: Array[MeshInstance3D] = []
static var _cache := {}


func setup(new_id: int, new_type: String) -> void:
	eid = new_id
	type = new_type
	name = "E%d" % new_id


func _ready() -> void:
	var def: Dictionary = Cfg.ENEMIES[type]
	var look: Dictionary = LOOK[type]
	var s: float = look["scale"]
	var w: float = look["width"]
	collision_layer = Build.ENEMY
	collision_mask = Build.WORLD | Build.PLAYER
	var cs := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = def["radius"]
	capsule.height = 1.8
	cs.shape = capsule
	cs.position.y = 0.9
	add_child(cs)
	_visual = Node3D.new()
	_visual.name = "VisualRoot"
	_visual.scale = Vector3.ONE * s
	add_child(_visual)
	var parts := _parts(type)
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(side * w * 0.28, 0.8, 0)
		_visual.add_child(hip)
		_add_piece(hip, parts["leg"])
		_legs.append(hip)
	var upper := Node3D.new()
	upper.position.y = 0.8
	upper.rotation.x = -float(look["lean"])
	_visual.add_child(upper)
	_add_piece(upper, parts["upper"])
	for side in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side * (w * 0.5 + 0.09), 0.6, 0)
		upper.add_child(shoulder)
		_add_piece(shoulder, parts["arm"])
		_arms.append(shoulder)
	# Hitbox terpisah dari collider gerak.
	var lean: float = look["lean"]
	var head_shape := SphereShape3D.new()
	head_shape.radius = 0.2 * s
	var head_pos := Vector3(0, 0.8 + 0.84 * cos(lean), -0.84 * sin(lean)) * s
	head_pos.y = (0.8 + 0.84 * cos(lean)) * s
	var head := Build.area(self, head_shape, head_pos, Build.HIT)
	head.name = "HeadHitbox"
	head.set_meta("eid", eid)
	head.set_meta("part", "head")
	var torso_shape := BoxShape3D.new()
	torso_shape.size = Vector3(w + 0.22, 1.25, maxf(0.4, w * 0.7)) * s
	var torso := Build.area(self, torso_shape, Vector3(0, 0.78, -0.34 * sin(lean)) * s, Build.HIT)
	torso.name = "TorsoHitbox"
	torso.set_meta("eid", eid)
	torso.set_meta("part", "torso")
	if type == "crusher":
		var torus := TorusMesh.new()
		torus.inner_radius = Cfg.CRUSHER_RADIUS - 0.25
		torus.outer_radius = Cfg.CRUSHER_RADIUS
		_ring = Build.mesh(self, torus, Vector3.ZERO, Build.mat(Color("ff3020"), 2.0))
		_ring.scale.y = 0.1
		_ring.top_level = true
		_ring.visible = false
		Build.label(self, "CRUSHER", Vector3(0, 2.9, 0), 0.3, Color("ff8a24"), 0.0, true)
	net_pos = global_position
	_prev = global_position
	last_pos = global_position


func _add_piece(parent: Node3D, mesh: ArrayMesh) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	# Bayangan memakai bulatan murah dari Effects.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	_pieces.append(node)


## Mesh bersama per jenis: warna disimpan di vertex, satu material untuk semua.
static func _parts(kind: String) -> Dictionary:
	if _cache.has(kind):
		return _cache[kind]
	var look: Dictionary = LOOK[kind]
	var w: float = look["width"]
	var skin: Color = look["skin"]
	var cloth: Color = look["cloth"]
	var thick := 0.3 if kind == "crusher" else 0.14
	var leg := [[Vector3(w * 0.34, 0.8, 0.22), Vector3(0, -0.4, 0), cloth],
		[Vector3(w * 0.38, 0.12, 0.3), Vector3(0, -0.74, -0.04), cloth.darkened(0.5)]]
	var upper := [[Vector3(w, 0.65, w * 0.55), Vector3(0, 0.34, 0), cloth],
		[Vector3(0.3, 0.3, 0.3), Vector3(0, 0.84, 0), skin],
		[Vector3(0.2, 0.07, 0.04), Vector3(0, 0.74, -0.15), Color("2a0808")],
		[Vector3(w * 0.5, 0.16, 0.03), Vector3(w * 0.1, 0.42, -w * 0.285), skin.darkened(0.25)],
		[Vector3(w * 0.22, 0.2, 0.03), Vector3(-w * 0.18, 0.18, -w * 0.285), Color("5c1410")]]
	var glow := [[Vector3(0.07, 0.05, 0.02), Vector3(-0.07, 0.86, -0.155), Color("ffd23a")],
		[Vector3(0.07, 0.05, 0.02), Vector3(0.07, 0.86, -0.155), Color("ffd23a")]]
	var arm := [[Vector3(thick, 0.68, thick), Vector3(0, -0.3, 0), skin],
		[Vector3(thick * 1.25, 0.2, thick * 1.25), Vector3(0, -0.04, 0), cloth],
		[Vector3(thick * 1.15, 0.12, thick * 0.8), Vector3(0, -0.68, 0), skin.darkened(0.35)]]
	if kind == "crusher":
		arm.append([Vector3(0.42, 0.34, 0.42), Vector3(0, -0.7, 0), Color("4a3a55")])
	if kind == "armored":
		upper.append([Vector3(w + 0.1, 0.5, 0.12), Vector3(0, 0.36, -w * 0.3), Color("aab4bd")])
		upper.append([Vector3(w * 0.5, 0.08, 0.14), Vector3(0, 0.45, -w * 0.32), Color("ff8a24")])
	if kind == "runner":
		upper.append([Vector3(w + 0.04, 0.1, w * 0.6), Vector3(0, 0.55, 0), Color("ff5a3a")])
	_cache[kind] = {"leg": _merge(leg, []), "upper": _merge(upper, glow), "arm": _merge(arm, [])}
	return _cache[kind]


static func _merge(solid: Array, glow: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for group in [[solid, false], [glow, true]]:
		if group[0].is_empty():
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for b in group[0]:
			var box := BoxMesh.new()
			box.size = b[0]
			var arrays := box.get_mesh_arrays()
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i in arrays[Mesh.ARRAY_INDEX]:
				st.set_color(b[2])
				st.set_normal(normals[i])
				st.add_vertex(verts[i] + (b[1] as Vector3))
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 0.8
		if group[1]:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		st.set_material(material)
		st.commit(mesh)
	return mesh


## Model diam tanpa fisika, untuk menyiapkan shader.
static func preview(kind: String) -> Node3D:
	var root := Node3D.new()
	for mesh in _parts(kind).values():
		var node := MeshInstance3D.new()
		node.mesh = mesh
		root.add_child(node)
	return root


func show_ring(center: Vector3, value: bool) -> void:
	if _ring == null:
		return
	_ring.visible = value
	if value:
		_ring.global_position = center + Vector3(0, 0.05, 0)


func hit_flash() -> void:
	_flash = 0.1


func _process(delta: float) -> void:
	var moved := Vector2(global_position.x - _prev.x, global_position.z - _prev.z).length()
	_prev = global_position
	_walk_phase += moved * 4.0
	var swing := sin(_walk_phase) * 0.6
	_legs[0].rotation.x = swing
	_legs[1].rotation.x = -swing
	var arm := 1.2 + sin(_walk_phase * 0.7) * 0.2
	if anim == 1:
		arm = 2.7
	elif anim == 2:
		arm = 0.5
	for a in _arms:
		a.rotation.x = lerpf(a.rotation.x, arm, minf(1.0, delta * 12.0))
	_flash = maxf(0.0, _flash - delta)
	var lit := _flash > 0.0
	if lit != _lit:
		_lit = lit
		var white: Material = Build.mat(Color.WHITE, 1.0) if lit else null
		for piece in _pieces:
			piece.material_override = white


func interpolate(delta: float) -> void:
	var weight := minf(1.0, delta * 14.0)
	global_position = global_position.lerp(net_pos, weight)
	rotation.y = lerp_angle(rotation.y, net_yaw, weight)
