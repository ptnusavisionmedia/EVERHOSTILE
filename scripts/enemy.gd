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
var state := "chase"         # rise, chase, windup, recover
var target_id := 0
var timer := 0.0
var cooldown := 0.0
var path := PackedVector3Array()
var risen := 1.0             # 0 = masih di dalam tanah, 1 = sudah berdiri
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
var anim := 0                # 0 jalan, 1 bersiap, 2 memukul, 3 bangkit dari kubur
var step_from := Vector3.ZERO  # langkah terakhir yang bersuara
var heard := 0               # anim terakhir yang sudah bersuara

var size := 1.0
var pose := Color(0, 0, 0, 0)   # ayunan kaki, tangan, miring badan, kilat kena tembak
var _beat := 0.0
var _hitboxes: Array = []
var _ring: MeshInstance3D
var _walk_phase := 0.0
var _prev := Vector3.ZERO
var _flash := 0.0


## Lama bangkit dari kubur per jenis (detik).
const RISE := {"walker": 1.5, "runner": 1.1, "armored": 1.7, "crusher": 2.6}
const RISING := 3


func rising() -> bool:
	return anim == RISING


## Ganti gerak; benar bila zombie ini baru mulai bangkit. Selama bangkit tidak bisa ditembak.
func set_anim(value: int) -> bool:
	if value == anim:
		return false
	var started := value == RISING
	if started:
		risen = 0.0
		pose.g = 2.9
	elif anim == RISING:
		risen = 1.0
	anim = value
	for area in _hitboxes:
		area.collision_layer = 0 if value == RISING else Build.HIT
	return started


## Seberapa jauh badannya masih di bawah tanah (meter); dipakai crowd.gd saat menggambar.
func sink() -> float:
	return (1.0 - smoothstep(0.0, 1.0, risen)) * 2.0 * size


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
	_hitboxes = [head, torso]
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
	elif anim == RISING:
		# Tangan mencakar ke atas lalu turun begitu badannya keluar.
		risen = minf(1.0, risen + delta / float(RISE[type]))
		arm = lerpf(2.9, arm, smoothstep(0.55, 1.0, risen)) + sin(_beat * 2.0 + eid) * 0.3
	pose.g = lerpf(pose.g, arm, blend)
	_beat += delta * (14.0 if anim == 1 else 2.2)
	# Terhuyung ke kiri dan kanan mengikuti langkah.
	pose.b = sin(_walk_phase * 0.5) * (0.07 if type == "runner" else 0.13) + sin(_beat + eid) * 0.03
	_flash = maxf(0.0, _flash - delta)
	if anim == RISING:
		# Menggeliat keluar dari tanah.
		pose.b = sin(_beat * 3.0 + eid) * 0.22 * (1.0 - risen)
	pose.a = _flash * 10.0


func interpolate(delta: float) -> void:
	var weight := minf(1.0, delta * 14.0)
	global_position = global_position.lerp(net_pos, weight)
	rotation.y = lerp_angle(rotation.y, net_yaw, weight)
