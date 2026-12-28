class_name SoldierRig
extends Node3D
## Badan prajurit berangka. Semua gerak dihitung dari kecepatan dan arah, bukan rekaman:
## telapak kaki menapak di tempat selama menyentuh tanah, tangan selalu menggenggam senjata,
## Dipakai arena, lobby, dan tangan first person.
## Pose diam semua tulang tidak berputar, jadi basis dunia tulang = putaran dari pose diam.

const SPREAD := 0.698132           # lengan pada pose dasar, sama dengan soldier.py
const FINGERS := ["index", "middle", "ring", "little"]
const PALM := Vector3(-0.030, -0.074, 0.0)   # pusat genggaman di ruang tangan kanan
const UP := Vector3.UP

## Senjata saat membidik: [letak, putaran]; saat santai di lobby; saat berlari.
const AIM := {
	"pistol": [Vector3(0.17, 1.465, -0.66), Vector3(0.0, 0.02, 0.0)],
	"shotgun": [Vector3(0.125, 1.445, -0.375), Vector3(0.0, 0.05, 0.0)],
	"rifle": [Vector3(0.125, 1.445, -0.375), Vector3(0.0, 0.05, 0.0)],
	"minigun": [Vector3(0.20, 1.09, -0.42), Vector3(0.0, 0.05, 0.0)],
}
const REST := {
	"pistol": [Vector3(0.38, 1.30, -0.22), Vector3(1.00, -1.15, 0.0)],     # moncong terangkat di samping bahu
	"shotgun": [Vector3(0.03, 1.14, -0.33), Vector3(-0.30, 0.95, 0.0)],
	"rifle": [Vector3(0.03, 1.14, -0.33), Vector3(-0.30, 0.95, 0.0)],
	"minigun": [Vector3(0.12, 0.98, -0.36), Vector3(-0.16, 0.55, 0.0)],
}
const RUN := {
	"pistol": [Vector3(0.30, 1.12, -0.30), Vector3(-0.45, -0.10, 0.0)],
	"shotgun": [Vector3(0.08, 1.19, -0.34), Vector3(-0.28, 0.75, 0.10)],
	"rifle": [Vector3(0.08, 1.19, -0.34), Vector3(-0.28, 0.75, 0.10)],
	"minigun": [Vector3(0.18, 1.02, -0.38), Vector3(-0.14, 0.35, 0.0)],
}
## Putaran tangan (ruang tangan -> ruang senjata) dan tekukan jari per jenis senjata.
## kanan, kiri, [pangkal, tengah, ujung] kanan, sama untuk kiri, geseran genggaman kiri.
const HOLD := {
	"pistol": [Vector3(1.30, 0, 0), Vector3(1.05, 0, 0.12), [1.0, 1.25, 0.8], [0.45, 0.65, 0.45], Vector3.ZERO],     # kiri: rileks, tidak memegang
	"shotgun": [Vector3(1.05, 0, 0), Vector3(0, 0, 1.95), [1.0, 1.25, 0.8], [0.75, 0.95, 0.6], Vector3(0, -0.012, 0)],
	"rifle": [Vector3(1.05, 0, 0), Vector3(0, 0, 1.95), [1.0, 1.25, 0.8], [0.75, 0.95, 0.6], Vector3(0, -0.012, 0)],
	"minigun": [Vector3(1.05, 0, 0), Vector3.ZERO, [1.0, 1.25, 0.8], [1.0, 1.2, 0.8], Vector3.ZERO],
}

const BIG_HEAD := 1.24

var _head := -1
var skeleton: Skeleton3D
var body: MeshInstance3D
var gun: MeshInstance3D
var weapon := ""
var kind := "pistol"
var grips := {}                    # Models3D.hold_of(): tempat menggenggam senjata ini
var _free: Array = []              # [pergelangan, basis] tangan kiri saat senjata dipegang satu tangan
var size := 1.0                    # ukuran senjata di tangan; first person memakai 1
var own_size := false
var calm := false                  # lobby: berdiri santai

# Keadaan yang diisi pemakai sebelum advance().
var velocity := Vector3.ZERO       # ruang badan, depan = -Z
var facing := 0.0                  # yaw dunia
var pitch := 0.0
var kick := 0.0
var firing := false
var sprinting := false
var down := false

var _id := {}
var _rest := PackedVector3Array()
var _up := PackedInt32Array()
var _g: Array[Basis] = []
var _p := PackedVector3Array()
var _phase := 0.0
var _time := 0.0
var _move := 0.0                   # 0 diam, 1 bergerak
var _speed := 0.0
var _way := Vector3.FORWARD
var _hip := 0.0
var _feet := 0.0                   # putaran telapak terhadap badan saat diam
var _turning := 1.0
var _turn_from := 0.0
var _run := 0.0
var _low := 0.0
var _last := 0.0
var _started := false
var _skin: ShaderMaterial
var _rows := PackedVector4Array()   # tiga baris matriks per tulang untuk shader


func setup(mesh: ArrayMesh, material: Material, dye: Color) -> void:
	skeleton = Skeleton3D.new()
	add_child(skeleton)
	for data in mesh.get_meta("bones"):
		var i := skeleton.get_bone_count()
		skeleton.add_bone(data[0])
		skeleton.set_bone_parent(i, data[1])
		var origin: Vector3 = data[2]
		if data[1] >= 0:
			origin -= _rest[data[1]]
		skeleton.set_bone_rest(i, Transform3D(Basis.IDENTITY, origin))
		skeleton.set_bone_pose_position(i, origin)
		_id[data[0]] = i
		if data[0] == "head":
			_head = i
		_rest.append(data[2])
		_up.append(data[1])
		_g.append(Basis.IDENTITY)
	_p = _rest.duplicate()
	body = MeshInstance3D.new()
	body.mesh = mesh
	_skin = material.duplicate()
	if material.next_pass != null:
		_skin.next_pass = material.next_pass.duplicate()
	body.material_override = _skin
	body.custom_aabb = AABB(Vector3(-2, -1.5, -2), Vector3(4, 4.5, 4))
	body.set_instance_shader_parameter("dye", dye)
	skeleton.add_child(body)
	gun = MeshInstance3D.new()
	add_child(gun)
	_rows.resize(_rest.size() * 3)
	_push()


func hold(id: String, mesh: Mesh) -> void:
	weapon = id
	kind = Cfg.kind(id)
	gun.mesh = mesh
	grips = Models3D.hold_of(id)
	size = 1.0 if own_size else float(grips["size"])
	_curl()


## Senjata tahap 1 dipegang satu tangan; tangan kiri bebas.
func one_hand() -> bool:
	return kind == "pistol"


static func pose_of(table: Dictionary, what: String) -> Transform3D:
	return Transform3D(Basis.from_euler(table[what][1]), table[what][0])


# --- Tulang --------------------------------------------------------------------

## Letak satu tulang di ruang rig.
func bone_at(bone: String) -> Vector3:
	return skeleton.get_bone_global_pose(_id[bone]).origin


## Kirim letak semua tulang ke shader. Pose dasar hanya berupa geseran, jadi cukup dikurangi.
func _push() -> void:
	for i in _rest.size():
		var t := skeleton.get_bone_global_pose(i)
		# Kepala sedikit diperbesar: proporsi kartun, wajah terbaca dari kamera atas.
		var b := t.basis.scaled_local(Vector3.ONE * BIG_HEAD) if i == _head else t.basis
		var o := t.origin - b * _rest[i]
		_rows[i * 3] = Vector4(b.x.x, b.y.x, b.z.x, o.x)
		_rows[i * 3 + 1] = Vector4(b.x.y, b.y.y, b.z.y, o.y)
		_rows[i * 3 + 2] = Vector4(b.x.z, b.y.z, b.z.z, o.z)
	_skin.set_shader_parameter("bones", _rows)
	if _skin.next_pass != null:
		(_skin.next_pass as ShaderMaterial).set_shader_parameter("bones", _rows)


## Pasang basis dunia satu tulang; letaknya mengikuti induknya.
func _turn(i: int, g: Basis) -> void:
	var up := _up[i]
	_g[i] = g
	if up >= 0:
		_p[i] = _p[up] + _g[up] * (_rest[i] - _rest[up])
		skeleton.set_bone_pose_rotation(i, (_g[up].inverse() * g).get_rotation_quaternion())
	else:
		skeleton.set_bone_pose_rotation(i, g.get_rotation_quaternion())


static func _frame(along: Vector3, normal: Vector3) -> Basis:
	return Basis(along, normal, along.cross(normal))


## Dua ruas dari `root` ke `goal`; `pole` = arah siku atau lutut. Mengembalikan arah kedua ruas
## dan sumbu engselnya.
static func _bend(root: Vector3, goal: Vector3, a: float, b: float, pole: Vector3) -> Array:
	var to := goal - root
	var d := clampf(to.length(), absf(a - b) + 0.01, (a + b) * 0.9995)
	var u := to.normalized()
	var w := pole - u * pole.dot(u)
	w = w.normalized() if w.length_squared() > 1e-6 else u.cross(Vector3.RIGHT).normalized()
	var c := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var first := u * c + w * sqrt(1.0 - c * c)
	return [first, (u * d - first * a).normalized(), w.cross(u)]


## Lengan: `goal` = letak pergelangan, `hand` = basis dunia tangan.
func _arm(side: String, root: Vector3, goal: Vector3, hand: Basis, pole: Vector3) -> void:
	var s := 1.0 if side == "r" else -1.0
	var i: int = _id["arm_" + side]
	var f: int = _id["fore_" + side]
	var h: int = _id["hand_" + side]
	var bent := _bend(root, goal, _rest[i].distance_to(_rest[f]), _rest[f].distance_to(_rest[h]), pole)
	var still := Basis(Vector3.BACK, SPREAD * s)
	var base := _frame(still * Vector3.DOWN, still * Vector3.RIGHT).inverse()
	_turn(i, _frame(bent[0], bent[2]) * base)
	var fore := _frame(bent[1], bent[2]) * base
	# Lengan bawah ikut memutar mengikuti telapak, seperti tulang hasta dan pengumpil.
	var out := hand * (still * Vector3.RIGHT)
	var mine := fore * (still * Vector3.RIGHT)
	var axis: Vector3 = bent[1]
	out -= axis * out.dot(axis)
	if out.length_squared() > 0.01:
		fore = Basis(axis, clampf(mine.signed_angle_to(out.normalized(), axis), -2.2, 2.2) * 0.65) * fore
	_turn(f, fore)
	_turn(h, hand)


func _leg(side: String, ankle: Vector3, foot: Basis, toe: float, pole: Vector3) -> void:
	var t: int = _id["thigh_" + side]
	var k: int = _id["shin_" + side]
	var f: int = _id["foot_" + side]
	var root := _p[_up[t]] + _g[_up[t]] * (_rest[t] - _rest[_up[t]])
	var bent := _bend(root, ankle, _rest[t].distance_to(_rest[k]), _rest[k].distance_to(_rest[f]), pole)
	_turn(t, _frame(bent[0], bent[2]) * _frame((_rest[k] - _rest[t]).normalized(), Vector3.LEFT).orthonormalized().inverse())
	_turn(k, _frame(bent[1], bent[2]) * _frame((_rest[f] - _rest[k]).normalized(), Vector3.LEFT).orthonormalized().inverse())
	_turn(f, foot)
	_turn(_id["toe_" + side], foot * Basis(Vector3.RIGHT, toe))


## Jari menekuk menurut benda yang digenggam. Hanya saat senjata berganti.
func _curl() -> void:
	var data: Array = HOLD[kind]
	for side in ["r", "l"]:
		var s := 1.0 if side == "r" else -1.0
		var amount: Array = data[2] if side == "r" else data[3]
		for f in 4:
			for j in 3:
				var angle: float = amount[j] * (1.0 + 0.05 * f)
				if side == "l" and kind in ["shotgun", "rifle"]:
					# Pegangan tebal: jari lebih terbuka.
					angle *= clampf(1.45 - float(grips["thick"]) * size * 18.0, 0.7, 1.25)
				if side == "r" and f == 0:
					# Telunjuk di pelatuk.
					angle = [0.45, 0.95, 0.55][j]
				var turn := Basis(Vector3.BACK, -s * angle)
				if j == 0:
					turn = Basis(Vector3.RIGHT.rotated(Vector3.BACK, SPREAD * s), (f - 1.5) * 0.05) * turn
				skeleton.set_bone_pose_rotation(_id["%s%d_%s" % [FINGERS[f], j, side]], turn.get_rotation_quaternion())
		var way := Vector3(-0.30, -0.74, -0.60).normalized()
		var out := Vector3(0.55, 0, -0.835)
		out = (out - way * out.dot(way)).normalized()
		var flex := way.cross(-out).normalized()
		var length := Vector3.DOWN
		for v in 2:
			var axis: Vector3 = [flex, length][v]
			if s < 0.0:
				axis = Vector3(axis.x, -axis.y, -axis.z)
			axis = axis.rotated(Vector3.BACK, SPREAD * s)
			if v == 0:
				flex = axis
			else:
				length = axis
		var close: float = 0.35 if side == "l" and data[3][0] < 0.8 else 0.55
		skeleton.set_bone_pose_rotation(_id["thumb0_" + side], (Basis(length, 0.45) * Basis(flex, close * 0.5)).get_rotation_quaternion())
		skeleton.set_bone_pose_rotation(_id["thumb1_" + side], Basis(flex, close).get_rotation_quaternion())
		skeleton.set_bone_pose_rotation(_id["thumb2_" + side], Basis(flex, close * 0.9).get_rotation_quaternion())


## [letak pergelangan, basis tangan] untuk satu sisi, dari letak senjata.
func grip(side: String, held: Transform3D) -> Array:
	if side == "l" and one_hand() and not _free.is_empty():
		return _free
	var s := 1.0 if side == "r" else -1.0
	var data: Array = HOLD[kind]
	var turn := Basis.from_euler(data[0] if side == "r" else data[1])
	var point: Vector3 = grips["right"] if side == "r" else grips["left"]
	if side == "r":
		turn = Basis(Vector3.RIGHT, clampf(0.16 - float(grips["lean"]), -0.22, 0.22)) * turn
	else:
		match kind:
			"shotgun", "rifle":
				# Telapak menempel di sisi bawah pegangan.
				point += Vector3(0, 0.024 / size, 0)
		if kind == "minigun":
			# Memegang gagang atas: telapak ke bawah, jari menyeberang ke kanan.
			turn = Basis(Vector3.DOWN, Vector3.LEFT, Vector3.FORWARD)
	turn = held.basis.orthonormalized() * turn
	var palm := Vector3(PALM.x * s, PALM.y, PALM.z)
	return [held * point - turn * palm, turn * Basis(Vector3.BACK, SPREAD * s).inverse()]


# --- Gerak ---------------------------------------------------------------------

func advance(delta: float) -> void:
	if delta <= 0.0 and _started:
		return
	_time += delta
	if calm:
		_play_lobby(delta)
		return
	var flat := Vector3(velocity.x, 0, velocity.z)
	var speed := flat.length()
	_speed = lerpf(_speed, speed, 1.0 - exp(-delta * 14.0))
	_move = lerpf(_move, smoothstep(0.15, 1.1, speed), 1.0 - exp(-delta * 11.0))
	_run = lerpf(_run, 1.0 if sprinting and not firing else 0.0, 1.0 - exp(-delta * 9.0))
	_low = lerpf(_low, 1.0 if down else 0.0, 1.0 - exp(-delta * 7.0))
	if speed > 0.2:
		_way = _way.slerp(flat / speed, 1.0 - exp(-delta * 12.0)).normalized() if _way.dot(flat) > -0.95 * speed else flat / speed
	var spun := angle_difference(_last, facing) if _started else 0.0
	_last = facing
	_started = true

	# Pinggul menghadap arah jalan; mundur berarti kaki melangkah mundur.
	var angle := atan2(-_way.x, -_way.z)
	if absf(angle) > 1.85:
		angle = wrapf(angle + PI, -PI, PI)
	_hip = lerp_angle(_hip, clampf(angle * 0.62, -0.95, 0.95), 1.0 - exp(-delta * 9.0))
	_turn_feet(spun, delta)
	var hip := lerp_angle(_feet, _hip, _move)

	# Langkah: panjang tapak mengikuti kecepatan sehingga telapak tidak meluncur.
	var pace := clampf(_speed, 0.8, 9.0)
	var cycle := clampf(0.92 - pace * 0.062, 0.50, 0.90)
	var stride := pace * cycle
	var duty := clampf(0.92 / stride, 0.24, 0.62)
	_phase = fposmod(_phase + delta * _speed / stride, 1.0)
	var quick := clampf((pace - 2.0) / 5.0, 0.0, 1.0)

	var breath := sin(_time * 1.9) * (1.0 - _move * 0.6)
	var bob := -cos(TAU * 2.0 * (_phase - duty * 0.5)) * lerpf(0.016, 0.036, quick) * _move
	var ready := 0.0 if calm else 1.0
	var drop := lerpf(0.012 + 0.045 * ready, 0.075 + 0.02 * quick, _move) + _low * 0.33
	var shift := sin(TAU * (_phase - duty * 0.5) + PI * 0.5) * 0.022 * _move
	var lean := _way * (0.05 + 0.10 * quick) * _move + _way * 0.13 * _run * _move
	var tilt := _tilt(lean)
	var hips: int = _id["hips"]
	_p[hips] = _rest[hips] + Vector3(shift, bob - drop + breath * 0.002, 0.0) + lean * 0.10
	skeleton.set_bone_pose_position(hips, _p[hips])
	var roll := cos(TAU * (_phase - duty * 0.5)) * 0.055 * _move
	var pelvis_turn := sin(TAU * (_phase + 0.25 - duty * 0.5)) * 0.10 * _move
	_turn(hips, _tilt(lean * 0.6) * Basis(UP, hip + pelvis_turn) * Basis(Vector3.BACK, roll + sin(_time * 0.7) * 0.012 * (1.0 - _move)) * Basis(Vector3.RIGHT, -0.22 * _low))

	# Badan atas tetap menghadap bidikan.
	var stance := {"pistol": 0.42, "minigun": -0.42}.get(kind, -0.72) as float      # pistol: bahu kanan maju
	if calm:
		stance = {"pistol": 0.0, "minigun": -0.25}.get(kind, -0.12)
	stance = lerpf(stance, stance * 0.45 - pelvis_turn * 1.6, _run)
	var hit := kick * 0.9
	var chest := tilt * Basis(UP, stance - pelvis_turn * 0.5) * Basis(Vector3.RIGHT, pitch * 0.35 + breath * 0.012 + hit * 0.35 - 0.05 * ready - 0.30 * _low)
	var spine: int = _id["spine"]
	_turn(spine, _g[hips].slerp(chest, 0.45))
	_turn(_id["chest"], chest)
	var look := _tilt(lean * 0.25) * Basis(UP, sin(_time * 0.43) * 0.05 * (1.0 - ready)) * Basis(Vector3.RIGHT, pitch * 0.8 + 0.02 * breath - 0.12 * _low - 0.05 * ready)
	if kind in ["shotgun", "rifle"]:
		# Pipi menempel di popor saat membidik.
		look = look * Basis(Vector3.BACK, -0.13 * ready * (1.0 - _run))
	_turn(_id["neck"], chest.slerp(look, 0.5))
	_turn(_id["head"], look)

	_legs(hip, duty, stride, quick, ready)
	_hold_gun(bob, breath, lean, hit, ready)
	_push()


## Miring ke arah v (bidang XZ), sebesar panjangnya dalam radian.
static func _tilt(v: Vector3) -> Basis:
	var amount := v.length()
	return Basis(UP.cross(v / amount), amount) if amount > 0.0001 else Basis.IDENTITY


## Berputar di tempat: telapak diam dulu, lalu melangkah menyusul badan.
func _turn_feet(spun: float, delta: float) -> void:
	_feet = clampf(wrapf(_feet - spun, -PI, PI), -1.3, 1.3)
	_turn_from = clampf(_turn_from - spun, -1.3, 1.3)
	if _move > 0.5:
		_feet = _hip
		_turning = 1.0
	elif _turning >= 1.0 and absf(_feet) > (0.5 if not calm else 0.2):
		_turning = 0.0
		_turn_from = _feet
	if _turning < 1.0:
		_turning = minf(1.0, _turning + delta / 0.30)
		_feet = lerpf(_turn_from, 0.0, smoothstep(0.0, 1.0, _turning))


func _legs(hip: float, duty: float, stride: float, quick: float, ready: float) -> void:
	for n in 2:
		var side := "r" if n == 0 else "l"
		var s := 1.0 if n == 0 else -1.0
		var lead := Basis(UP, hip)
		# Berdiri: kaki kiri di depan saat siap menembak.
		var toe_out := -s * lerpf(0.18, 0.32 if n == 0 else 0.10, ready)
		var spot := Vector3(s * lerpf(0.125, 0.150, ready), 0.095, lerpf(0.02 * s, 0.145 * s + 0.01, ready))
		spot = spot.lerp(Vector3(s * 0.15, 0.10, 0.22 * s + 0.05), _low)
		var idle := Basis(UP, _feet) * spot
		var idle_turn := _feet + toe_out
		if _turning < 1.0:
			var part := clampf(_turning * 2.0 - n, 0.0, 1.0)
			idle = Basis(UP, lerpf(_turn_from, 0.0, part)) * spot + UP * sin(part * PI) * 0.06
			idle_turn = lerpf(_turn_from, 0.0, part) + toe_out
		# Melangkah.
		var t := fposmod(_phase + (0.0 if n == 0 else 0.5), 1.0)
		var half := duty * stride
		var along: float
		var lift := 0.0
		var heel := 0.0             # + = tumit terangkat
		if t < duty:
			var q := t / duty
			along = half * (0.42 - q)
			heel = -0.28 * (1.0 - smoothstep(0.0, 0.18, q)) + (0.62 + 0.25 * quick) * smoothstep(0.58, 1.0, q)
		else:
			var q := (t - duty) / (1.0 - duty)
			var e := q * q * (3.0 - 2.0 * q)
			along = half * (-0.58 + e)
			lift = sin(PI * pow(q, 0.85)) * lerpf(0.07, 0.20, quick) + (1.0 - q) * q * quick * 0.25 * (1.0 - q)
			heel = lerpf(0.62 + 0.25 * quick, -0.28, smoothstep(0.05, 0.9, q))
		var backward := (lead * Vector3.FORWARD).dot(_way) < 0.0
		if backward:
			heel *= -0.35
		var stepped := lead * Vector3(s * lerpf(0.085, 0.060, quick), 0, 0) + _way * along
		stepped.y = 0.095 + lift + maxf(0.0, sin(heel)) * 0.15 + maxf(0.0, -sin(heel)) * 0.03
		var ankle := idle.lerp(stepped, _move)
		var foot := Basis(UP, lerp_angle(idle_turn, hip - s * 0.06, _move)) * Basis(Vector3.RIGHT, -heel * _move)
		var toe := maxf(0.0, heel) * _move * (0.85 if t < duty else 0.3)
		_leg(side, ankle, foot, toe, foot * Vector3(s * 0.10, 0.25, -1.0))


func _hold_gun(bob: float, breath: float, lean: Vector3, hit: float, ready: float) -> void:
	var table := AIM if ready > 0.0 else REST
	var held := pose_of(table, kind)
	var pivot := Vector3(0.0, 1.40, 0.0)
	held = Transform3D(Basis(Vector3.RIGHT, pitch), pivot) * held.translated(-pivot)
	var away := maxf(_run, _low * 0.7) * ready
	if away > 0.001:
		held = held.interpolate_with(pose_of(RUN, kind), away)
		held.origin += Vector3(cos(TAU * _phase) * 0.035, sin(TAU * 2.0 * _phase) * 0.018, 0.0) * _run * _move
	held.origin += Vector3(0, bob * 0.6 + breath * 0.0035 - 0.03 * _move - 0.34 * _low, hit) + lean * 0.42
	held.basis = held.basis * Basis(Vector3.RIGHT, hit * 0.45)
	held.basis = held.basis.orthonormalized().scaled_local(Vector3.ONE * size)
	held = _within_reach(held)
	gun.transform = held

	var chest: int = _id["chest"]
	if one_hand():
		var hips: int = _id["hips"]
		var swing := sin(TAU * _phase) * _move
		var at := Vector3(-0.285, 0.93, 0.02) + (_p[hips] - _rest[hips])
		at += Vector3(-0.02 * _run, 0.20 * _run + absf(swing) * 0.03, -swing * lerpf(0.13, 0.24, _run) - 0.08 * _run)
		_free = [at, Basis(Vector3.RIGHT, 0.12 + 0.9 * _run + swing * 0.3) * Basis(Vector3.BACK, SPREAD).inverse()]
	for side in ["r", "l"]:
		_reach_gun(side, held)


func _reach_gun(side: String, held: Transform3D) -> void:
	var chest: int = _id["chest"]
	var s := 1.0 if side == "r" else -1.0
	var seat := grip(side, held)
	var pole := Vector3(s * 0.75, -0.75, 0.55)
	if side == "l" and kind == "minigun":
		pole = Vector3(-1.0, 0.1, 0.2)
	if side == "l" and one_hand():
		pole = Vector3(-0.35, 0.0, 1.0)     # siku ke belakang
	if side == "r" and calm and one_hand():
		pole = Vector3(0.25, -0.35, 1.0)    # lobby: siku ke belakang, tidak melebar
	# Tulang selangka maju sedikit ke arah pegangan.
	var c: int = _id["clav_" + side]
	var base := _p[chest] + _g[chest] * (_rest[c] - _rest[chest])
	var reach: Vector3 = _g[chest].inverse() * (seat[0] - base)
	var forward := clampf((-reach.z - 0.15) * 0.8, 0.0, 0.42)
	_turn(c, _g[chest] * Basis(UP, s * forward) * Basis(Vector3.BACK, s * clampf(reach.y * 0.35, -0.10, 0.25)))
	var arm: int = _id["arm_" + side]
	var root := _p[c] + _g[c] * (_rest[arm] - _rest[c])
	_arm(side, root, seat[0], seat[1], pole)


# --- Lobby ---------------------------------------------------------------------

static var _loops := {}
var _pull := Vector3.ZERO           # senjata ditarik mendekat supaya tangan kiri sampai


## Putar loop dari Blender (tools/blender/lobby_anim.py). Badan, kaki, dan lengan bebas dari
## rekaman; tangan yang memegang senjata dicari dari bentuk senjatanya, jadi selalu menempel.
func _play_lobby(delta: float) -> void:
	if not _loops.has(kind):
		_loops[kind] = load("res://assets/soldier/lobby_%s.res" % kind)
	var loop: Resource = _loops[kind]
	var names: PackedStringArray = loop.get_meta("names")
	var turns: PackedFloat32Array = loop.get_meta("turns")
	var spots: PackedVector3Array = loop.get_meta("spots")
	var count := spots.size() / 2
	var at := fposmod(_time * float(loop.get_meta("fps")), float(count))
	var a := int(at) % count
	var b := (a + 1) % count
	var w := at - floorf(at)
	var stride := names.size() + 1
	var turned := func(frame: int, i: int) -> Quaternion:
		var o := (frame * stride + i) * 4
		return Quaternion(turns[o], turns[o + 1], turns[o + 2], turns[o + 3]).normalized()

	var hips: int = _id["hips"]
	_p[hips] = _rest[hips] + spots[a * 2].lerp(spots[b * 2], w)
	skeleton.set_bone_pose_position(hips, _p[hips])
	var free := one_hand()
	for i in names.size():
		var bone := names[i]
		if not free and bone in ["clav_l", "arm_l", "fore_l", "hand_l"]:
			continue
		_turn(_id[bone], Basis((turned.call(a, i) as Quaternion).slerp(turned.call(b, i), w)))

	var basis := Basis((turned.call(a, names.size()) as Quaternion).slerp(turned.call(b, names.size()), w)).scaled(Vector3.ONE * size)
	var held := Transform3D(basis, spots[a * 2 + 1].lerp(spots[b * 2 + 1], w) - basis * (grips["right"] as Vector3))
	if free:
		_free = [bone_at("hand_l"), skeleton.get_bone_global_pose(_id["hand_l"]).basis]
	else:
		# Tarikan dihaluskan supaya senjata tidak menyentak saat batas jangkauan tercapai.
		var need := _within_reach(held).origin - held.origin
		_pull = need if delta <= 0.001 else _pull.lerp(need, 1.0 - exp(-delta * 9.0))
		held.origin += _pull
	gun.transform = held
	_reach_gun("r", held)
	if not free:
		_reach_gun("l", held)
	_push()


## Pegangan depan di luar jangkauan lengan kiri: senjata mundur sepanjang larasnya
## sampai tangan benar-benar menempel.
func _within_reach(held: Transform3D) -> Transform3D:
	if one_hand():
		return held
	var c: int = _id["clav_l"]
	var a: int = _id["arm_l"]
	var chest: int = _id["chest"]
	var root := _p[chest] + _g[chest] * (_rest[c] - _rest[chest] + Basis(UP, -0.36) * (_rest[a] - _rest[c]))
	var reach := (_rest[a].distance_to(_rest[_id["fore_l"]]) + _rest[_id["fore_l"]].distance_to(_rest[_id["hand_l"]])) * 0.975
	var off: Vector3 = grip("l", held)[0] - root
	if off.length() <= reach:
		return held
	var back := held.basis.z.normalized()
	var along := off.dot(back)
	var room := along * along - off.length_squared() + reach * reach
	held.origin += back * clampf(-along - sqrt(maxf(0.0, room)), 0.0, 0.25)
	return held


## Tangan first person: bahu di titik tetap, tidak ada badan.
func follow_gun(held: Transform3D, right: Vector3, left: Vector3) -> void:
	gun.transform = held
	if one_hand():
		# First person: tangan kiri diturunkan keluar layar.
		_free = [left + Vector3(-0.10, -0.75, 0.25), Basis(Vector3.BACK, SPREAD).inverse()]
	for side in ["r", "l"]:
		var s := 1.0 if side == "r" else -1.0
		var seat := grip(side, held)
		var pole := Vector3(s * 0.55, -1.0, 0.25)
		if side == "l" and kind == "minigun":
			pole = Vector3(-1.0, -0.4, 0.2)
		var arm: int = _id["arm_" + side]
		var root := right if side == "r" else left
		# Pegangan depan lebih jauh dari panjang lengan: lengannya datang dari bawah layar,
		# jadi pangkalnya tidak terlihat menggantung.
		var far: Vector3 = root - seat[0]
		if far.length() > 0.530:
			root = seat[0] + Vector3(s * 0.34, -0.86, 0.38).normalized() * 0.530
			pole = Vector3(s * 0.8, -0.3, 0.5)
			if side == "l" and kind == "minigun":
				# Gagang atas: lengan lurus dari bawah, jadi laras di depannya tetap terlihat.
				root = seat[0] + Vector3(-0.06, -0.80, 0.50).normalized() * 0.530
				pole = Vector3(-1.0, -0.2, 0.3)
		# Bahu diletakkan langsung lewat tulang selangka; induknya diam di pose dasar.
		var c := _up[arm]
		_p[c] = root - (_rest[arm] - _rest[c])
		skeleton.set_bone_pose_position(c, _p[c] - _rest[_up[c]])
		_arm(side, root, seat[0], seat[1], pole)
	_push()
