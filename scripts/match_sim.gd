class_name MatchSim
extends RefCounted
## Aturan pertandingan tanpa tampilan. Dipakai sama persis oleh solo dan host LAN.

signal phase_changed(phase: String)
signal spawn_requested(slot: int, type: String)
signal enemy_removed(eid: int, killed: bool)
signal event(kind: String, data: Dictionary)
signal results_ready(results: Dictionary)

var phase := "LOBBY"
var match_id := 0
var phase_seq := 0
var time_left := 0.0
var wave := 0
var completed := 0
var active_time := 0.0
var category := "solo"
var peers := {}          # id -> {name, ready}
var players := {}        # id -> data pertandingan
var queue: Array = []
var pending := {}        # slot -> type (sedang spawn)
var enemies := {}        # eid -> {type, hp, max_hp, contrib}
var wave_players := 1
var rng := RandomNumberGenerator.new()
var loot := RandomNumberGenerator.new()    # undian token, terpisah supaya isi wave tidak ikut bergeser
var seed_value := 0
var god_mode := false    # hanya build debug
var results := {}
var rush := false        # skip wave: wave baru datang tiap Cfg.RUSH_INTERVAL detik
var _rush_left := 0.0
var map := "graveyard"   # "hell": iblis dan token iblis; dipilih host di lobby

var _killed := 0
var _wave_end := {}      # nomor wave -> jumlah zombie kumulatif sampai wave itu
var _spawned_total := 0
var _spawn_timer := 0.0
var _next_eid := 1
var _next_slot := 1


func _init() -> void:
	rng.randomize()
	loot.randomize()


func _set_phase(p: String, duration: float = 0.0) -> void:
	phase = p
	phase_seq += 1
	time_left = duration
	phase_changed.emit(p)


## Pesan dikirim sebagai [kunci, isi] agar tiap pemain membacanya dalam bahasanya sendiri.
func _say(text: Array, sound: String = "", to: int = 0) -> void:
	event.emit("toast", {"text": text, "sound": sound, "to": to})


# --- Lobby -----------------------------------------------------------------

func add_peer(id: int, player_name: String) -> void:
	peers[id] = {"name": player_name, "ready": false, "loadout": "classic_pistol", "arsenal": Cfg.arsenal({})}


func remove_peer(id: int) -> void:
	peers.erase(id)
	stop_revive(id)
	if players.has(id):
		var pl: Dictionary = players[id]
		if pl["helper"] != 0:
			stop_revive(pl["helper"])
		players.erase(id)
		if phase in ["PREPARE", "WAVE", "SHOP"]:
			if players.is_empty():
				reset_to_lobby()
			else:
				_check_defeat()
	if phase == "COUNTDOWN":
		_update_countdown()


## `weapon` = pilihan terakhir (dipegang di lobby), `arsenal` = senjata yang dibawa untuk tiap kelas.
## Pertandingan selalu mulai dari tahap 1; tahap di atasnya lewat upgrade.
func set_loadout(id: int, weapon: String, arsenal := {}) -> void:
	if not peers.has(id) or not Cfg.WEAPONS.has(weapon) or not Cfg.TIERS.has(Cfg.kind(weapon)) or Cfg.soon(weapon):
		return
	peers[id]["loadout"] = weapon
	peers[id]["arsenal"] = Cfg.arsenal(arsenal)
	peers[id]["arsenal"][Cfg.kind(weapon)] = weapon


## Peta hanya bisa diganti sebelum pertandingan dimulai.
func set_map(value: String) -> void:
	if phase in ["LOBBY", "COUNTDOWN"] and Look.MAPS.has(value):
		map = value


func set_ready(id: int, value: bool) -> void:
	if not peers.has(id) or not (phase in ["LOBBY", "COUNTDOWN"]):
		return
	if peers[id]["ready"] == value:
		return
	peers[id]["ready"] = value
	_update_countdown()


func ready_count() -> int:
	var n := 0
	for id in peers:
		if peers[id]["ready"]:
			n += 1
	return n


func _update_countdown() -> void:
	var n := ready_count()
	if n == 0:
		if phase == "COUNTDOWN":
			_set_phase("LOBBY")
		return
	if phase == "LOBBY":
		_set_phase("COUNTDOWN", Cfg.COUNTDOWN_LONG)
	if n == peers.size():
		time_left = minf(time_left, Cfg.COUNTDOWN_SHORT)


# --- Fase ------------------------------------------------------------------

func _new_player(id: int) -> Dictionary:
	var first: String = Cfg.TIERS[0]
	return {
		"id": id, "name": peers[id]["name"], "life": "active", "hp": Cfg.HP_BASE, "max_hp": Cfg.HP_BASE, "hp_level": 0,
		"weapons": {first: true}, "arsenal": peers[id]["arsenal"].duplicate(), "slot": first, "tier": 0,
		"upgrade": 0, "cash": 0, "tokens": 0, "charge": 0, "kills": 0, "assists": 0, "cd": 0.0,
		"invuln": 0.0, "down_left": 0.0, "helper": 0, "revive_prog": 0.0, "target": 0,
		"respawn_seq": 0,
	}


func _lock_roster() -> void:
	match_id += 1
	players.clear()
	for id in peers:
		if peers[id]["ready"]:
			players[id] = _new_player(id)
	for id in peers:
		peers[id]["ready"] = false
	if players.is_empty():
		_set_phase("LOBBY")
		return
	wave = 0
	completed = 0
	active_time = 0.0
	rush = false
	_killed = 0
	_spawned_total = 0
	_wave_end.clear()
	queue.clear()
	pending.clear()
	enemies.clear()
	seed_value = randi()
	rng.seed = seed_value
	_set_phase("PREPARE", Cfg.PREPARE_TIME)


func start_wave(number: int) -> void:
	wave = number
	wave_players = maxi(1, players.size())
	if wave == 1:
		category = "coop" if players.size() > 1 else "solo"
	queue = Cfg.wave_queue(wave, wave_players, rng)
	pending.clear()
	enemies.clear()
	_killed = 0
	_spawned_total = queue.size()
	_wave_end = {wave: _spawned_total}
	_spawn_timer = 0.5
	_set_phase("WAVE")
	_say(["say.wave_start", [wave]], "wave")


func reset_to_lobby() -> void:
	for eid in enemies.keys():
		enemies.erase(eid)
		enemy_removed.emit(eid, false)
	players.clear()
	queue.clear()
	pending.clear()
	results = {}
	rush = false
	wave = 0
	completed = 0
	active_time = 0.0
	for id in peers:
		peers[id]["ready"] = false
	_set_phase("LOBBY")


func tick(delta: float) -> void:
	for id in players:
		var pl: Dictionary = players[id]
		pl["cd"] = maxf(0.0, pl["cd"] - delta)
		pl["invuln"] = maxf(0.0, pl["invuln"] - delta)
	match phase:
		"COUNTDOWN":
			time_left -= delta
			if time_left <= 0.0:
				_lock_roster()
		"PREPARE":
			time_left -= delta
			if time_left <= 0.0:
				start_wave(1)
		"WAVE":
			active_time += delta
			_tick_down(delta)
			if phase == "WAVE":
				if rush:
					_tick_rush(delta)
				_tick_spawn(delta)
				_check_clear()
		"SHOP":
			time_left -= delta
			if time_left <= 0.0:
				start_wave(wave + 1)
		"RESULTS":
			time_left -= delta
			if time_left <= 0.0:
				reset_to_lobby()


func _tick_down(delta: float) -> void:
	for id in players.keys():
		var pl: Dictionary = players[id]
		if pl["life"] != "down":
			continue
		pl["down_left"] -= delta
		if pl["helper"] != 0:
			var helper: Dictionary = players.get(pl["helper"], {})
			if helper.is_empty() or helper["life"] != "active":
				pl["helper"] = 0
				pl["revive_prog"] = 0.0
			else:
				pl["revive_prog"] += delta
				if pl["revive_prog"] >= Cfg.REVIVE_TIME - 0.0001:
					_revive(pl)
					continue
		if pl["down_left"] <= 0.0:
			if pl["helper"] != 0 and players.has(pl["helper"]):
				players[pl["helper"]]["target"] = 0
			pl["helper"] = 0
			pl["life"] = "dead"
			_say(["say.dead", [pl["name"]]], "down")
	_check_defeat()


# --- Skip wave --------------------------------------------------------------

## Tombol skip wave: nyala = wave berikutnya langsung datang, lalu satu lagi tiap
## Cfg.RUSH_INTERVAL detik tanpa menunggu musuh mati, tanpa jeda belanja; mati = sisa zombie dihabisi lalu jeda seperti biasa.
func set_rush(id: int, value: bool) -> bool:
	if not (phase in ["WAVE", "SHOP"]) or not players.has(id) or players[id]["life"] != "active" or rush == value:
		return false
	rush = value
	_rush_left = Cfg.RUSH_INTERVAL
	if not rush:
		_say(["say.rush_off"], "clear")
		return true
	_say(["say.rush_on", [players[id]["name"]]], "siren")
	if phase == "SHOP":
		start_wave(wave + 1)
	elif wave <= completed + 1:
		# Paling banyak satu wave ditumpuk di depan.
		_append_wave()
	return true


## Wave naik sesuai waktu; kalau semua musuh habis lebih cepat, tidak perlu menunggu.
func _tick_rush(delta: float) -> void:
	_rush_left -= delta
	if _rush_left > 0.0 and remaining() > 0:
		return
	_rush_left = Cfg.RUSH_INTERVAL
	_append_wave()


func _append_wave() -> void:
	wave += 1
	var more := Cfg.wave_queue(wave, wave_players, rng)
	queue.append_array(more)
	_spawned_total += more.size()
	_wave_end[wave] = _spawned_total
	_say(["say.wave_next", [wave]], "wave")


## Saat skip wave, wave lama dianggap bersih setelah zombie sejumlah itu mati.
func _pass_stacked_waves() -> void:
	while completed + 1 < wave and _killed >= int(_wave_end.get(completed + 1, 1 << 30)):
		var bonus := _reward_wave(completed + 1)
		for id in players:
			if players[id]["life"] == "dead":
				_respawn(players[id])
		_say(["say.wave_passed", [completed, bonus]], "clear")


func _reward_wave(number: int) -> int:
	completed = number
	var bonus := Cfg.wave_bonus(number) + (150 if number % 10 == 0 else 0)
	for id in players:
		_earn(id, bonus)
	return bonus


func _earn(id: int, amount: int) -> void:
	players[id]["cash"] += amount


func _respawn(pl: Dictionary) -> void:
	pl["life"] = "active"
	pl["hp"] = 60
	pl["respawn_seq"] += 1


# --- Spawn dan penyelesaian wave ------------------------------------------

func remaining() -> int:
	return queue.size() + pending.size() + enemies.size()


func _tick_spawn(delta: float) -> void:
	var cap := Cfg.alive_cap(wave, wave_players)
	if queue.is_empty() or enemies.size() + pending.size() >= cap:
		return
	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return
	_spawn_timer = Cfg.spawn_interval(wave, wave_players)
	var room := cap - enemies.size() - pending.size()
	for i in mini(Cfg.spawn_batch(wave), mini(room, queue.size())):
		# Permintaan yang gagal masuk antrean lagi, jadi antrean bisa berubah di tengah jalan.
		if queue.is_empty():
			break
		var item = queue.pop_front()
		var slot := _next_slot
		_next_slot += 1
		pending[slot] = item
		var type: String = item if item is String else item["type"]
		spawn_requested.emit(slot, type)


func confirm_spawn(slot: int) -> int:
	if phase != "WAVE" or not pending.has(slot):
		return 0
	var item = pending[slot]
	pending.erase(slot)
	var data: Dictionary
	if item is String:
		var hp := Cfg.enemy_hp(item, wave, wave_players)
		data = {"type": item, "hp": hp, "max_hp": hp, "contrib": {}}
	else:
		data = item
	var eid := _next_eid
	_next_eid += 1
	enemies[eid] = data
	return eid


func fail_spawn(slot: int) -> void:
	if pending.has(slot):
		queue.push_front(pending[slot])
		pending.erase(slot)


## Musuh macet: kembali ke antrean dengan HP dan kontribusi yang sama.
func requeue_enemy(eid: int) -> void:
	if not enemies.has(eid):
		return
	queue.append(enemies[eid])
	enemies.erase(eid)
	enemy_removed.emit(eid, false)


func active_ids() -> Array:
	var out: Array = []
	for id in players:
		if players[id]["life"] == "active":
			out.append(id)
	return out


func _check_defeat() -> bool:
	if not (phase in ["PREPARE", "WAVE", "SHOP"]):
		return false
	if not active_ids().is_empty():
		return false
	_end_match(["end.team" if players.size() > 1 else "end.solo"])
	return true


func _check_clear() -> void:
	if phase != "WAVE" or remaining() > 0 or active_ids().is_empty():
		return
	var bonus := 0
	# Termasuk wave yang menumpuk akibat skip wave dan belum dibayar.
	for number in range(completed + 1, wave + 1):
		if number == wave or _wave_end.has(number):
			bonus += _reward_wave(number)
	for id in players:
		var pl: Dictionary = players[id]
		pl["helper"] = 0
		pl["target"] = 0
		pl["revive_prog"] = 0.0
		if pl["life"] == "down":
			pl["life"] = "active"
			pl["hp"] = 40
		elif pl["life"] == "dead":
			_respawn(pl)
	_set_phase("SHOP", Cfg.SHOP_TIME)
	_say(["say.wave_cleared", [wave, bonus]], "clear")
	if wave + 1 == 5:
		_say(["say.zone_east"], "siren")
	elif wave + 1 == 10:
		_say(["say.zone_west"], "siren")


func _end_match(reason: Array) -> void:
	var rows := {}
	for id in players:
		rows[id] = {"name": players[id]["name"], "kills": players[id]["kills"], "assists": players[id]["assists"]}
	results = {"match_id": match_id, "category": category, "completed": completed,
		"active_ms": int(round(active_time * 1000.0)), "players": rows, "reason": reason}
	for eid in enemies.keys():
		enemies.erase(eid)
		enemy_removed.emit(eid, false)
	queue.clear()
	pending.clear()
	_set_phase("RESULTS", Cfg.RESULTS_TIME)
	results_ready.emit(results)


## Gangguan teknis (semua rute rusak): kembali ke lobby tanpa menyentuh rekor.
func abort_match(reason: Array) -> void:
	_say(reason, "deny")
	reset_to_lobby()


# --- Damage ----------------------------------------------------------------

## `by_skill`: kill dari skill tidak mengisi skill berikutnya.
func damage_enemy(eid: int, attacker: int, amount: int, by_skill := false) -> Dictionary:
	var out := {"applied": 0, "killed": false}
	if phase != "WAVE" or not enemies.has(eid) or amount <= 0:
		return out
	var e: Dictionary = enemies[eid]
	var applied: int = mini(amount, e["hp"])
	e["hp"] -= applied
	e["contrib"][attacker] = e["contrib"].get(attacker, 0) + applied
	out["applied"] = applied
	if e["hp"] <= 0:
		out["killed"] = true
		enemies.erase(eid)
		_pay_kill(eid, e, attacker)
		if not by_skill:
			_charge(attacker, "kills")
		enemy_removed.emit(eid, true)
		_killed += 1
		_pass_stacked_waves()
	return out


func _pay_kill(eid: int, e: Dictionary, killer: int) -> void:
	var def: Dictionary = Cfg.ENEMIES[e["type"]]
	var value: int = def["cash"]
	if players.has(killer):
		players[killer]["kills"] += 1
		_earn(killer, value)
		event.emit("cash", {"to": killer, "amount": value})
		if loot.randf() < def["token"]:
			# Token langsung tercatat; yang terbang ke pemain hanya gambarnya.
			players[killer]["tokens"] += def["tokens"]
			event.emit("token", {"to": killer, "amount": def["tokens"], "eid": eid})
	for id in e["contrib"]:
		if id == killer or not players.has(id):
			continue
		if e["contrib"][id] * 5 >= e["max_hp"]:
			var share := int(floor(value * 0.4))
			players[id]["assists"] += 1
			_earn(id, share)
			event.emit("cash", {"to": id, "amount": share})


func damage_player(id: int, amount: int) -> bool:
	if phase != "WAVE" or not players.has(id):
		return false
	var pl: Dictionary = players[id]
	if pl["life"] != "active" or pl["invuln"] > 0.0 or god_mode:
		return false
	pl["hp"] = maxi(0, pl["hp"] - amount)
	pl["invuln"] = Cfg.HIT_INVULN
	stop_revive(id)
	event.emit("hurt", {"to": id, "amount": amount})
	if pl["hp"] == 0:
		var others := active_ids()
		others.erase(id)
		if others.is_empty():
			pl["life"] = "dead"
		else:
			pl["life"] = "down"
			pl["down_left"] = Cfg.DOWN_TIME
			pl["helper"] = 0
			pl["revive_prog"] = 0.0
			_say(["say.down", [pl["name"]]], "down")
		_check_defeat()
	return true


# --- Revive ----------------------------------------------------------------

## Jarak dan penghalang diperiksa dunia sebelum memanggil ini.
func start_revive(helper_id: int, target_id: int) -> bool:
	if phase != "WAVE" or helper_id == target_id:
		return false
	if not players.has(helper_id) or not players.has(target_id):
		return false
	var h: Dictionary = players[helper_id]
	var t: Dictionary = players[target_id]
	if h["life"] != "active" or t["life"] != "down" or h["target"] != 0:
		return false
	if t["helper"] != 0:
		_say(["say.busy_help"], "deny", helper_id)
		return false
	t["helper"] = helper_id
	t["revive_prog"] = 0.0
	h["target"] = target_id
	return true


func stop_revive(helper_id: int) -> void:
	if not players.has(helper_id):
		return
	var h: Dictionary = players[helper_id]
	var target: int = h["target"]
	h["target"] = 0
	if players.has(target) and players[target]["helper"] == helper_id:
		players[target]["helper"] = 0
		players[target]["revive_prog"] = 0.0


func _revive(t: Dictionary) -> void:
	if players.has(t["helper"]):
		players[t["helper"]]["target"] = 0
	t["helper"] = 0
	t["revive_prog"] = 0.0
	t["life"] = "active"
	t["hp"] = 40
	t["invuln"] = Cfg.REVIVE_INVULN
	_say(["say.revived", [t["name"]]], "revive")


# --- Senjata ---------------------------------------------------------------

func switch_slot(id: int, slot: String) -> bool:
	if not players.has(id):
		return false
	var pl: Dictionary = players[id]
	if pl["life"] != "active":
		return false
	if not pl["weapons"].has(slot):
		if Cfg.TIERS.has(slot):
			_say(["say.locked", [["weapon." + pl["arsenal"][slot]]]], "deny", id)
		return false
	if pl["slot"] == slot:
		return false
	pl["slot"] = slot
	pl["cd"] = maxf(pl["cd"], Cfg.EQUIP_TIME)
	return true


## Mengesahkan satu serangan. Mengembalikan nama senjata, atau "" bila ditolak.
func try_attack(id: int) -> String:
	if phase != "WAVE" or not players.has(id):
		return ""
	var pl: Dictionary = players[id]
	if pl["life"] != "active" or pl["cd"] > 0.03 or pl["target"] != 0:
		return ""
	var weapon := held(pl)
	pl["cd"] = Cfg.WEAPONS[weapon]["cooldown"]
	pl["invuln"] = minf(pl["invuln"], Cfg.HIT_INVULN)
	_charge(id, "shots")
	return weapon


# --- Skill senjata tahap 4 ----------------------------------------------------

## Mengisi skill senjata di tangan; berhenti di penuh sampai skillnya keluar.
func _charge(id: int, by: String) -> void:
	if not players.has(id):
		return
	var skill: Dictionary = Cfg.SKILLS.get(held(players[id]), {})
	if not skill.is_empty() and skill["by"] == by:
		players[id]["charge"] = mini(players[id]["charge"] + 1, skill["need"])


## Senjata yang skillnya siap keluar, atau "".
func ready_skill(id: int) -> String:
	if phase != "WAVE" or not players.has(id) or players[id]["life"] != "active":
		return ""
	var weapon := held(players[id])
	return weapon if Cfg.SKILLS.has(weapon) and players[id]["charge"] >= Cfg.SKILLS[weapon]["need"] else ""


func spend_skill(id: int) -> void:
	players[id]["charge"] = 0


# --- Tahap senjata ----------------------------------------------------------

## Senjata yang sedang dipegang.
static func held(pl: Dictionary) -> String:
	return pl["arsenal"][pl["slot"]]


## Nama senjata tahap berikutnya, atau "" bila sudah tahap tertinggi.
static func next_weapon(pl: Dictionary) -> String:
	var tier: int = pl.get("tier", 0)
	return pl["arsenal"][Cfg.TIERS[tier + 1]] if tier + 1 < Cfg.TIERS.size() else ""


## Naik satu tahap memakai koin. from_tier mencegah satu tekanan terhitung dua kali.
func upgrade_weapon(id: int, from_tier: int) -> bool:
	if not (phase in ["PREPARE", "WAVE", "SHOP"]) or not players.has(id):
		return false
	var pl: Dictionary = players[id]
	var next := next_weapon(pl)
	if pl["life"] != "active" or pl["tier"] != from_tier or next == "" or pl["target"] != 0:
		return false
	var price: int = Cfg.WEAPONS[next]["price"]
	if pl["cash"] < price:
		_say(["say.short", [price - pl["cash"], ["weapon." + next]]], "deny", id)
		return false
	pl["cash"] -= price
	pl["tier"] += 1
	pl["weapons"][Cfg.kind(next)] = true
	pl["slot"] = Cfg.kind(next)
	pl["cd"] = Cfg.EQUIP_TIME
	_say(["say.weapon_up", [pl["tier"] + 1, ["weapon." + next]]], "upgrade", id)
	return true


# --- Upgrade HP ------------------------------------------------------------

## Harga tekanan berikutnya.
static func hp_price(pl: Dictionary) -> int:
	var level: int = pl["hp_level"]
	return Cfg.HP_PRICES[level] if level < Cfg.HP_PRICES.size() else Cfg.HEAL_PRICE


## Masih ada yang bisa dibeli: tingkat berikutnya, atau pemulihan bila HP kurang.
static func hp_offer(pl: Dictionary) -> bool:
	return pl["hp_level"] < Cfg.HP_PRICES.size() or pl["hp"] < pl["max_hp"]


## from_level mencegah satu tekanan terhitung dua kali.
func upgrade_health(id: int, from_level: int) -> bool:
	if not (phase in ["PREPARE", "WAVE", "SHOP"]) or not players.has(id):
		return false
	var pl: Dictionary = players[id]
	if pl["life"] != "active" or pl["hp_level"] != from_level or not hp_offer(pl):
		return false
	var price := hp_price(pl)
	if pl["cash"] < price:
		_say(["say.short", [price - pl["cash"], ["item.health"]]], "deny", id)
		return false
	pl["cash"] -= price
	if pl["hp_level"] < Cfg.HP_PRICES.size():
		pl["hp_level"] += 1
		pl["max_hp"] += Cfg.HP_STEP
		_say(["say.health", [pl["max_hp"]]], "heal", id)
	else:
		_say(["say.healed"], "heal", id)
	pl["hp"] = pl["max_hp"]
	return true


# --- Snapshot untuk HUD dan client ------------------------------------------

func public_state(for_id: int) -> Dictionary:
	var list := {}
	for id in players:
		var pl: Dictionary = players[id]
		if id == for_id:
			list[id] = pl.duplicate(true)
		else:
			list[id] = {"id": id, "name": pl["name"], "life": pl["life"], "hp": pl["hp"],
				"max_hp": pl["max_hp"], "slot": pl["slot"], "arsenal": pl["arsenal"].duplicate(), "down_left": pl["down_left"], "helper": pl["helper"],
				"revive_prog": pl["revive_prog"], "respawn_seq": pl["respawn_seq"]}
	var boss_hp := 0
	var boss_max := 0
	for eid in enemies:
		if enemies[eid]["type"] == "crusher":
			boss_hp = enemies[eid]["hp"]
			boss_max = enemies[eid]["max_hp"]
	return {"map": map, "phase": phase, "match_id": match_id, "phase_seq": phase_seq, "time_left": time_left, "category": category,
		"wave": wave, "completed": completed, "active_time": active_time, "remaining": remaining(),
		"alive": enemies.size(), "players": list, "peers": peers.duplicate(true), "results": results,
		"rush": rush, "boss_hp": boss_hp, "boss_max": boss_max}
