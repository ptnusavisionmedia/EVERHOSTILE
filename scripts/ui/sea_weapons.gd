class_name SeaWeapons
extends RefCounted
## Senjata fantasi laut: Duri Karang, Kerang Badai, Tombak Leviathan, Pusaran Kraken, Belati Hiu.
## Dirakit lewat kode, lalu dipanggang menjadi satu mesh dengan satu bahan.
## Laras mengarah ke -Z. Profil memakai Vector2(z, y).

const Kit := preload("res://scripts/ui/model_kit.gd")

## Jenis bahan (UV.y pada shaders/relic.gdshaderinc).
const PLAIN := 0.0
const METAL := 0.5
const PEARL := 1.0
const CLEAN := -0.5         # logam bersih tanpa karat laut
const TINTED := -1.0        # nyala memakai warnanya sendiri, bukan warna air

static var _mats := {}


static func build(id: String) -> ArrayMesh:
	var n := Node3D.new()
	match id:
		"pistol":
			_coral_spine(n)
		"shotgun":
			_storm_conch(n)
		"rifle":
			_leviathan(n)
		"minigun":
			_kraken(n)
		"knife":
			_shark(n)
	var mesh := _bake(n)
	n.free()
	return mesh


static var _lobby: ShaderMaterial
static var _arena: ShaderMaterial


static func lobby_material() -> ShaderMaterial:
	if _lobby == null:
		_lobby = Look._shader("relic")
	return _lobby


static func arena_material() -> ShaderMaterial:
	if _arena == null:
		_arena = Look._shader("relic_arena")
	return _arena


# --- Bahan -------------------------------------------------------------------

static func _m(hex: String, rough: float, kind := PLAIN, glow := 0.0) -> Material:
	var key := "%s|%.2f|%.1f|%.1f" % [hex, rough, kind, glow]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.set_meta("relic", [Color(Color(hex), glow), Vector2(rough, kind)])
		_mats[key] = m
	return _mats[key]


static func _bronze() -> Material: return _m("c39a58", 0.34, METAL)
static func _bronze_dark() -> Material: return _m("6f5733", 0.5, METAL)
static func _steel() -> Material: return _m("b9ccd6", 0.2, METAL)
static func _bone() -> Material: return _m("d9cfb3", 0.55)
static func _pearl() -> Material: return _m("e3e8ea", 0.16, PEARL)
static func _coral() -> Material: return _m("c9402f", 0.6)
static func _coral_tip() -> Material: return _m("ff9f7d", 0.5)
static func _skin() -> Material: return _m("3d4f78", 0.32)
static func _skin_dark() -> Material: return _m("232e4d", 0.4)
static func _fin() -> Material: return _m("1f7f8c", 0.35)
static func _hide() -> Material: return _m("4a3426", 0.8)
static func _drift() -> Material: return _m("8b7258", 0.75)
static func _rope() -> Material: return _m("b59f74", 0.9)
static func _black() -> Material: return _m("06090c", 0.9)
static func _water() -> Material: return _m("49e6ff", 0.1, PLAIN, 1.0)


# --- Bentuk ------------------------------------------------------------------

static func _part(n: Node3D, points: Array, width: float, material: Material, bevel := 0.006, x := 0.0) -> void:
	Kit.node(n, Kit.profile(points, width, bevel), material, Vector3(x, 0, 0))


## Sudut dipotong berulang (Chaikin) supaya garis luarnya melengkung halus.
static func _soft(points: Array, rounds := 2) -> Array:
	var out := points
	for r in rounds:
		var next: Array = []
		for i in out.size():
			var a: Vector2 = out[i]
			var b: Vector2 = out[(i + 1) % out.size()]
			next.append(a.lerp(b, 0.22))
			next.append(a.lerp(b, 0.78))
		out = next
	return out


## Bentuk bubut sepanjang laras: [jarak ke depan dari z, jari-jari].
static func _turned(n: Node3D, z: float, y: float, rings: Array, material: Material, sides := 18) -> void:
	var list: Array = []
	for r in rings:
		list.append([r[0], r[1], r[1], 0.0])
	Kit.node(n, Kit.loft(list, sides), material, Vector3(0, y, z), Vector3(-PI / 2, 0, 0))


static func _hoop(n: Node3D, at: Vector3, radius: float, thick: float, material: Material, rot := Vector3(PI / 2, 0, 0), sides := 18) -> void:
	var t := TorusMesh.new()
	t.inner_radius = radius - thick
	t.outer_radius = radius + thick
	t.rings = sides
	t.ring_segments = 6
	Kit.node(n, t, material, at, rot)


static func _spike(n: Node3D, from: Vector3, to: Vector3, radius: float, material: Material, sides := 6) -> void:
	Kit.node(n, Kit.sweep([from, from.lerp(to, 0.5), to], [radius, radius * 0.62, 0.0008], sides), material)


static func _tube(n: Node3D, control: Array, radii: Array, steps: int, material: Material, sides := 8) -> PackedVector3Array:
	var path := Kit.curve(control, steps)
	var width: Array = []
	for i in path.size():
		var t := float(i) / (path.size() - 1) * (radii.size() - 1)
		var k := mini(int(t), radii.size() - 2)
		width.append(lerpf(radii[k], radii[k + 1], t - k))
	Kit.node(n, Kit.sweep(path, width, sides), material)
	return path


## Cabang karang yang bercabang lagi, ujungnya lebih terang.
static func _branch(n: Node3D, from: Vector3, dir: Vector3, length: float, radius: float, depth: int, rng: RandomNumberGenerator) -> void:
	var side := dir.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))).normalized()
	var mid := from + dir * length * 0.5 + side * length * 0.12
	var tip := from + dir * length
	Kit.node(n, Kit.sweep([from, mid, tip], [radius, radius * 0.82, radius * 0.6], 6), _coral())
	Kit.coarse = true
	Kit.ball(n, tip, radius * 0.78, _coral_tip() if depth == 0 else _coral())
	Kit.coarse = false
	if depth <= 0:
		return
	for s in [-1.0, 1.0]:
		var turn: Vector3 = (dir + side * s * rng.randf_range(0.55, 0.9)).normalized()
		_branch(n, tip.lerp(mid, 0.15), turn, length * rng.randf_range(0.6, 0.8), radius * 0.72, depth - 1, rng)


## Tentakel dengan deretan pengisap di sisi `under`.
static func _tentacle(n: Node3D, control: Array, thick: float, steps: int, under: Vector3) -> void:
	var path := _tube(n, control, [thick, thick * 0.85, thick * 0.55, thick * 0.2], steps, _skin(), 8)
	for i in range(1, path.size() - 2, 2):
		var t := 1.0 - 0.8 * float(i) / path.size()
		var forward := (path[i + 1] - path[i - 1]).normalized()
		var out := (under - forward * under.dot(forward)).normalized()
		Kit.rod(n, thick * 0.42 * t, thick * 0.3, path[i] + out * thick * t * 0.92, _bone(),
			Basis(Quaternion(Vector3.UP, out)).get_euler(), 6)


static func _trigger(n: Node3D, z: float, y: float) -> void:
	_part(n, [Vector2(z, y), Vector2(z - 0.007, y - 0.022), Vector2(z + 0.002, y - 0.046), Vector2(z + 0.013, y - 0.044),
		Vector2(z + 0.006, y - 0.022), Vector2(z + 0.014, y)], 0.012, _steel(), 0.003)


static func _guard(n: Node3D, z: float, y: float, length: float, drop: float) -> void:
	_tube(n, [Vector3(0, y, z), Vector3(0, y - drop * 0.75, z + length * 0.06), Vector3(0, y - drop, z + length * 0.5), Vector3(0, y - drop * 0.8, z + length)],
		[0.007, 0.006, 0.006, 0.007], 9, _bronze(), 6)


static func _rivets(n: Node3D, width: float, points: Array) -> void:
	for p in points:
		for side in [-1.0, 1.0]:
			Kit.ball(n, Vector3(side * width * 0.5, p.y, p.x), 0.0065, _bronze_dark(), Vector3(0.6, 1, 1))


## Mulut laras: rongga gelap dengan air menyala di dalamnya.
static func _mouth(n: Node3D, at: Vector3, radius: float) -> void:
	Kit.rod(n, radius, 0.004, at, _black(), Vector3(PI / 2, 0, 0), 14)
	Kit.rod(n, radius * 0.62, 0.004, at + Vector3(0, 0, -0.002), _water(), Vector3(PI / 2, 0, 0), 12)


# --- Tahap 1: Duri Karang ------------------------------------------------------

static func _coral_spine(n: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	# Badan perunggu dan laras yang mekar di ujung.
	_part(n, _soft([Vector2(-0.075, 0.098), Vector2(0.02, 0.116), Vector2(0.12, 0.108), Vector2(0.215, 0.082), Vector2(0.245, 0.03), Vector2(0.21, -0.012),
		Vector2(0.09, -0.036), Vector2(-0.075, 0.002)]), 0.058, _bronze(), 0.014)
	_turned(n, -0.05, 0.062, [[0.0, 0.036], [0.018, 0.037], [0.026, 0.026], [0.13, 0.022], [0.138, 0.029], [0.152, 0.029], [0.16, 0.023], [0.19, 0.03], [0.206, 0.041], [0.212, 0.039]], _bronze())
	_mouth(n, Vector3(0, 0.062, -0.262), 0.032)
	for i in 7:
		var a := TAU * i / 7.0
		var d := Vector3(cos(a), sin(a), 0)
		_spike(n, Vector3(0, 0.062, -0.235) + d * 0.037, Vector3(0, 0.062, -0.292) + d * 0.046, 0.0085, _bone())
	# Saluran air di atas laras.
	Kit.rod(n, 0.008, 0.13, Vector3(0, 0.094, -0.13), _water(), Vector3(PI / 2, 0, 0), 8)
	for z in [-0.075, -0.185]:
		Kit.node(n, Kit.rbox(Vector3(0.024, 0.026, 0.014), 0.004), _bronze_dark(), Vector3(0, 0.092, z))
	# Bola air di ruang tembak, dijepit cincin.
	Kit.ball(n, Vector3(0, 0.058, 0.045), 0.043, _water())
	for side in [-1.0, 1.0]:
		_hoop(n, Vector3(side * 0.029, 0.058, 0.045), 0.036, 0.0065, _bronze_dark(), Vector3(0, 0, PI / 2))
		for i in 3:
			var a := TAU * i / 3.0 + 0.5
			Kit.ball(n, Vector3(side * 0.033, 0.058 + sin(a) * 0.036, 0.045 + cos(a) * 0.036), 0.0075, _pearl())
	# Gagang kayu apung dengan pipi mutiara.
	_part(n, _soft([Vector2(0.075, -0.01), Vector2(0.112, -0.08), Vector2(0.112, -0.16), Vector2(0.136, -0.25), Vector2(0.226, -0.25), Vector2(0.216, -0.16),
		Vector2(0.19, -0.08), Vector2(0.222, 0.01)]), 0.05, _drift(), 0.013)
	_part(n, _soft([Vector2(0.108, -0.03), Vector2(0.134, -0.11), Vector2(0.136, -0.205), Vector2(0.2, -0.21), Vector2(0.18, -0.1), Vector2(0.196, -0.03)]), 0.062, _pearl(), 0.012)
	_rivets(n, 0.066, [Vector2(0.148, -0.065), Vector2(0.165, -0.175)])
	Kit.node(n, Kit.rbox(Vector3(0.062, 0.03, 0.092), 0.013), _bronze(), Vector3(0, -0.242, 0.178), Vector3(0.05, 0, 0))
	Kit.ball(n, Vector3(0, -0.262, 0.178), 0.02, _pearl())
	_guard(n, -0.028, -0.012, 0.13, 0.07)
	_trigger(n, 0.034, -0.02)
	# Pelatuk belakang berbentuk sirip.
	_part(n, _soft([Vector2(0.17, 0.07), Vector2(0.2, 0.13), Vector2(0.27, 0.175), Vector2(0.25, 0.1), Vector2(0.24, 0.045)], 1), 0.012, _fin(), 0.004)
	# Karang tumbuh dari punggung dan sisi laras.
	_branch(n, Vector3(0.008, 0.1, 0.1), Vector3(0.12, 0.75, 0.62).normalized(), 0.042, 0.0105, 2, rng)
	_branch(n, Vector3(-0.012, 0.1, 0.135), Vector3(-0.3, 0.6, 0.72).normalized(), 0.034, 0.009, 1, rng)
	_branch(n, Vector3(0.026, 0.07, -0.05), Vector3(0.62, 0.35, -0.7).normalized(), 0.034, 0.0085, 1, rng)
	_branch(n, Vector3(-0.026, 0.07, -0.05), Vector3(-0.62, 0.3, -0.72).normalized(), 0.032, 0.0085, 1, rng)


# --- Tahap 2: Kerang Badai -----------------------------------------------------

static func _storm_conch(n: Node3D) -> void:
	# Laras yang melebar menjadi corong kerang.
	_turned(n, -0.02, 0.03, [[0.0, 0.044], [0.05, 0.045], [0.06, 0.034], [0.3, 0.031]], _bronze())
	var bell := [[0.28, 0.036], [0.4, 0.043], [0.52, 0.055], [0.62, 0.07], [0.7, 0.087], [0.755, 0.106], [0.775, 0.108], [0.785, 0.1]]
	_turned(n, -0.02, 0.03, bell, _m("e7c2a4", 0.42), 26)
	# Ulir kerang mengelilingi corong, dengan duri yang makin besar.
	var path: Array = []
	var width: Array = []
	for i in 61:
		var t := i / 60.0
		var z := 0.3 + t * 0.44
		var r := 0.036
		for k in bell.size() - 1:
			if z >= bell[k][0] and z <= bell[k + 1][0]:
				r = lerpf(bell[k][1], bell[k + 1][1], (z - bell[k][0]) / (bell[k + 1][0] - bell[k][0]))
		var a := t * TAU * 3.0
		path.append(Vector3(cos(a) * r, 0.03 + sin(a) * r, -0.02 - z))
		width.append(lerpf(0.006, 0.015, t))
		if i % 6 == 3 and i > 10:
			var out := Vector3(cos(a), sin(a), 0)
			_spike(n, path[i] + out * width[i] * 0.4, path[i] + out * lerpf(0.022, 0.052, t) + Vector3(0, 0, -0.012), lerpf(0.008, 0.013, t), _bone(), 5)
	Kit.node(n, Kit.sweep(path, width, 7), _m("b8694f", 0.5))
	_hoop(n, Vector3(0, 0.03, -0.798), 0.1, 0.009, _pearl(), Vector3(PI / 2, 0, 0), 26)
	Kit.rod(n, 0.094, 0.004, Vector3(0, 0.03, -0.803), _m("f0a58c", 0.3, PEARL), Vector3(PI / 2, 0, 0), 24)
	_mouth(n, Vector3(0, 0.03, -0.807), 0.066)
	# Nautilus sebagai ruang tekanan: spiral belang di kedua sisi.
	_nautilus(n, Vector3(0, 0.052, 0.085), 0.165)
	_part(n, _soft([Vector2(-0.05, -0.062), Vector2(-0.055, 0.05), Vector2(0.03, 0.03), Vector2(0.15, 0.03), Vector2(0.25, 0.045), Vector2(0.25, -0.05), Vector2(0.17, -0.076)]), 0.05, _bronze(), 0.012)
	_rivets(n, 0.052, [Vector2(-0.025, -0.035), Vector2(0.2, 0.02), Vector2(0.2, -0.04)])
	# Popor dan genggaman kayu apung berlilit tali kapal.
	_part(n, _soft([Vector2(0.2, 0.05), Vector2(0.3, 0.01), Vector2(0.4, 0.02), Vector2(0.615, 0.02), Vector2(0.635, -0.07), Vector2(0.612, -0.175), Vector2(0.55, -0.175),
		Vector2(0.38, -0.085), Vector2(0.305, -0.078), Vector2(0.262, -0.175), Vector2(0.18, -0.155), Vector2(0.21, -0.055)]), 0.058, _drift(), 0.019)
	_part(n, [Vector2(0.592, 0.018), Vector2(0.628, 0.012), Vector2(0.65, -0.075), Vector2(0.624, -0.172), Vector2(0.588, -0.168), Vector2(0.61, -0.075)], 0.064, _bronze(), 0.01)
	_part(n, _soft([Vector2(0.42, -0.002), Vector2(0.57, -0.002), Vector2(0.575, -0.13), Vector2(0.5, -0.1)]), 0.063, _pearl(), 0.004)
	for i in 5:
		_hoop(n, Vector3(0, -0.032 + i * 0.0015, 0.328 + i * 0.014), 0.041, 0.0075, _rope(), Vector3(PI / 2, 0, 0), 14)
	Kit.node(n, Kit.rbox(Vector3(0.066, 0.058, 0.2), 0.026), _drift(), Vector3(0, -0.03, -0.38))
	for i in 7:
		Kit.node(n, Kit.rbox(Vector3(0.073, 0.065, 0.011), 0.02), _rope(), Vector3(0, -0.03, -0.45 + i * 0.0135))
	_hoop(n, Vector3(0, 0.012, -0.29), 0.05, 0.007, _bronze_dark(), Vector3(PI / 2, 0, 0), 16)
	_guard(n, 0.07, -0.062, 0.13, 0.055)
	_trigger(n, 0.12, -0.062)


## Kerang nautilus: spiral logaritmik berselang-seling dua warna.
static func _nautilus(n: Node3D, center: Vector3, size: float) -> void:
	var bands := 13
	var turns := 2.1
	var grow := 0.20
	for b in bands:
		var path: Array = []
		var width: Array = []
		for i in 5:
			var t := (b + i / 4.0) / bands
			var a := t * turns * TAU + 2.4
			var r := size * 0.66 * exp(-(1.0 - t) * turns * TAU * grow)
			path.append(center + Vector3(0, sin(a), cos(a)) * r)
			width.append(r * 0.5 + 0.003)
		Kit.node(n, Kit.sweep(path, width, 12), _pearl() if b % 2 == 0 else _m("a8563c", 0.35))
	Kit.ball(n, center, size * 0.1, _water(), Vector3(2.2, 1, 1))


# --- Tahap 3: Tombak Leviathan ---------------------------------------------------

static func _leviathan(n: Node3D) -> void:
	# Inti air menyala di dalam kerangka naga laut.
	Kit.rod(n, 0.017, 0.62, Vector3(0, 0.02, -0.4), _water(), Vector3(PI / 2, 0, 0), 10)
	_part(n, _soft([Vector2(-0.16, -0.02), Vector2(-0.13, 0.07), Vector2(0.02, 0.066), Vector2(0.18, 0.074), Vector2(0.27, 0.045), Vector2(0.265, -0.01), Vector2(0.2, -0.056), Vector2(0.0, -0.055), Vector2(-0.11, -0.07)]), 0.064, _bronze(), 0.014)
	# Sisik di sisi badan.
	for row in 3:
		for i in 6:
			for side in [-1.0, 1.0]:
				Kit.coarse = true
				Kit.ball(n, Vector3(side * 0.03, 0.042 - row * 0.026, -0.075 + i * 0.044 + (row % 2) * 0.022), 0.019, _fin() if (i + row) % 3 else _skin(), Vector3(0.45, 0.85, 1.15))
				Kit.coarse = false
	# Tulang punggung, rusuk, dan sirip.
	_tube(n, [Vector3(0, 0.075, 0.16), Vector3(0, 0.084, -0.1), Vector3(0, 0.074, -0.42), Vector3(0, 0.05, -0.68)], [0.013, 0.015, 0.012, 0.008], 12, _bone(), 7)
	for i in 10:
		var t := i / 9.0
		var z := -0.16 - t * 0.5
		var top := lerpf(0.082, 0.055, t)
		var wide := lerpf(0.05, 0.034, t)
		Kit.node(n, Kit.rbox(Vector3(0.026, 0.026, 0.03), 0.009), _bone(), Vector3(0, top, z))
		for side in [-1.0, 1.0]:
			_tube(n, [Vector3(0, top, z), Vector3(side * wide * 0.92, 0.05, z - 0.004), Vector3(side * wide, 0.012, z - 0.014), Vector3(side * wide * 0.4, -0.026, z - 0.03)],
				[0.008, 0.007, 0.006, 0.003], 7, _bone(), 5)
	for i in 8:
		var t := i / 7.0
		var z := 0.1 - t * 0.66
		var tall := (0.1 - t * 0.055) * (0.72 + 0.28 * sin(PI * minf(1.0, t * 1.6 + 0.2)))
		_part(n, [Vector2(z, 0.074 - t * 0.02), Vector2(z + 0.012, 0.078 + tall * 0.55), Vector2(z + 0.037, 0.078 + tall), Vector2(z + 0.004, 0.078 + tall * 0.82), Vector2(z - 0.026, 0.078 + tall * 0.45), Vector2(z - 0.052, 0.074 - t * 0.02)], 0.009, _fin(), 0.003)
		_spike(n, Vector3(0, 0.078 - t * 0.02, z - 0.004), Vector3(0, 0.082 + tall, z + 0.036), 0.0065, _bone(), 5)
	# Trisula di ujung laras.
	_turned(n, -0.66, 0.02, [[0.0, 0.024], [0.02, 0.036], [0.045, 0.038], [0.06, 0.028], [0.09, 0.026], [0.1, 0.034], [0.112, 0.03]], _bronze())
	_part(n, [Vector2(-0.75, 0.026), Vector2(-0.86, 0.03), Vector2(-0.875, 0.047), Vector2(-0.985, 0.02), Vector2(-0.875, -0.007), Vector2(-0.86, 0.01), Vector2(-0.75, 0.014)], 0.012, _steel(), 0.004)
	for side in [-1.0, 1.0]:
		_tube(n, [Vector3(side * 0.02, 0.02, -0.73), Vector3(side * 0.066, 0.02, -0.765), Vector3(side * 0.07, 0.02, -0.83), Vector3(side * 0.058, 0.02, -0.925)], [0.011, 0.011, 0.009, 0.0008], 9, _steel(), 6)
		_spike(n, Vector3(side * 0.066, 0.02, -0.86), Vector3(side * 0.09, 0.02, -0.825), 0.006, _steel(), 5)
	_hoop(n, Vector3(0, 0.02, -0.762), 0.03, 0.005, _water(), Vector3(PI / 2, 0, 0), 14)
	# Tabung air sebagai magasin.
	var vial := Node3D.new()
	vial.position = Vector3(0, -0.06, -0.09)
	vial.rotation.x = 0.28
	n.add_child(vial)
	Kit.node(vial, Kit.loft([[-0.2, 0.022, 0.026, 0.0], [-0.18, 0.027, 0.034, 0.0], [-0.03, 0.027, 0.034, 0.0], [0.0, 0.022, 0.028, 0.0]], 12), _water())
	for y in [-0.205, -0.105, -0.01]:
		Kit.node(vial, Kit.rbox(Vector3(0.062, 0.02, 0.078), 0.008), _bronze_dark(), Vector3(0, y, 0))
	for side in [-1.0, 1.0]:
		Kit.rod(vial, 0.0055, 0.2, Vector3(side * 0.029, -0.105, 0), _bronze(), Vector3.ZERO, 6)
	# Genggaman depan, gagang, pelatuk.
	Kit.node(n, Kit.rbox(Vector3(0.05, 0.05, 0.17), 0.02), _hide(), Vector3(0, -0.04, -0.36))
	for z in [-0.445, -0.275]:
		Kit.node(n, Kit.rbox(Vector3(0.058, 0.06, 0.016), 0.02), _bronze(), Vector3(0, -0.036, z))
	_part(n, _soft([Vector2(0.1, -0.03), Vector2(0.142, -0.09), Vector2(0.152, -0.222), Vector2(0.24, -0.21), Vector2(0.2, -0.085), Vector2(0.22, -0.02)]), 0.048, _hide(), 0.013)
	for i in 5:
		Kit.node(n, Kit.rbox(Vector3(0.054, 0.007, 0.076), 0.003), _rope(), Vector3(0, -0.092 - i * 0.022, 0.176 + i * 0.0045), Vector3(-0.15, 0, 0))
	Kit.ball(n, Vector3(0, -0.212, 0.198), 0.025, _pearl(), Vector3(0.9, 0.7, 1.35))
	_guard(n, 0.01, -0.048, 0.12, 0.062)
	_trigger(n, 0.064, -0.048)
	# Mata naga sebagai teropong.
	Kit.ball(n, Vector3(0, 0.128, 0.13), 0.034, _skin(), Vector3(0.9, 0.95, 1.25))
	Kit.ball(n, Vector3(0, 0.13, 0.155), 0.027, _water())
	Kit.node(n, Kit.rbox(Vector3(0.006, 0.042, 0.006), 0.002), _black(), Vector3(0, 0.13, 0.182))
	_part(n, [Vector2(0.09, 0.06), Vector2(0.1, 0.11), Vector2(0.16, 0.11), Vector2(0.17, 0.06)], 0.026, _bronze_dark(), 0.006)
	# Popor sirip ekor.
	_tube(n, [Vector3(0, 0.02, 0.24), Vector3(0, 0.016, 0.34), Vector3(0, -0.012, 0.44), Vector3(0, -0.03, 0.52)], [0.034, 0.028, 0.022, 0.018], 8, _bronze(), 9)
	_part(n, _soft([Vector2(0.41, 0.0), Vector2(0.5, 0.035), Vector2(0.63, 0.1), Vector2(0.622, 0.04), Vector2(0.585, -0.02), Vector2(0.572, -0.055), Vector2(0.605, -0.12), Vector2(0.62, -0.19),
		Vector2(0.53, -0.125), Vector2(0.43, -0.055)], 1), 0.03, _fin(), 0.011)
	for ray in [[0.045, 0.597, 0.064], [-0.005, 0.585, 0.02], [-0.045, 0.572, -0.045], [-0.06, 0.578, -0.095], [-0.05, 0.588, -0.148]]:
		_tube(n, [Vector3(0, -0.022, 0.46), Vector3(0, lerpf(-0.022, ray[2], 0.55), lerpf(0.46, ray[1], 0.5)), Vector3(0, ray[2], ray[1])], [0.018, 0.0175, 0.013], 4, _bone(), 5)


# --- Tahap 4: Pusaran Kraken -----------------------------------------------------

static func _kraken(n: Node3D) -> void:
	# Kepala kraken menjadi rumah penggerak.
	_turned(n, 0.4, 0.02, [[0.0, 0.012], [0.025, 0.05], [0.08, 0.084], [0.16, 0.108], [0.26, 0.122], [0.34, 0.124], [0.4, 0.112], [0.42, 0.1]], _skin(), 24)
	for i in 5:
		var a := PI * (0.18 + i * 0.16)
		_tube(n, [Vector3(0, 0.02, 0.39), Vector3(cos(a) * 0.09, 0.02 + sin(a) * 0.09, 0.3), Vector3(cos(a) * 0.121, 0.02 + sin(a) * 0.121, 0.13), Vector3(cos(a) * 0.112, 0.02 + sin(a) * 0.112, 0.0)],
			[0.004, 0.011, 0.012, 0.007], 9, _skin_dark(), 5)
	for side in [-1.0, 1.0]:
		Kit.ball(n, Vector3(side * 0.104, 0.05, 0.05), 0.038, _skin_dark(), Vector3(0.8, 1.05, 1.25))
		Kit.ball(n, Vector3(side * 0.119, 0.052, 0.046), 0.027, _water(), Vector3(0.75, 1, 1.15))
		Kit.node(n, Kit.rbox(Vector3(0.006, 0.01, 0.044), 0.003), _black(), Vector3(side * 0.1385, 0.052, 0.046))
	# Enam laras memuntir seperti pusaran air di sekeliling inti.
	Kit.rod(n, 0.032, 0.74, Vector3(0, 0, -0.4), _water(), Vector3(PI / 2, 0, 0), 12)
	for i in 6:
		var path: Array = []
		var width: Array = []
		for k in 13:
			var t := k / 12.0
			var a := TAU * i / 6.0 + t * 1.9
			path.append(Vector3(cos(a), sin(a), 0) * lerpf(0.074, 0.064, sin(t * PI)) + Vector3(0, 0, -0.02 - t * 0.78))
			width.append(0.0225)
		Kit.node(n, Kit.sweep(path, width, 9), _bronze() if i % 2 == 0 else _steel())
		var end: Vector3 = path[-1]
		_hoop(n, end, 0.0225, 0.0055, _bronze_dark(), Vector3(PI / 2, 0, 0), 10)
		_mouth(n, end + Vector3(0, 0, -0.003), 0.018)
	for z in [-0.05, -0.41, -0.74]:
		_hoop(n, Vector3(0, 0, z), 0.102, 0.0125, _bronze(), Vector3(PI / 2, 0, 0), 26)
		for i in 6:
			var a := TAU * (i + 0.5) / 6.0
			Kit.ball(n, Vector3(cos(a) * 0.112, sin(a) * 0.112, z), 0.0105, _pearl())
	for i in 9:
		var a := TAU * i / 9.0
		var d := Vector3(cos(a), sin(a), 0)
		_spike(n, d * 0.106 + Vector3(0, 0, -0.745), d * 0.124 + Vector3(0, 0, -0.83), 0.0125, _bone())
	# Tentakel mencengkeram laras.
	for i in 4:
		var a0 := TAU * i / 4.0 + 0.6
		var control: Array = []
		for k in 7:
			var t := k / 6.0
			var a := a0 + t * (2.4 + i * 0.35)
			var r := 0.108 + 0.01 * sin(t * PI) + (0.035 * maxf(0.0, t - 0.8) * 5.0)
			control.append(Vector3(cos(a) * r, sin(a) * r, 0.03 - t * (0.34 + i * 0.07)))
		_tentacle(n, control, 0.024, 22, Vector3(0, 0, -1))
	# Pegangan atas.
	for z in [-0.1, 0.075]:
		_tube(n, [Vector3(0, 0.1, z * 1.25), Vector3(0, 0.15, z * 1.2), Vector3(0, 0.19, z * 0.75)], [0.015, 0.012, 0.012], 6, _bronze(), 7)
	Kit.node(n, Kit.rbox(Vector3(0.036, 0.038, 0.2), 0.016), _hide(), Vector3(0, 0.19, -0.013))
	for z in [-0.115, 0.09]:
		Kit.ball(n, Vector3(0, 0.19, z), 0.023, _pearl())
	# Gagang belakang dan pelatuk.
	_part(n, _soft([Vector2(0.23, -0.06), Vector2(0.262, -0.14), Vector2(0.278, -0.235), Vector2(0.375, -0.22), Vector2(0.342, -0.12), Vector2(0.34, -0.03)]), 0.05, _hide(), 0.014)
	for i in 4:
		Kit.node(n, Kit.rbox(Vector3(0.056, 0.007, 0.082), 0.003), _rope(), Vector3(0, -0.115 - i * 0.024, 0.302 + i * 0.006), Vector3(-0.2, 0, 0))
	_guard(n, 0.17, -0.09, 0.115, 0.07)
	_trigger(n, 0.215, -0.09)
	# Tangki mutiara berisi air, dengan selang.
	Kit.ball(n, Vector3(-0.17, -0.11, 0.12), 0.078, _water())
	for r in [Vector3.ZERO, Vector3(PI / 2, 0, 0), Vector3(0, 0, PI / 2)]:
		_hoop(n, Vector3(-0.17, -0.11, 0.12), 0.079, 0.0085, _bronze(), r, 20)
	_hoop(n, Vector3(-0.17, -0.11, 0.12), 0.079, 0.007, _bronze_dark(), Vector3(PI / 2, PI / 4, 0), 20)
	_hoop(n, Vector3(-0.17, -0.11, 0.12), 0.079, 0.007, _bronze_dark(), Vector3(PI / 2, -PI / 4, 0), 20)
	_tube(n, [Vector3(-0.17, -0.03, 0.12), Vector3(-0.165, 0.02, 0.15), Vector3(-0.13, 0.05, 0.19), Vector3(-0.09, 0.05, 0.2)], [0.014, 0.013, 0.013, 0.016], 9, _skin_dark(), 7)
	Kit.rod(n, 0.014, 0.1, Vector3(-0.095, -0.08, 0.12), _bronze_dark(), Vector3(0, 0, PI / 2 - 0.35), 8)


# --- Senjata samping: Belati Hiu ---------------------------------------------------

static func _shark(n: Node3D) -> void:
	# Bilah melengkung seperti gigi hiu, punggungnya bergerigi.
	_part(n, [Vector2(0.0, -0.04), Vector2(-0.12, -0.052), Vector2(-0.24, -0.046), Vector2(-0.35, -0.02), Vector2(-0.43, 0.024), Vector2(-0.485, 0.078),
		Vector2(-0.41, 0.058), Vector2(-0.31, 0.044), Vector2(-0.18, 0.038), Vector2(0.0, 0.036)], 0.02, _steel(), 0.0085)
	for i in 9:
		var t := i / 8.0
		var z := -0.04 - t * 0.33
		var y := 0.034 + t * t * 0.018
		_part(n, [Vector2(z + 0.016, y), Vector2(z - 0.004, y + 0.021 - t * 0.006), Vector2(z - 0.018, y + 0.002)], 0.011, _bone(), 0.002)
	# Alur air menyala di tengah bilah.
	_part(n, [Vector2(-0.03, -0.008), Vector2(-0.2, -0.012), Vector2(-0.33, 0.012), Vector2(-0.395, 0.04), Vector2(-0.32, 0.024), Vector2(-0.2, 0.008), Vector2(-0.03, 0.01)], 0.0225, _water(), 0.002)
	# Pelindung perunggu dengan karang.
	_part(n, _soft([Vector2(-0.03, -0.095), Vector2(-0.034, -0.06), Vector2(-0.012, 0.0), Vector2(-0.034, 0.06), Vector2(-0.03, 0.095), Vector2(0.012, 0.06), Vector2(0.026, 0.0), Vector2(0.012, -0.06)]), 0.046, _bronze(), 0.011)
	for side in [-1.0, 1.0]:
		Kit.ball(n, Vector3(side * 0.023, 0, -0.002), 0.0155, _pearl(), Vector3(0.6, 1, 1))
		_spike(n, Vector3(0, side * 0.075, -0.012), Vector3(0, side * 0.108, -0.06), 0.011, _bone())
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_branch(n, Vector3(0.012, -0.05, -0.02), Vector3(0.35, -0.45, -0.8).normalized(), 0.028, 0.0085, 1, rng)
	_branch(n, Vector3(-0.012, 0.05, -0.02), Vector3(-0.4, 0.35, -0.8).normalized(), 0.026, 0.008, 1, rng)
	# Gagang kulit hiu berlilit tali, ujungnya mutiara dalam cakar.
	_turned(n, 0.235, 0.0, [[0.0, 0.027], [0.03, 0.025], [0.1, 0.03], [0.17, 0.026], [0.225, 0.024]], _hide(), 12)
	for i in 8:
		_hoop(n, Vector3(0, 0, 0.055 + i * 0.021), 0.0285, 0.0045, _rope() if i % 2 == 0 else _bronze_dark(), Vector3(PI / 2 + 0.22, 0, 0), 12)
	_hoop(n, Vector3(0, 0, 0.238), 0.026, 0.008, _bronze(), Vector3(PI / 2, 0, 0), 14)
	Kit.ball(n, Vector3(0, 0, 0.268), 0.029, _pearl())
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var d := Vector3(cos(a), sin(a), 0)
		_tube(n, [d * 0.026 + Vector3(0, 0, 0.24), d * 0.034 + Vector3(0, 0, 0.268), d * 0.018 + Vector3(0, 0, 0.297)], [0.0075, 0.006, 0.002], 5, _bronze(), 5)


# --- Panggang ------------------------------------------------------------------

static func _bake(source: Node3D) -> ArrayMesh:
	var groups := {}
	Kit._collect(source, Transform3D.IDENTITY, groups)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var index := PackedInt32Array()
	for material in groups:
		var g: Dictionary = groups[material]
		var info: Array = material.get_meta("relic")
		var base := v.size()
		v.append_array(g["v"])
		n.append_array(g["n"])
		var colors := PackedColorArray()
		colors.resize(g["v"].size())
		colors.fill(info[0])
		c.append_array(colors)
		var kinds := PackedVector2Array()
		kinds.resize(g["v"].size())
		kinds.fill(info[1])
		uv.append_array(kinds)
		for i in g["i"]:
			index.append(base + i)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = index
	# Titik yang sama persis disatukan supaya data di GPU lebih kecil.
	var st := SurfaceTool.new()
	st.create_from_arrays(arrays)
	st.deindex()
	st.index()
	st.optimize_indices_for_cache()
	st.set_material(lobby_material())
	return st.commit()
