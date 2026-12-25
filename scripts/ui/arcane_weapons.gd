class_name ArcaneWeapons
extends RefCounted
## Senjata arkana yang dibeli dengan koin: Tongkat Petir, Naga Api, Busur Silang Es,
## Meriam Arwah, Pedang Bulan. Titik genggam dan laras mengikuti senjata sekelasnya.

const Kit := preload("res://scripts/ui/model_kit.gd")
const S := preload("res://scripts/ui/sea_weapons.gd")
const FRONT := Vector3(PI / 2, 0, 0)


static func build(kind: String) -> ArrayMesh:
	var n := Node3D.new()
	match kind:
		"pistol":
			_thunder(n)
		"shotgun":
			_dragon(n)
		"rifle":
			_frost(n)
		"minigun":
			_soul(n)
		"knife":
			_moon(n)
	var mesh := S._bake(n)
	n.free()
	return mesh


# --- Bahan -------------------------------------------------------------------

static func _gold() -> Material: return S._m("f3cd78", 0.26, S.CLEAN)
static func _gold_dark() -> Material: return S._m("a47f3c", 0.42, S.CLEAN)
static func _silver() -> Material: return S._m("ccd5e4", 0.2, S.CLEAN)
static func _iron() -> Material: return S._m("3c3f49", 0.45, S.CLEAN)
static func _ebony() -> Material: return S._m("2f2438", 0.5)
static func _leather() -> Material: return S._m("5a2a22", 0.8)
static func _bone() -> Material: return S._m("e2d8c0", 0.55)
static func _black() -> Material: return S._m("08070b", 0.95)


static func _light(hex: String) -> Material:
	return S._m(hex, 0.1, S.TINTED, 1.0)


# --- Bentuk ------------------------------------------------------------------

## Kristal bersegi enam yang meruncing di kedua ujung.
static func _crystal(n: Node3D, from: Vector3, to: Vector3, radius: float, material: Material, sides := 6) -> void:
	Kit.node(n, Kit.sweep([from, from.lerp(to, 0.22), from.lerp(to, 0.62), to], [radius * 0.55, radius, radius * 0.82, 0.0008], sides), material)


## Gagang pistol yang dipakai bersama; `skin` bahan pipinya.
static func _handle(n: Node3D, z: float, top: float, body: Material, skin: Material, trim: Material) -> void:
	S._part(n, S._soft([Vector2(z - 0.075, top), Vector2(z - 0.038, top - 0.07), Vector2(z - 0.03, top - 0.2), Vector2(z + 0.065, top - 0.195), Vector2(z + 0.042, top - 0.07), Vector2(z + 0.062, top)]), 0.05, body, 0.013)
	S._part(n, S._soft([Vector2(z - 0.036, top - 0.03), Vector2(z - 0.014, top - 0.09), Vector2(z - 0.012, top - 0.165), Vector2(z + 0.045, top - 0.165), Vector2(z + 0.026, top - 0.08), Vector2(z + 0.04, top - 0.03)]), 0.06, skin, 0.01)
	Kit.node(n, Kit.rbox(Vector3(0.06, 0.024, 0.11), 0.01), trim, Vector3(0, top - 0.202, z + 0.018), Vector3(0.05, 0, 0))


static func _trigger_set(n: Node3D, z: float, y: float, trim: Material) -> void:
	S._tube(n, [Vector3(0, y, z - 0.06), Vector3(0, y - 0.045, z - 0.054), Vector3(0, y - 0.062, z), Vector3(0, y - 0.048, z + 0.06)], [0.007, 0.006, 0.006, 0.007], 9, trim, 6)
	S._trigger(n, z - 0.004, y)


## Garis bergerigi seperti kilat, digambar sebagai pelat tipis.
static func _bolt(n: Node3D, x: float, z: float, y: float, s: float, material: Material) -> void:
	S._part(n, [Vector2(z - 0.05 * s, y + 0.004 * s), Vector2(z - 0.004 * s, y + 0.022 * s), Vector2(z - 0.008 * s, y + 0.004 * s), Vector2(z + 0.05 * s, y + 0.012 * s),
		Vector2(z + 0.002 * s, y - 0.018 * s), Vector2(z + 0.006 * s, y - 0.002 * s)], 0.006, material, 0.0015, x)


# --- Tongkat Petir -------------------------------------------------------------

static func _thunder(n: Node3D) -> void:
	var spark := _light("4fb4ff")
	var core := _light("e8f4ff")
	# Badan emas beralur dengan panel kayu hitam.
	S._part(n, S._soft([Vector2(-0.07, 0.1), Vector2(0.05, 0.112), Vector2(0.16, 0.104), Vector2(0.235, 0.07), Vector2(0.24, 0.02), Vector2(0.2, -0.014), Vector2(0.08, -0.03), Vector2(-0.07, 0.016)]), 0.056, _gold(), 0.013)
	S._part(n, S._soft([Vector2(-0.045, 0.082), Vector2(0.06, 0.09), Vector2(0.19, 0.072), Vector2(0.2, 0.03), Vector2(0.09, -0.004), Vector2(-0.045, 0.034)]), 0.062, _ebony(), 0.006)
	for side in [-1.0, 1.0]:
		_bolt(n, side * 0.032, 0.075, 0.046, 1.5, spark)
		Kit.ball(n, Vector3(side * 0.031, 0.036, 0.175), 0.01, _gold(), Vector3(0.6, 1, 1))
	# Kumparan di sekeliling batang kristal.
	Kit.rod(n, 0.014, 0.17, Vector3(0, 0.062, -0.13), core, FRONT, 10)
	for i in 6:
		S._hoop(n, Vector3(0, 0.062, -0.075 - i * 0.021), 0.031 - i * 0.0012, 0.0056, _gold() if i % 2 == 0 else _gold_dark(), FRONT, 16)
	Kit.rod(n, 0.036, 0.018, Vector3(0, 0.062, -0.062), _gold_dark(), FRONT, 18)
	S._hoop(n, Vector3(0, 0.062, -0.2), 0.034, 0.008, _gold(), FRONT, 18)
	# Tiga cakar menjepit kristal badai di ujung.
	for i in 3:
		var a := TAU * i / 3.0 + PI / 2
		var d := Vector3(cos(a), sin(a), 0)
		var base := Vector3(0, 0.062, 0)
		S._tube(n, [base + d * 0.032 + Vector3(0, 0, -0.195), base + d * 0.058 + Vector3(0, 0, -0.23), base + d * 0.054 + Vector3(0, 0, -0.272), base + d * 0.024 + Vector3(0, 0, -0.312)],
			[0.01, 0.0105, 0.0075, 0.001], 9, _gold(), 7)
		S._spike(n, base + d * 0.055 + Vector3(0, 0, -0.235), base + d * 0.088 + Vector3(0, 0, -0.215), 0.007, _gold(), 5)
	_crystal(n, Vector3(0, 0.062, -0.2), Vector3(0, 0.062, -0.3), 0.029, spark)
	# Sirip kilat di punggung dan sayap kecil di samping.
	S._part(n, [Vector2(0.03, 0.1), Vector2(0.075, 0.16), Vector2(0.082, 0.128), Vector2(0.15, 0.178), Vector2(0.142, 0.138), Vector2(0.235, 0.168), Vector2(0.185, 0.095)], 0.012, _gold(), 0.004)
	S._part(n, [Vector2(0.075, 0.11), Vector2(0.092, 0.136), Vector2(0.105, 0.122), Vector2(0.138, 0.148), Vector2(0.15, 0.128), Vector2(0.18, 0.134), Vector2(0.165, 0.105)], 0.015, spark, 0.003)
	for side in [-1.0, 1.0]:
		for i in 3:
			S._spike(n, Vector3(side * 0.027, 0.088 - i * 0.008, -0.03 + i * 0.02), Vector3(side * (0.07 - i * 0.009), 0.122 - i * 0.012, 0.035 + i * 0.026), 0.0075, _gold(), 5)
	_handle(n, 0.15, -0.01, _ebony(), S._m("3a2f63", 0.35), _gold())
	Kit.ball(n, Vector3(0, -0.232, 0.17), 0.021, spark)
	S._hoop(n, Vector3(0, -0.222, 0.17), 0.02, 0.005, _gold(), Vector3.ZERO, 14)
	_trigger_set(n, 0.035, -0.02, _gold())


# --- Naga Api --------------------------------------------------------------------

static func _dragon(n: Node3D) -> void:
	var ember := _light("ff6a16")
	var flame := _light("ffc04a")
	var hide := S._m("7a1f1a", 0.42)
	var hide_dark := S._m("471214", 0.5)
	# Leher naga menjadi laras; sisik bertumpuk dari belakang ke depan.
	S._turned(n, 0.02, 0.03, [[0.0, 0.048], [0.05, 0.05], [0.2, 0.044], [0.4, 0.046], [0.52, 0.058], [0.6, 0.052]], hide_dark, 16)
	Kit.coarse = true
	for ring in 13:
		var z := -0.03 - ring * 0.037
		var r := 0.045 + 0.012 * smoothstep(7.0, 12.0, ring)
		for i in 9:
			var a := TAU * (i + (ring % 2) * 0.5) / 9.0
			if sin(a) < -0.75:
				continue
			Kit.ball(n, Vector3(cos(a) * r, 0.03 + sin(a) * r, z), 0.021, hide if (ring + i) % 3 else hide_dark, Vector3(0.75, 0.75, 1.25))
	Kit.coarse = false
	# Bara menyala di sela perut.
	Kit.rod(n, 0.016, 0.42, Vector3(0, -0.012, -0.28), ember, FRONT, 8)
	for i in 8:
		Kit.node(n, Kit.rbox(Vector3(0.05, 0.014, 0.022), 0.006), _gold_dark(), Vector3(0, -0.024, -0.1 - i * 0.05))
	# Kepala: rahang atas, moncong, rahang bawah, kerongkongan menyala.
	S._part(n, S._soft([Vector2(-0.5, 0.05), Vector2(-0.52, 0.125), Vector2(-0.6, 0.138), Vector2(-0.68, 0.1), Vector2(-0.76, 0.098), Vector2(-0.815, 0.075), Vector2(-0.81, 0.045), Vector2(-0.68, 0.042), Vector2(-0.58, 0.03)], 1), 0.1, hide, 0.024)
	S._part(n, S._soft([Vector2(-0.52, 0.01), Vector2(-0.6, 0.004), Vector2(-0.76, -0.034), Vector2(-0.79, -0.054), Vector2(-0.74, -0.068), Vector2(-0.6, -0.05), Vector2(-0.5, -0.032)], 1), 0.082, hide_dark, 0.018)
	Kit.ball(n, Vector3(0, 0.016, -0.62), 0.037, flame, Vector3(1.05, 0.72, 1.7))
	S._part(n, [Vector2(-0.6, 0.032), Vector2(-0.735, 0.022), Vector2(-0.735, 0.006), Vector2(-0.6, 0.0)], 0.062, ember, 0.006)
	for side in [-1.0, 1.0]:
		for i in 6:
			var z := -0.625 - i * 0.032
			var long := 0.036 if i == 4 else 0.021
			S._spike(n, Vector3(side * 0.041, 0.046, z), Vector3(side * 0.043, 0.046 - long, z - 0.006), 0.0065, _bone(), 5)
			if i < 5:
				S._spike(n, Vector3(side * 0.033, -0.018 - i * 0.008, z), Vector3(side * 0.035, 0.006 - i * 0.007, z - 0.004), 0.0055, _bone(), 5)
		# Mata, alis, lubang hidung, tanduk.
		Kit.ball(n, Vector3(side * 0.049, 0.095, -0.6), 0.014, flame, Vector3(0.6, 0.8, 1.35))
		S._tube(n, [Vector3(side * 0.042, 0.122, -0.555), Vector3(side * 0.054, 0.12, -0.6), Vector3(side * 0.04, 0.1, -0.65)], [0.01, 0.012, 0.004], 6, hide_dark, 6)
		Kit.ball(n, Vector3(side * 0.026, 0.09, -0.79), 0.008, ember)
		S._tube(n, [Vector3(side * 0.036, 0.12, -0.545), Vector3(side * 0.075, 0.165, -0.48), Vector3(side * 0.095, 0.185, -0.4), Vector3(side * 0.084, 0.215, -0.31)], [0.02, 0.016, 0.01, 0.001], 11, _bone(), 8)
		S._tube(n, [Vector3(side * 0.05, 0.08, -0.53), Vector3(side * 0.09, 0.088, -0.48), Vector3(side * 0.105, 0.1, -0.41)], [0.012, 0.009, 0.001], 7, _bone(), 6)
		# Sayap terlipat di sisi badan.
		for i in 4:
			var tip := Vector3(side * (0.105 - i * 0.012), 0.12 - i * 0.034, 0.12 + i * 0.02)
			S._tube(n, [Vector3(side * 0.045, 0.045, -0.1), Vector3(side * 0.09, 0.09 - i * 0.02, 0.0), tip], [0.008, 0.006, 0.0015], 6, _gold(), 5)
	for i in 7:
		var z := 0.05 - i * 0.085
		var tall := 0.05 if i < 5 else 0.034
		S._part(n, [Vector2(z - 0.028, 0.075), Vector2(z + 0.018, 0.078 + tall), Vector2(z + 0.022, 0.075)], 0.012, _gold(), 0.003)
	# Badan besi bertatah emas dengan tungku bara di sisinya.
	S._part(n, S._soft([Vector2(-0.09, -0.05), Vector2(-0.09, 0.07), Vector2(0.03, 0.082), Vector2(0.18, 0.07), Vector2(0.25, 0.04), Vector2(0.245, -0.045), Vector2(0.17, -0.07)]), 0.076, _iron(), 0.015)
	for side in [-1.0, 1.0]:
		Kit.rod(n, 0.034, 0.012, Vector3(side * 0.038, 0.014, 0.07), _gold(), Vector3(0, 0, PI / 2), 20)
		Kit.ball(n, Vector3(side * 0.04, 0.014, 0.07), 0.024, ember, Vector3(0.45, 1, 1))
		for i in 6:
			var a := TAU * i / 6.0
			Kit.ball(n, Vector3(side * 0.045, 0.014 + sin(a) * 0.029, 0.07 + cos(a) * 0.029), 0.005, _gold_dark())
	# Pompa kulit, popor kayu gelap.
	Kit.node(n, Kit.rbox(Vector3(0.068, 0.056, 0.2), 0.024), _leather(), Vector3(0, -0.052, -0.38))
	for i in 6:
		Kit.node(n, Kit.rbox(Vector3(0.074, 0.062, 0.009), 0.018), _gold_dark(), Vector3(0, -0.052, -0.455 + i * 0.03))
	S._part(n, S._soft([Vector2(0.2, 0.05), Vector2(0.3, 0.012), Vector2(0.4, 0.02), Vector2(0.61, 0.018), Vector2(0.63, -0.07), Vector2(0.61, -0.172), Vector2(0.55, -0.172), Vector2(0.38, -0.085), Vector2(0.305, -0.08), Vector2(0.262, -0.17), Vector2(0.18, -0.152), Vector2(0.21, -0.055)]), 0.058, S._m("4a2a1c", 0.5), 0.019)
	S._part(n, [Vector2(0.59, 0.016), Vector2(0.628, 0.01), Vector2(0.65, -0.075), Vector2(0.624, -0.17), Vector2(0.586, -0.166), Vector2(0.608, -0.075)], 0.064, _gold(), 0.01)
	S._part(n, S._soft([Vector2(0.42, 0.0), Vector2(0.56, 0.0), Vector2(0.565, -0.12), Vector2(0.5, -0.095)]), 0.064, hide, 0.006)
	for i in 5:
		S._hoop(n, Vector3(0, -0.032 + i * 0.0015, 0.328 + i * 0.014), 0.041, 0.0075, _leather(), FRONT, 14)
	_trigger_set(n, 0.125, -0.066, _gold())


# --- Busur Silang Es ---------------------------------------------------------------

static func _frost(n: Node3D) -> void:
	var ice := _light("63c8ff")
	var pale := _light("d4f3ff")
	var frozen := S._m("a9dcf5", 0.12, S.PEARL)
	var white := S._m("d5dbe6", 0.45)
	# Rel dan badan perak.
	S._part(n, S._soft([Vector2(-0.6, -0.012), Vector2(-0.6, 0.012), Vector2(-0.16, 0.04), Vector2(0.0, 0.066), Vector2(0.17, 0.07), Vector2(0.265, 0.045), Vector2(0.26, -0.01), Vector2(0.2, -0.052), Vector2(0.0, -0.05), Vector2(-0.16, -0.035)], 1), 0.056, _silver(), 0.012)
	S._part(n, S._soft([Vector2(-0.12, 0.028), Vector2(0.02, 0.05), Vector2(0.19, 0.046), Vector2(0.21, 0.0), Vector2(0.02, -0.032), Vector2(-0.12, -0.02)]), 0.064, S._m("34507c", 0.3), 0.006)
	for side in [-1.0, 1.0]:
		# Ukiran kepingan salju.
		for i in 6:
			var a := TAU * i / 6.0
			var d := Vector3(0, sin(a), cos(a))
			S._tube(n, [Vector3(side * 0.033, 0.01, 0.09) + d * 0.004, Vector3(side * 0.033, 0.01, 0.09) + d * 0.026], [0.003, 0.002], 2, pale, 4)
		S._tube(n, [Vector3(side * 0.02, 0.03, -0.12), Vector3(side * 0.022, 0.026, -0.36), Vector3(side * 0.018, 0.02, -0.6)], [0.008, 0.008, 0.007], 6, _silver(), 6)
	# Anak panah es yang menyala di atas rel.
	Kit.rod(n, 0.0085, 0.62, Vector3(0, 0.036, -0.45), ice, FRONT, 6)
	_crystal(n, Vector3(0, 0.036, -0.7), Vector3(0, 0.02, -0.9), 0.025, pale)
	for i in 3:
		var a := TAU * i / 3.0 + PI / 2
		S._spike(n, Vector3(0, 0.036, -0.76) + Vector3(cos(a), sin(a), 0) * 0.016, Vector3(0, 0.036, -0.71) + Vector3(cos(a), sin(a), 0) * 0.05, 0.008, ice, 5)
	# Lengan busur dari es, melengkung ke belakang, dengan tulang perak.
	for side in [-1.0, 1.0]:
		var arm: Array = [Vector3(side * 0.02, 0.018, -0.6), Vector3(side * 0.13, 0.03, -0.64), Vector3(side * 0.25, 0.04, -0.58), Vector3(side * 0.34, 0.044, -0.45)]
		S._tube(n, arm, [0.026, 0.023, 0.016, 0.003], 15, frozen, 6)
		S._tube(n, arm.map(func(p): return p + Vector3(0, 0.017, -0.012)), [0.009, 0.009, 0.007, 0.002], 13, _silver(), 5)
		for i in 5:
			var t := (i + 0.7) / 5.5
			var at := Kit.curve(arm, 21)[int(t * 20)]
			_crystal(n, at, at + Vector3(side * 0.022, 0.024 + 0.012 * (i % 2), -0.07 + t * 0.022), 0.0125 - t * 0.004, ice, 5)
			_crystal(n, at, at + Vector3(side * 0.012, -0.03, -0.045), 0.009 - t * 0.003, frozen, 5)
		# Tali busur bercahaya menuju pengait.
		Kit.node(n, Kit.sweep([arm[3], Vector3(0, 0.045, -0.15)], [0.0032, 0.0032], 4), pale)
		Kit.ball(n, arm[0], 0.031, _silver())
	# Kelompok kristal di depan dan inti dingin di pangkal.
	for c in [[0.0, 0.07, -0.63, 0.02], [0.028, 0.055, -0.62, 0.015], [-0.03, 0.058, -0.615, 0.015], [0.018, -0.055, -0.63, 0.016], [-0.02, -0.048, -0.62, 0.014]]:
		_crystal(n, Vector3(c[0] * 0.5, 0.005, -0.58), Vector3(c[0] * 1.6, c[1], c[2] - 0.045), c[3], frozen if c[0] > 0.0 else ice)
	Kit.node(n, Kit.rbox(Vector3(0.05, 0.03, 0.05), 0.008), _silver(), Vector3(0, 0.05, -0.14))
	# Tempat kristal cadangan sebagai magasin.
	S._part(n, S._soft([Vector2(-0.14, -0.03), Vector2(-0.165, -0.15), Vector2(-0.19, -0.22), Vector2(-0.12, -0.235), Vector2(-0.09, -0.15), Vector2(-0.06, -0.03)], 1), 0.044, _silver(), 0.008)
	for i in 4:
		_crystal(n, Vector3(0, -0.055 - i * 0.043, -0.066 - i * 0.017), Vector3(0, -0.075 - i * 0.043, -0.165 - i * 0.017), 0.027, ice)
	# Genggaman, gagang, pelatuk, teropong lensa es.
	Kit.node(n, Kit.rbox(Vector3(0.052, 0.05, 0.17), 0.02), white, Vector3(0, -0.032, -0.36))
	for z in [-0.445, -0.36, -0.275]:
		Kit.node(n, Kit.rbox(Vector3(0.059, 0.057, 0.013), 0.02), _silver(), Vector3(0, -0.031, z))
	_handle(n, 0.18, -0.02, white, S._m("34507c", 0.4), _silver())
	_trigger_set(n, 0.07, -0.046, _silver())
	S._part(n, [Vector2(0.03, 0.06), Vector2(0.045, 0.1), Vector2(0.12, 0.1), Vector2(0.135, 0.06)], 0.022, _silver(), 0.005)
	Kit.rod(n, 0.03, 0.14, Vector3(0, 0.128, 0.08), _silver(), FRONT, 16)
	for z in [0.012, 0.148]:
		S._hoop(n, Vector3(0, 0.128, z), 0.031, 0.006, S._m("34507c", 0.3), FRONT, 16)
		Kit.rod(n, 0.027, 0.004, Vector3(0, 0.128, z), ice, FRONT, 14)
	# Popor terbuka berhias es.
	S._tube(n, [Vector3(0, 0.03, 0.24), Vector3(0, 0.03, 0.4), Vector3(0, 0.024, 0.58)], [0.024, 0.019, 0.022], 7, white, 9)
	S._tube(n, [Vector3(0, -0.02, 0.25), Vector3(0, -0.07, 0.4), Vector3(0, -0.12, 0.57)], [0.018, 0.014, 0.016], 8, white, 8)
	S._part(n, S._soft([Vector2(0.56, 0.055), Vector2(0.61, 0.05), Vector2(0.622, -0.05), Vector2(0.612, -0.15), Vector2(0.565, -0.148), Vector2(0.58, -0.05)]), 0.052, _silver(), 0.011)
	for i in 3:
		_crystal(n, Vector3(0, 0.02 - i * 0.012, 0.36 + i * 0.07), Vector3(0, -0.07 - i * 0.018, 0.39 + i * 0.07), 0.012, ice, 5)


# --- Meriam Arwah --------------------------------------------------------------------

static func _soul(n: Node3D) -> void:
	var soul := _light("a24dff")
	var ghost := _light("58ffb0")
	var steel := S._m("4b4358", 0.36, S.CLEAN)
	var dark := S._m("2a2333", 0.5, S.CLEAN)
	var trim := S._m("8d6cc0", 0.28, S.CLEAN)
	# Rumah penggerak berbentuk makam bundar, tengkorak di belakangnya.
	S._turned(n, 0.33, 0.0, [[0.0, 0.07], [0.02, 0.1], [0.06, 0.112], [0.3, 0.112], [0.33, 0.124], [0.36, 0.124], [0.38, 0.1]], dark, 22)
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector3(cos(a), sin(a), 0)
		S._tube(n, [d * 0.108 + Vector3(0, 0, 0.28), d * 0.12 + Vector3(0, 0, 0.14), d * 0.12 + Vector3(0, 0, 0.0)], [0.006, 0.009, 0.009], 5, trim, 5)
	for side in [-1.0, 1.0]:
		# Tengkorak di kedua sisi rumah penggerak.
		var at := Vector3(side * 0.108, 0.014, 0.13)
		Kit.ball(n, at + Vector3(0, 0.014, 0), 0.05, _bone(), Vector3(0.6, 0.95, 1.05))
		Kit.node(n, Kit.rbox(Vector3(0.036, 0.036, 0.048), 0.01), _bone(), at + Vector3(side * 0.006, -0.037, -0.004))
		for e in [-1.0, 1.0]:
			Kit.ball(n, at + Vector3(side * 0.024, 0.01, e * 0.019), 0.0135, _black(), Vector3(0.7, 1, 0.9))
			Kit.ball(n, at + Vector3(side * 0.03, 0.01, e * 0.019), 0.0075, ghost)
		S._spike(n, at + Vector3(side * 0.027, -0.014, 0), at + Vector3(side * 0.031, 0.0, 0), 0.006, _black(), 4)
		for i in 4:
			Kit.node(n, Kit.rbox(Vector3(0.004, 0.014, 0.008), 0.002), _black(), at + Vector3(side * 0.0245, -0.044, -0.019 + i * 0.0105))
	# Enam laras hitam mengelilingi inti arwah.
	Kit.rod(n, 0.034, 0.76, Vector3(0, 0, -0.4), soul, FRONT, 12)
	for i in 6:
		var a := TAU * i / 6.0
		var p := Vector3(cos(a), sin(a), 0) * 0.07
		Kit.rod(n, 0.021, 0.8, p + Vector3(0, 0, -0.42), steel, FRONT, 10)
		S._turned(n, -0.79, p.y, [[0.0, 0.022], [0.012, 0.029], [0.03, 0.029], [0.042, 0.022]], trim, 10)
		n.get_child(n.get_child_count() - 1).position.x = p.x
		Kit.rod(n, 0.017, 0.004, p + Vector3(0, 0, -0.834), _black(), FRONT, 10)
		Kit.rod(n, 0.0105, 0.004, p + Vector3(0, 0, -0.836), ghost, FRONT, 8)
	# Tulang rusuk mencengkeram laras.
	for i in 6:
		var z := -0.1 - i * 0.105
		var r := 0.118 - i * 0.003
		Kit.ball(n, Vector3(0, r, z), 0.018, _bone(), Vector3(1, 0.75, 1.3))
		S._spike(n, Vector3(0, r + 0.006, z), Vector3(0, r + 0.045, z + 0.03), 0.009, _bone(), 5)
		for side in [-1.0, 1.0]:
			var rib: Array = []
			for k in 6:
				var a: float = PI / 2 - side * k / 5.0 * 2.35
				rib.append(Vector3(cos(a) * r, sin(a) * r, z - k * 0.009))
			S._tube(n, rib, [0.0105, 0.0095, 0.002], 11, _bone(), 6)
	S._tube(n, [Vector3(0, 0.118, 0.0), Vector3(0, 0.114, -0.35), Vector3(0, 0.1, -0.66)], [0.01, 0.009, 0.006], 8, _bone(), 6)
	for z in [-0.045, -0.74]:
		S._hoop(n, Vector3(0, 0, z), 0.1, 0.0125, trim, FRONT, 26)
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector3(cos(a), sin(a), 0)
		S._spike(n, d * 0.104 + Vector3(0, 0, -0.745), d * 0.134 + Vector3(0, 0, -0.83), 0.011, steel, 5)
	# Pegangan atas dan belakang.
	for z in [-0.1, 0.075]:
		S._tube(n, [Vector3(0, 0.1, z * 1.25), Vector3(0, 0.15, z * 1.2), Vector3(0, 0.19, z * 0.75)], [0.014, 0.011, 0.011], 6, steel, 7)
	Kit.node(n, Kit.rbox(Vector3(0.036, 0.038, 0.2), 0.016), S._m("3b2130", 0.8), Vector3(0, 0.19, -0.013))
	for z in [-0.115, 0.09]:
		Kit.ball(n, Vector3(0, 0.19, z), 0.021, _bone())
	_handle(n, 0.305, -0.06, S._m("3b2130", 0.8), dark, trim)
	_trigger_set(n, 0.22, -0.092, trim)
	# Lentera arwah di sisi kiri, digantung rantai.
	var lamp := Vector3(-0.17, -0.12, 0.12)
	Kit.ball(n, lamp, 0.048, ghost, Vector3(1, 1.25, 1))
	for y in [-0.075, 0.07]:
		Kit.rod(n, 0.058, 0.018, lamp + Vector3(0, y, 0), dark, Vector3.ZERO, 8)
	for i in 6:
		var a := TAU * i / 6.0
		var d := Vector3(cos(a), 0, sin(a)) * 0.056
		S._tube(n, [lamp + d + Vector3(0, -0.07, 0), lamp + d * 1.16, lamp + d + Vector3(0, 0.066, 0)], [0.005, 0.005, 0.005], 5, trim, 5)
	S._spike(n, lamp + Vector3(0, 0.07, 0), lamp + Vector3(0, 0.12, 0), 0.03, dark, 8)
	for i in 5:
		var t := i / 4.0
		S._hoop(n, (lamp + Vector3(0, 0.115, 0)).lerp(Vector3(-0.09, 0.06, 0.12), t), 0.012, 0.0036, steel, Vector3(PI / 2 * (i % 2), 0, 0.7), 8)


# --- Pedang Bulan ----------------------------------------------------------------------

static func _moon(n: Node3D) -> void:
	var shine := _light("9d8bff")
	var pale := _light("e9e4ff")
	var grip := S._m("2c2752", 0.7)
	# Bilah panjang melengkung dengan punggung bertingkat.
	S._part(n, [Vector2(-0.03, -0.034), Vector2(-0.2, -0.05), Vector2(-0.38, -0.05), Vector2(-0.55, -0.03), Vector2(-0.68, 0.012), Vector2(-0.78, 0.075),
		Vector2(-0.67, 0.056), Vector2(-0.54, 0.038), Vector2(-0.5, 0.054), Vector2(-0.46, 0.03), Vector2(-0.24, 0.028), Vector2(-0.2, 0.046), Vector2(-0.16, 0.026), Vector2(-0.03, 0.03)], 0.019, _silver(), 0.0085)
	S._part(n, [Vector2(-0.05, -0.006), Vector2(-0.3, -0.016), Vector2(-0.52, -0.002), Vector2(-0.66, 0.036), Vector2(-0.52, 0.014), Vector2(-0.3, 0.004), Vector2(-0.05, 0.01)], 0.0215, shine, 0.002)
	for i in 5:
		Kit.ball(n, Vector3(0, -0.004 + i * 0.001, -0.13 - i * 0.085), 0.0095, pale, Vector3(1.25, 0.8, 1.2))
	# Pelindung bulan sabit memeluk pangkal bilah.
	var arc: Array = []
	var width: Array = []
	for i in 19:
		var a := lerpf(-2.2, 2.2, i / 18.0)
		arc.append(Vector3(0, sin(a) * 0.095, -0.055 + cos(a) * 0.09))
		width.append(0.0015 + 0.017 * sin(PI * i / 18.0))
	Kit.node(n, Kit.sweep(arc, width, 8), _gold())
	for side in [-1.0, 1.0]:
		Kit.ball(n, Vector3(side * 0.016, 0, 0.012), 0.018, shine, Vector3(0.6, 1, 1))
		S._hoop(n, Vector3(side * 0.018, 0, 0.012), 0.019, 0.0042, _gold(), Vector3(0, 0, PI / 2), 14)
	# Gagang berlilit, ujungnya bulan purnama bercincin.
	S._turned(n, 0.25, 0.0, [[0.0, 0.022], [0.04, 0.024], [0.12, 0.027], [0.2, 0.024], [0.23, 0.026]], grip, 12)
	for i in 9:
		S._hoop(n, Vector3(0, 0, 0.055 + i * 0.02), 0.0262, 0.0036, _silver() if i % 2 else _gold_dark(), Vector3(PI / 2 + 0.3, 0, 0), 12)
	S._hoop(n, Vector3(0, 0, 0.245), 0.025, 0.007, _gold(), FRONT, 14)
	Kit.ball(n, Vector3(0, 0, 0.283), 0.027, pale)
	S._hoop(n, Vector3(0, 0, 0.283), 0.039, 0.0045, _gold(), Vector3(0.5, 0, PI / 2), 20)
