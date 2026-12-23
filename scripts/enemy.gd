extends CharacterBody3D
## Iblis. Keputusan AI hanya berjalan di host/solo. Nama jenis internal tetap
## walker/runner/armored/crusher (imp, anjing neraka, ksatria, raja iblis).

const Demons := preload("res://scripts/demon_models.gd")

const LOOK := {
	"walker": {"scale": 1.0, "width": 0.5, "lean": 0.35},
	"runner": {"scale": 1.03, "width": 0.36, "lean": 0.55},
	"armored": {"scale": 1.05, "width": 0.62, "lean": 0.12},
	"crusher": {"scale": 1.4, "width": 0.85, "lean": 0.2},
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
var _wings: Array[Node3D] = []
var _upper: Node3D
var _beat := 0.0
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
	if type == "runner":
		_build_hound(parts)
	else:
		_build_biped(parts, w, float(look["lean"]))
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
		Build.label(self, "RAJA IBLIS", Vector3(0, 3.5, 0), 0.3, Color("ff5a3a"), 0.0, true)
	net_pos = global_position
	_prev = global_position
	last_pos = global_position


func _pivot(parent: Node3D, pos: Vector3, mesh: ArrayMesh) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	parent.add_child(node)
	_add_piece(node, mesh)
	return node


func _build_biped(parts: Dictionary, w: float, lean: float) -> void:
	for side in [-1.0, 1.0]:
		_legs.append(_pivot(_visual, Vector3(side * w * 0.28, 0.8, 0), parts["leg"]))
	_upper = _pivot(_visual, Vector3(0, 0.8, 0), parts["upper"])
	_upper.rotation.x = -lean
	for side in [-1.0, 1.0]:
		var mesh: ArrayMesh = parts["arm_l"] if side < 0.0 and parts.has("arm_l") else parts["arm"]
		_arms.append(_pivot(_upper, Vector3(side * (w * 0.5 + 0.09), 0.6, 0), mesh))
	if parts.has("wing_l"):
		_wings.append(_pivot(_upper, Vector3(-0.1, 0.5, 0.17), parts["wing_l"]))
		_wings.append(_pivot(_upper, Vector3(0.1, 0.5, 0.17), parts["wing_r"]))


## Berkaki empat: "arms" dipakai sebagai kaki depan.
func _build_hound(parts: Dictionary) -> void:
	_upper = _pivot(_visual, Vector3(0, 0.72, 0), parts["upper"])
	for side in [-1.0, 1.0]:
		_legs.append(_pivot(_visual, Vector3(side * 0.16, 0.66, 0.3), parts["leg"]))
		_arms.append(_pivot(_visual, Vector3(side * 0.19, 0.68, -0.26), parts["arm"]))


func _add_piece(parent: Node3D, mesh: ArrayMesh) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	# Bayangan memakai bulatan murah dari Effects.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	_pieces.append(node)


## Mesh bersama per jenis.
static func _parts(kind: String) -> Dictionary:
	if not _cache.has(kind):
		_cache[kind] = Demons.parts(kind)
	return _cache[kind]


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
	var blend := minf(1.0, delta * 12.0)
	if type == "runner":
		# Derap menyilang; bersiap = mendongak, memukul = menerkam.
		var rear := 0.55 if anim == 1 else (-0.3 if anim == 2 else 0.0)
		_upper.rotation.x = lerpf(_upper.rotation.x, rear, blend)
		var lift := 1.1 if anim == 1 else (0.5 if anim == 2 else 0.0)
		for i in 2:
			var front := (-swing if i == 0 else swing) if lift == 0.0 else lift
			_arms[i].rotation.x = lerpf(_arms[i].rotation.x, front, blend)
	else:
		var arm := 0.7 + sin(_walk_phase * 0.7) * 0.25
		if anim == 1:
			arm = 2.7
		elif anim == 2:
			arm = 0.4
		for a in _arms:
			a.rotation.x = lerpf(a.rotation.x, arm, blend)
		if not _wings.is_empty():
			_beat += delta * (9.0 if anim == 1 else 4.0)
			var flap := sin(_beat + eid) * 0.35 + 0.35
			_wings[0].rotation.y = flap
			_wings[1].rotation.y = -flap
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
