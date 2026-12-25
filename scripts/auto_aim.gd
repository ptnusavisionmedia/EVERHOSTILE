extends RefCounted
## Memilih iblis yang ditembak bila auto aim menyala. Berjalan di perangkat pemain
## sendiri (solo, host, client) dan hanya memakai posisi iblis yang sudah ada di sana.
## Jangkauannya sejauh senjatanya, juga ke iblis di luar layar dan di balik tembok yang bisa diputari.

const CLOSE := 3.5             # di dalam jarak ini iblis dianggap bahaya langsung
const NEAR := 7.0              # jarak pisau mulai menghadap iblis
const EVERY := 0.1             # detik antar pemilihan ulang
const TURN := 18.0             # radian per detik
const READY := 0.16            # selisih sudut yang sudah boleh mengayun pisau
const READY_GUN := 0.6         # peluru berbelok sendiri, jadi boleh menembak sambil berputar
const TRIES := 40              # garis pandang yang diperiksa paling banyak
const LINEUP := 5              # calon yang dibandingkan barisannya
const DETOURS := 3             # iblis terhalang yang dicarikan jalan memutar
const DETOUR_COST := 4.0       # yang terlihat langsung didahulukan

var game
var target := 0                # eid sasaran, 0 = tidak ada
var _wait := 0.0
var _corner := Vector3.ZERO     # belokan pertama bila sasaran terhalang tembok


func reset() -> void:
	target = 0
	_wait = 0.0
	_corner = Vector3.ZERO


## Memutar pemain ke sasaran. Hasil: true bila boleh menembak sekarang.
func track(p, weapon: String, delta: float) -> bool:
	_wait -= delta
	if _wait <= 0.0 or not _alive(target):
		_wait = EVERY
		target = choose(p, weapon)
	if target == 0:
		return false
	var e = game.enemies[target]
	var to: Vector3 = e.global_position - p.global_position
	var face: Vector3 = to if _corner == Vector3.ZERO else _corner - p.global_position
	var want := TopDown.yaw_of(face.x, face.z)
	p.yaw = rotate_toward(p.yaw, want, TURN * delta)
	var melee := Cfg.kind(weapon) == "knife"
	if absf(angle_difference(p.yaw, want)) > (READY if melee else READY_GUN):
		return false
	# Pisau hanya diayunkan bila kena.
	return not melee or Vector2(to.x, to.z).length() <= _melee_reach(weapon, e)


func _alive(eid: int) -> bool:
	return eid != 0 and game.enemies.has(eid) and is_instance_valid(game.enemies[eid])


func _melee_reach(weapon: String, e) -> float:
	return Cfg.WEAPONS[weapon]["range"] + Cfg.ENEMIES[e.type]["radius"] - 0.05


## Iblis terbaik untuk ditembak, atau 0. Nilai kecil lebih penting:
## yang dekat dan yang sedang menyerang didahulukan, lalu yang berbaris agar peluru tembus.
func choose(p, weapon: String) -> int:
	var here: Vector3 = p.global_position
	var melee := Cfg.kind(weapon) == "knife"
	var reach: float = NEAR if melee else float(Cfg.WEAPONS[weapon]["range"])
	_corner = Vector3.ZERO
	var list: Array = []
	var spots: Array = []          # semua iblis dalam jangkauan, untuk menilai barisan
	for eid in game.enemies:
		var e = game.enemies[eid]
		var to: Vector3 = e.global_position - here
		var d := Vector2(to.x, to.z).length()
		if d > reach or game.homing.in_gate(e.global_position):
			continue
		if not melee:
			spots.append([eid, Vector2(to.x, to.z)])
		# Waktu sampai ke pemain lebih berarti daripada jarak: Hellhound didahulukan dari Imp.
		var score: float = d * lerpf(1.0, 2.4 / float(Cfg.ENEMIES[e.type]["speed"]), 0.5)
		if d < CLOSE:
			score -= (CLOSE - d) * 2.0 + 3.0
		if e.anim == 1 and d < CLOSE + 1.0:
			score -= 2.5
		if eid == target:
			score -= 1.2           # tidak berpindah-pindah tanpa alasan
		list.append([score, eid, to, d])
	list.sort_custom(func(a, b): return a[0] < b[0])
	var eye := here + Vector3(0, 1.1, 0)
	var best := 0
	var best_score := INF
	var seen := 0
	var hidden: Array = []
	for i in mini(list.size(), TRIES):
		var row: Array = list[i]
		if row[0] - 3.0 > best_score:
			break
		var e = game.enemies[row[1]]
		if not game._ray(eye, e.global_position + Vector3(0, 1.1, 0), Build.WORLD | Build.GATEBLOCK).is_empty():
			if not melee and hidden.size() < DETOURS:
				hidden.append(row)
			continue
		var score: float = row[0]
		if not melee:
			score -= _row_bonus(row, spots)
		if score < best_score:
			best_score = score
			best = row[1]
		seen += 1
		if seen >= LINEUP:
			break
	# Terhalang tembok: dikejar lewat jalan memutar bila tidak ada yang lebih baik.
	for row in hidden:
		if row[0] + DETOUR_COST >= best_score:
			break
		var way: PackedVector3Array = game.homing.route(game.my_id, eye, row[1], reach)
		if way.is_empty():
			continue
		var score: float = row[0] + DETOUR_COST + game.homing.length(eye, way) - row[3]
		if score < best_score:
			best_score = score
			best = row[1]
			_corner = way[0] if way.size() > 1 else Vector3.ZERO
	return best


## Peluru menembus, jadi arah yang berisi banyak iblis lebih menguntungkan (paling banyak 3).
func _row_bonus(row: Array, spots: Array) -> float:
	var way := Vector2(row[2].x, row[2].z) / maxf(0.01, row[3])
	var count := 0
	for other in spots:
		var to: Vector2 = other[1]
		if other[0] != row[1] and to.dot(way) > 0.5 and absf(to.cross(way)) < 0.7:
			count += 1
			if count >= 5:
				break
	return count * 0.6
