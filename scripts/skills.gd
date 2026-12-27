extends Node3D
## Skill senjata tahap 4: Hujan Roket, Amukan Kraken, Kebangkitan Raja Kubur, Tatapan Gerhana.
## Host memilih sasaran dan memberi damage. Semua pemain memutar kejadian yang sama
## dari satu pesan: jadwalnya tetap, jadi ledakan di client jatuh bersamaan dengan di host.

const SeaWeapons := preload("res://scripts/ui/sea_weapons.gd")
const SkillRules := Cfg.SKILLS

const MAX_CASTS := 10
const ROCKET_FIRST := 0.32     # peluncur keluar dulu, baru roket pertama
const ROCKET_GAP := 0.12
const ROCKET_FLIGHT := 0.6
const KRAKEN_GRIP := [0.35, 2.75]
const KRAKEN_TICK := 0.4
const KRAKEN_SLAM := 2.95
const KRAKEN_END := 3.75
const GRAVE_GRIP := [0.45, 2.7]     # tangan mencengkeram, lalu raja menebas dua kali
const GRAVE_TICK := 0.45
const GRAVE_KING := 0.85
const GRAVE_REAP := [1.9, 2.6]
const GRAVE_END := 3.7
const HAND_PALM := 1.05        # sama dengan PALM di shaders/grave.gdshader
const ECLIPSE_BEAM := [0.75, 2.9]   # sinar menyapu dari tepi segel ke tengah
const ECLIPSE_TICK := 0.14
const ECLIPSE_FALL := 3.0           # matahari jatuh
const ECLIPSE_NOVA := 3.35
const ECLIPSE_END := 3.9
const BEAM_REACH := 1.35            # jarak kena dari titik jatuh sinar
const SUN_HIGH := 3.1
const SUN_SIZE := 0.62
const RING := 0.78             # letak tentakel dibanding radius

var game
var used := {}                 # nama skill -> berapa kali keluar (untuk tes)
var warm := 0

var _casts: Array = []
var _fired := {}               # id pemain -> [arah tembakan terakhir, waktu]
var _waiting := {}             # id pemain -> detik menunggu kerumunan
var _scan := 0.0
var _multi := {}
var _count := {}
var _wisps: Array = []         # [posisi, umur, id pemain]
var _clock := 0


func _ready() -> void:
	var relic := SeaWeapons.arena_material()
	_add("rocket", load("res://assets/vfx/rocket.res"), relic, 60, false)
	_add("pod", load("res://assets/vfx/pod.res"), relic, 8, false)
	_add("tentacle", load("res://assets/vfx/tentacle.res"), Look._shader("tentacle"), 48, true)
	_add("maw", load("res://assets/vfx/maw.res"), relic, 8, false)
	_add("hand", load("res://assets/vfx/hand.res"), Look._shader("grave"), 64, true)
	var king := ShaderMaterial.new()
	king.shader = preload("res://shaders/grave.gdshader")
	king.set_shader_parameter("detail_map", Look._shader("grave").get_shader_parameter("detail_map"))
	king.set_shader_parameter("king", true)
	_add("king", load("res://assets/vfx/king.res"), king, 8, true)
	var disc := PlaneMesh.new()
	disc.size = Vector2(2, 2)
	var pool := ShaderMaterial.new()
	pool.shader = preload("res://shaders/maelstrom.gdshader")
	_add("pool", disc, pool, 8, true)
	var rift := ShaderMaterial.new()
	rift.shader = preload("res://shaders/grave_rift.gdshader")
	_add("rift", disc, rift, 8, true)
	var seal := ShaderMaterial.new()
	seal.shader = preload("res://shaders/eclipse_seal.gdshader")
	_add("seal", disc, seal, 8, true)
	_add("sun", load("res://assets/vfx/black_sun.res"), relic, 8, false)
	var tube := CylinderMesh.new()
	# Sempit di matahari, melebar di tanah.
	tube.top_radius = 0.55
	tube.bottom_radius = 1.3
	tube.height = 1.0
	tube.radial_segments = 10
	tube.rings = 6
	tube.cap_top = false
	tube.cap_bottom = false
	var beam := ShaderMaterial.new()
	beam.shader = preload("res://shaders/hell_beam.gdshader")
	_add("beam", tube, beam, 40, true)


func _add(key: String, mesh: Mesh, material: Material, capacity: int, custom: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = custom
	mm.use_colors = custom       # tanpa ini warna titik model menjadi hitam
	mm.mesh = mesh
	mm.instance_count = capacity
	for i in (capacity if custom else 0):
		mm.set_instance_color(i, Color.WHITE)
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(130, -5, -55), Vector3(100, 20, 110))
	add_child(node)
	_multi[key] = mm
	_count[key] = 0


func clear() -> void:
	_casts.clear()
	_waiting.clear()
	_fired.clear()
	_wisps.clear()


func active() -> int:
	return _casts.size()


# --- Host: kapan keluar dan ke mana --------------------------------------------

## Dipanggil host tiap tembakan: skill keluar searah tembakan terakhir.
func fired(id: int, dir: Vector3) -> void:
	var flat := Vector3(dir.x, 0, dir.z)
	if flat.length_squared() > 0.0001:
		_fired[id] = [flat.normalized(), _clock]


func _host_step(delta: float) -> void:
	_scan -= delta
	if _scan > 0.0:
		return
	_scan = 0.1
	for id in game.players:
		var weapon: String = game.sim.ready_skill(id)
		if weapon == "":
			_waiting.erase(id)
			continue
		if _casts.size() >= MAX_CASTS:
			continue
		# Hanya saat pemain sedang menembak, dan hanya ke arah tembakannya.
		if not _fired.has(id) or _clock - int(_fired[id][1]) > 24:
			continue
		var dir: Vector3 = _fired[id][0]
		var near := _targets_near(game.players[id], dir)
		# Tunggu kerumunan sebentar supaya skill tidak habis untuk satu zombie.
		_waiting[id] = float(_waiting.get(id, 0.0)) + 0.1
		if near.is_empty() or (near.size() < 3 and _waiting[id] < 3.0):
			continue
		_waiting.erase(id)
		game.sim.spend_skill(id)
		var skill: Dictionary = SkillRules[weapon]
		var data := {"weapon": weapon, "id": id, "dir": dir, "seed": randi() % 100000, "level": game.sim.players[id]["upgrade"]}
		if skill["key"] in ["kraken", "grave", "eclipse"]:
			var at := _ahead(game.players[id].global_position, dir, _crowd_center(near, game.players[id].global_position))
			data["at"] = at
			# Tangan kubur muncul tepat di bawah zombie; sisanya melingkar di tepi retakan.
			var held := near.filter(func(e): return skill["key"] == "grave" and e.global_position.distance_to(at) < skill["radius"] * 0.9)
			data["targets"] = _spread_targets(held, mini(held.size(), skill["count"] - 3)) if not held.is_empty() else PackedInt32Array()
		else:
			data["at"] = game.players[id].global_position
			data["targets"] = _spread_targets(near, skill["count"])
		game.cast_skill(data)


## Zombie dalam jangkauan yang terlihat pemain; yang masih di dalam gerbang tidak dihitung.
func _targets_near(p, dir: Vector3) -> Array:
	var list: Array = []
	for eid in game.enemies:
		var e = game.enemies[eid]
		var d: float = e.global_position.distance_squared_to(p.global_position)
		if not e.rising() and _in_front(p.global_position, dir, e.global_position) and d < Cfg.SKILL_RANGE * Cfg.SKILL_RANGE:
			list.append([d, e])
	list.sort_custom(func(a, b): return a[0] < b[0])
	var out: Array = []
	for pair in list:
		if out.size() >= 24:
			break
		if game._ray(p.eye_position(), pair[1].global_position + Vector3(0, 1.2, 0), Build.WORLD).is_empty():
			out.append(pair[1])
	return out


func _in_front(from: Vector3, dir: Vector3, at: Vector3) -> bool:
	var to := Vector3(at.x - from.x, 0, at.z - from.z)
	return to.length() < 0.1 or to.normalized().dot(dir) >= Cfg.SKILL_CONE


## Pusaran selalu muncul di depan pemain, tidak di bawah kakinya, dan tidak menembus tembok.
func _ahead(from: Vector3, dir: Vector3, center: Vector3) -> Vector3:
	if center.distance_to(from) >= 4.5:
		return center
	var eye := from + Vector3(0, 0.8, 0)
	var wall: Dictionary = game._ray(eye, eye + dir * 5.0, Build.WORLD)
	return from + dir * (4.5 if wall.is_empty() else maxf(0.0, eye.distance_to(wall["position"]) - 0.6))


func _weight(e, list: Array, reach: float) -> float:
	var sum := 3.0 if e.type == "crusher" else 0.0
	for other in list:
		if other.global_position.distance_squared_to(e.global_position) < reach * reach:
			sum += 1.0
	return sum


func _crowd_center(list: Array, near: Vector3) -> Vector3:
	var best = list[0]
	var most := -INF
	# Kerumunan yang sama ramainya: pilih yang lebih dekat, supaya terlihat di layar.
	for i in list.size():
		var e = list[i]
		var w := _weight(e, list, 3.5) - near.distance_to(e.global_position) * 0.3
		if w > most:
			most = w
			best = e
	return best.global_position


## Sasaran disebar: yang paling ramai dulu, lalu kerumunan lain yang belum kebagian.
func _spread_targets(list: Array, count: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var left := list.duplicate()
	while out.size() < count:
		if left.is_empty():
			left = list.duplicate()
		var best = left[0]
		var most := -1.0
		for e in left:
			var w := _weight(e, left, 2.0)
			if w > most:
				most = w
				best = e
		out.append(best.eid)
		left.erase(best)
	return out


# --- Memutar kejadian -----------------------------------------------------------

func start(data: Dictionary) -> void:
	var weapon := str(data.get("weapon", ""))
	if not SkillRules.has(weapon) or not data.get("at") is Vector3 or not data.get("dir") is Vector3 or not data.get("targets") is PackedInt32Array or _casts.size() >= MAX_CASTS:
		return
	var skill: Dictionary = SkillRules[weapon]
	var key: String = skill["key"]
	used[key] = int(used.get(key, 0)) + 1
	var rng := RandomNumberGenerator.new()
	rng.seed = int(data.get("seed", 0))
	var cast := {"key": key, "skill": skill, "weapon": weapon, "id": int(data.get("id", 0)), "at": data["at"], "dir": data["dir"], "from": data["at"], "t": 0.0,
		"level": int(data.get("level", 0)), "shots": [], "spots": [], "tick": 0, "slam": false}
	if key == "kraken":
		_plan_kraken(cast, rng)
		game.audio.play_at("kraken_rise", cast["at"], "Skills")
		game.audio.play_at("kraken_churn", cast["at"], "Skills")
		game.fx.plunge(cast["at"], skill["radius"] * 0.7)
	elif key == "eclipse":
		# Tepat di atas segel dan tidak terlalu tinggi, supaya tetap di layar kamera atas ke arah mana pun.
		cast["sun"] = cast["at"] + Vector3(0, SUN_HIGH, 0)
		cast["turn"] = atan2(cast["dir"].z, cast["dir"].x) + PI * 0.5
		game.audio.play_at("eclipse_rise", cast["at"], "Skills")
		game.fx.scorch(cast["at"], skill["radius"] * 0.5)
	elif key == "grave":
		_plan_grave(cast, rng, data["targets"])
		game.audio.play_at("grave_open", cast["at"], "Skills")
		game.fx.unearth(cast["at"], skill["radius"] * 0.6)
	else:
		for i in skill["count"]:
			var eid: int = data["targets"][i] if i < data["targets"].size() else 0
			var goal: Vector3 = game.enemies[eid].global_position if game.enemies.has(eid) else cast["at"]
			cast["shots"].append({"eid": eid, "goal": goal, "from": Vector3.ZERO, "state": 0, "turn": rng.randf_range(-1.0, 1.0), "lift": rng.randf_range(0.8, 1.2)})
		game.audio.play_at("pod", cast["at"] + Vector3(0, 1, 0), "Skills")
	_casts.append(cast)


## Tentakel berdiri melingkar; yang akan menembus tembok digeser ke depan temboknya.
func _plan_kraken(cast: Dictionary, rng: RandomNumberGenerator) -> void:
	var count: int = cast["skill"]["count"]
	var first := rng.randf() * TAU
	for i in count:
		var a := first + TAU * i / count + rng.randf_range(-0.18, 0.18)
		var out := Vector3(cos(a), 0, sin(a))
		var far := _clear(cast["at"], out, cast["skill"]["radius"] * RING)
		if far > 1.1:
			cast["spots"].append([cast["at"] + out * far, atan2(out.x, out.z), rng.randf() * TAU, rng.randf_range(1.0, 1.3)])


## Tangan: [letak, putar, fase, ukuran, detik keluar, id zombie yang digenggam (0 = menjulang)].
func _plan_grave(cast: Dictionary, rng: RandomNumberGenerator, targets: PackedInt32Array) -> void:
	var skill: Dictionary = cast["skill"]
	for eid in targets.slice(0, skill["count"]):
		if game.enemies.has(eid):
			var at: Vector3 = game.enemies[eid].global_position
			cast["spots"].append([Vector3(at.x, 0, at.z), rng.randf() * TAU, rng.randf() * TAU, 1.45, cast["spots"].size() * 0.06, eid])
	var first := rng.randf() * TAU
	var left: int = skill["count"] - cast["spots"].size()
	for i in left:
		var a := first + TAU * i / left + rng.randf_range(-0.2, 0.2)
		var out := Vector3(cos(a), 0, sin(a))
		var far := _clear(cast["at"], out, skill["radius"] * RING)
		if far > 1.1:
			cast["spots"].append([cast["at"] + out * far, rng.randf() * TAU, rng.randf() * TAU, rng.randf_range(0.85, 1.15), 0.12 + i * 0.07, 0])
	# Raja berdiri di seberang retakan, menghadap pemilik skill, tidak menembus tembok.
	cast["king"] = cast["at"] + cast["dir"] * _clear(cast["at"], cast["dir"], skill["radius"] * 0.62)


## Jarak bebas dari `at` ke arah `out`, paling jauh `far`.
func _clear(at: Vector3, out: Vector3, far: float) -> float:
	var from := at + Vector3(0, 0.8, 0)
	var wall: Dictionary = game._ray(from, from + out * (far + 0.4), Build.WORLD)
	return far if wall.is_empty() else maxf(0.0, from.distance_to(wall["position"]) - 0.5)


func step(delta: float) -> void:
	_clock += 1
	if game.sim != null and game.sim.phase == "WAVE":
		_host_step(delta)
	for cast in _casts.duplicate():
		cast["t"] += delta
		match cast["key"]:
			"rockets":
				_step_rockets(cast, delta)
			"kraken":
				_step_kraken(cast)
			"grave":
				_step_grave(cast)
			"eclipse":
				_step_eclipse(cast)
	_casts = _casts.filter(func(c): return not c.get("done", false))
	for w in _wisps:
		w[1] += delta
		if game.players.has(w[2]):
			var t := clampf(w[1] / 0.55, 0.0, 1.0)
			var at: Vector3 = w[0].lerp(game.muzzle_of(game.players[w[2]]), t * t) + Vector3(0, sin(t * PI) * 1.1, 0)
			if _clock % 2 == 0:
				game.fx.wisp(at, 0.3)
	_wisps = _wisps.filter(func(w): return w[1] < 0.55)


## Arwah zombie yang mati terbang masuk ke senjata Raja Kubur.
func collect(at: Vector3, id: int) -> void:
	if _wisps.size() < 8:
		_wisps.append([at + Vector3(0, 1.0, 0), 0.0, id])
		game.audio.play("soul_catch", "Skills")


## Sasaran bergerak diikuti; bila sudah mati, pindah ke zombie terdekat.
func _follow(cast: Dictionary, shot: Dictionary, delta: float) -> void:
	var e = game.enemies.get(shot["eid"])
	if e == null:
		var best := 36.0
		for other in game.enemies.values():
			var d: float = other.global_position.distance_squared_to(shot["goal"])
			if d < best and _in_front(cast["from"], cast["dir"], other.global_position):
				best = d
				e = other
		if e != null:
			shot["eid"] = e.eid
	if e != null:
		shot["goal"] = shot["goal"].move_toward(e.global_position, delta * 16.0)


func _pod_place(cast: Dictionary) -> Transform3D:
	var p = game.players.get(cast["id"])
	if p == null:
		return Transform3D(Basis.IDENTITY, cast["at"] + Vector3(0, 1.9, 0))
	var facing := Basis.looking_at(cast["dir"], Vector3.UP)
	return Transform3D(facing * Basis(Vector3.RIGHT, 0.5), p.global_position + facing * Vector3(0, 1.95, 0.28))


func _step_rockets(cast: Dictionary, delta: float) -> void:
	var t: float = cast["t"]
	var last := true
	for i in cast["shots"].size():
		var shot: Dictionary = cast["shots"][i]
		var age: float = t - ROCKET_FIRST - i * ROCKET_GAP
		if shot["state"] == 0 and age >= 0.0:
			shot["state"] = 1
			var pod := _pod_place(cast)
			@warning_ignore("integer_division")
			shot["from"] = pod * Vector3((i % 3 - 1) * 0.152, (0.5 - i / 3) * 0.152, -0.4)
			shot["up"] = (pod.basis * Vector3(shot["turn"] * 0.7, 0.5, -1.0)).normalized()
			game.audio.play_at("rocket", shot["from"], "Skills")
			game.fx.backblast(shot["from"], -shot["up"])
			_shake(cast["id"], 0.7)
		if shot["state"] == 1:
			_follow(cast, shot, delta)
			if age >= ROCKET_FLIGHT:
				shot["state"] = 2
				game.fx.explode(shot["goal"], cast["skill"]["radius"])
				game.audio.play_at("rocket_boom", shot["goal"], "Skills")
				_shake_near(shot["goal"], 1.6)
				_blast(cast, shot["goal"], cast["skill"]["radius"], cast["skill"]["damage"])
			elif _clock % 2 == 0:
				game.fx.trail(_rocket_at(shot, age / ROCKET_FLIGHT))
		last = last and shot["state"] == 2
	if last and t > ROCKET_FIRST + 1.6:
		cast["done"] = true


## Melesat ke atas dari tabung, lalu menukik ke sasaran.
func _rocket_at(shot: Dictionary, t: float) -> Vector3:
	var goal: Vector3 = shot["goal"] + Vector3(0, 0.5, 0)
	var from: Vector3 = shot["from"]
	var reach := from.distance_to(goal)
	var a: Vector3 = from + shot["up"] * minf(3.4, reach * 0.55 + 0.8)
	var b := from.lerp(goal, 0.72) + Vector3(0, 2.6 * float(shot["lift"]), 0)
	return from.bezier_interpolate(a, b, goal, t * t * 0.45 + t * 0.55)


func _step_grave(cast: Dictionary) -> void:
	var t: float = cast["t"]
	var skill: Dictionary = cast["skill"]
	var at: Vector3 = cast["at"]
	for spot in cast["spots"]:
		# Zombie masih melangkah sebelum tangannya menutup: tangannya ikut.
		if t < GRAVE_GRIP[0] and game.enemies.has(spot[5]):
			var e: Vector3 = game.enemies[spot[5]].global_position
			spot[0] = Vector3(e.x, 0, e.z)
		if spot[4] >= 0.0 and t >= spot[4] + 0.1:
			spot[4] = -1.0 - spot[4]          # negatif = sudah keluar
			game.fx.clods(spot[0], spot[3])
			game.audio.play_at("grave_hand", spot[0], "Skills")
	if t < GRAVE_REAP[1] and _clock % 4 == 0:
		game.fx.embers(at, skill["radius"])
	if t >= GRAVE_GRIP[0] + cast["tick"] * GRAVE_TICK and t < GRAVE_GRIP[1]:
		cast["tick"] += 1
		_blast(cast, at, skill["radius"], skill["damage"])
	if not cast["slam"] and t >= GRAVE_KING:
		cast["slam"] = true
		game.audio.play_at("grave_king", cast["king"], "Skills")
		game.fx.unearth(cast["king"], 1.7)
		_shake_near(cast["king"], 1.2)
	for i in GRAVE_REAP.size():
		if cast.get("reaps", 0) == i and t >= GRAVE_REAP[i]:
			cast["reaps"] = i + 1
			game.fx.reap(cast["king"], -cast["dir"], skill["radius"])
			game.audio.play_at("grave_reap", at, "Skills")
			_shake_near(at, 1.8)
			_blast(cast, at, skill["radius"], skill["slam"])
	if t >= GRAVE_END:
		cast["done"] = true


func _step_kraken(cast: Dictionary) -> void:
	var t: float = cast["t"]
	var skill: Dictionary = cast["skill"]
	var at: Vector3 = cast["at"]
	if t < KRAKEN_SLAM and _clock % 3 == 0:
		game.fx.churn(at, skill["radius"])
	if t >= KRAKEN_GRIP[0] + cast["tick"] * KRAKEN_TICK and t < KRAKEN_GRIP[1]:
		cast["tick"] += 1
		_shake_near(at, 0.35)
		_blast(cast, at, skill["radius"], skill["damage"])
	if not cast["slam"] and t >= KRAKEN_SLAM:
		cast["slam"] = true
		game.fx.plunge(at, skill["radius"])
		game.audio.play_at("kraken_slam", at, "Skills")
		_shake_near(at, 2.2)
		_blast(cast, at, skill["radius"], skill["slam"])
	if t >= KRAKEN_END:
		cast["done"] = true


## Titik jatuh sinar ke-`i` pada detik `t`: dua sinar berseberangan berputar menuju tengah.
func _beam_foot(cast: Dictionary, i: int, t: float) -> Vector3:
	var u := clampf((t - ECLIPSE_BEAM[0]) / (ECLIPSE_BEAM[1] - ECLIPSE_BEAM[0]), 0.0, 1.0)
	var a: float = cast["turn"] + TAU * i / cast["skill"]["count"] + u * TAU * 1.4
	var far: float = cast["skill"]["radius"] * lerpf(1.0, 0.12, u * u)
	return cast["at"] + Vector3(cos(a) * far, 0, sin(a) * far)


func _step_eclipse(cast: Dictionary) -> void:
	var t: float = cast["t"]
	var skill: Dictionary = cast["skill"]
	var at: Vector3 = cast["at"]
	if t >= ECLIPSE_BEAM[0] and t < ECLIPSE_BEAM[1]:
		if not cast.get("lit", false):
			cast["lit"] = true
			game.audio.play_at("eclipse_beam", at, "Skills")
		for i in skill["count"]:
			if _clock % 3 == 0:
				game.fx.scorch(_beam_foot(cast, i, t), BEAM_REACH * 0.6)
		if t >= ECLIPSE_BEAM[0] + cast["tick"] * ECLIPSE_TICK:
			cast["tick"] += 1
			_shake_near(at, 0.25)
			for i in skill["count"]:
				var foot := _beam_foot(cast, i, t)
				if cast["tick"] % 3 == 1:
					game.audio.play_at("eclipse_scorch", foot, "Skills")
				_blast(cast, foot, BEAM_REACH, skill["damage"])
				if game.sim != null and game.sim.phase != "WAVE":
					break
	if not cast["slam"] and t >= ECLIPSE_NOVA:
		cast["slam"] = true
		game.fx.nova(at, skill["radius"])
		game.audio.play_at("eclipse_nova", at, "Skills")
		_shake_near(at, 2.4)
		_blast(cast, at, skill["radius"], skill["slam"])
	if t >= ECLIPSE_END:
		cast["done"] = true


## Tarikan pusaran atau tangan kubur untuk satu zombie (m/dtk); nol bila di luar skill.
func grip(e) -> Vector3:
	var out := Vector3.ZERO
	for cast in _casts:
		if cast["key"] == "grave":
			out += _hold(cast, e)
			continue
		if cast["key"] == "eclipse":
			out += _gravity(cast, e)
			continue
		if cast["key"] != "kraken" or cast["t"] < KRAKEN_GRIP[0] or cast["t"] > KRAKEN_SLAM or e.rising():
			continue
		var to: Vector3 = cast["at"] - e.global_position
		to.y = 0.0
		var d := to.length()
		if d > cast["skill"]["radius"] + 0.4:
			continue
		var inward := to / maxf(d, 0.01)
		var hold := 0.25 if e.type == "crusher" else 1.0
		out += (inward * (3.4 if d > 1.3 else 0.4) + inward.cross(Vector3.UP) * 2.6) * hold
	return out


## Gravitasi matahari hitam: zombie di atas segel terseret pelan ke tengah.
func _gravity(cast: Dictionary, e) -> Vector3:
	if cast["t"] < 0.3 or cast["t"] > ECLIPSE_NOVA or e.rising():
		return Vector3.ZERO
	var to: Vector3 = cast["at"] - e.global_position
	to.y = 0.0
	var d := to.length()
	if d > cast["skill"]["radius"] + 0.4 or d < 0.8:
		return Vector3.ZERO
	return to / d * (0.4 if e.type == "crusher" else 1.7)


## Zombie di atas retakan diseret ke tangan terdekat lalu tertahan di sana.
func _hold(cast: Dictionary, e) -> Vector3:
	if cast["t"] < 0.2 or cast["t"] > GRAVE_GRIP[1] or e.rising():
		return Vector3.ZERO
	var here: Vector3 = e.global_position
	if Vector2(here.x - cast["at"].x, here.z - cast["at"].z).length() > cast["skill"]["radius"] + 0.4:
		return Vector3.ZERO
	var goal: Vector3 = cast["at"]
	for spot in cast["spots"]:
		if here.distance_squared_to(spot[0]) < here.distance_squared_to(goal):
			goal = spot[0]
	var to := goal - here
	to.y = 0.0
	var pull := minf(to.length() * 4.0, 2.6) * (0.25 if e.type == "crusher" else 1.0)
	return to.normalized() * pull + Vector3(0.001, 0, 0)


# --- Damage dan guncangan ---------------------------------------------------------

func _blast(cast: Dictionary, at: Vector3, radius: float, amount: int) -> void:
	var host: bool = game.sim != null
	var best := ""
	for eid in game.enemies.keys():
		if not game.enemies.has(eid):
			continue
		var e = game.enemies[eid]
		var d := Vector2(e.global_position.x - at.x, e.global_position.z - at.z).length() - float(Cfg.ENEMIES[e.type]["radius"])
		if d > radius or e.rising():
			continue
		if not host:
			e.hit_flash()
			continue
		# Tembok menahan ledakan.
		if not game._ray(at + Vector3(0, 0.9, 0), e.global_position + Vector3(0, 0.9, 0), Build.WORLD).is_empty():
			continue
		var power := amount * Cfg.upgrade_factor(cast["level"]) * lerpf(1.0, 0.6, clampf(d / radius, 0.0, 1.0))
		var kind: String = game.skill_hit(eid, cast["id"], int(round(power)))
		if game.HIT_RANK.find(kind) > game.HIT_RANK.find(best):
			best = kind
		if game.sim == null or game.sim.phase != "WAVE":
			break
	if best != "":
		game._deliver(cast["id"], "hit", {"kind": best})


func _shake(id: int, amount: float) -> void:
	if id == game.my_id and game.players.has(id):
		var p = game.players[id]
		p.shake = maxf(p.shake, amount * float(game.profile.data["settings"]["camera_shake"]))


func _shake_near(at: Vector3, amount: float) -> void:
	if game.players.has(game.my_id):
		var d: float = at.distance_to(game.players[game.my_id].global_position)
		_shake(game.my_id, amount * clampf(1.2 - d / 18.0, 0.0, 1.0))


# --- Gambar -------------------------------------------------------------------------

func _put(key: String, place: Transform3D, custom := Color(0, 0, 0, 0)) -> void:
	var mm: MultiMesh = _multi[key]
	var i: int = _count[key]
	if i >= mm.instance_count:
		return
	mm.set_instance_transform(i, place)
	if mm.use_custom_data:
		mm.set_instance_custom_data(i, custom)
	_count[key] = i + 1


## Dekat mata (first person) bendanya mengecil, supaya skill sendiri tidak menutup pandangan.
func _aim(at: Vector3, dir: Vector3, size: float) -> Transform3D:
	var eye := get_viewport().get_camera_3d()
	if eye != null:
		size *= clampf(eye.global_position.distance_to(at) / 8.0, 0.10, 1.0)
	var up := Vector3.RIGHT if absf(dir.normalized().y) > 0.97 else Vector3.UP
	return Transform3D(Basis.looking_at(dir, up).scaled_local(Vector3.ONE * size), at)


func _process(_delta: float) -> void:
	for key in _count:
		_count[key] = 0
	# Kejadian dihitung 60 kali per detik; gambar mengisi jeda di antaranya.
	var extra := 0.0 if game.paused else Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second
	for cast in _casts:
		var t: float = cast["t"] + extra
		match cast["key"]:
			"rockets":
				_draw_rockets(cast, t)
			"grave":
				_draw_grave(cast, t)
			"kraken":
				_draw_kraken(cast, t)
			"eclipse":
				_draw_eclipse(cast, t)
	if warm > 0:
		warm -= 1
		var hidden := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.1), game._focus + Vector3(0, -2.5, 0))
		for key in _count:
			_put(key, hidden, Color(1, 0, 0, 0))
	for key in _count:
		_multi[key].visible_instance_count = _count[key]


func _draw_rockets(cast: Dictionary, t: float) -> void:
	var end: float = ROCKET_FIRST + cast["shots"].size() * ROCKET_GAP + 0.25
	var out := smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(end, end + 0.25, t))
	if out > 0.01:
		var pod := _pod_place(cast)
		pod.origin.y -= (1.0 - out) * 0.7
		_put("pod", Transform3D(pod.basis.scaled_local(Vector3.ONE * lerpf(0.4, 1.25, out)), pod.origin))
	for i in cast["shots"].size():
		var shot: Dictionary = cast["shots"][i]
		if shot["state"] != 1:
			continue
		var age := clampf((t - ROCKET_FIRST - i * ROCKET_GAP) / ROCKET_FLIGHT, 0.0, 0.97)
		var at := _rocket_at(shot, age)
		_put("rocket", _aim(at, _rocket_at(shot, age + 0.03) - at, 1.25))


func _draw_kraken(cast: Dictionary, t: float) -> void:
	var skill: Dictionary = cast["skill"]
	var power := smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(KRAKEN_SLAM + 0.15, KRAKEN_END, t))
	var wide: float = skill["radius"] * lerpf(0.5, 1.12, smoothstep(0.0, 0.45, t))
	_put("pool", Transform3D(Basis.from_scale(Vector3(wide, 1, wide)), cast["at"] + Vector3(0, 0.075, 0)), Color(power, t, 0, 0))
	# Mulut Kraken menganga di tengah pusaran, mengunyah, lalu melahap saat tentakel menghantam.
	var gape := smoothstep(0.25, 0.7, t) * (1.0 - smoothstep(KRAKEN_SLAM + 0.2, KRAKEN_END - 0.1, t))
	if gape > 0.01:
		var chew := 1.0 + 0.07 * sin(t * 9.0) + 0.45 * smoothstep(2.7, KRAKEN_SLAM, t)
		var broad: float = skill["radius"] * 0.42 * lerpf(0.6, 1.0, gape)
		_put("maw", Transform3D(Basis(Vector3.UP, t * 0.9).scaled_local(Vector3(broad, broad * chew, broad)), cast["at"] + Vector3(0, lerpf(-1.4, -0.1, gape), 0)))
	for i in cast["spots"].size():
		var spot: Array = cast["spots"][i]
		var own: float = t - 0.12 - i * 0.05
		var rise := smoothstep(0.0, 0.42, own) * (1.0 - smoothstep(KRAKEN_SLAM + 0.3, KRAKEN_END - 0.05, t))
		if rise <= 0.0:
			continue
		# Mengayun ke luar mengambil ancang-ancang, lalu menghantam ke tengah.
		var bend := 0.45 + 0.25 * sin(t * 2.2 + float(spot[2]))
		bend = lerpf(bend, -0.7, smoothstep(2.35, 2.7, t))
		bend = lerpf(bend, 2.1, smoothstep(2.76, KRAKEN_SLAM, t))
		_put("tentacle", Transform3D(Basis(Vector3.UP, spot[1]).scaled_local(Vector3.ONE * float(spot[3])), spot[0]), Color(rise, bend, spot[2], 0))


## Ayunan badan raja: ancang-ancang, tebas, tahan, lalu tebas balik.
func _swing(t: float) -> float:
	var a := 1.15 * smoothstep(GRAVE_KING + 0.35, GRAVE_REAP[0] - 0.12, t)
	a = lerpf(a, -1.25, smoothstep(GRAVE_REAP[0] - 0.12, GRAVE_REAP[0] + 0.10, t))
	a = lerpf(a, 1.35, smoothstep(GRAVE_REAP[1] - 0.12, GRAVE_REAP[1] + 0.10, t))
	return lerpf(a, 0.0, smoothstep(GRAVE_REAP[1] + 0.25, GRAVE_END - 0.3, t))


func _draw_grave(cast: Dictionary, t: float) -> void:
	var gone := smoothstep(GRAVE_REAP[1] + 0.35, GRAVE_END - 0.05, t)
	var wide: float = cast["skill"]["radius"] * 1.12
	_put("rift", Transform3D(Basis.from_scale(Vector3(wide, 1, wide)), cast["at"] + Vector3(0, 0.075, 0)), Color(smoothstep(0.0, 0.4, t) * (1.0 - gone), t, 0, 0))
	for spot in cast["spots"]:
		var born: float = spot[4] if spot[4] >= 0.0 else -1.0 - spot[4]
		var rise := smoothstep(0.0, 0.32, t - born) * (1.0 - gone)
		if rise <= 0.0:
			continue
		var at: Vector3 = spot[0]
		# Genggaman menutup, lalu mencengkeram makin erat di tiap tebasan.
		var fist := lerpf(0.15, 0.95, smoothstep(GRAVE_GRIP[0] - 0.15, GRAVE_GRIP[0] + 0.1, t))
		if int(spot[5]) != 0:
			at.y -= (HAND_PALM - 0.05) * float(spot[3])
		else:
			fist = 0.55 + 0.35 * sin(t * 6.0 + float(spot[2]))
		fist += 0.35 * smoothstep(GRAVE_REAP[1] - 0.1, GRAVE_REAP[1] + 0.1, t)
		_put("hand", Transform3D(Basis(Vector3.UP, spot[1]).scaled_local(Vector3.ONE * float(spot[3])), at), Color(rise, fist, spot[2], 0))
	var up := smoothstep(GRAVE_KING, GRAVE_KING + 0.5, t) * (1.0 - gone)
	if up > 0.0:
		_put("king", Transform3D(Basis.looking_at(-cast["dir"], Vector3.UP), cast["king"]), Color(up, _swing(t), 0, 0))


func _draw_eclipse(cast: Dictionary, t: float) -> void:
	var at: Vector3 = cast["at"]
	var gone := smoothstep(ECLIPSE_NOVA, ECLIPSE_END, t)
	var wide: float = cast["skill"]["radius"] * 1.12 * lerpf(0.45, 1.0, smoothstep(0.0, 0.45, t))
	_put("seal", Transform3D(Basis.from_scale(Vector3(wide, 1, wide)), at + Vector3(0, 0.08, 0)), Color(smoothstep(0.0, 0.3, t) * (1.0 - gone), t, 0, 0))
	if t >= ECLIPSE_NOVA:
		return
	# Matahari terbit, berdenyut, lalu jatuh ke tengah segel.
	var rise := smoothstep(0.05, 0.7, t)
	var fall := smoothstep(ECLIPSE_FALL, ECLIPSE_NOVA, t)
	var sun: Vector3 = cast["sun"]
	var here: Vector3 = sun.lerp(at + Vector3(0, 0.6, 0), fall * fall) - Vector3(0, (1.0 - rise) * 2.0, 0)
	var size := SUN_SIZE * rise * (1.0 + 0.05 * sin(t * 13.0)) * lerpf(1.0, 0.45, fall)
	var eye := get_viewport().get_camera_3d()
	if eye != null:
		size *= clampf(eye.global_position.distance_to(here) / 6.0, 0.15, 1.0)
	_put("sun", Transform3D(Basis.looking_at(cast["dir"], Vector3.UP) * Basis(Vector3.BACK, t * 0.8), here).scaled_local(Vector3.ONE * maxf(size, 0.001)))
	var power := smoothstep(ECLIPSE_BEAM[0], ECLIPSE_BEAM[0] + 0.15, t) * (1.0 - smoothstep(ECLIPSE_BEAM[1] - 0.15, ECLIPSE_BEAM[1], t))
	if power <= 0.0:
		return
	for i in cast["skill"]["count"]:
		var foot := _beam_foot(cast, i, t)
		var line := here - foot
		var up := line.normalized()
		var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK).normalized()
		for shell in 2:
			var thick := (0.62 if shell == 0 else 0.20) * lerpf(0.4, 1.0, power)
			_put("beam", Transform3D(Basis(side * thick, line, side.cross(up) * thick), foot + line * 0.5), Color(power, t, 1 - shell, 0))

