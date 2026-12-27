extends Node
## Suara game. Rekaman CC0 di assets/sfx dan assets/music (asal: docs/assets.md).
## Berkas bernama <kunci>_<nomor>.wav; tiap bunyi memilih nomor secara acak.

const BUSES := ["Music", "Ambience", "Effects", "Threats", "UI", "Skills"]
const FLAT_VOICES := 20
const WORLD_VOICES := 24

## Kunci yang meminjam berkas bunyi lain.
const ALIAS := {"rise": "grave_open"}

## kunci: [volume dB, jeda minimum ms, suara bersamaan, variasi nada]
const RULES := {
	"pistol": [-6.0, 0, 5, 0.03], "shotgun": [-4.0, 0, 5, 0.03], "rifle": [-9.0, 0, 6, 0.03], "minigun": [-10.5, 0, 7, 0.03],
	"pistol_tail": [-4.0, 0, 2, 0.03], "shotgun_tail": [-2.0, 0, 2, 0.02], "rifle_tail": [-2.0, 0, 2, 0.03], "minigun_tail": [0.0, 0, 2, 0.03],
	"shell": [-12.0, 90, 3, 0.15], "equip": [-3.0, 80, 1, 0.03], "splash": [-9.0, 70, 3, 0.12],
	"classic_pistol": [-6.0, 0, 5, 0.03], "classic_shotgun": [-4.0, 0, 5, 0.03], "classic_rifle": [-9.0, 0, 6, 0.03], "classic_minigun": [-10.5, 0, 7, 0.03],
	"classic_pistol_tail": [-4.0, 0, 2, 0.03], "classic_shotgun_tail": [-2.0, 0, 2, 0.02], "classic_rifle_tail": [-2.0, 0, 2, 0.03], "classic_minigun_tail": [0.0, 0, 2, 0.03],
	"classic_shell": [-12.0, 90, 3, 0.15],
	"undead_pistol": [-7.0, 0, 5, 0.05], "undead_shotgun": [-4.0, 0, 5, 0.03], "undead_rifle": [-9.0, 0, 6, 0.04], "undead_minigun": [-10.5, 0, 7, 0.04],
	"undead_pistol_tail": [-4.0, 0, 2, 0.03], "undead_shotgun_tail": [-2.0, 0, 2, 0.02], "undead_rifle_tail": [-3.0, 0, 2, 0.03], "undead_minigun_tail": [-1.0, 0, 2, 0.03],
	"demon_pistol": [-7.0, 0, 5, 0.04], "demon_shotgun": [-4.0, 0, 5, 0.03], "demon_rifle": [-9.0, 0, 6, 0.04], "demon_minigun": [-10.5, 0, 7, 0.04],
	"demon_pistol_tail": [-4.0, 0, 2, 0.03], "demon_shotgun_tail": [-2.0, 0, 2, 0.02], "demon_rifle_tail": [-3.0, 0, 2, 0.03], "demon_minigun_tail": [-1.0, 0, 2, 0.03],
	"hit": [-12.0, 45, 3, 0.12], "head": [-5.0, 60, 2, 0.08], "kill": [-6.0, 70, 3, 0.1], "hurt": [-2.0, 260, 2, 0.05],
	"growl_walker": [-1.0, 120, 3, 0.12], "growl_runner": [0.0, 120, 2, 0.1], "growl_armored": [2.0, 200, 2, 0.08], "growl_crusher": [6.0, 900, 1, 0.05],
	"attack_walker": [1.0, 110, 2, 0.1], "attack_runner": [0.0, 110, 2, 0.1], "attack_armored": [3.0, 160, 2, 0.08],
	"die_walker": [1.0, 80, 3, 0.12], "die_runner": [1.0, 80, 2, 0.1], "die_armored": [3.0, 120, 2, 0.08], "die_crusher": [8.0, 400, 1, 0.03],
	"boss": [1.0, 1500, 1, 0.0], "warn": [1.0, 700, 1, 0.05], "slam": [4.0, 200, 2, 0.05], "siren": [0.0, 1500, 1, 0.0],
	"rise": [-7.0, 220, 3, 0.14], "wave": [-1.0, 1200, 1, 0.0], "clear": [-1.0, 800, 1, 0.0],
	"cash": [-9.0, 70, 2, 0.08], "heal": [0.0, 200, 1, 0.02], "deny": [-1.0, 100, 1, 0.02], "tick": [-4.0, 20, 2, 0.03],
	"down": [0.0, 200, 2, 0.04], "revive": [0.0, 200, 1, 0.02], "heart": [0.0, 300, 1, 0.0],
	"step_grass": [-10.0, 60, 4, 0.08], "step_stone": [-11.0, 60, 4, 0.08],
	"crow": [-6.0, 0, 1, 0.06], "creak": [-8.0, 0, 1, 0.06], "howl": [-6.0, 0, 1, 0.05], "hell_call": [-6.0, 0, 1, 0.06], "hell_rumble": [-4.0, 0, 1, 0.08], "hell_chain": [-7.0, 0, 1, 0.08],
	# Skill senjata tahap 4.
	"pod": [-2.0, 200, 2, 0.03], "rocket": [-5.0, 60, 4, 0.06], "rocket_boom": [1.0, 70, 4, 0.06],
	"kraken_rise": [2.0, 300, 2, 0.03], "kraken_churn": [-1.0, 300, 2, 0.02], "kraken_slam": [3.0, 200, 2, 0.04],
	"grave_open": [1.0, 300, 2, 0.03], "grave_hand": [-3.0, 50, 4, 0.08], "grave_king": [3.0, 300, 2, 0.02], "grave_reap": [2.0, 200, 2, 0.03], "soul_catch": [-9.0, 110, 2, 0.1],
	"token": [-5.0, 60, 3, 0.06], "token_drop": [-8.0, 60, 2, 0.08],
	"classic_minigun_spin": [-3.0, 250, 1, 0.03], "minigun_spin": [-3.0, 250, 1, 0.03], "undead_minigun_spin": [-3.0, 250, 1, 0.03], "demon_minigun_spin": [-3.0, 250, 1, 0.03],
	"demon_equip": [-3.0, 80, 1, 0.03], "sizzle": [-11.0, 70, 3, 0.12],
	"eclipse_rise": [3.0, 300, 2, 0.02], "eclipse_beam": [0.0, 250, 2, 0.03], "eclipse_scorch": [-6.0, 90, 3, 0.1], "eclipse_nova": [4.0, 200, 2, 0.03],
	# Pelengkap: benturan peluru, tubuh, menu.
	"classic_equip": [-3.0, 80, 1, 0.03], "undead_equip": [-3.0, 80, 1, 0.03], "undead_shell": [-12.0, 90, 3, 0.15],
	"ricochet": [-9.0, 70, 3, 0.12], "ember": [-10.0, 70, 3, 0.1], "crunch": [-9.0, 70, 3, 0.12], "caw": [-11.0, 110, 2, 0.12], "haunt": [-11.0, 70, 3, 0.12],
	"burn": [-7.0, 260, 2, 0.1], "step_crusher": [0.0, 220, 2, 0.05],
	"page": [-4.0, 60, 1, 0.05], "ready": [-2.0, 100, 1, 0.02], "count": [-3.0, 400, 1, 0.0], "start": [-1.0, 800, 1, 0.0],
	"upgrade": [0.0, 200, 1, 0.02], "unlock": [0.0, 200, 1, 0.02], "defeat": [0.0, 1500, 1, 0.0], "record": [-1.0, 1500, 1, 0.0],
}


## Sekumpulan pemutar yang dipakai bergantian, jadi tidak ada node baru saat bermain.
class Pool:
	var players: Array = []
	var keys: Array[String] = []
	var started := PackedInt64Array()

	func add(p: Node) -> void:
		players.append(p)
		keys.append("")
		started.append(0)

	## Pemutar untuk `key`: yang kosong, atau yang paling lama berbunyi.
	func take(key: String, limit: int, steal: bool) -> int:
		var free := -1
		var oldest := 0
		var same := 0
		var same_oldest := -1
		for i in players.size():
			if not players[i].playing:
				free = i
				continue
			if started[i] < started[oldest] or not players[oldest].playing:
				oldest = i
			if keys[i] == key:
				same += 1
				if same_oldest < 0 or started[i] < started[same_oldest]:
					same_oldest = i
		if same >= limit:
			return same_oldest if steal else -1
		if free >= 0:
			return free
		return oldest if steal else -1


var sounds := {}            # kunci -> Array[AudioStream]
var listener: AudioListener3D
var in_arena := false       # diisi game.gd
var in_wave := false
var health := 1.0
var played := {}            # kunci -> berapa kali berbunyi (untuk tes)

var _flat := Pool.new()
var _world := Pool.new()
var _last := {}             # kunci -> waktu terakhir (ms)
var _variant := {}
var _firing := {}           # id pemain -> [senjata, waktu, posisi, lokal]
var _beds := {}             # nama -> AudioStreamPlayer
var _paused := false
var _shell := 0
var _heart := 0.0
var _far := 12.0


func _ready() -> void:
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	if AudioServer.get_bus_effect_count(0) == 0:
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -0.5
		AudioServer.add_bus_effect(0, limiter)
	# Saat skill berbunyi, tembakan dan musik mengecil sebentar supaya ledakannya jelas.
	for duck in [["Music", 6.0], ["Effects", 3.0], ["Threats", 2.0]]:
		var at := AudioServer.get_bus_index(duck[0])
		if AudioServer.get_bus_effect_count(at) == 0:
			var press := AudioEffectCompressor.new()
			press.sidechain = "Skills"
			press.threshold = -26.0
			press.ratio = duck[1]
			press.attack_us = 3000.0
			press.release_ms = 260.0
			AudioServer.add_bus_effect(at, press)
	for key in RULES:
		var list: Array = []
		var file: String = ALIAS.get(key, key)
		while ResourceLoader.exists("res://assets/sfx/%s_%d.wav" % [file, list.size()]):
			list.append(load("res://assets/sfx/%s_%d.wav" % [file, list.size()]))
		sounds[key] = list
	for i in FLAT_VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_flat.add(p)
	for i in WORLD_VOICES:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 9.0
		p.max_distance = 55.0
		p.max_db = 0.0
		p.panning_strength = 0.8
		add_child(p)
		_world.add(p)
	for pair in [["lobby", "Music"], ["battle", "Music"], ["night", "Ambience"], ["hell", "Ambience"]]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/music/%s.ogg" % pair[0])
		p.stream.loop = true
		p.bus = pair[1]
		p.volume_db = -60.0
		add_child(p)
		_beds[pair[0]] = p


func _allowed(key: String) -> bool:
	if not sounds.has(key) or sounds[key].is_empty():
		return false
	var now := Time.get_ticks_msec()
	if now - int(_last.get(key, -100000)) < int(RULES[key][1]):
		return false
	return true


func _start(pool: Pool, key: String, bus: String, volume_db: float, pitch_var: float) -> int:
	if not _allowed(key):
		return -1
	var rule: Array = RULES[key]
	var i := pool.take(key, rule[2], bus != "Threats")
	if i < 0:
		return -1
	var list: Array = sounds[key]
	var n: int = int(_variant.get(key, -1))
	n = (n + 1 + (randi() % (list.size() - 1) if list.size() > 2 else 0)) % list.size()
	_variant[key] = n
	_last[key] = Time.get_ticks_msec()
	played[key] = int(played.get(key, 0)) + 1
	var p = pool.players[i]
	p.stream = list[n]
	p.bus = bus
	p.volume_db = float(rule[0]) + volume_db
	var v: float = rule[3] if pitch_var < 0.0 else pitch_var
	p.pitch_scale = 1.0 + randf_range(-v, v)
	pool.keys[i] = key
	pool.started[i] = Time.get_ticks_msec()
	return i


## Suara tanpa arah: antarmuka dan pemain sendiri.
func play(key: String, bus: String = "Effects", volume_db: float = 0.0, pitch_var: float = -1.0) -> void:
	var i := _start(_flat, key, bus, volume_db, pitch_var)
	if i >= 0:
		_flat.players[i].play()


## Suara dari satu titik di arena; terdengar dari arah dan jaraknya.
func play_at(key: String, at: Vector3, bus: String = "Threats", volume_db: float = 0.0) -> void:
	if listener == null or not in_arena:
		return
	if listener.global_position.distance_squared_to(at) > 55.0 * 55.0:
		return
	var i := _start(_world, key, bus, volume_db, -1.0)
	if i >= 0:
		_world.players[i].global_position = at
		_world.players[i].play()


## Satu tembakan. Gema dimainkan sekali saat pemain itu berhenti menembak.
func shot(id: int, weapon: String, at: Vector3, own: bool) -> void:
	var now := Time.get_ticks_msec()
	# Laras senjata besar mulai berputar.
	if own and not _firing.has(id) and Cfg.kind(weapon) == "minigun":
		play(weapon + "_spin")
	# Senjata rekan dibatasi supaya 8 minigun tidak menghabiskan semua pemutar.
	if own or not _firing.has(id) or now - int(_firing[id][4]) >= 85:
		if own:
			play(weapon)
			if now - _shell >= 90:
				_shell = now
				var drop: String = {"sea": "shell", "classic": "classic_shell", "undead": "undead_shell"}.get(Cfg.family(weapon), "")
				if drop != "":
					get_tree().create_timer(randf_range(0.3, 0.45), false).timeout.connect(play.bind(drop))
		else:
			play_at(weapon, at, "Effects", -5.0)
		_firing[id] = [weapon, now, at, own, now]
	else:
		_firing[id][1] = now
		_firing[id][2] = at


## Peluru kena tembok, sesuai unsurnya.
const WALL := {"sea": "splash", "classic": "ricochet", "undead_pistol": "ember", "undead_shotgun": "crunch", "undead_rifle": "caw", "undead_minigun": "haunt", "demon": "sizzle"}


func impact(weapon: String, at: Vector3) -> void:
	var key: String = WALL.get(weapon, WALL.get(Cfg.family(weapon), ""))
	if key != "":
		play_at(key, at, "Effects")


## Bunyi mengganti senjata mengikuti keluarganya.
func equip(weapon: String) -> void:
	play({"classic": "classic_equip", "undead": "undead_equip", "demon": "demon_equip"}.get(Cfg.family(weapon), "equip"))


func _process(delta: float) -> void:
	_fade("lobby", not in_arena, 0.0, delta)
	# Jangkrik malam hanya milik pemakaman; Neraka punya gelegak laharnya sendiri.
	_fade("night", not Txt.hell, -3.0 if in_arena else -8.0, delta)
	_fade("hell", Txt.hell, -2.0 if in_arena else -9.0, delta)
	_fade("battle", in_arena, 0.0 if in_wave else -9.0, delta)
	if _paused:
		return
	var now := Time.get_ticks_msec()
	for id in _firing.keys():
		var f: Array = _firing[id]
		if now - int(f[1]) > int(Cfg.WEAPONS[f[0]]["cooldown"] * 1000.0) + 70:
			_firing.erase(id)
			if f[3]:
				play(f[0] + "_tail")
			else:
				play_at(f[0] + "_tail", f[2], "Effects", -3.0)
	if not in_arena:
		return
	# Detak jantung saat nyawa tipis.
	_heart -= delta
	if health > 0.0 and health <= 0.3 and _heart <= 0.0:
		_heart = lerpf(0.75, 1.1, health / 0.3)
		play("heart")
	# Bunyi jauh sesekali: gagak, dahan, lolongan; di Neraka seruan iblis, gemuruh, dan rantai.
	_far -= delta
	if _far <= 0.0:
		_far = randf_range(14.0, 30.0)
		var angle := randf() * TAU
		play_at((["hell_call", "hell_rumble", "hell_chain", "hell_rumble"] if Txt.hell else ["crow", "creak", "crow", "howl"]).pick_random(), listener.global_position + Vector3(cos(angle), 0.1, sin(angle)) * 14.0, "Ambience")


func _fade(bed: String, on: bool, volume_db: float, delta: float) -> void:
	var p: AudioStreamPlayer = _beds[bed]
	var goal := db_to_linear(volume_db) if on else 0.0
	var value := move_toward(db_to_linear(p.volume_db), goal, delta * 0.7)
	if value <= 0.002 and not on:
		if p.playing:
			p.stop()
		return
	p.volume_db = linear_to_db(maxf(value, 0.001))
	if not p.playing:
		p.play()


func apply_volumes(master: float, music: float, effects: float) -> void:
	_set_bus("Master", master)
	_set_bus("Music", music)
	for bus in ["Ambience", "Effects", "Threats", "UI", "Skills"]:
		_set_bus(bus, effects)


func _set_bus(bus: String, value: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(i, value <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.001, value)))


func set_paused(value: bool) -> void:
	_paused = value
	for p in _world.players:
		p.stream_paused = value
	for bed in _beds.values():
		bed.stream_paused = value


## Hentikan suara arena saat pertandingan ditutup.
func clear() -> void:
	_firing.clear()
	for p in _world.players:
		p.stop()


func active_count() -> int:
	return (_flat.players + _world.players).filter(func(p): return p.playing).size()


func silence() -> void:
	set_process(false)
	for p in _flat.players + _world.players + _beds.values():
		p.stop()
		p.stream = null
