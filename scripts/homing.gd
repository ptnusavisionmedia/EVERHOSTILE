extends RefCounted
## Aturan peluru pengejar yang dipakai bersama oleh pemilih sasaran (semua perangkat) dan
## perhitungan tembakan (host/solo): zombie harus terlihat, sudah keluar gerbang, dan ada di
## depan pemain. Peluru tidak pernah berputar balik atau memutari bangunan.

const RANGE := 38.0            # meter; lebih jauh dari ini peluru terbang lurus
const FRONT := 0.45            # cos sudut mendatar dari arah hadap: sekitar 63 derajat tiap sisi

var game


## Titik incar: tengah badan.
static func spot(e) -> Vector3:
	return e.torso.global_position + Vector3(0, 0.15, 0)


## Zombie yang belum keluar gerbang kebal, jadi tidak pernah dikejar.
func in_gate(at: Vector3) -> bool:
	for gate in game.arena.gates:
		var local: Vector3 = gate.to_local(at)
		if local.z < 0.1 and absf(local.x) < gate.HALF + 0.5 and local.z > -gate.DEPTH - 1.0:
			return true
	return false


func open(from: Vector3, to: Vector3) -> bool:
	return game._ray(from, to, Build.WORLD | Build.GATEBLOCK).is_empty()


## Cos sudut mendatar antara arah hadap dan titik itu.
static func ahead(face: Vector3, to: Vector3) -> float:
	var a := Vector2(face.x, face.z)
	var b := Vector2(to.x, to.z)
	return a.dot(b) / maxf(0.0001, a.length() * b.length())


## Badan zombie bila peluru dari `from` yang menghadap `face` boleh mengejarnya, atau Vector3.INF.
func aim(from: Vector3, face: Vector3, eid: int, reach: float) -> Vector3:
	if not game.enemies.has(eid) or not is_instance_valid(game.enemies[eid]):
		return Vector3.INF
	var e = game.enemies[eid]
	var goal := spot(e)
	if from.distance_to(goal) > minf(reach, RANGE) or ahead(face, goal - from) < FRONT or in_gate(e.global_position) or not open(from, goal):
		return Vector3.INF
	return goal
