extends RefCounted
## Jalur peluru pengejar dari penembak ke iblis. Bila garis lurusnya terhalang, peluru memutar lewat
## celah yang bisa dilalui; tidak pernah menembus tembok atau gerbang.
## Dipakai auto aim (semua perangkat) dan perhitungan tembakan (host/solo).

const CORNERS := 6             # belokan paling banyak
const STRIDE := 6              # langkah saat mencari titik terjauh yang masih terlihat
const RETRY := 500             # milidetik sebelum mencoba lagi iblis yang tidak terjangkau

var game
var _known := {}               # Vector2i(penembak, eid) -> [asal, titik belok, sasaran]
var _failed := {}              # Vector2i(penembak, eid) -> waktu gagal


func clear() -> void:
	_known.clear()
	_failed.clear()


## Titik incar: tengah badan.
static func spot(e) -> Vector3:
	return e.torso.global_position + Vector3(0, 0.15, 0)


## Iblis yang belum keluar gerbang kebal, jadi tidak pernah dikejar.
func in_gate(at: Vector3) -> bool:
	for gate in game.arena.gates:
		var local: Vector3 = gate.to_local(at)
		if local.z < 0.1 and absf(local.x) < gate.HALF + 0.5 and local.z > -gate.DEPTH - 1.0:
			return true
	return false


func open(from: Vector3, to: Vector3) -> bool:
	return game._ray(from, to, Build.WORLD | Build.GATEBLOCK).is_empty()


## Titik-titik yang dilewati peluru, berakhir di badan iblis. Satu titik = garis lurus bersih.
## Kosong bila iblis tidak ada, masih di gerbang, atau jalurnya lebih panjang dari `reach`.
func route(shooter: int, from: Vector3, eid: int, reach: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	if not game.enemies.has(eid) or not is_instance_valid(game.enemies[eid]):
		return out
	var e = game.enemies[eid]
	var goal := spot(e)
	if from.distance_to(goal) > reach or in_gate(e.global_position):
		return out
	if open(from, goal):
		out.append(goal)
		return out
	var key := Vector2i(shooter, eid)
	var now := Time.get_ticks_msec()
	if _known.has(key):
		var corners: PackedVector3Array = _known[key][1]
		# Jalur lama dipakai lagi hanya bila keduanya belum banyak bergeser dan ujungnya masih bersih.
		if _known[key][0].distance_squared_to(from) < 2.0 and _known[key][2].distance_squared_to(goal) < 2.0 and open(from, corners[0]) and open(corners[-1], goal):
			out = corners.duplicate()
			out.append(goal)
			return out if length(from, out) <= reach else PackedVector3Array()
	if now - int(_failed.get(key, -RETRY)) < RETRY:
		return out
	out = _around(from, goal)
	if _known.size() + _failed.size() > 400:
		clear()
	_known.erase(key)
	if out.size() < 2:
		_failed[key] = now
		return PackedVector3Array()
	_known[key] = [from, out.slice(0, -1), goal]
	return out if length(from, out) <= reach else PackedVector3Array()


static func length(from: Vector3, points: PackedVector3Array) -> float:
	var total := 0.0
	for p in points:
		total += from.distance_to(p)
		from = p
	return total


## Jalur jalan kaki yang dirapikan: hanya titik belok yang benar-benar perlu.
func _around(from: Vector3, goal: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	var steps: PackedVector3Array = game.arena.find_path(from, goal)
	var last := steps.size() - 1
	if last < 1:
		return out
	for i in last:
		steps[i].y = from.y
	steps[last] = goal
	var here := from
	var at := -1
	while at < last:
		var far := at + 1
		var j := last
		while j > far:
			if open(here, steps[j]):
				far = j
				break
			j -= STRIDE
		if far == at + 1 and not open(here, steps[far]):
			return PackedVector3Array()
		while far < last and open(here, steps[far + 1]):
			far += 1
		out.append(steps[far])
		if out.size() > CORNERS + 1:
			return PackedVector3Array()
		here = steps[far]
		at = far
	return out
