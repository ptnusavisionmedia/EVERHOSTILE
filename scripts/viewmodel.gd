extends Node3D
## Senjata dan kedua tangan di layar first person. Hanya tampilan: arah peluru dan damage tidak memakainya.
## Seluruh rig diperkecil ke arah kamera. Gambar di layar tetap sama persis, tetapi ukuran
## sebenarnya lebih pendek dari jari-jari badan pemain, jadi laras tidak pernah menembus tembok.

const SHRINK := 0.3
## Sudut pandang senjata sendiri, tegak dalam derajat: [biasa, membidik]. Lebih sempit dari kamera,
## jadi senjata terlihat utuh dan tidak memanjang, berapa pun setelan FOV pemain.
const LENS := [50.0, 44.0]
## Bahu di ruang kamera; lengan ditekuk dari sini ke pegangan senjata.
const SHOULDER := Vector3(0.22, -0.42, -0.10)
const SWAP := 0.34             # detik mengangkat senjata baru
## Letak gagang kanan di ruang kamera, putaran senjata, ukurannya, dan batas atasnya di layar saat
## biasa (0 = tengah, -1 = tepi bawah). Senjata di kanan bawah, larasnya hampir sejajar pandangan dan
## menuju titik bidik, jadi sisi kirinya terlihat jelas tanpa menutupi sasaran.
const POSES := {
	"pistol": [Vector3(0.275, -0.185, -0.62), Vector3(0.03, 0.17, 0.03), 0.80, -0.16],      # satu tangan, di kanan panel HP
	"shotgun": [Vector3(0.175, -0.205, -0.46), Vector3(0.03, 0.13, 0.04), 0.78, -0.16],
	"rifle": [Vector3(0.175, -0.205, -0.46), Vector3(0.03, 0.13, 0.04), 0.78, -0.16],
	"minigun": [Vector3(0.360, -0.330, -0.80), Vector3(0.06, 0.32, 0.02), 0.74, -0.26],
}
## Batas atas saat membidik: [Klasik yang punya alat bidik, senjata makhluk yang badannya besar].
const AIM_CEILING := [-0.06, -0.18]

var weapon := ""
var _hands: SoldierRig
var _gun: MeshInstance3D
var _held := Transform3D.IDENTITY
var _raise := 0.0              # 0 = tersimpan di bawah layar, 1 = siap
var _time := 0.0
var _run := 0.0                # 0 = siap tembak, 1 = lari
var _lean := 0.0               # miring saat bergerak ke samping
var _jolt := Vector2.ZERO      # puntiran acak tiap tembakan
var _last_kick := 0.0
var _bob := 0.0
var _step := 0.0
var _sway := Vector2.ZERO
var _look := Vector2.ZERO
var _light := false
var _eye := Vector3.ZERO


func _ready() -> void:
	visible = false
	_hands = SoldierRig.new()
	_hands.own_size = true
	add_child(_hands)
	_hands.setup(Models3D.soldier_mesh("soldier_hands"), Look.soldier("soldier_view"), Color.WHITE)
	_gun = _hands.gun
	for node in [_hands.body, _gun]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## `light`: grafis Hemat memakai model arena yang ringan.
func equip(id: String, light: bool) -> void:
	if id == weapon and light == _light:
		return
	if id != weapon:
		_raise = 0.0
	weapon = id
	_light = light
	_hands.body.mesh = Models3D.soldier_mesh("soldier_hands_arena" if light else "soldier_hands")
	_hands.hold(id, Models3D.weapon_arena_mesh(id) if light else Models3D.weapon_mesh(id))
	_gun.set_surface_override_material(0, null if light else SeaWeapons.view_material())


static var _fits := {}


## Letak senjata: [biasa, membidik]. Setiap model diturunkan secukupnya supaya bagian tertingginya
## tetap di bawah titik bidik; hiasan setinggi apa pun tidak menutupi sasaran.
static func rest(id: String) -> Array:
	if _fits.has(id):
		return _fits[id]
	var pose: Array = POSES[Cfg.kind(id)]
	var grip: Vector3 = Models3D.hold_of(id)["right"]
	var points: PackedVector3Array = Models3D.weapon_arena_mesh(id).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var out := []
	for aim in 2:
		var seat: Vector3 = pose[0] if aim == 0 else Vector3(0.0, pose[0].y, pose[0].z - 0.04)
		var turn := Basis.from_euler(pose[1] if aim == 0 else Vector3(0.012, 0, 0)).scaled(Vector3.ONE * float(pose[2]))
		var held := Transform3D(turn, seat - turn * grip)
		var slope: float = (float(pose[3]) if aim == 0 else float(AIM_CEILING[0 if Cfg.family(id) == "classic" else 1])) * tan(deg_to_rad(LENS[aim] * 0.5))
		var over := 0.0
		for v in points:
			var q := held * v
			# Yang lebih dekat dari ini sudah di luar tepi bawah layar.
			if q.z < -0.16:
				over = maxf(over, q.y + q.z * slope)
		held.origin.y -= over
		out.append(held)
	_fits[id] = out
	return out


## Dipanggil tiap frame sesudah kamera first person ditempatkan; `lens` = FOV kamera itu.
func follow(eye: Transform3D, p, speed: float, zoom: float, delta: float, shown: bool, lens: float) -> void:
	visible = shown
	if not shown:
		_raise = 0.0
		_look = Vector2(p.yaw, p.pitch)
		return
	_raise = move_toward(_raise, 0.0 if p.down else 1.0, delta / SWAP)
	_time += delta
	var turn := Vector2(angle_difference(_look.x, p.yaw), p.pitch - _look.y)
	_look = Vector2(p.yaw, p.pitch)
	_sway = (_sway + turn * 0.35).limit_length(0.09)
	_sway = _sway.lerp(Vector2.ZERO, minf(1.0, delta * 9.0))
	_step = lerpf(_step, clampf(speed / Cfg.WALK_SPEED, 0.0, 1.5), minf(1.0, delta * 8.0))
	_bob = fmod(_bob + delta * (3.0 + speed * 1.55), TAU * 2.0)
	_run = move_toward(_run, 1.0 if p.sprinting and not p.shooting and zoom < 0.01 else 0.0, delta / 0.20)
	var side: float = (eye.basis.inverse() * p.velocity).x / Cfg.WALK_SPEED
	_lean = lerpf(_lean, clampf(side, -1.0, 1.0), minf(1.0, delta * 7.0))
	var kick: float = p.recoil()
	if kick > _last_kick + 0.004:
		# Tiap tembakan sedikit berbeda arah, seperti senjata sungguhan.
		_jolt += Vector2(randf_range(-1.0, 1.0), randf_range(0.2, 1.0)) * kick
	_last_kick = kick
	_jolt = _jolt.lerp(Vector2.ZERO, minf(1.0, delta * 12.0))
	var calm := 1.0 - zoom * 0.8
	var run := smoothstep(0.0, 1.0, _run)
	var fits := rest(weapon)
	var ease_in := smoothstep(0.0, 1.0, zoom)
	var base: Transform3D = fits[0].interpolate_with(fits[1], ease_in)
	# Langkah membentuk angka delapan; napas pelan saat diam.
	var stride := _step * calm * (1.0 + run * 0.9)
	var at := Vector3(sin(_bob) * 0.0075, -absf(cos(_bob)) * 0.0085, 0.0) * stride
	at += Vector3(sin(_time * 0.9) * 0.0012, sin(_time * 1.7) * 0.0022, 0.0) * calm
	at += Vector3(_sway.x * 0.16 - _lean * 0.008, -_sway.y * 0.16 - absf(_lean) * 0.003, 0.0) * calm
	var turned := Vector3(-_sway.y * 0.55, _sway.x * 0.75, _sway.x * 0.9 - _lean * 0.045) * calm
	turned.z += sin(_bob) * 0.010 * stride
	# Lari: senjata diturunkan dan dimiringkan menyilang badan.
	at += Vector3(-0.035, -0.055, 0.03) * run
	turned += Vector3(-0.14, 0.55, 0.28) * run
	# Mengangkat senjata baru dari bawah layar.
	var hidden := 1.0 - smoothstep(0.0, 1.0, _raise)
	at += Vector3(0.03, -0.30, 0.04) * hidden
	turned += Vector3(-0.75, 0.25, -0.35) * hidden
	# Hentakan mundur ke bahu; laras terangkat dan sedikit terpuntir.
	var soft := 1.0 - zoom * 0.55
	at.z += kick * 0.42 * soft
	at.y += kick * 0.03 * soft
	turned.x += (kick * 0.34 + _jolt.y * 0.10) * soft
	turned.y += _jolt.x * 0.16 * soft
	turned.z += _jolt.x * 0.35 * soft
	# Berputar di gagangnya, bukan di mata pemain.
	var grip: Vector3 = base * (Models3D.hold_of(weapon)["right"] as Vector3)
	_held = Transform3D(Basis.from_euler(turned), grip + at) * Transform3D(Basis.IDENTITY, -grip) * base
	var drop := Vector3(at.x * 0.4, at.y * 0.6, at.z * 0.5)
	_hands.follow_gun(_held, SHOULDER + drop, Vector3(-SHOULDER.x, SHOULDER.y, SHOULDER.z) + drop)
	# Melebarkan sumbu layar sama dengan memotret senjata memakai lensa LENS.
	var wide := tan(deg_to_rad(lens * 0.5)) / tan(deg_to_rad(lerpf(LENS[0], LENS[1], ease_in) * 0.5))
	global_transform = eye * Transform3D(Basis.from_scale(Vector3(wide, wide, 1.0) * SHRINK), Vector3.ZERO)
	_eye = eye.origin
	SeaWeapons.react(_gun, p.reaction(), p.wound())


## Ujung laras seperti yang terlihat di layar, dalam ukuran dunia sebenarnya.
func muzzle_world() -> Vector3:
	var tip := Vector3(0, 0, -0.4)
	if weapon != "":
		tip = Models3D.muzzle_tip(weapon)
	return _eye + (global_transform * (_held * tip) - _eye) / SHRINK
