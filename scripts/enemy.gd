extends CharacterBody3D
## Zombie. Keputusan AI hanya berjalan di host/solo. Nama jenis internal tetap
## walker/runner/armored/crusher (warga, pelari, ksatria, Raja Zombie).

## Digambar oleh scripts/crowd.gd; node ini hanya menyimpan pose.

const LOOK := {
	"walker": {"scale": 1.0, "width": 0.5, "lean": 0.35},
	"runner": {"scale": 1.03, "width": 0.36, "lean": 0.55},
	"armored": {"scale": 1.05, "width": 0.62, "lean": 0.12},
	"crusher": {"scale": 1.4, "width": 0.85, "lean": 0.2},
}

var torso: Area3D             # titik incar peluru pencari
var hit_rids: Array = []       # kotak kena: kepala dan badan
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
var push := Vector3.ZERO     # dorongan dari zombie di dekatnya
var push_turn := randi() % 4
var stuck_time := 0.0
var sight := false           # hasil terakhir game._watches()
var sight_turn := 0
var sight_of := 0
var last_pos := Vector3.ZERO
var slam_center := Vector3.ZERO
var net_pos := Vector3.ZERO
var net_yaw := 0.0
var anim := 0                # 0 jalan, 1 bersiap, 2 memukul
var step_from := Vector3.ZERO  # langkah terakhir yang bersuara
var heard := 0               # anim terakhir yang sudah bersuara

var size := 1.0
var pose := Color(0, 0, 0, 0)   # ayunan kaki, tangan, miring badan, kilat kena tembak
var _beat := 0.0
var _ring: MeshInstance3D
var _walk_phase := 0.0
var _prev := Vector3.ZERO
var _flash := 0.0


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
	# Selalu di lantai datar (y dikunci 0): tanpa pencarian lantai, geraknya jauh lebih murah.
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	max_slides = 3
	var cs := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = def["radius"]
	capsule.height = 1.8
	cs.shape = capsule
	cs.position.y = 0.9
	add_child(cs)
	size = s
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
	torso = Build.area(self, torso_shape, Vector3(0, 0.78, -0.34 * sin(lean)) * s, Build.HIT)
	torso.name = "TorsoHitbox"
	torso.set_meta("eid", eid)
	torso.set_meta("part", "torso")
	hit_rids = [head.get_rid(), torso.get_rid()]
	if type == "crusher":
		var torus := TorusMesh.new()
		torus.inner_radius = Cfg.CRUSHER_RADIUS - 0.25
		torus.outer_radius = Cfg.CRUSHER_RADIUS
		_ring = Build.mesh(self, torus, Vector3.ZERO, Build.mat(Color("ff3020"), 2.0))
		_ring.scale.y = 0.1
		_ring.top_level = true
		_ring.visible = false
		var crown := Build.label(self, "", Vector3(0, 3.5, 0), 0.3, Color("ffd23f"), 0.0, true)
		Txt.bind(crown, "boss")
	net_pos = global_position
	_prev = global_position
	last_pos = global_position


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
	pose.r = sin(_walk_phase) * 0.6
	var blend := minf(1.0, delta * 12.0)
	# Tangan terjulur ke depan; diangkat saat bersiap, dihantamkan saat memukul.
	var arm := (1.25 if type != "armored" else 0.8) + sin(_walk_phase * 0.7) * 0.2
	if anim == 1:
		arm = 2.6
	elif anim == 2:
		arm = 0.4
	pose.g = lerpf(pose.g, arm, blend)
	_beat += delta * (14.0 if anim == 1 else 2.2)
	# Terhuyung ke kiri dan kanan mengikuti langkah.
	pose.b = sin(_walk_phase * 0.5) * (0.07 if type == "runner" else 0.13) + sin(_beat + eid) * 0.03
	_flash = maxf(0.0, _flash - delta)
	pose.a = _flash * 10.0


func interpolate(delta: float) -> void:
	var weight := minf(1.0, delta * 14.0)
	global_position = global_position.lerp(net_pos, weight)
	rotation.y = lerp_angle(rotation.y, net_yaw, weight)
