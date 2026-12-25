class_name ClassicWeapons
extends RefCounted
## Senjata klasik: Pistol, Shotgun, Rifle, Minigun, Pisau. Dirakit lewat kode lalu
## dipanggang seperti senjata laut, jadi satu senjata = satu perintah gambar.

const Kit := preload("res://scripts/ui/model_kit.gd")


static func build(kind: String) -> ArrayMesh:
	var n := Node3D.new()
	match kind:
		"pistol":
			_pistol(n)
		"shotgun":
			_shotgun(n)
		"rifle":
			_rifle(n)
		"minigun":
			_minigun(n)
		"knife":
			_knife(n)
	var mesh := SeaWeapons._bake(n)
	n.free()
	return mesh


## Bahan lama diterjemahkan ke bahan senjata bersama; logamnya bersih tanpa karat.
static func mat(color: Color, rough := 0.7, metal := 0.0, _kind := "", glow := 0.0) -> Material:
	if glow >= 0.5:
		return SeaWeapons._m(color.to_html(false), rough, SeaWeapons.TINTED, 1.0)
	return SeaWeapons._m(color.to_html(false), rough, SeaWeapons.CLEAN if metal > 0.4 else SeaWeapons.PLAIN)


static func _steel() -> Material: return mat(Color("b9bcbf"), 0.3, 0.9)
static func _gunmetal() -> Material: return mat(Color("767b84"), 0.42, 0.75)
static func _dark() -> Material: return mat(Color("4a4e55"), 0.5, 0.6)
static func _polymer() -> Material: return mat(Color("34383f"), 0.78, 0.05)
static func _wood() -> Material: return mat(Color("966840"), 0.45)


static func _part(n: Node3D, points: Array, width: float, material: Material, bevel := 0.006, x := 0.0) -> void:
	Kit.node(n, Kit.profile(points, width, bevel), material, Vector3(x, 0, 0))


static func _round(n: Node3D, size: Vector3, pos: Vector3, material: Material, radius := 0.012, rot := Vector3.ZERO) -> void:
	Kit.node(n, Kit.rbox(size, radius), material, pos, rot)


static func _screws(n: Node3D, width: float, points: Array) -> void:
	for p in points:
		Kit.rod(n, 0.008, width + 0.006, Vector3(0, p.y, p.x), _steel(), Vector3(0, 0, PI / 2), 10)


static func _pistol(n: Node3D) -> void:
	# Slide.
	_part(n, [Vector2(-0.245, 0.032), Vector2(-0.25, 0.085), Vector2(-0.225, 0.108), Vector2(0.21, 0.108), Vector2(0.225, 0.09), Vector2(0.225, 0.032)], 0.066, _gunmetal(), 0.012)
	for i in 6:
		for side in [-1.0, 1.0]:
			_round(n, Vector3(0.004, 0.058, 0.009), Vector3(side * 0.033, 0.07, 0.1 + i * 0.018), _dark(), 0.002, Vector3(-0.22, 0, 0))
	_round(n, Vector3(0.006, 0.034, 0.1), Vector3(0.033, 0.084, -0.02), _dark(), 0.004)
	Kit.rod(n, 0.021, 0.022, Vector3(0, 0.068, -0.255), _steel())
	Kit.rod(n, 0.012, 0.026, Vector3(0, 0.068, -0.257), mat(Color("07080a"), 1.0))
	Kit.rod(n, 0.008, 0.012, Vector3(0, 0.04, -0.25), _dark())
	# Rangka, pegangan dan pelindung pelatuk.
	_part(n, [Vector2(-0.215, 0.032), Vector2(-0.215, 0.002), Vector2(-0.06, -0.006), Vector2(0.06, -0.012), Vector2(0.085, -0.03),
		Vector2(0.13, -0.245), Vector2(0.225, -0.245), Vector2(0.195, -0.06), Vector2(0.19, -0.012), Vector2(0.24, 0.02), Vector2(0.225, 0.032)], 0.058, _polymer(), 0.009)
	_part(n, [Vector2(0.102, -0.05), Vector2(0.142, -0.22), Vector2(0.2, -0.22), Vector2(0.176, -0.05)], 0.07, mat(Color("5e4330"), 0.6, 0.0, "wood"), 0.01)
	for i in 7:
		_round(n, Vector3(0.074, 0.004, 0.05), Vector3(0, -0.075 - i * 0.021, 0.14 + i * 0.0045), _dark(), 0.002)
	_screws(n, 0.07, [Vector2(0.132, -0.072), Vector2(0.168, -0.2)])
	_round(n, Vector3(0.066, 0.022, 0.112), Vector3(0, -0.252, 0.179), _dark(), 0.007)
	_round(n, Vector3(0.018, 0.01, 0.1), Vector3(0, -0.078, 0.028), _polymer(), 0.004)
	_round(n, Vector3(0.018, 0.064, 0.012), Vector3(0, -0.048, -0.022), _polymer(), 0.004, Vector3(0.22, 0, 0))
	_part(n, [Vector2(0.028, -0.012), Vector2(0.022, -0.035), Vector2(0.031, -0.06), Vector2(0.043, -0.058), Vector2(0.036, -0.035), Vector2(0.043, -0.012)], 0.012, _steel(), 0.003)
	# Pisir, hammer, tuas.
	_round(n, Vector3(0.012, 0.022, 0.022), Vector3(0, 0.118, -0.218), _dark(), 0.003)
	for side in [-1.0, 1.0]:
		_round(n, Vector3(0.018, 0.022, 0.024), Vector3(side * 0.018, 0.118, 0.19), _dark(), 0.003)
		Kit.ball(n, Vector3(side * 0.018, 0.12, 0.204), 0.004, mat(Color("eef3f0"), 0.4, 0.0, "", 0.6))
	_part(n, [Vector2(0.222, 0.05), Vector2(0.245, 0.092), Vector2(0.262, 0.082), Vector2(0.242, 0.04)], 0.016, _dark(), 0.003)
	_round(n, Vector3(0.008, 0.014, 0.075), Vector3(-0.035, 0.022, 0.09), _steel(), 0.004)
	_screws(n, 0.062, [Vector2(-0.07, 0.018), Vector2(0.06, 0.012)])


static func _rifle(n: Node3D) -> void:
	# Receiver atas dan bawah.
	_part(n, [Vector2(-0.2, 0.0), Vector2(-0.2, 0.062), Vector2(0.23, 0.062), Vector2(0.245, 0.04), Vector2(0.245, 0.0)], 0.074, _gunmetal(), 0.012)
	_part(n, [Vector2(-0.17, 0.004), Vector2(-0.165, -0.085), Vector2(-0.04, -0.095), Vector2(-0.025, -0.05), Vector2(0.2, -0.045), Vector2(0.235, -0.005), Vector2(0.23, 0.004)], 0.07, _dark(), 0.01)
	_round(n, Vector3(0.006, 0.03, 0.105), Vector3(0.037, 0.028, -0.02), _dark(), 0.004)
	_round(n, Vector3(0.008, 0.012, 0.08), Vector3(0.04, 0.03, -0.015), _steel(), 0.003)
	_round(n, Vector3(0.09, 0.016, 0.035), Vector3(0, 0.05, 0.235), _dark(), 0.005)
	_screws(n, 0.072, [Vector2(-0.14, -0.02), Vector2(0.16, -0.022), Vector2(0.2, 0.025)])
	# Pelindung tangan dengan ventilasi.
	_round(n, Vector3(0.082, 0.098, 0.34), Vector3(0, 0.012, -0.37), _polymer(), 0.028)
	for i in 6:
		for side in [-1.0, 1.0]:
			_round(n, Vector3(0.006, 0.022, 0.036), Vector3(side * 0.041, 0.02, -0.495 + i * 0.05), mat(Color("07080a"), 1.0), 0.008)
	# Rel atas bergerigi.
	_round(n, Vector3(0.036, 0.012, 0.74), Vector3(0, 0.068, -0.17), _dark(), 0.003)
	for i in 27:
		_round(n, Vector3(0.044, 0.012, 0.013), Vector3(0, 0.078, -0.525 + i * 0.027), _dark(), 0.002)
	# Laras, blok gas, peredam kejut.
	Kit.rod(n, 0.019, 0.24, Vector3(0, 0.014, -0.65), _gunmetal())
	Kit.rod(n, 0.027, 0.045, Vector3(0, 0.014, -0.6), _dark())
	Kit.rod(n, 0.03, 0.1, Vector3(0, 0.014, -0.82), _dark(), Vector3(PI / 2, 0, 0), 12)
	for i in 3:
		_round(n, Vector3(0.064, 0.012, 0.012), Vector3(0, 0.014, -0.848 + i * 0.026), mat(Color("07080a"), 1.0), 0.002)
	Kit.rod(n, 0.012, 0.006, Vector3(0, 0.014, -0.872), mat(Color("050506"), 1.0))
	_part(n, [Vector2(-0.555, 0.06), Vector2(-0.545, 0.135), Vector2(-0.528, 0.135), Vector2(-0.51, 0.06)], 0.014, _dark(), 0.003)
	# Magasin lengkung.
	var mag := mat(Color("b4762a"), 0.55, 0.25)
	_part(n, [Vector2(-0.148, -0.08), Vector2(-0.165, -0.17), Vector2(-0.198, -0.255), Vector2(-0.235, -0.31), Vector2(-0.15, -0.345),
		Vector2(-0.105, -0.28), Vector2(-0.072, -0.19), Vector2(-0.057, -0.09)], 0.052, mag, 0.008)
	for i in 3:
		_round(n, Vector3(0.058, 0.008, 0.07), Vector3(0, -0.15 - i * 0.055, -0.115 - i * 0.02 - i * i * 0.006), _dark(), 0.003, Vector3(0.3 + i * 0.12, 0, 0))
	_part(n, [Vector2(-0.243, -0.308), Vector2(-0.255, -0.325), Vector2(-0.155, -0.37), Vector2(-0.142, -0.345)], 0.062, _polymer(), 0.004)
	# Pegangan, pelatuk.
	_part(n, [Vector2(0.11, -0.045), Vector2(0.14, -0.09), Vector2(0.16, -0.215), Vector2(0.235, -0.205), Vector2(0.205, -0.085), Vector2(0.205, -0.045)], 0.054, _polymer(), 0.012)
	_round(n, Vector3(0.014, 0.01, 0.13), Vector3(0, -0.108, 0.075), _dark(), 0.004)
	_round(n, Vector3(0.014, 0.06, 0.01), Vector3(0, -0.078, 0.012), _dark(), 0.003)
	_part(n, [Vector2(0.063, -0.048), Vector2(0.056, -0.07), Vector2(0.067, -0.092), Vector2(0.078, -0.09), Vector2(0.07, -0.07), Vector2(0.078, -0.048)], 0.011, _steel(), 0.003)
	# Popor.
	Kit.rod(n, 0.027, 0.19, Vector3(0, 0.022, 0.33), _gunmetal())
	_part(n, [Vector2(0.34, 0.052), Vector2(0.57, 0.052), Vector2(0.585, -0.13), Vector2(0.53, -0.135), Vector2(0.44, -0.04), Vector2(0.35, -0.02)], 0.058, _polymer(), 0.012)
	_round(n, Vector3(0.064, 0.19, 0.028), Vector3(0, -0.04, 0.59), mat(Color("101114"), 0.95), 0.01)
	_round(n, Vector3(0.064, 0.022, 0.07), Vector3(0, -0.012, 0.47), _dark(), 0.006)
	# Teropong titik merah.
	_round(n, Vector3(0.05, 0.028, 0.14), Vector3(0, 0.098, 0.01), _dark(), 0.008)
	Kit.rod(n, 0.038, 0.13, Vector3(0, 0.145, 0.01), _dark())
	for z in [-0.06, 0.08]:
		Kit.rod(n, 0.043, 0.018, Vector3(0, 0.145, z), _gunmetal())
	Kit.rod(n, 0.031, 0.004, Vector3(0, 0.145, -0.071), mat(Color("5fb8e8"), 0.08, 0.9, "", 0.25))
	Kit.ball(n, Vector3(0, 0.145, 0.092), 0.007, mat(Color("ff3020"), 0.3, 0.0, "", 3.0))
	Kit.rod(n, 0.012, 0.02, Vector3(0, 0.19, 0.01), _gunmetal(), Vector3.ZERO)
	Kit.rod(n, 0.012, 0.02, Vector3(0.045, 0.145, 0.01), _gunmetal(), Vector3(0, 0, PI / 2))


static func _shotgun(n: Node3D) -> void:
	_part(n, [Vector2(-0.09, -0.06), Vector2(-0.1, 0.06), Vector2(-0.075, 0.072), Vector2(0.17, 0.07), Vector2(0.22, 0.04), Vector2(0.235, -0.045), Vector2(0.19, -0.065)], 0.072, _gunmetal(), 0.014)
	_round(n, Vector3(0.006, 0.042, 0.11), Vector3(0.037, 0.022, 0.04), _dark(), 0.005)
	_round(n, Vector3(0.008, 0.026, 0.07), Vector3(0.039, 0.022, 0.035), _steel(), 0.008)
	_round(n, Vector3(0.046, 0.008, 0.12), Vector3(0, -0.065, 0.015), _dark(), 0.003)
	_screws(n, 0.074, [Vector2(0.14, -0.035), Vector2(0.19, -0.03), Vector2(-0.05, -0.035)])
	# Laras, tabung magasin, rusuk bidik.
	Kit.rod(n, 0.027, 0.72, Vector3(0, 0.036, -0.45), _gunmetal())
	Kit.rod(n, 0.031, 0.02, Vector3(0, 0.036, -0.8), _dark())
	Kit.rod(n, 0.019, 0.006, Vector3(0, 0.036, -0.813), mat(Color("050506"), 1.0))
	Kit.rod(n, 0.023, 0.6, Vector3(0, -0.025, -0.39), _dark())
	Kit.rod(n, 0.028, 0.035, Vector3(0, -0.025, -0.69), _gunmetal(), Vector3(PI / 2, 0, 0), 8)
	_round(n, Vector3(0.05, 0.085, 0.024), Vector3(0, 0.006, -0.655), _dark(), 0.012)
	_round(n, Vector3(0.014, 0.008, 0.64), Vector3(0, 0.068, -0.42), _dark(), 0.003)
	Kit.ball(n, Vector3(0, 0.08, -0.77), 0.01, mat(Color("d9a441"), 0.25, 0.9))
	# Pompa kayu bergaris.
	_round(n, Vector3(0.078, 0.076, 0.23), Vector3(0, -0.032, -0.37), _wood(), 0.03)
	for i in 8:
		_round(n, Vector3(0.084, 0.064, 0.009), Vector3(0, -0.034, -0.455 + i * 0.025), mat(Color("4a2e1a"), 0.6), 0.004)
	for side in [-1.0, 1.0]:
		_round(n, Vector3(0.008, 0.014, 0.17), Vector3(side * 0.028, -0.015, -0.18), _steel(), 0.004)
	# Popor kayu dengan genggaman.
	_part(n, [Vector2(0.21, 0.045), Vector2(0.3, 0.012), Vector2(0.4, 0.02), Vector2(0.6, 0.008), Vector2(0.615, -0.165), Vector2(0.56, -0.17),
		Vector2(0.38, -0.085), Vector2(0.305, -0.085), Vector2(0.255, -0.16), Vector2(0.19, -0.145), Vector2(0.22, -0.06)], 0.062, _wood(), 0.02)
	_part(n, [Vector2(0.598, 0.012), Vector2(0.632, 0.006), Vector2(0.646, -0.168), Vector2(0.612, -0.172)], 0.068, mat(Color("141416"), 0.95), 0.012)
	_round(n, Vector3(0.014, 0.01, 0.12), Vector3(0, -0.112, 0.13), _dark(), 0.004)
	_round(n, Vector3(0.014, 0.056, 0.01), Vector3(0, -0.084, 0.072), _dark(), 0.003)
	_part(n, [Vector2(0.113, -0.062), Vector2(0.106, -0.083), Vector2(0.118, -0.103), Vector2(0.128, -0.1), Vector2(0.12, -0.082), Vector2(0.129, -0.062)], 0.011, _steel(), 0.003)
	# Peluru cadangan di popor.
	for i in 4:
		Kit.rod(n, 0.012, 0.05, Vector3(0.036, -0.04, 0.39 + i * 0.03), mat(Color("b5332b"), 0.5), Vector3.ZERO, 10)
		Kit.rod(n, 0.0125, 0.012, Vector3(0.036, -0.066, 0.39 + i * 0.03), mat(Color("d9a441"), 0.3, 0.9), Vector3.ZERO, 10)
	_round(n, Vector3(0.008, 0.022, 0.135), Vector3(0.033, -0.038, 0.435), _polymer(), 0.003)


static func _minigun(n: Node3D) -> void:
	# Rumah motor dan penutup belakang.
	Kit.rod(n, 0.11, 0.3, Vector3(0, 0, 0.14), _gunmetal(), Vector3(PI / 2, 0, 0), 24)
	Kit.rod(n, 0.12, 0.05, Vector3(0, 0, -0.01), _dark(), Vector3(PI / 2, 0, 0), 24)
	Kit.rod(n, 0.09, 0.07, Vector3(0, 0, 0.32), _dark(), Vector3(PI / 2, 0, 0), 24)
	_round(n, Vector3(0.1, 0.07, 0.24), Vector3(0, 0.1, 0.14), _polymer(), 0.02)
	# Enam laras berputar dengan tiga cincin penahan.
	Kit.rod(n, 0.028, 0.78, Vector3(0, 0, -0.41), _dark())
	for i in 6:
		var a := TAU * i / 6.0
		var p := Vector3(cos(a) * 0.066, sin(a) * 0.066, 0)
		Kit.rod(n, 0.021, 0.82, p + Vector3(0, 0, -0.43), _steel(), Vector3(PI / 2, 0, 0), 10)
		Kit.rod(n, 0.012, 0.008, p + Vector3(0, 0, -0.842), mat(Color("050506"), 1.0), Vector3(PI / 2, 0, 0), 8)
	for z in [-0.12, -0.46, -0.78]:
		Kit.rod(n, 0.098, 0.035, Vector3(0, 0, z), _gunmetal(), Vector3(PI / 2, 0, 0), 24)
	# Pegangan atas, pegangan belakang, pelatuk.
	for z in [-0.09, 0.06]:
		_round(n, Vector3(0.026, 0.09, 0.022), Vector3(0, 0.15, z), _dark(), 0.008)
	_round(n, Vector3(0.036, 0.036, 0.2), Vector3(0, 0.19, -0.015), _polymer(), 0.015)
	_part(n, [Vector2(0.25, -0.08), Vector2(0.28, -0.21), Vector2(0.36, -0.2), Vector2(0.33, -0.08)], 0.052, _polymer(), 0.012)
	_round(n, Vector3(0.014, 0.012, 0.1), Vector3(0, -0.15, 0.23), _dark(), 0.004)
	# Kotak peluru dan sabuk peluru.
	_round(n, Vector3(0.14, 0.17, 0.2), Vector3(-0.14, -0.14, 0.1), mat(Color("4c5234"), 0.7, 0.3), 0.025)
	_round(n, Vector3(0.15, 0.03, 0.21), Vector3(-0.14, -0.05, 0.1), mat(Color("3a3f28"), 0.7, 0.3), 0.01)
	_round(n, Vector3(0.02, 0.05, 0.06), Vector3(-0.215, -0.11, 0.1), mat(Color("ffae38"), 0.6), 0.006)
	var brass := mat(Color("d9a441"), 0.3, 0.9)
	for i in 6:
		var t := i / 5.0
		Kit.rod(n, 0.012, 0.075, Vector3(-0.13 + t * 0.04, -0.04 + sin(t * PI * 0.5) * 0.07, 0.03), brass, Vector3(PI / 2, 0, 0), 8)


static func _knife(n: Node3D) -> void:
	# Bilah dengan ujung clip point dan mata yang diasah.
	_part(n, [Vector2(-0.01, -0.038), Vector2(-0.24, -0.046), Vector2(-0.34, -0.036), Vector2(-0.43, -0.006), Vector2(-0.47, 0.026),
		Vector2(-0.38, 0.022), Vector2(-0.31, 0.038), Vector2(-0.01, 0.038)], 0.018, _steel(), 0.008)
	_part(n, [Vector2(-0.02, -0.003), Vector2(-0.27, -0.006), Vector2(-0.3, 0.008), Vector2(-0.27, 0.018), Vector2(-0.02, 0.018)], 0.02, _gunmetal(), 0.002)
	for i in 8:
		_part(n, [Vector2(-0.05 - i * 0.019, 0.037), Vector2(-0.058 - i * 0.019, 0.049), Vector2(-0.066 - i * 0.019, 0.037)], 0.015, _steel(), 0.001)
	# Pelindung, gagang beralur, pommel.
	_part(n, [Vector2(-0.018, -0.075), Vector2(-0.022, 0.058), Vector2(0.012, 0.062), Vector2(0.02, -0.072)], 0.044, _dark(), 0.01)
	_part(n, [Vector2(0.018, -0.033), Vector2(0.05, -0.04), Vector2(0.065, -0.028), Vector2(0.092, -0.042), Vector2(0.108, -0.029), Vector2(0.136, -0.043),
		Vector2(0.152, -0.03), Vector2(0.18, -0.044), Vector2(0.225, -0.04), Vector2(0.23, 0.032), Vector2(0.16, 0.04), Vector2(0.018, 0.03)], 0.05, _polymer(), 0.014)
	for i in 3:
		_round(n, Vector3(0.056, 0.064, 0.012), Vector3(0, -0.003, 0.062 + i * 0.05), mat(Color("6b4a2c"), 0.8, 0.0, "wood"), 0.004)
	_screws(n, 0.056, [Vector2(0.045, 0.002), Vector2(0.19, 0.002)])
	_part(n, [Vector2(0.224, -0.048), Vector2(0.222, 0.038), Vector2(0.265, 0.03), Vector2(0.278, -0.008), Vector2(0.262, -0.044)], 0.054, _gunmetal(), 0.012)
