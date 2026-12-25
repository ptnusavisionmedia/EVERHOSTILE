class_name SkillModels
extends RefCounted
## Benda yang muncul saat skill senjata tahap 4 keluar. Bahannya sama dengan senjatanya.
## Roket dan tengkorak menghadap -Z; tentakel tegak dari tanah ke +Y.

const Kit := preload("res://scripts/ui/model_kit.gd")
const S := preload("res://scripts/ui/sea_weapons.gd")
const TENTACLE := 3.4      # tinggi tentakel (m), sama dengan HEIGHT di tentacle.gdshader
const FRONT := Vector3(PI / 2, 0, 0)


static func rocket() -> ArrayMesh:
	var n := Node3D.new()
	var body := S._m("8f967c", 0.45, S.CLEAN)
	var dark := S._m("2f3338", 0.5, S.CLEAN)
	var steel := S._m("aeb4bb", 0.25, S.CLEAN)
	var band := S._m("d9a01e", 0.5)
	# Hidung lancip, badan, pinggang, dan corong pendorong.
	S._turned(n, 0.36, 0.0, [[0.0, 0.03], [0.05, 0.052], [0.08, 0.046], [0.1, 0.064], [0.5, 0.064], [0.52, 0.07], [0.6, 0.066], [0.68, 0.046], [0.74, 0.02], [0.76, 0.004]], body, 14)
	S._hoop(n, Vector3(0, 0, -0.12), 0.066, 0.006, band, FRONT, 14)
	S._hoop(n, Vector3(0, 0, -0.17), 0.068, 0.006, dark, FRONT, 14)
	S._hoop(n, Vector3(0, 0, 0.34), 0.046, 0.009, dark, FRONT, 12)
	S._spike(n, Vector3(0, 0, -0.38), Vector3(0, 0, -0.45), 0.012, steel, 6)
	for i in 4:
		var fin := Node3D.new()
		fin.rotation.z = PI / 4 + i * PI / 2
		n.add_child(fin)
		Kit.node(fin, Kit.profile([Vector2(0.36, 0.05), Vector2(0.38, 0.16), Vector2(0.29, 0.16), Vector2(0.17, 0.05)], 0.012, 0.003), dark)
		Kit.node(fin, Kit.profile([Vector2(-0.02, 0.055), Vector2(0.0, 0.1), Vector2(-0.04, 0.1), Vector2(-0.09, 0.055)], 0.009, 0.002), dark)
	# Api pendorong: selubung jingga dengan inti kuning.
	S._spike(n, Vector3(0, 0, 0.35), Vector3(0, 0, 0.92), 0.05, S._m("ff5a10", 0.1, S.TINTED, 1.0), 8)
	S._spike(n, Vector3(0, 0, 0.35), Vector3(0, 0, 0.66), 0.03, S._m("ffe08a", 0.1, S.TINTED, 1.0), 8)
	return _done(n)


## Peluncur enam tabung yang keluar di bahu operator.
static func pod() -> ArrayMesh:
	var n := Node3D.new()
	var shell := S._m("5d6650", 0.55, S.CLEAN)
	var dark := S._m("2b2e33", 0.5, S.CLEAN)
	var steel := S._m("9ba1a8", 0.3, S.CLEAN)
	Kit.node(n, Kit.rbox(Vector3(0.5, 0.34, 0.6), 0.03), shell)
	for z in [-0.2, 0.2]:
		Kit.node(n, Kit.rbox(Vector3(0.53, 0.37, 0.05), 0.02), dark, Vector3(0, 0, z))
	for x in 3:
		for y in 2:
			var at := Vector3((x - 1) * 0.152, (y - 0.5) * 0.152, -0.31)
			S._hoop(n, at, 0.062, 0.009, steel, FRONT, 12)
			Kit.rod(n, 0.055, 0.012, at, S._m("08080a", 0.95), FRONT, 12)
			S._spike(n, at + Vector3(0, 0, 0.0), at + Vector3(0, 0, -0.06), 0.034, S._m("b5642a", 0.5), 8)
	# Lengan engsel ke ransel dan garis bahaya kuning.
	for side in [-1.0, 1.0]:
		Kit.node(n, Kit.rbox(Vector3(0.045, 0.3, 0.09), 0.015), dark, Vector3(side * 0.16, -0.28, 0.12), Vector3(0.35, 0, 0))
		Kit.rod(n, 0.034, 0.05, Vector3(side * 0.16, -0.17, 0.1), steel, Vector3(0, 0, PI / 2), 10)
		Kit.node(n, Kit.rbox(Vector3(0.006, 0.05, 0.3), 0.002), S._m("d9a01e", 0.5), Vector3(side * 0.253, 0.08, 0.0))
	return _done(n)


## Tengkorak arwah: sama dengan tengkorak di lentera Meriam Arwah.
static func skull() -> ArrayMesh:
	var n := Node3D.new()
	var bone := S._m("e2d8c0", 0.55)
	var black := S._m("08070b", 0.95)
	var ghost := S._m("58ffb0", 0.1, S.TINTED, 1.0)
	var soul := S._m("a24dff", 0.1, S.TINTED, 1.0)
	# Wajahnya menengadah supaya terlihat dari kamera atas.
	var h := Node3D.new()
	h.rotation.x = 0.95
	n.add_child(h)
	Kit.ball(h, Vector3(0, 0.03, 0.03), 0.17, bone, Vector3(0.86, 0.95, 1.08))
	Kit.node(h, Kit.rbox(Vector3(0.19, 0.12, 0.13), 0.035), bone, Vector3(0, -0.07, -0.09))
	for side in [-1.0, 1.0]:
		Kit.ball(h, Vector3(side * 0.092, -0.035, -0.095), 0.04, bone, Vector3(0.8, 0.7, 1.1))
		Kit.ball(h, Vector3(side * 0.062, 0.02, -0.128), 0.044, black, Vector3(1.0, 0.9, 0.7))
		Kit.ball(h, Vector3(side * 0.062, 0.02, -0.15), 0.025, ghost)
		# Tulang alis dan rahang bawah.
		Kit.node(h, Kit.sweep([Vector3(side * 0.012, 0.055, -0.152), Vector3(side * 0.07, 0.074, -0.142), Vector3(side * 0.12, 0.045, -0.1)], [0.012, 0.016, 0.011], 6), bone)
		Kit.node(h, Kit.sweep([Vector3(side * 0.105, -0.05, 0.0), Vector3(side * 0.09, -0.15, -0.03), Vector3(side * 0.045, -0.185, -0.125), Vector3(0, -0.188, -0.145)], [0.016, 0.02, 0.02, 0.02], 6), bone)
	Kit.node(h, Kit.sweep([Vector3(0, -0.012, -0.156), Vector3(0, -0.05, -0.15)], [0.006, 0.02], 5), black)
	for i in 6:
		Kit.node(h, Kit.rbox(Vector3(0.018, 0.034, 0.014), 0.004), bone, Vector3((i - 2.5) * 0.024, -0.138, -0.148))
		Kit.node(h, Kit.rbox(Vector3(0.016, 0.026, 0.012), 0.004), bone, Vector3((i - 2.5) * 0.021, -0.166, -0.146))
	# Retakan di tempurung.
	var crack := [Vector3(0.03, 0.165, -0.06), Vector3(0.055, 0.19, 0.0), Vector3(0.03, 0.193, 0.05), Vector3(0.06, 0.17, 0.11)]
	Kit.node(h, Kit.sweep(crack, [0.002, 0.007, 0.006, 0.002], 4), black)
	# Ekor api arwah.
	for i in 5:
		var a := TAU * i / 5.0
		var d := Vector3(cos(a), sin(a), 0) * 0.09
		var long := 0.62 if i % 2 == 0 else 0.45
		Kit.node(n, Kit.sweep([d + Vector3(0, 0.02, 0.1), d * 1.3 + Vector3(0, 0.03, 0.1 + long * 0.45), d * 0.35 + Vector3(0, 0.05, 0.1 + long)], [0.062, 0.045, 0.001], 6), soul if i % 2 == 0 else ghost)
	return _done(n)


## Tentakel tegak dengan dua baris pengisap menghadap -Z dan ujung melingkar.
static func tentacle() -> ArrayMesh:
	var n := Node3D.new()
	var skin := S._m("4b5f8c", 0.32)
	var under := S._m("8d7391", 0.45)
	var path: Array = []
	var width: Array = []
	var steps := 22
	for i in steps:
		var t := float(i) / (steps - 1)
		path.append(Vector3(sin(t * 5.0) * 0.05, t * TENTACLE, 0))
		width.append(lerpf(0.36, 0.04, pow(t, 0.8)))
	Kit.node(n, Kit.sweep(path, width, 10), skin)
	Kit.node(n, Kit.sweep(path.map(func(p: Vector3): return p + Vector3(0, 0, -0.05 * (1.0 - p.y / TENTACLE))), width.map(func(w: float): return w * 0.86), 8), under)
	for i in 15:
		var t := 0.05 + i * 0.06
		var r := lerpf(0.36, 0.04, pow(t, 0.8))
		for side in [-1.0, 1.0]:
			var at := Vector3(sin(t * 5.0) * 0.05 + side * r * 0.42, t * TENTACLE, -r * 0.92 - 0.02)
			S._hoop(n, at, r * 0.26, r * 0.1, S._m("c9b8ae", 0.5), Vector3(PI / 2, 0, 0), 8)
	for i in 7:
		# Bintik bercahaya di punggung.
		var t := 0.1 + i * 0.11
		Kit.ball(n, Vector3(sin(t * 5.0) * 0.05, t * TENTACLE, lerpf(0.36, 0.04, pow(t, 0.8)) * 0.93), 0.045 * (1.15 - t), S._m("2ad4ff", 0.1, S.TINTED, 1.0))
	return _done(n)


static func _done(n: Node3D) -> ArrayMesh:
	var mesh := S._bake(n)
	n.free()
	return mesh
