class_name Models3D
extends RefCounted
## Model senjata dan prajurit. Dibuat di Blender: tools/blender/.

const Kit := preload("res://scripts/ui/model_kit.gd")



static var _baked := {}

## Perkiraan titik genggam kanan dan kiri tiap kelas (ruang senjata). Letak persisnya dicari
## dari bentuk modelnya oleh hold_of(), jadi senjata baru tidak perlu diatur sendiri.
const GRIPS := {
	"pistol": [Vector3(0.0, -0.11, 0.15), Vector3(-0.012, -0.145, 0.135)],
	"rifle": [Vector3(0.0, -0.12, 0.175), Vector3(0.0, -0.055, -0.36)],
	"shotgun": [Vector3(0.0, -0.1, 0.2), Vector3(0.0, -0.075, -0.38)],
	"minigun": [Vector3(0.0, -0.12, 0.3), Vector3(0.0, 0.135, -0.02)],
}


## Laras mengarah ke -Z, titik pusat di tengah senjata.
static func weapon(id: String) -> Node3D:
	var out := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = weapon_mesh(id)
	out.add_child(mi)
	return out


## Model rinci untuk lobby. Dibuat di Blender lewat tools/blender/build_weapons.py.
static func weapon_mesh(id: String) -> ArrayMesh:
	return _load_weapon(id, SeaWeapons.lobby_material())


## Model ringan untuk arena, bentuk dan warnanya sama.
static func weapon_arena_mesh(id: String) -> ArrayMesh:
	return _load_weapon(id + "_arena", SeaWeapons.arena_material())


static func _load_weapon(file: String, material: Material) -> ArrayMesh:
	if not _baked.has(file):
		var mesh: ArrayMesh = load("res://assets/weapons/%s.res" % file)
		mesh.surface_set_material(0, material)
		_baked[file] = mesh
	return _baked[file]


## Prajurit (tools/blender/soldier.py): "soldier" rinci, "soldier_arena" ringan, "soldier_hands" lengan saja.
static func soldier_mesh(file: String) -> ArrayMesh:
	if not _baked.has(file):
		_baked[file] = load("res://assets/soldier/%s.res" % file)
	return _baked[file]


static var _holds := {}


## Tempat menggenggam satu senjata, diukur dengan sinar pada model ringannya:
## right, left = pusat gagang; lean = miring gagang kanan; thick = setengah lebar pegangan kiri;
## size = ukuran senjata di tangan supaya kedua pegangan terjangkau lengan.
static func hold_of(id: String) -> Dictionary:
	if _holds.has(id):
		return _holds[id]
	var kind := Cfg.kind(id)
	var guess: Array = GRIPS[kind]
	var shape := weapon_arena_mesh(id).generate_triangle_mesh()
	var out := {"right": guess[0], "left": guess[1], "lean": 0.0, "thick": 0.028, "size": 0.8}
	# Gagang kanan: irisan di beberapa ketinggian, dari sisi belakang.
	var cuts: Array = []
	for i in 7:
		var y: float = guess[0].y + 0.03 - i * 0.012
		var back := _probe(shape, Vector3(0.002, y, guess[0].z + 0.12), Vector3.FORWARD, 0.22)
		if back == Vector3.INF:
			continue
		var front := _probe(shape, back + Vector3(0, 0, -0.012), Vector3.FORWARD, 0.12)
		var deep := clampf(back.z - front.z, 0.035, 0.085) if front != Vector3.INF else 0.05
		cuts.append(Vector2(back.z - deep * 0.5, y))
	if cuts.size() >= 3:
		var line: Array = cuts.map(func(c): return c.x)
		line.sort()
		var middle: float = line[line.size() / 2]
		# Bagian yang jauh dari garis tengah adalah hiasan, bukan gagang.
		cuts = cuts.filter(func(c): return absf(c.x - middle) < 0.03)
		var mean := Vector2.ZERO
		for c in cuts:
			mean += c / cuts.size()
		out["right"] = Vector3(0, guess[0].y, clampf(mean.x, guess[0].z - 0.05, guess[0].z + 0.05))
		if cuts.size() >= 3:
			out["lean"] = clampf(atan2(cuts[-1].x - cuts[0].x, cuts[0].y - cuts[-1].y), -0.1, 0.4)
	match kind:
		"minigun":
			# Gagang atas: di antara sisi bawah dan sisi atasnya.
			var spots: Array = []
			for i in 9:
				var z := 0.06 - i * 0.02
				var top := _probe(shape, Vector3(0.002, 0.30, z), Vector3.DOWN, 0.16)
				if top != Vector3.INF:
					spots.append(top)
			if not spots.is_empty():
				spots.sort_custom(func(a, b): return a.y > b.y)
				var level: float = spots[mini(2, spots.size() - 1)].y
				spots = spots.filter(func(s): return absf(s.y - level) < 0.012)
				var at := Vector3.ZERO
				for s in spots:
					at += s / spots.size()
				out["left"] = at - Vector3(0.002, 0.018, 0)
				out["thick"] = 0.018
		"shotgun", "rifle":
			# Pegangan depan: bagian bawah yang rata selebar telapak di sekitar perkiraan.
			var best := INF
			for i in 11:
				var z := -0.30 - i * 0.015
				var low := INF
				var high := -INF
				for step in [-0.03, 0.0, 0.03]:
					var hit := _probe(shape, Vector3(0.002, -0.118, z + step), Vector3.UP, 0.12)
					low = minf(low, hit.y if hit != Vector3.INF else -0.118)
					high = maxf(high, hit.y if hit != Vector3.INF else 0.05)
				var cost := (high - low) * 4.0 + absf(z + 0.36) + absf(low + 0.06)
				if cost < best:
					best = cost
					out["left"] = Vector3(0, high, z)
			var side := _probe(shape, Vector3(-0.09, out["left"].y + 0.022, out["left"].z), Vector3.RIGHT, 0.09)
			if side != Vector3.INF:
				out["thick"] = clampf(-side.x, 0.014, 0.045)
			out["size"] = clampf(0.405 / (out["right"].z - out["left"].z), 0.66, 0.9)
	_holds[id] = out
	return out


## Titik pertama yang kena sinar, atau INF bila lebih jauh dari `reach`.
static func _probe(shape: TriangleMesh, from: Vector3, way: Vector3, reach: float) -> Vector3:
	var hit := shape.intersect_ray(from, way)
	return hit["position"] if not hit.is_empty() and from.distance_to(hit["position"]) <= reach else Vector3.INF


static var _muzzles := {}


## Ujung laras dalam ruang lokal prajurit (pose membidik).
static func muzzle_local(weapon_id: String) -> Vector3:
	if _muzzles.has(weapon_id):
		return _muzzles[weapon_id]
	var out := SoldierRig.pose_of(SoldierRig.AIM, Cfg.kind(weapon_id)) * (muzzle_tip(weapon_id) * float(hold_of(weapon_id)["size"]))
	_muzzles[weapon_id] = out
	return out


## Ujung laras dalam ruang senjata itu sendiri.
static func muzzle_tip(weapon_id: String) -> Vector3:
	var height: float = {"pistol": 0.062, "shotgun": 0.03, "rifle": 0.02}.get(Cfg.kind(weapon_id), 0.0)
	return Vector3(0, height, weapon_arena_mesh(weapon_id).get_aabb().position.z)
