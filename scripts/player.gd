extends CharacterBody3D
## Pemain. Hanya avatar lokal yang menerima input dan memakai kamera.

const EYE := 1.6

var pid := 0
var is_local := false
var yaw := 0.0
var pitch := 0.0
var stamina := 100.0
var sprinting := false
var exhausted := false
var regen_delay := 0.0
var down := false
var weapon := "pistol"
var net_pos := Vector3.ZERO
var input_move := Vector2.ZERO    # dipakai host untuk pemain jarak jauh
var input_sprint := false
var input_ads := false
var input_seq := -1
var input_age := 0.0

var visual: Node3D
var _rig: SoldierRig
var _seen: VisibleOnScreenNotifier3D   # badan di luar layar tidak dianimasikan
var _was := Vector3.ZERO           # letak pada langkah animasi sebelumnya
var _suit: Color
var head_pivot: Node3D
var _ring: MeshInstance3D
var name_tag: Label3D
var shake := 0.0
var step_from := Vector3.ZERO      # titik langkah kaki terakhir
var _kick := 0.0
var _fire := 0.0
var _wound := 0.0             # putaran senjata yang terkumpul selama menembak
var _swing := 0.0


func setup(id: int, local: bool) -> void:
	pid = id
	is_local = local
	name = "P%d" % id


func _ready() -> void:
	collision_layer = Build.PLAYER
	collision_mask = Build.WORLD | Build.ENEMY | Build.GATEBLOCK
	var cs := CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	cs.shape = capsule
	cs.position.y = 0.9
	add_child(cs)
	visual = Node3D.new()
	visual.name = "VisualRoot"
	add_child(visual)
	_suit = Color.from_hsv(fmod(0.2 + pid * 0.17, 1.0), 0.45, 0.55)
	_rig = SoldierRig.new()
	_rig.name = "Rig"
	visual.add_child(_rig)
	_rig.setup(Models3D.soldier_mesh("soldier_arena"), Look.soldier("soldier_arena"), _suit)
	_seen = VisibleOnScreenNotifier3D.new()
	_seen.aabb = AABB(Vector3(-2.5, -0.5, -2.5), Vector3(5, 3.5, 5))
	visual.add_child(_seen)
	# Bayangan memakai bulatan murah dari Effects.
	for node in [_rig.body, _rig.gun]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dress()
	head_pivot = Node3D.new()
	head_pivot.name = "HeadPivot"
	head_pivot.position.y = EYE
	add_child(head_pivot)
	name_tag = Build.label(self, "", Vector3(0, 2.25, 0), 0.22, Color.WHITE, 0.0, true)
	if not is_local:
		return
	name_tag.visible = false
	# Penanda di tanah supaya pemain mudah ditemukan di tengah kerumunan.
	var torus := TorusMesh.new()
	torus.inner_radius = 0.50
	torus.outer_radius = 0.56
	torus.rings = 28
	torus.ring_segments = 3
	_ring = Build.mesh(self, torus, Vector3(0, 0.05, 0), _marker())
	_ring.scale.y = 0.1
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _marker() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("7fe0ff")
	return m


func _dress() -> void:
	_rig.hold(weapon, Models3D.weapon_arena_mesh(weapon))


func suit_color() -> Color:
	return _suit


## First person: badan sendiri tidak digambar, senjatanya memakai viewmodel.gd.
func hide_body(value: bool) -> void:
	_rig.visible = not value
	if _ring:
		_ring.visible = not value


func recoil() -> float:
	return _kick


## Ayunan pisau 0..1, nol bila diam.
func swing() -> float:
	return 1.0 - _swing / 0.25 if _swing > 0.0 else 0.0


func reaction() -> float:
	return _fire


func wound() -> float:
	return _wound


## Arah pandang penuh (yaw dan pitch).
func look_dir() -> Vector3:
	return Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3.FORWARD


## Posisi mulut laras di dunia, mengikuti arah badan.
func muzzle_world() -> Vector3:
	return visual.global_transform * Models3D.muzzle_local(weapon)


func place(pos: Vector3, facing: float) -> void:
	global_position = pos
	net_pos = pos
	velocity = Vector3.ZERO
	_was = pos
	yaw = facing
	pitch = 0.0
	rotation.y = yaw
	stamina = 100.0
	exhausted = false


func apply_look() -> void:
	rotation.y = yaw
	head_pivot.rotation.x = pitch


func eye_position() -> Vector3:
	return global_position + Vector3(0, EYE if not down else 0.6, 0)


## Gerak bidang XZ, dipakai lokal maupun host untuk client.
func move(delta: float, dir: Vector2, want_sprint: bool, ads: bool, frozen: bool) -> void:
	if frozen:
		dir = Vector2.ZERO
	dir = dir.limit_length(1.0)
	if exhausted and stamina >= 15.0:
		exhausted = false
	sprinting = want_sprint and not ads and not down and not exhausted and dir.length() > 0.3
	if sprinting:
		stamina = maxf(0.0, stamina - 20.0 * delta)
		regen_delay = 1.0
		if stamina <= 0.0:
			exhausted = true
	else:
		regen_delay -= delta
		if regen_delay <= 0.0:
			stamina = minf(100.0, stamina + 15.0 * delta)
	var speed := Cfg.WALK_SPEED
	if down:
		speed = Cfg.CRAWL_SPEED
	elif ads:
		speed = Cfg.ADS_SPEED
	elif sprinting:
		speed = Cfg.SPRINT_SPEED
	var wish := Vector3(dir.x, 0, dir.y) * speed
	var flat := Vector3(velocity.x, 0, velocity.z)
	flat = flat.move_toward(wish, (Cfg.ACCEL if wish.length() > flat.length() * 0.9 else Cfg.DECEL) * delta)
	velocity = Vector3(flat.x, 0, flat.z)
	move_and_slide()
	global_position.y = 0.0


func set_weapon(id: String) -> void:
	if id == weapon:
		return
	weapon = id
	if _rig:
		_dress()


## Hentakan senjata: badan terdorong sedikit; `amount` = guncangan kamera dari setelan.
func kick(used: String, amount: float) -> void:
	_kick = minf(_kick + float({"shotgun": 0.14, "minigun": 0.05}.get(Cfg.kind(used), 0.06)), 0.16)
	shake = maxf(shake, amount * float({"shotgun": 1.3, "minigun": 0.8, "pistol": 0.5}.get(Cfg.kind(used), 0.65)))
	if Cfg.kind(used) == "knife":
		_swing = 0.25


## Senjata fantasy ikut bereaksi: rahang membuka, sirip mengembang, pusaran makin cepat.
func _stir(delta: float) -> void:
	var fire := maxf(_kick / 0.16, _swing / 0.25)
	if fire < 0.01 and _fire == 0.0:
		return
	_fire = fire if fire >= 0.01 else 0.0
	_wound = fmod(_wound + delta * _fire * 14.0, TAU)
	SeaWeapons.react(_rig.gun, _fire, _wound)


## Hanya visual: hentakan, ayunan pisau, dan rangka badan (scripts/soldier_rig.gd).
func animate(delta: float) -> void:
	_kick = lerpf(_kick, 0.0, minf(1.0, delta * 14.0))
	shake = maxf(0.0, shake - delta * 4.0)
	_swing = maxf(0.0, _swing - delta)
	_stir(delta)
	# Pemain lain: kecepatan dibaca dari perpindahannya, karena client tidak menerima kecepatan.
	var way := velocity
	if not is_local and delta > 0.0:
		way = (global_position - _was) / delta
		if way.length() > Cfg.SPRINT_SPEED * 1.6:
			way = Vector3.ZERO
	_was = global_position
	if not _rig.is_visible_in_tree() or not _seen.is_on_screen():
		return
	_rig.velocity = global_basis.inverse() * way
	_rig.facing = yaw
	_rig.pitch = clampf(pitch, -0.9, 0.9)
	_rig.kick = _kick
	_rig.swing = swing()
	_rig.firing = _kick > 0.012 or _swing > 0.0
	_rig.sprinting = Vector2(way.x, way.z).length() > (Cfg.WALK_SPEED + Cfg.SPRINT_SPEED) * 0.5
	_rig.down = down
	_rig.advance(delta)
