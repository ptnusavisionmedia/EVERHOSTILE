class_name Models3D
extends RefCounted
## Model 3D: senjata, operator, piala, sasaran. Dibuat lewat kode.

const Kit := preload("res://scripts/ui/model_kit.gd")

const METAL := Color("66727f")
const BLACK := Color("2b3036")
const STEEL := Color("aeb8c2")
const WOOD := Color("7a5234")
const AMBER := Color("ffae38")
const SKIN := Color("c99b78")


static func _box(p: Node3D, size: Vector3, pos: Vector3, color: Color, metal := 0.0, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return Build.mesh(p, m, pos, Build.mat(color, 0.0, metal), rot)


static func _tube(p: Node3D, radius: float, length: float, pos: Vector3, color: Color, metal := 0.6) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = length
	return Build.mesh(p, m, pos, Build.mat(color, 0.0, metal), Vector3(PI / 2, 0, 0))


static var _baked := {}

## Titik genggam tangan kanan dan kiri pada tiap senjata (ruang lokal).
const GRIPS := {
	"pistol": [Vector3(0.0, -0.11, 0.15), Vector3(-0.012, -0.145, 0.135)],
	"rifle": [Vector3(0.0, -0.12, 0.175), Vector3(0.0, -0.055, -0.36)],
	"shotgun": [Vector3(0.0, -0.1, 0.2), Vector3(0.0, -0.075, -0.38)],
	"knife": [Vector3(0.0, -0.005, 0.14), Vector3.ZERO],
	"minigun": [Vector3(0.0, -0.12, 0.3), Vector3(0.0, 0.135, -0.02)],
}


static func _steel() -> Material:
	return Kit.mat(Color("b9bcbf"), 0.3, 0.9)


static func _gunmetal() -> Material:
	return Kit.mat(Color("4a4d52"), 0.42, 0.75)


static func _dark() -> Material:
	return Kit.mat(Color("292b2f"), 0.5, 0.6)


static func _polymer() -> Material:
	return Kit.mat(Color("23262b"), 0.78, 0.05)


static func _wood() -> Material:
	return Kit.mat(Color("8a5a34"), 0.45, 0.0, "wood")


static func _part(n: Node3D, points: Array, width: float, material: Material, bevel := 0.006, x := 0.0) -> void:
	Kit.node(n, Kit.profile(points, width, bevel), material, Vector3(x, 0, 0))


static func _round(n: Node3D, size: Vector3, pos: Vector3, material: Material, radius := 0.012, rot := Vector3.ZERO) -> void:
	Kit.node(n, Kit.rbox(size, radius), material, pos, rot)


static func _screws(n: Node3D, width: float, points: Array) -> void:
	for p in points:
		Kit.rod(n, 0.008, width + 0.006, Vector3(0, p.y, p.x), _steel(), Vector3(0, 0, PI / 2), 10)


## Laras mengarah ke -Z, titik pusat di tengah senjata.
static func weapon(id: String) -> Node3D:
	var out := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = weapon_mesh(id)
	out.add_child(mi)
	return out


static func weapon_mesh(id: String) -> ArrayMesh:
	if _baked.has(id):
		return _baked[id]
	var n := Node3D.new()
	match id:
		"pistol":
			_build_pistol(n)
		"shotgun":
			_build_shotgun(n)
		"rifle":
			_build_rifle(n)
		"knife":
			_build_knife(n)
		"minigun":
			_build_minigun(n)
	_baked[id] = Kit.bake(n)
	n.free()
	return _baked[id]


static func _build_pistol(n: Node3D) -> void:
	# Slide.
	_part(n, [Vector2(-0.245, 0.032), Vector2(-0.25, 0.085), Vector2(-0.225, 0.108), Vector2(0.21, 0.108), Vector2(0.225, 0.09), Vector2(0.225, 0.032)], 0.066, _gunmetal(), 0.012)
	for i in 6:
		for side in [-1.0, 1.0]:
			_round(n, Vector3(0.004, 0.058, 0.009), Vector3(side * 0.033, 0.07, 0.1 + i * 0.018), _dark(), 0.002, Vector3(-0.22, 0, 0))
	_round(n, Vector3(0.006, 0.034, 0.1), Vector3(0.033, 0.084, -0.02), _dark(), 0.004)
	Kit.rod(n, 0.021, 0.022, Vector3(0, 0.068, -0.255), _steel())
	Kit.rod(n, 0.012, 0.026, Vector3(0, 0.068, -0.257), Kit.mat(Color("07080a"), 1.0))
	Kit.rod(n, 0.008, 0.012, Vector3(0, 0.04, -0.25), _dark())
	# Rangka, pegangan dan pelindung pelatuk.
	_part(n, [Vector2(-0.215, 0.032), Vector2(-0.215, 0.002), Vector2(-0.06, -0.006), Vector2(0.06, -0.012), Vector2(0.085, -0.03),
		Vector2(0.13, -0.245), Vector2(0.225, -0.245), Vector2(0.195, -0.06), Vector2(0.19, -0.012), Vector2(0.24, 0.02), Vector2(0.225, 0.032)], 0.058, _polymer(), 0.009)
	_part(n, [Vector2(0.102, -0.05), Vector2(0.142, -0.22), Vector2(0.2, -0.22), Vector2(0.176, -0.05)], 0.07, Kit.mat(Color("5e4330"), 0.6, 0.0, "wood"), 0.01)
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
		Kit.ball(n, Vector3(side * 0.018, 0.12, 0.204), 0.004, Kit.mat(Color("eef3f0"), 0.4, 0.0, "", 0.6))
	_part(n, [Vector2(0.222, 0.05), Vector2(0.245, 0.092), Vector2(0.262, 0.082), Vector2(0.242, 0.04)], 0.016, _dark(), 0.003)
	_round(n, Vector3(0.008, 0.014, 0.075), Vector3(-0.035, 0.022, 0.09), _steel(), 0.004)
	_screws(n, 0.062, [Vector2(-0.07, 0.018), Vector2(0.06, 0.012)])


static func _build_rifle(n: Node3D) -> void:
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
			_round(n, Vector3(0.006, 0.022, 0.036), Vector3(side * 0.041, 0.02, -0.495 + i * 0.05), Kit.mat(Color("07080a"), 1.0), 0.008)
	# Rel atas bergerigi.
	_round(n, Vector3(0.036, 0.012, 0.74), Vector3(0, 0.068, -0.17), _dark(), 0.003)
	for i in 27:
		_round(n, Vector3(0.044, 0.012, 0.013), Vector3(0, 0.078, -0.525 + i * 0.027), _dark(), 0.002)
	# Laras, blok gas, peredam kejut.
	Kit.rod(n, 0.019, 0.24, Vector3(0, 0.014, -0.65), _gunmetal())
	Kit.rod(n, 0.027, 0.045, Vector3(0, 0.014, -0.6), _dark())
	Kit.rod(n, 0.03, 0.1, Vector3(0, 0.014, -0.82), _dark(), Vector3(PI / 2, 0, 0), 12)
	for i in 3:
		_round(n, Vector3(0.064, 0.012, 0.012), Vector3(0, 0.014, -0.848 + i * 0.026), Kit.mat(Color("07080a"), 1.0), 0.002)
	Kit.rod(n, 0.012, 0.006, Vector3(0, 0.014, -0.872), Kit.mat(Color("050506"), 1.0))
	_part(n, [Vector2(-0.555, 0.06), Vector2(-0.545, 0.135), Vector2(-0.528, 0.135), Vector2(-0.51, 0.06)], 0.014, _dark(), 0.003)
	# Magasin lengkung.
	var mag := Kit.mat(Color("b4762a"), 0.55, 0.25)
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
	_round(n, Vector3(0.064, 0.19, 0.028), Vector3(0, -0.04, 0.59), Kit.mat(Color("101114"), 0.95), 0.01)
	_round(n, Vector3(0.064, 0.022, 0.07), Vector3(0, -0.012, 0.47), _dark(), 0.006)
	# Teropong titik merah.
	_round(n, Vector3(0.05, 0.028, 0.14), Vector3(0, 0.098, 0.01), _dark(), 0.008)
	Kit.rod(n, 0.038, 0.13, Vector3(0, 0.145, 0.01), _dark())
	for z in [-0.06, 0.08]:
		Kit.rod(n, 0.043, 0.018, Vector3(0, 0.145, z), _gunmetal())
	Kit.rod(n, 0.031, 0.004, Vector3(0, 0.145, -0.071), Kit.mat(Color("5fb8e8"), 0.08, 0.9, "", 0.25))
	Kit.ball(n, Vector3(0, 0.145, 0.092), 0.007, Kit.mat(Color("ff3020"), 0.3, 0.0, "", 3.0))
	Kit.rod(n, 0.012, 0.02, Vector3(0, 0.19, 0.01), _gunmetal(), Vector3.ZERO)
	Kit.rod(n, 0.012, 0.02, Vector3(0.045, 0.145, 0.01), _gunmetal(), Vector3(0, 0, PI / 2))


static func _build_shotgun(n: Node3D) -> void:
	_part(n, [Vector2(-0.09, -0.06), Vector2(-0.1, 0.06), Vector2(-0.075, 0.072), Vector2(0.17, 0.07), Vector2(0.22, 0.04), Vector2(0.235, -0.045), Vector2(0.19, -0.065)], 0.072, _gunmetal(), 0.014)
	_round(n, Vector3(0.006, 0.042, 0.11), Vector3(0.037, 0.022, 0.04), _dark(), 0.005)
	_round(n, Vector3(0.008, 0.026, 0.07), Vector3(0.039, 0.022, 0.035), _steel(), 0.008)
	_round(n, Vector3(0.046, 0.008, 0.12), Vector3(0, -0.065, 0.015), _dark(), 0.003)
	_screws(n, 0.074, [Vector2(0.14, -0.035), Vector2(0.19, -0.03), Vector2(-0.05, -0.035)])
	# Laras, tabung magasin, rusuk bidik.
	Kit.rod(n, 0.027, 0.72, Vector3(0, 0.036, -0.45), _gunmetal())
	Kit.rod(n, 0.031, 0.02, Vector3(0, 0.036, -0.8), _dark())
	Kit.rod(n, 0.019, 0.006, Vector3(0, 0.036, -0.813), Kit.mat(Color("050506"), 1.0))
	Kit.rod(n, 0.023, 0.6, Vector3(0, -0.025, -0.39), _dark())
	Kit.rod(n, 0.028, 0.035, Vector3(0, -0.025, -0.69), _gunmetal(), Vector3(PI / 2, 0, 0), 8)
	_round(n, Vector3(0.05, 0.085, 0.024), Vector3(0, 0.006, -0.655), _dark(), 0.012)
	_round(n, Vector3(0.014, 0.008, 0.64), Vector3(0, 0.068, -0.42), _dark(), 0.003)
	Kit.ball(n, Vector3(0, 0.08, -0.77), 0.01, Kit.mat(Color("d9a441"), 0.25, 0.9))
	# Pompa kayu bergaris.
	_round(n, Vector3(0.078, 0.076, 0.23), Vector3(0, -0.032, -0.37), _wood(), 0.03)
	for i in 8:
		_round(n, Vector3(0.084, 0.064, 0.009), Vector3(0, -0.034, -0.455 + i * 0.025), Kit.mat(Color("4a2e1a"), 0.6), 0.004)
	for side in [-1.0, 1.0]:
		_round(n, Vector3(0.008, 0.014, 0.17), Vector3(side * 0.028, -0.015, -0.18), _steel(), 0.004)
	# Popor kayu dengan genggaman.
	_part(n, [Vector2(0.21, 0.045), Vector2(0.3, 0.012), Vector2(0.4, 0.02), Vector2(0.6, 0.008), Vector2(0.615, -0.165), Vector2(0.56, -0.17),
		Vector2(0.38, -0.085), Vector2(0.305, -0.085), Vector2(0.255, -0.16), Vector2(0.19, -0.145), Vector2(0.22, -0.06)], 0.062, _wood(), 0.02)
	_part(n, [Vector2(0.598, 0.012), Vector2(0.632, 0.006), Vector2(0.646, -0.168), Vector2(0.612, -0.172)], 0.068, Kit.mat(Color("141416"), 0.95), 0.012)
	_round(n, Vector3(0.014, 0.01, 0.12), Vector3(0, -0.112, 0.13), _dark(), 0.004)
	_round(n, Vector3(0.014, 0.056, 0.01), Vector3(0, -0.084, 0.072), _dark(), 0.003)
	_part(n, [Vector2(0.113, -0.062), Vector2(0.106, -0.083), Vector2(0.118, -0.103), Vector2(0.128, -0.1), Vector2(0.12, -0.082), Vector2(0.129, -0.062)], 0.011, _steel(), 0.003)
	# Peluru cadangan di popor.
	for i in 4:
		Kit.rod(n, 0.012, 0.05, Vector3(0.036, -0.04, 0.39 + i * 0.03), Kit.mat(Color("b5332b"), 0.5), Vector3.ZERO, 10)
		Kit.rod(n, 0.0125, 0.012, Vector3(0.036, -0.066, 0.39 + i * 0.03), Kit.mat(Color("d9a441"), 0.3, 0.9), Vector3.ZERO, 10)
	_round(n, Vector3(0.008, 0.022, 0.135), Vector3(0.033, -0.038, 0.435), _polymer(), 0.003)


static func _build_minigun(n: Node3D) -> void:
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
		Kit.rod(n, 0.012, 0.008, p + Vector3(0, 0, -0.842), Kit.mat(Color("050506"), 1.0), Vector3(PI / 2, 0, 0), 8)
	for z in [-0.12, -0.46, -0.78]:
		Kit.rod(n, 0.098, 0.035, Vector3(0, 0, z), _gunmetal(), Vector3(PI / 2, 0, 0), 24)
	# Pegangan atas, pegangan belakang, pelatuk.
	for z in [-0.09, 0.06]:
		_round(n, Vector3(0.026, 0.09, 0.022), Vector3(0, 0.15, z), _dark(), 0.008)
	_round(n, Vector3(0.036, 0.036, 0.2), Vector3(0, 0.19, -0.015), _polymer(), 0.015)
	_part(n, [Vector2(0.25, -0.08), Vector2(0.28, -0.21), Vector2(0.36, -0.2), Vector2(0.33, -0.08)], 0.052, _polymer(), 0.012)
	_round(n, Vector3(0.014, 0.012, 0.1), Vector3(0, -0.15, 0.23), _dark(), 0.004)
	# Kotak peluru dan sabuk peluru.
	_round(n, Vector3(0.14, 0.17, 0.2), Vector3(-0.14, -0.14, 0.1), Kit.mat(Color("4c5234"), 0.7, 0.3), 0.025)
	_round(n, Vector3(0.15, 0.03, 0.21), Vector3(-0.14, -0.05, 0.1), Kit.mat(Color("3a3f28"), 0.7, 0.3), 0.01)
	_round(n, Vector3(0.02, 0.05, 0.06), Vector3(-0.215, -0.11, 0.1), Kit.mat(Color("ffae38"), 0.6), 0.006)
	var brass := Kit.mat(Color("d9a441"), 0.3, 0.9)
	for i in 6:
		var t := i / 5.0
		Kit.rod(n, 0.012, 0.075, Vector3(-0.13 + t * 0.04, -0.04 + sin(t * PI * 0.5) * 0.07, 0.03), brass, Vector3(PI / 2, 0, 0), 8)


static func _build_knife(n: Node3D) -> void:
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
		_round(n, Vector3(0.056, 0.064, 0.012), Vector3(0, -0.003, 0.062 + i * 0.05), Kit.mat(Color("6b4a2c"), 0.8, 0.0, "wood"), 0.004)
	_screws(n, 0.056, [Vector2(0.045, 0.002), Vector2(0.19, 0.002)])
	_part(n, [Vector2(0.224, -0.048), Vector2(0.222, 0.038), Vector2(0.265, 0.03), Vector2(0.278, -0.008), Vector2(0.262, -0.044)], 0.054, _gunmetal(), 0.012)


## Prajurit dengan rompi, helm dan senjata; tangan mengikuti titik genggam senjata.
static func operator(weapon_id: String = "rifle", suit := Color("565c40")) -> Node3D:
	var out := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = operator_mesh(weapon_id, suit)
	out.add_child(mi)
	return out


static func operator_mesh(weapon_id: String, suit: Color, aiming := false) -> ArrayMesh:
	var key := "op|%s|%s|%d" % [weapon_id, suit.to_html(), int(aiming)]
	if _baked.has(key):
		return _baked[key]
	var n := Node3D.new()
	_build_operator(n, weapon_id, suit, aiming)
	_baked[key] = Kit.bake(n)
	n.free()
	return _baked[key]


## [kaki, badan atas] untuk animasi bernapas.
static func operator_parts(weapon_id: String, suit: Color) -> Array:
	var key := "parts|%s|%s" % [weapon_id, suit.to_html()]
	if _baked.has(key):
		return _baked[key]
	var all := Node3D.new()
	_build_operator(all, weapon_id, suit)
	var lower := Node3D.new()
	var upper := Node3D.new()
	for child in all.get_children():
		var center: Vector3 = child.position
		if child is MeshInstance3D:
			center = child.transform * child.mesh.get_aabb().get_center()
		all.remove_child(child)
		(upper if center.y > 0.98 else lower).add_child(child)
	_baked[key] = [Kit.bake(lower), Kit.bake(upper)]
	for n in [all, lower, upper]:
		n.free()
	return _baked[key]


static func _build_operator(n: Node3D, weapon_id: String, suit: Color, aiming := false) -> void:
	_build_body(n, suit)
	_build_hands(n, weapon_id, suit, aiming, true)


static func _build_body(n: Node3D, suit: Color) -> void:
	var cloth := Kit.mat(suit, 0.92, 0.0, "camo")
	var gear := Kit.mat(suit.darkened(0.42), 0.85)
	var black := Kit.mat(Color("1b1e23"), 0.8)
	var strap := Kit.mat(Color("2b2f34"), 0.9)
	var skin := Kit.mat(Color("c48f6c"), 0.65)
	var lip := Kit.mat(Color("8f5a48"), 0.6)
	var glove := Kit.mat(Color("34302b"), 0.75)

	for side in [-1.0, 1.0]:
		var ankle := Vector3(side * 0.155, 0.17, 0.02)
		var knee := Vector3(side * 0.135, 0.53, -0.015)
		var hip := Vector3(side * 0.095, 0.93, 0.01)
		Kit.limb(n, hip, knee, 0.1, 0.074, cloth)
		Kit.limb(n, knee, ankle + Vector3(0, 0.07, 0), 0.075, 0.062, cloth)
		# Sepatu bot.
		var boot := Node3D.new()
		boot.position = Vector3(side * 0.158, 0, 0.02)
		boot.rotation.y = -side * 0.16
		n.add_child(boot)
		_part(boot, [Vector2(-0.19, 0.03), Vector2(-0.185, 0.085), Vector2(-0.13, 0.11), Vector2(-0.06, 0.13), Vector2(-0.055, 0.23), Vector2(0.075, 0.23), Vector2(0.085, 0.03)], 0.125, black, 0.028)
		_part(boot, [Vector2(-0.2, 0.0), Vector2(-0.205, 0.034), Vector2(0.095, 0.034), Vector2(0.09, 0.0)], 0.138, Kit.mat(Color("0c0d0f"), 0.95), 0.008)
		for i in 4:
			_round(boot, Vector3(0.07, 0.008, 0.012), Vector3(0, 0.125 + i * 0.026, -0.062), strap, 0.003)
		# Pelindung lutut.
		Kit.ball(n, knee + Vector3(0, 0, -0.062), 0.062, black, Vector3(1.0, 1.25, 0.55))
		_round(n, Vector3(0.165, 0.022, 0.15), knee + Vector3(0, 0.045, 0), strap, 0.008)
		# Kantong paha.
		_round(n, Vector3(0.06, 0.16, 0.11), Vector3(side * 0.19, 0.72, 0.0), gear, 0.02, Vector3(0, 0, side * 0.1))
	# Sarung pistol kanan.
	_round(n, Vector3(0.055, 0.2, 0.09), Vector3(0.215, 0.78, -0.05), black, 0.022, Vector3(-0.1, 0, 0.1))
	_round(n, Vector3(0.042, 0.08, 0.05), Vector3(0.222, 0.9, -0.03), Kit.mat(Color("3a3f46"), 0.4, 0.7), 0.012, Vector3(-0.35, 0, 0.1))

	# Pinggul, sabuk, badan.
	Kit.node(n, Kit.loft([[0.85, 0.11, 0.085, 0.01], [0.92, 0.172, 0.12, 0.01], [1.0, 0.165, 0.112, 0.0]]), cloth)
	Kit.node(n, Kit.loft([[0.97, 0.173, 0.122, 0.0], [1.035, 0.173, 0.122, 0.0]]), black)
	_round(n, Vector3(0.07, 0.048, 0.022), Vector3(0, 1.002, -0.124), Kit.mat(Color("7d848d"), 0.35, 0.8), 0.006)
	for x in [-0.14, 0.14]:
		_round(n, Vector3(0.075, 0.1, 0.055), Vector3(x, 0.975, -0.115), gear, 0.016, Vector3(0, -x * 2.2, 0))
	Kit.node(n, Kit.loft([[1.0, 0.162, 0.11, 0.0], [1.12, 0.17, 0.118, 0.0], [1.26, 0.2, 0.135, 0.0], [1.39, 0.225, 0.132, 0.0],
		[1.47, 0.215, 0.115, 0.005], [1.53, 0.13, 0.092, 0.01], [1.57, 0.064, 0.064, 0.01]]), cloth)
	# Rompi pelat.
	_part(n, [Vector2(-0.175, 1.09), Vector2(-0.19, 1.24), Vector2(-0.158, 1.43), Vector2(-0.11, 1.43), Vector2(-0.11, 1.09)], 0.31, gear, 0.035)
	_part(n, [Vector2(0.11, 1.09), Vector2(0.11, 1.45), Vector2(0.162, 1.43), Vector2(0.18, 1.22), Vector2(0.165, 1.09)], 0.3, gear, 0.035)
	for side in [-1.0, 1.0]:
		Kit.limb(n, Vector3(side * 0.11, 1.42, -0.13), Vector3(side * 0.12, 1.535, 0.0), 0.026, 0.026, gear)
		Kit.limb(n, Vector3(side * 0.12, 1.535, 0.0), Vector3(side * 0.11, 1.43, 0.13), 0.026, 0.026, gear)
		_round(n, Vector3(0.075, 0.13, 0.24), Vector3(side * 0.175, 1.16, 0.0), gear, 0.025)
	for i in 3:
		var x := -0.095 + i * 0.095
		_round(n, Vector3(0.082, 0.14, 0.055), Vector3(x, 1.135, -0.2), Kit.mat(suit.darkened(0.28), 0.88), 0.016)
		_round(n, Vector3(0.086, 0.04, 0.062), Vector3(x, 1.195, -0.2), gear, 0.012)
		_round(n, Vector3(0.018, 0.05, 0.008), Vector3(x, 1.175, -0.232), strap, 0.003)
	for y in [1.27, 1.305]:
		_round(n, Vector3(0.27, 0.012, 0.012), Vector3(0, y, -0.186), strap, 0.004)
	_round(n, Vector3(0.13, 0.038, 0.01), Vector3(0.02, 1.37, -0.182), Kit.mat(Color("ffae38"), 0.6, 0.0, "", 0.25), 0.004)
	_round(n, Vector3(0.058, 0.11, 0.045), Vector3(-0.12, 1.34, -0.185), black, 0.012)
	Kit.rod(n, 0.005, 0.2, Vector3(-0.135, 1.48, -0.175), black, Vector3(0, 0, 0.12), 6)
	# Ransel.
	_round(n, Vector3(0.28, 0.33, 0.13), Vector3(0, 1.27, 0.235), cloth, 0.05)
	_round(n, Vector3(0.22, 0.14, 0.05), Vector3(0, 1.19, 0.315), gear, 0.022)
	Kit.rod(n, 0.052, 0.3, Vector3(0, 1.46, 0.22), gear, Vector3(0, 0, PI / 2))

	_build_head(n, suit, gear, black, strap, skin, lip)


static func _build_hands(n: Node3D, weapon_id: String, suit: Color, aiming: bool, with_gun: bool) -> void:
	var cloth := Kit.mat(suit, 0.92, 0.0, "camo")
	var black := Kit.mat(Color("1b1e23"), 0.8)
	var glove := Kit.mat(Color("34302b"), 0.75)
	# Senjata dan lengan.
	var pose := gun_pose(weapon_id, aiming)
	if with_gun:
		var piece := MeshInstance3D.new()
		piece.mesh = weapon_mesh(weapon_id)
		piece.transform = pose
		n.add_child(piece)
	var hands := [pose * (GRIPS[weapon_id][0] as Vector3), pose * (GRIPS[weapon_id][1] as Vector3)]
	if weapon_id == "knife":
		hands[1] = Vector3(-0.34, 0.88, -0.06)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var shoulder := Vector3(side * 0.235, 1.445, 0.005)
		var hand: Vector3 = hands[i]
		var elbow := (shoulder + hand) * 0.5 + Vector3(side * 0.13, -0.13, 0.07)
		if weapon_id == "knife" and i == 1:
			elbow = Vector3(-0.32, 1.15, 0.03)
		var wrist := hand.lerp(elbow, 0.2)
		Kit.ball(n, shoulder, 0.078, cloth, Vector3(1.0, 0.95, 1.0))
		Kit.limb(n, shoulder, elbow, 0.068, 0.054, cloth)
		Kit.limb(n, elbow, wrist, 0.06, 0.042, cloth)
		Kit.ball(n, elbow + Vector3(side * 0.02, -0.01, 0.02), 0.058, black, Vector3(1.0, 1.1, 1.0))
		Kit.limb(n, wrist, wrist.lerp(hand, 0.35), 0.047, 0.045, black)
		# Telapak dan jari.
		Kit.ball(n, hand.lerp(wrist, 0.25), 0.047, glove, Vector3(1.0, 1.05, 1.0))
		for f in 4:
			var base := hand + Vector3(side * 0.012, 0.028 - f * 0.022, -0.008)
			Kit.limb(n, base + Vector3(side * 0.026, 0, 0.012), base + Vector3(-side * 0.022, -0.004, -0.028), 0.013, 0.011, glove)
		Kit.limb(n, hand + Vector3(-side * 0.02, 0.035, 0.02), hand + Vector3(-side * 0.035, 0.03, -0.025), 0.016, 0.012, glove)


## Posisi senjata terhadap operator. `aiming` = lurus ke depan, searah peluru.
static func gun_pose(weapon_id: String, aiming: bool) -> Transform3D:
	if aiming and weapon_id != "knife":
		return _aim_pose(weapon_id)
	var yaw := 1.0
	var pitch := -0.2
	var center := Vector3(0.05, 1.19, -0.31)
	if weapon_id == "pistol":
		yaw = 0.25
		pitch = -0.35
		center = Vector3(0.05, 1.19, -0.4)
	elif weapon_id == "knife":
		yaw = 0.15
		pitch = 0.5
		center = Vector3(0.3, 1.05, -0.3)
	return Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0)), center)


## Badan tanpa lengan dan senjata: dipanggang sekali per warna.
static func body_mesh(suit: Color) -> ArrayMesh:
	var key := "body|%s" % suit.to_html()
	if not _baked.has(key):
		var n := Node3D.new()
		Kit.coarse = true
		_build_body(n, suit)
		_baked[key] = Kit.bake(n)
		Kit.coarse = false
		n.free()
	return _baked[key]


## Lengan yang memegang senjata (tanpa senjatanya); ringan, jadi ganti senjata tidak tersendat.
static func arms_mesh(weapon_id: String, suit: Color) -> ArrayMesh:
	var key := "arms|%s|%s" % [weapon_id, suit.to_html()]
	if not _baked.has(key):
		var n := Node3D.new()
		Kit.coarse = true
		_build_hands(n, weapon_id, suit, true, false)
		_baked[key] = Kit.bake(n)
		Kit.coarse = false
		n.free()
	return _baked[key]


static func _aim_pose(weapon_id: String) -> Transform3D:
	var center := Vector3(0.11, 1.27, -0.42)
	if weapon_id == "pistol":
		center = Vector3(0.05, 1.3, -0.48)
	elif weapon_id == "minigun":
		center = Vector3(0.16, 1.12, -0.42)
	return Transform3D(Basis.from_euler(Vector3(0.0, 0.04, 0.0)), center)


static var _muzzles := {}


## Ujung laras dalam ruang lokal operator (pose membidik).
static func muzzle_local(weapon_id: String) -> Vector3:
	if _muzzles.has(weapon_id):
		return _muzzles[weapon_id]
	var out := Vector3(0.1, 1.2, -0.7)
	if weapon_id != "knife":
		var box := weapon_mesh(weapon_id).get_aabb()
		var height := 0.0 if weapon_id == "minigun" else 0.025
		out = _aim_pose(weapon_id) * Vector3(0, height, box.position.z)
	_muzzles[weapon_id] = out
	return out


static func _build_head(n: Node3D, suit: Color, gear: Material, black: Material, strap: Material, skin: Material, lip: Material) -> void:
	Kit.limb(n, Vector3(0, 1.53, 0.012), Vector3(0, 1.63, 0.0), 0.058, 0.052, skin)
	# Kepala: dagu, rahang, pipi, dahi.
	Kit.node(n, Kit.loft([[1.595, 0.038, 0.04, -0.03], [1.62, 0.072, 0.082, -0.014], [1.66, 0.092, 0.101, -0.002], [1.71, 0.103, 0.11, 0.004],
		[1.76, 0.104, 0.112, 0.006], [1.8, 0.098, 0.106, 0.008], [1.84, 0.068, 0.078, 0.008], [1.855, 0.02, 0.022, 0.008]]), skin)
	Kit.limb(n, Vector3(0, 1.725, -0.106), Vector3(0, 1.685, -0.122), 0.011, 0.017, skin)
	Kit.limb(n, Vector3(-0.026, 1.645, -0.099), Vector3(0.026, 1.645, -0.099), 0.007, 0.007, lip)
	for side in [-1.0, 1.0]:
		Kit.ball(n, Vector3(side * 0.04, 1.72, -0.099), 0.015, Kit.mat(Color("e8e4dc"), 0.3), Vector3(1.2, 0.7, 0.6))
		Kit.ball(n, Vector3(side * 0.04, 1.72, -0.108), 0.007, Kit.mat(Color("2d1d12"), 0.2))
		Kit.limb(n, Vector3(side * 0.018, 1.743, -0.109), Vector3(side * 0.065, 1.746, -0.097), 0.007, 0.005, Kit.mat(Color("35241a"), 0.9))
		Kit.ball(n, Vector3(side * 0.106, 1.705, 0.012), 0.027, skin, Vector3(0.45, 1.1, 0.75))
		# Pelindung telinga dan tali dagu.
		Kit.ball(n, Vector3(side * 0.118, 1.715, 0.015), 0.048, black, Vector3(0.55, 1.15, 0.9))
		Kit.limb(n, Vector3(side * 0.11, 1.75, -0.02), Vector3(side * 0.045, 1.61, -0.075), 0.007, 0.007, strap)
	# Helm.
	var shell := Kit.mat(suit.darkened(0.3), 0.6, 0.15)
	Kit.node(n, Kit.loft([[1.768, 0.126, 0.14, 0.012], [1.8, 0.129, 0.143, 0.012], [1.85, 0.116, 0.13, 0.012], [1.89, 0.082, 0.095, 0.012], [1.91, 0.03, 0.035, 0.012]], 24), shell)
	Kit.node(n, Kit.loft([[1.762, 0.132, 0.146, 0.012], [1.778, 0.131, 0.145, 0.012]], 24), black)
	_round(n, Vector3(0.05, 0.045, 0.025), Vector3(0, 1.815, -0.135), black, 0.008, Vector3(0.3, 0, 0))
	for side in [-1.0, 1.0]:
		_round(n, Vector3(0.016, 0.026, 0.12), Vector3(side * 0.128, 1.8, 0.0), black, 0.006)
	# Kacamata pelindung di dahi helm.
	_round(n, Vector3(0.175, 0.038, 0.025), Vector3(0, 1.812, -0.128), Kit.mat(Color("ff9a2a"), 0.08, 0.85, "", 0.15), 0.014, Vector3(0.35, 0, 0))


static func target() -> Node3D:
	var n := Node3D.new()
	Build.cyl(n, 0.05, 0.8, Vector3(0, 0.4, 0), Color("555a60"))
	_box(n, Vector3(0.66, 0.9, 0.08), Vector3(0, 1.2, 0), Color("e5e7e8"))
	_box(n, Vector3(0.3, 0.3, 0.08), Vector3(0, 1.82, 0), Color("e5e7e8"))
	Build.cyl(n, 0.2, 0.1, Vector3(0, 1.2, 0), Color("d93636"), Vector3(PI / 2, 0, 0))
	Build.cyl(n, 0.08, 0.11, Vector3(0, 1.2, 0), Color("e5e7e8"), Vector3(PI / 2, 0, 0))
	return n


static func trophy() -> Node3D:
	var n := Node3D.new()
	var gold := Kit.mat(Color("d8a03a"), 0.22, 0.92)
	var base := Kit.mat(Color("23282f"), 0.4, 0.6)
	Kit.node(n, Kit.rbox(Vector3(0.46, 0.14, 0.46), 0.03), base, Vector3(0, 0.07, 0))
	Kit.node(n, Kit.rbox(Vector3(0.24, 0.05, 0.012), 0.004), gold, Vector3(0, 0.07, 0.236))
	Kit.node(n, Kit.loft([[0.14, 0.17, 0.17, 0.0], [0.18, 0.14, 0.14, 0.0], [0.23, 0.05, 0.05, 0.0], [0.3, 0.035, 0.035, 0.0], [0.34, 0.075, 0.075, 0.0],
		[0.38, 0.045, 0.045, 0.0], [0.43, 0.12, 0.12, 0.0], [0.52, 0.2, 0.2, 0.0], [0.66, 0.235, 0.235, 0.0], [0.82, 0.27, 0.27, 0.0], [0.85, 0.285, 0.285, 0.0]], 32), gold)
	Kit.rod(n, 0.255, 0.006, Vector3(0, 0.853, 0), Kit.mat(Color("5a4014"), 0.5, 0.8), Vector3.ZERO, 32)
	for side in [-1.0, 1.0]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.105
		ring.outer_radius = 0.135
		Kit.node(n, ring, gold, Vector3(side * 0.27, 0.66, 0), Vector3(PI / 2, 0, 0))
	return n
