extends Node3D
## Senjata dan kedua tangan di layar first person. Hanya tampilan: arah peluru dan damage tidak memakainya.
## Seluruh rig diperkecil ke arah kamera. Gambar di layar tetap sama persis, tetapi ukuran
## sebenarnya lebih pendek dari jari-jari badan pemain, jadi laras tidak pernah menembus tembok.

const SHRINK := 0.3
## Bahu di ruang kamera; lengan ditekuk dari sini ke pegangan senjata.
const SHOULDER := Vector3(0.30, -0.44, -0.16)
## Ukuran di layar: seluruh rig mengerut ke CORNER (sudut kanan bawah), jadi tengah layar kosong.
const SIZE := 0.68
const CORNER := Vector3(0.36, -0.52, -0.55)
const SWAP := 0.28             # detik mengangkat senjata baru
## Senjata sengaja rendah di sudut kanan: bidikan, zombie, dan pelurunya harus tetap terlihat.
## Letak senjata di ruang kamera: [posisi, putaran] saat biasa, lalu saat membidik.
const POSES := {
	"pistol": [Vector3(0.235, -0.225, -0.82), Vector3(0.05, 0.14, 0.0), Vector3(0.0, -0.175, -0.66)],
	"shotgun": [Vector3(0.300, -0.290, -0.92), Vector3(0.06, 0.15, 0.0), Vector3(0.0, -0.225, -0.78)],
	"rifle": [Vector3(0.300, -0.285, -0.92), Vector3(0.06, 0.15, 0.0), Vector3(0.0, -0.235, -0.76)],
	"minigun": [Vector3(0.330, -0.385, -1.02), Vector3(0.07, 0.15, 0.0), Vector3(0.10, -0.370, -0.90)],
	"knife": [Vector3(0.290, -0.215, -0.74), Vector3(0.45, 0.35, 0.15), Vector3(0.27, -0.20, -0.68)],
}

var weapon := ""
var _hands: SoldierRig
var _gun: MeshInstance3D
var _held := Transform3D.IDENTITY
var _raise := 0.0              # 0 = tersimpan di bawah layar, 1 = siap
var _zoom := 0.0
var _bob := 0.0
var _step := 0.0
var _sway := Vector2.ZERO
var _look := Vector2.ZERO
var _light := false
var _eye := Vector3.ZERO


func _ready() -> void:
	visible = false
	_hands = SoldierRig.new()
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


static func rest(id: String) -> Transform3D:
	var pose: Array = POSES[Cfg.kind(id)]
	return Transform3D(Basis.from_euler(pose[1]), pose[0])


## Dipanggil tiap frame sesudah kamera first person ditempatkan.
func follow(eye: Transform3D, p, speed: float, zoom: float, delta: float, shown: bool) -> void:
	visible = shown
	if not shown:
		_raise = 0.0
		_look = Vector2(p.yaw, p.pitch)
		return
	_raise = move_toward(_raise, 0.0 if p.down else 1.0, delta / SWAP)
	_zoom = zoom
	var turn := Vector2(angle_difference(_look.x, p.yaw), p.pitch - _look.y)
	_look = Vector2(p.yaw, p.pitch)
	_sway = (_sway + turn * 0.35).limit_length(0.09)
	_sway = _sway.lerp(Vector2.ZERO, minf(1.0, delta * 9.0))
	_step = lerpf(_step, clampf(speed / Cfg.WALK_SPEED, 0.0, 1.5), minf(1.0, delta * 8.0))
	_bob = fmod(_bob + delta * (3.0 + speed * 1.55), TAU * 2.0)
	var calm := 1.0 - zoom * 0.75
	var pose: Array = POSES[Cfg.kind(weapon)]
	var at := Vector3(sin(_bob) * 0.011, -absf(cos(_bob)) * 0.012, 0.0) * _step * calm
	at.y += sin(_bob * 0.5) * 0.0025
	at += (pose[2] - pose[0]) * zoom
	at += Vector3(_sway.x, -_sway.y, 0.0) * 0.30 * calm
	var hidden := 1.0 - smoothstep(0.0, 1.0, _raise)
	at += Vector3(0.05, -0.42, 0.10) * hidden
	var turned := Vector3(-_sway.y * 0.5 - hidden * 0.7, _sway.x * 0.5 - pose[1].y * zoom, _sway.x * 0.6)
	if p.sprinting:
		turned += Vector3(-0.10, 0.22, 0.05)
	# Hentakan mundur dan laras terangkat.
	at.z += p.recoil() * (0.9 - zoom * 0.35)
	at.y += p.recoil() * 0.06
	turned.x += p.recoil() * (0.55 - zoom * 0.35)
	var swing: float = p.swing()
	if swing > 0.0:
		var arc := sin(swing * PI)
		at += Vector3(-0.26, 0.09, -0.16) * arc
		turned += Vector3(-0.35, 0.8, 0.7) * arc
	_held = Transform3D(Basis.from_euler(turned), at) * rest(weapon)
	var drop := Vector3(_sway.x * 0.1, at.y * 0.6, at.z * 0.5)
	_hands.follow_gun(_held, SHOULDER + drop, Vector3(-SHOULDER.x, SHOULDER.y, SHOULDER.z) + drop)
	# Saat membidik, kerutannya lurus ke bawah supaya senjata tetap di garis bidik.
	var corner := Vector3(CORNER.x * (1.0 - zoom), CORNER.y, CORNER.z)
	global_transform = eye * Transform3D(Basis.from_scale(Vector3.ONE * SHRINK * SIZE), corner * (1.0 - SIZE) * SHRINK)
	_eye = eye.origin
	SeaWeapons.react(_gun, p.reaction(), p.wound())


## Ujung laras seperti yang terlihat di layar, dalam ukuran dunia sebenarnya.
func muzzle_world() -> Vector3:
	var tip := Vector3(0, 0, -0.4)
	if weapon != "":
		tip = Models3D.muzzle_tip(weapon)
	return _eye + (global_transform * (_held * tip) - _eye) / SHRINK
