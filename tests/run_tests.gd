extends SceneTree
## Tes logika tanpa tampilan.
## godot --headless --path . -s tests/run_tests.gd

var failures := 0
var checks := 0


func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		printerr("GAGAL: ", label)


func eq(a, b, label: String) -> void:
	check(a == b, "%s (hasil %s, harapan %s)" % [label, str(a), str(b)])


func _init() -> void:
	test_waves()
	test_damage()
	test_countdown()
	test_solo_economy()
	test_upgrades()
	test_ammo_and_slots()
	test_loadout()
	test_arsenal()
	test_skip_wave()
	test_assist_down_revive()
	test_defeat_and_queue()
	test_boss_wave()
	test_auto_resolution()
	test_profile()
	test_tokens()
	test_savings()
	test_maps()
	print("%d pemeriksaan, %d gagal" % [checks, failures])
	quit(1 if failures > 0 else 0)


func make(count: int = 1) -> MatchSim:
	var sim := MatchSim.new()
	for i in count:
		sim.add_peer(i + 1, "P%d" % (i + 1))
	return sim


func begin(count: int = 1) -> MatchSim:
	var sim := make(count)
	for i in count:
		sim.set_ready(i + 1, true)
	sim.tick(5.01)
	sim.tick(10.01)
	return sim


func spawn_all(sim: MatchSim) -> void:
	var slots: Array = []
	var cb := func(slot: int, _type: String): slots.append(slot)
	sim.spawn_requested.connect(cb)
	for i in 2000:
		sim.tick(1.3)
		for s in slots:
			sim.confirm_spawn(s)
		slots.clear()
		if sim.queue.is_empty() or sim.enemies.size() >= Cfg.alive_cap(sim.wave, sim.wave_players):
			break
	sim.spawn_requested.disconnect(cb)


func clear_wave(sim: MatchSim, killer: int = 1) -> void:
	for i in 100:
		spawn_all(sim)
		for eid in sim.enemies.keys():
			sim.damage_enemy(eid, killer, 999999)
		sim.tick(0.01)
		if sim.phase != "WAVE":
			return


func test_waves() -> void:
	eq(Cfg.wave_composition(1, 1), {"walker": 30, "runner": 0, "armored": 0, "crusher": 0}, "W1 solo")
	eq(Cfg.wave_composition(5, 1), {"walker": 75, "runner": 23, "armored": 0, "crusher": 0}, "W5 solo")
	eq(Cfg.wave_composition(10, 4), {"walker": 232, "runner": 230, "armored": 51, "crusher": 1}, "W10 P4")
	eq(Cfg.wave_composition(20, 4), {"walker": 434, "runner": 557, "armored": 247, "crusher": 1}, "W20 P4")
	eq(Cfg.wave_composition(30, 8), {"walker": 1395, "runner": 1792, "armored": 796, "crusher": 1}, "W30 P8")
	eq(Cfg.alive_cap(1, 1), 30, "cap W1")
	eq(Cfg.alive_cap(5, 1), 50, "cap W5")
	eq(Cfg.alive_cap(10, 4), 64, "cap W10 P4")
	eq(Cfg.alive_cap(20, 4), 64, "cap W20 P4")
	eq(Cfg.alive_cap(30, 8), 64, "cap W30 P8")
	eq(Cfg.enemy_hp("crusher", 10, 4), 1344, "HP boss W10 P4")
	eq(Cfg.enemy_hp("armored", 10, 1), 98, "HP armored W10")
	eq(Cfg.wave_regular(1, 3), 60, "3 peserta W1")
	eq(Cfg.wave_regular(1, 2), 45, "2 peserta W1")
	for w in range(1, 40):
		if Cfg.wave_regular(w + 1, 1) <= Cfg.wave_regular(w, 1) or Cfg.spawn_interval(w + 1, 1) > Cfg.spawn_interval(w, 1):
			check(false, "wave %d harus lebih ramai dan tidak lebih lambat" % (w + 1))
	eq([Cfg.spawn_batch(1), Cfg.spawn_batch(7), Cfg.spawn_batch(30)], [3, 6, 8], "keluar berkelompok")
	for type in Cfg.ENEMIES:
		for w in range(1, 40):
			if Cfg.enemy_speed(type, w + 1) < Cfg.enemy_speed(type, w) or Cfg.enemy_windup(type, w + 1) > Cfg.enemy_windup(type, w):
				check(false, "%s wave %d tidak boleh melambat" % [type, w + 1])
	eq([Cfg.enemy_speed("walker", 1), Cfg.enemy_speed("walker", 40), Cfg.enemy_speed("runner", 40)], [3.2, 5.0, 7.5], "kecepatan awal dan batas")
	eq([Cfg.enemy_windup("walker", 1), Cfg.enemy_windup("walker", 60)], [0.3, 0.15], "ancang-ancang awal dan batas")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var q := Cfg.wave_queue(10, 4, rng)
	eq(q.find("crusher"), 171, "boss setelah sepertiga")


func test_damage() -> void:
	eq(int(round(Cfg.pellet_damage("pistol", 0, 5.0, "torso", "walker"))), 34, "pistol badan")
	eq(int(round(Cfg.pellet_damage("pistol", 0, 5.0, "head", "walker"))), 68, "pistol kepala")
	eq(int(round(Cfg.pellet_damage("pistol", 0, 5.0, "torso", "armored"))), 22, "armor dada")
	eq(int(round(Cfg.pellet_damage("pistol", 0, 5.0, "head", "armored"))), 68, "armor kepala")
	eq(int(round(8 * Cfg.pellet_damage("shotgun", 0, 3.0, "torso", "walker"))), 128, "shotgun dekat")
	eq(int(round(Cfg.pellet_damage("rifle", 2, 10.0, "head", "walker"))), 76, "rifle II kepala")
	check(is_equal_approx(Cfg.distance_factor("shotgun", 18.0), 0.3), "shotgun 18 m")
	eq(Cfg.distance_factor("shotgun", 19.0), 0.0, "shotgun jauh")


func test_countdown() -> void:
	var sim := make(4)
	sim.set_ready(1, true)
	eq(sim.phase, "COUNTDOWN", "mulai hitung")
	eq(sim.time_left, 20.0, "20 detik")
	sim.set_ready(1, false)
	eq(sim.phase, "LOBBY", "batal")
	sim.set_ready(1, true)
	sim.set_ready(1, true)
	sim.set_ready(2, true)
	sim.set_ready(3, true)
	eq(sim.time_left, 20.0, "belum semua siap")
	sim.tick(20.01)
	eq(sim.phase, "PREPARE", "kunci")
	eq(sim.players.size(), 3, "hanya yang siap")
	sim.tick(10.01)
	eq(sim.remaining(), 60, "3 peserta 60 walker")
	var solo := make(1)
	solo.set_ready(1, true)
	eq(solo.time_left, 5.0, "solo 5 detik")


func test_solo_economy() -> void:
	var sim := begin()
	eq(sim.phase, "WAVE", "wave 1")
	eq(sim.remaining(), 30, "30 walker")
	for expected in [340, 784, 1350]:
		clear_wave(sim)
		eq(sim.phase, "SHOP", "toko")
		eq(sim.time_left, 5.0, "wave berikutnya dalam 5 detik")
		eq(sim.players[1]["cash"], expected, "saldo")
		sim.tick(20.01)
	eq(sim.completed, 3, "3 wave")


func test_upgrades() -> void:
	var sim := begin()
	clear_wave(sim)
	clear_wave(sim) if sim.phase == "WAVE" else sim.tick(20.01)
	clear_wave(sim)
	var pl: Dictionary = sim.players[1]
	eq(pl["cash"], 784, "784")
	check(sim.upgrade_weapon(1, 0), "naik ke shotgun")
	eq([pl["cash"], pl["tier"], pl["slot"]], [384, 1, "shotgun"], "tahap 2")
	check(not sim.upgrade_weapon(1, 0), "tekanan ganda ditolak")
	check(not sim.upgrade_weapon(1, 1), "koin kurang untuk rifle")
	check(sim.upgrade_health(1, 0), "upgrade HP")
	eq([pl["cash"], pl["hp"], pl["max_hp"], pl["hp_level"]], [234, 125, 125, 1], "+25 HP, terisi penuh")
	check(not sim.upgrade_health(1, 0), "tekanan ganda ditolak")
	check(not sim.upgrade_health(1, 1), "koin kurang untuk tingkat 2")
	pl["cash"] = 100000
	for level in range(1, 5):
		check(sim.upgrade_health(1, level), "tingkat %d" % (level + 1))
	eq([pl["max_hp"], pl["hp_level"]], [225, 5], "tingkat terakhir")
	check(not sim.upgrade_health(1, 5), "HP penuh di tingkat terakhir: tidak ada yang dijual")
	pl["hp"] = 10
	var cash: int = pl["cash"]
	check(sim.upgrade_health(1, 5), "pulihkan")
	eq([pl["hp"], cash - pl["cash"]], [225, Cfg.HEAL_PRICE], "penuh lagi, bayar pemulihan")
	check(pl["cash"] >= 0, "tidak negatif")
	var e3 := begin()
	clear_wave(e3)
	e3.tick(20.01)
	clear_wave(e3)
	e3.tick(20.01)
	clear_wave(e3)
	var p3: Dictionary = e3.players[1]
	eq(p3["cash"], 1350, "1350 koin setelah wave 3")
	p3["cash"] = 4600
	check(e3.upgrade_weapon(1, 0) and e3.upgrade_weapon(1, 1) and e3.upgrade_weapon(1, 2), "4 tahap berurutan")
	eq([p3["slot"], p3["tier"], p3["cash"]], ["minigun", 3, 0], "tahap 4: minigun")
	check(not e3.upgrade_weapon(1, 3), "tidak ada tahap 5")


func test_ammo_and_slots() -> void:
	var sim := begin()
	var fired := 0
	for i in 500:
		sim.tick(0.12)
		if sim.try_attack(1) == "classic_pistol":
			fired += 1
	eq(fired, 500, "peluru tak terbatas tanpa isi ulang")
	eq(sim.try_attack(1), "", "cooldown")
	check(not sim.switch_slot(1, "shotgun"), "senjata yang belum dimiliki ditolak")
	check(not sim.switch_slot(1, "knife"), "serangan jarak dekat sudah tidak ada")


func test_loadout() -> void:
	var sim := make(2)
	sim.set_loadout(1, "classic_rifle")
	sim.set_loadout(1, "rifle")
	sim.set_loadout(1, "bazooka")
	sim.set_loadout(1, "knife")
	eq(sim.peers[1]["loadout"], "classic_rifle", "pilihan tidak sah dan senjata Coming Soon diabaikan")
	sim.set_ready(1, true)
	sim.set_ready(2, true)
	sim.tick(5.01)
	var pl: Dictionary = sim.players[1]
	eq([pl["slot"], pl["tier"], pl["weapons"].keys()], ["pistol", 0, ["pistol"]], "selalu mulai dari tahap 1")
	check(not sim.switch_slot(1, "rifle"), "pilihan lobby tidak membuka tahap 3")
	pl["cash"] = 1600
	check(sim.upgrade_weapon(1, 0) and sim.upgrade_weapon(1, 1), "naik bertahap ke tahap 3")
	eq([pl["slot"], pl["cash"]], ["rifle", 0], "tahap 3 di tangan")
	eq([sim.players[2]["slot"], sim.players[2]["tier"]], ["pistol", 0], "rekan tidak terpengaruh")
	for id in ["shotgun", "pistol", "rifle"]:
		check(sim.switch_slot(1, id), "pindah ke " + id)
	check(not sim.switch_slot(1, "minigun"), "tahap 4 masih terkunci")
	sim.switch_slot(1, "pistol")
	pl["cash"] = 3000
	check(sim.upgrade_weapon(1, 2), "upgrade tetap dari tahap tertinggi")
	eq([pl["slot"], pl["cash"], pl["weapons"].size()], ["minigun", 0, 4], "senjata baru langsung dipakai")
	check(sim.switch_slot(1, "shotgun"), "senjata lama tetap bisa dipakai")
	sim.set_loadout(1, "pistol")
	eq(pl["slot"], "shotgun", "mengubah pilihan tidak mengganggu pertandingan")


## Tiga keluarga senjata; kelas di pertandingan memakai senjata yang dipilih untuk kelas itu.
func test_arsenal() -> void:
	eq(Cfg.WEAPONS.size(), Cfg.FAMILIES.size() * Cfg.TIERS.size(), "tiap keluarga lengkap")
	for family in Cfg.FAMILIES:
		for slot in Cfg.TIERS:
			var id := Cfg.weapon_id(family, slot)
			check(Cfg.WEAPONS.has(id) and Cfg.kind(id) == slot and Cfg.family(id) == family, "id " + id)
			check((Cfg.cost(id) > 0) == (family in ["undead", "demon"]), "harga " + id)
			eq(Cfg.WEAPONS[id]["price"], Cfg.WEAPONS[slot]["price"], "harga tahap " + id)
			if family in ["undead", "demon"]:
				var w: Dictionary = Cfg.WEAPONS[id]
				var base: Dictionary = Cfg.WEAPONS[slot]
				var gain: float = (w["damage"] * w["pellets"] / w["cooldown"]) / (base["damage"] * base["pellets"] / base["cooldown"])
				check(gain > 1.05 and gain < 1.6, "%s lebih kuat tapi wajar (%.2fx)" % [id, gain])
	var sim := make()
	sim.set_loadout(1, "classic_pistol", {"shotgun": "undead_shotgun", "rifle": "classic_minigun", "minigun": 7, "knife": "classic_knife"})
	sim.set_ready(1, true)
	sim.tick(5.01)
	sim.tick(10.01)
	var pl: Dictionary = sim.players[1]
	eq(pl["arsenal"], {"pistol": "classic_pistol", "shotgun": "undead_shotgun", "rifle": "classic_rifle", "minigun": "classic_minigun"}, "pilihan salah kelas atau rusak kembali ke bawaan")
	eq(sim.try_attack(1), "classic_pistol", "menembak dengan pistol klasik")
	eq(MatchSim.next_weapon(pl), "undead_shotgun", "tahap berikut memakai pilihan")
	pl["cash"] = 400
	check(sim.upgrade_weapon(1, 0) and MatchSim.held(pl) == "undead_shotgun", "naik tahap ke Rahang Kubur")
	eq(pl["cash"], 0, "harga tahap sama untuk semua keluarga")
	sim.tick(1.0)
	eq(sim.try_attack(1), "undead_shotgun", "menembak dengan Rahang Kubur")


func test_skip_wave() -> void:
	var sim := begin()
	var first: int = sim.remaining()
	check(sim.set_rush(1, true), "skip wave menyala")
	eq(sim.wave, 2, "wave berikutnya langsung datang")
	check(sim.remaining() > first, "zombie bertambah")
	sim.set_rush(1, false)
	sim.set_rush(1, true)
	eq(sim.wave, 2, "tekan berulang tidak menumpuk")
	sim.god_mode = true
	for i in 98:
		sim.tick(0.05)
	eq(sim.wave, 2, "belum 5 detik: wave tetap")
	for i in 4:
		sim.tick(0.05)
	eq(sim.wave, 3, "5 detik: wave naik tanpa membunuh")
	for i in 204:
		sim.tick(0.05)
	eq(sim.wave, 5, "naik lagi tiap 5 detik")
	eq(sim.completed, 0, "tanpa kill belum ada wave yang dibayar")
	for i in 400:
		sim._rush_left = Cfg.RUSH_INTERVAL
		for slot in sim.pending.keys():
			sim.confirm_spawn(slot)
		for eid in sim.enemies.keys():
			sim.damage_enemy(eid, 1, 999999)
		sim.tick(0.3)
		if sim.completed >= 4 and sim.wave >= 6:
			break
	check(sim.wave >= 6 and sim.phase == "WAVE", "terus berdatangan tanpa jeda (wave %d)" % sim.wave)
	check(sim.completed >= 4 and sim.players[1]["cash"] > 0, "wave yang lewat dihitung dan dibayar (%d)" % sim.completed)
	sim.set_rush(1, false)
	for slot in sim.pending.keys():
		sim.confirm_spawn(slot)      # permintaan spawn dari putaran di atas
	for i in 2000:
		spawn_all(sim)
		for eid in sim.enemies.keys():
			sim.damage_enemy(eid, 1, 999999)
		sim.tick(0.05)
		if sim.phase == "SHOP":
			break
	check(sim.phase == "SHOP" and sim.completed == sim.wave, "dimatikan: jeda kembali")
	check(sim.set_rush(1, true) and sim.phase == "WAVE", "skip saat jeda memulai wave")


func test_assist_down_revive() -> void:
	var sim := begin(3)
	spawn_all(sim)
	var eid: int = sim.enemies.keys()[0]
	sim.damage_enemy(eid, 1, 10)
	sim.damage_enemy(eid, 2, 10)
	var out := sim.damage_enemy(eid, 3, 34)
	eq(out["applied"], 10, "kontribusi dibatasi")
	eq([sim.players[1]["cash"], sim.players[2]["cash"], sim.players[3]["cash"]], [2, 2, 6], "assist")
	sim.damage_player(2, 200)
	eq(sim.players[2]["life"], "down", "down")
	check(sim.start_revive(1, 2), "revive")
	check(not sim.start_revive(3, 2), "satu penolong")
	sim.tick(2.0)
	sim.damage_player(1, 5)
	eq(sim.players[2]["revive_prog"], 0.0, "batal saat terkena")
	sim.start_revive(3, 2)
	sim.tick(4.01)
	eq([sim.players[2]["life"], sim.players[2]["hp"]], ["active", 40], "bangkit 40")
	sim.tick(3.0)
	sim.damage_player(2, 200)
	sim.tick(31.0)
	eq(sim.players[2]["life"], "dead", "gugur")
	sim.damage_player(3, 200)
	for slot in sim.pending.keys():
		sim.confirm_spawn(slot)
	clear_wave(sim)
	eq([sim.players[2]["hp"], sim.players[3]["hp"]], [60, 40], "respawn 60 dan down 40")


func test_defeat_and_queue() -> void:
	var sim := begin()
	spawn_all(sim)
	eq(sim.remaining(), 30, "sisa utuh")
	var eid: int = sim.enemies.keys()[0]
	sim.damage_enemy(eid, 1, 10)
	eid = sim.enemies.keys()[0]
	sim.requeue_enemy(eid)
	eq(sim.remaining(), 30, "antre ulang")
	eq(sim.queue.back()["hp"], 20, "HP dipertahankan")
	for id in sim.enemies.keys().slice(0, 7):
		sim.damage_enemy(id, 1, 999)
	sim.tick(0.01)
	eq(sim.phase, "WAVE", "antrean masih ada")
	var cash: int = sim.players[1]["cash"]
	sim.damage_player(1, 999)
	eq(sim.phase, "RESULTS", "kalah")
	eq(sim.completed, 0, "tanpa bonus")
	check(cash == 42, "saldo hanya kill")
	sim.tick(12.01)
	eq(sim.phase, "LOBBY", "reset")
	eq([sim.players.size(), sim.enemies.size(), sim.queue.size()], [0, 0, 0], "bersih")


func test_boss_wave() -> void:
	var sim := begin(4)
	sim.start_wave(10)
	eq(sim.remaining(), 514, "514 musuh")
	spawn_all(sim)
	eq(sim.enemies.size(), 64, "64 hidup")
	sim.players[1]["cash"] = 0
	sim.god_mode = true
	clear_wave(sim, 2)
	eq(sim.players[1]["cash"], 250 + 150, "bonus boss")


func test_profile() -> void:
	var store := ProfileStore.new()
	store.path = "user://test_profile.json"
	for suffix in ["", ".bak", ".rusak", ".tmp"]:
		DirAccess.remove_absolute(store.path + suffix)
	store.load_profile()
	check(store.submit("solo", 11, 5000), "rekor baru")
	check(not store.submit("solo", 10, 9000), "lebih rendah")
	check(store.submit("solo", 11, 6000), "waktu lebih lama")
	store.load_profile()
	eq([store.data["best_solo"]["completed"], store.data["best_solo"]["active_ms"]], [11, 6000], "muat")
	eq(store.data["best_coop"]["completed"], 0, "coop terpisah")
	var f := FileAccess.open(store.path, FileAccess.WRITE)
	f.store_string("{rusak")
	f.close()
	store.load_profile()
	check(store.status != "", "status rusak")
	check(FileAccess.file_exists(store.path + ".rusak"), "salinan rusak")
	eq(store.data["best_solo"]["completed"], 11, "pakai cadangan")
	f = FileAccess.open(store.path, FileAccess.WRITE)
	f.store_string('{"version": 99}')
	f.close()
	store.load_profile()
	check(not store.save(), "versi baru tidak ditimpa")
	for suffix in ["", ".bak", ".rusak", ".tmp"]:
		DirAccess.remove_absolute(store.path + suffix)


## Token undead: jatuh sesuai peluang, hanya untuk pembunuhnya, tidak terpakai belanja koin.
func test_tokens() -> void:
	var sim := begin(2)
	var drops := []
	sim.event.connect(func(name, data):
		if name == "token":
			drops.append(data))
	for type in Cfg.ENEMIES:
		var e: Dictionary = Cfg.ENEMIES[type]
		var before: int = sim.players[1]["tokens"]
		drops.clear()
		for i in 3000:
			sim._pay_kill(9000 + i, {"type": type, "contrib": {}}, 1)
		var rate := drops.size() / 3000.0
		check(absf(rate - e["token"]) < 0.035, "%s menjatuhkan token %.3f (rancangan %.2f)" % [type, rate, e["token"]])
		eq(sim.players[1]["tokens"] - before, drops.size() * int(e["tokens"]), "jumlah token " + type)
	eq(sim.players[2]["tokens"], 0, "token hanya untuk pembunuhnya")
	var kept: int = sim.players[1]["tokens"]
	sim.players[1]["cash"] = 400
	sim.upgrade_weapon(1, 0)
	eq(sim.players[1]["tokens"], kept, "belanja koin tidak mengurangi token")
	# Harga masuk akal: senjata pertama sekitar dua permainan sampai wave 8, seluruh keluarga belasan.
	var run := 0.0
	for w in range(1, 9):
		var mix := Cfg.wave_composition(w, 1)
		for type in mix:
			run += mix[type] * Cfg.ENEMIES[type]["token"] * Cfg.ENEMIES[type]["tokens"]
	var total := 0
	for slot in Cfg.TIERS:
		total += Cfg.cost("undead_" + slot)
	check(Cfg.cost("undead_pistol") / run > 1.2 and Cfg.cost("undead_pistol") / run < 3.0, "senjata pertama %.1f permainan" % (Cfg.cost("undead_pistol") / run))
	check(total / run > 12.0 and total / run < 40.0, "seluruh keluarga %.1f permainan" % (total / run))


func test_savings() -> void:
	var store := ProfileStore.new()
	store.path = "user://test_savings.json"
	for suffix in ["", ".bak", ".rusak", ".tmp"]:
		DirAccess.remove_absolute(store.path + suffix)
	store.load_profile()
	check(not store.owns("rifle") and store.owns("classic_rifle") and not store.owns("undead_rifle"), "klasik gratis, undead dibeli, laut belum dibuka")
	store.data["tokens"] = 9999
	check(not store.buy("minigun"), "senjata Coming Soon tidak bisa dibeli")
	store.data["tokens"] = 0
	store.data["tokens"] = 199
	check(not store.buy("undead_pistol"), "token kurang satu ditolak")
	store.data["tokens"] = 250
	check(not store.buy("classic_rifle") and not store.buy("bazooka"), "senjata gratis atau tidak dikenal tidak bisa dibeli")
	check(store.buy("undead_pistol") and store.data["tokens"] == 50, "beli Jari Lich")
	check(not store.buy("undead_pistol") and store.data["tokens"] == 50, "tidak bisa dibeli dua kali")
	store.data["settings"]["arsenal"]["pistol"] = "undead_pistol"
	store.data["settings"]["loadout"] = "undead_pistol"
	store.save()
	store.load_profile()
	eq([store.data["tokens"], store.data["owned"], store.data["settings"]["loadout"]], [50, ["undead_pistol"], "undead_pistol"], "pembelian tersimpan")
	var f := FileAccess.open(store.path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "tokens": -50, "owned": ["rifle", "x", 3, "undead_pistol", "undead_pistol"],
		"settings": {"loadout": "undead_minigun", "arsenal": {"knife": "arcane_knife", "shotgun": "undead_shotgun", "rifle": 5}}}))
	f.close()
	store.load_profile()
	eq([store.data["tokens"], store.data["owned"]], [0, ["undead_pistol"]], "tabungan dan kepemilikan rusak dibersihkan")
	eq([store.data["settings"]["loadout"], store.data["settings"]["arsenal"]["shotgun"], store.data["settings"]["arsenal"].has("knife")], ["classic_pistol", "classic_shotgun", false], "senjata yang belum dibeli tidak bisa dipakai")
	# Profil sebelum token: koin ditukar sekali, senjata arkana menjadi undead, pisau diganti token.
	f = FileAccess.open(store.path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "coins": 3000, "owned": ["arcane_rifle", "arcane_knife"],
		"settings": {"loadout": "arcane_rifle", "arsenal": {"rifle": "arcane_rifle", "knife": "arcane_knife"}}}))
	f.close()
	store.load_profile()
	eq([store.data["tokens"], store.data["owned"], store.data["settings"]["loadout"], store.data["settings"]["arsenal"]["rifle"]], [230, ["undead_rifle"], "undead_rifle", "undead_rifle"], "profil arkana dipindahkan")
	store.save()
	store.load_profile()
	eq([store.data["tokens"], store.data["owned"]], [230, ["undead_rifle"]], "pemindahan hanya terjadi sekali")
	f = FileAccess.open(store.path, FileAccess.WRITE)
	f.store_string('{"version": 1, "settings": {"loadout": "rifle"}}')
	f.close()
	store.load_profile()
	eq([store.data["tokens"], store.data["settings"]["loadout"], store.data["settings"]["arsenal"]["rifle"]], [0, "classic_pistol", "classic_rifle"], "profil lama tetap terbaca, senjata laut diganti klasik")
	store.read_only = true
	store.data["tokens"] = 900
	check(not store.buy("undead_pistol") and store.data["tokens"] == 900 and not store.owns("undead_pistol"), "gagal simpan: token kembali")
	for suffix in ["", ".bak", ".rusak", ".tmp"]:
		DirAccess.remove_absolute(store.path + suffix)


## Peta Neraka: dipilih sebelum pertandingan, dan senjata Iblis memakai token iblis.
func test_maps() -> void:
	var sim := make()
	eq(sim.public_state(1)["map"], "graveyard", "peta bawaan pemakaman")
	sim.set_map("neraka")
	eq(sim.map, "graveyard", "peta tidak dikenal ditolak")
	sim.set_map("hell")
	eq(sim.public_state(1)["map"], "hell", "peta Neraka ikut tersinkron")
	sim = begin()
	sim.set_map("hell")
	eq(sim.map, "graveyard", "peta tidak bisa diganti saat bermain")
	eq([Cfg.currency("demon_rifle"), Cfg.currency("undead_rifle")], ["demon_tokens", "tokens"], "mata uang tiap keluarga")
	var store := ProfileStore.new()
	store.path = "user://test_maps.json"
	for suffix in ["", ".bak", ".rusak", ".tmp"]:
		DirAccess.remove_absolute(store.path + suffix)
	store.load_profile()
	store.data["tokens"] = 5000
	check(not store.buy("demon_pistol"), "token zombie tidak membeli senjata iblis")
	store.data["demon_tokens"] = 400
	check(store.buy("demon_pistol") and store.data["demon_tokens"] == 50 and store.data["tokens"] == 5000, "senjata iblis dibeli dengan token iblis")
	store.data["settings"]["map"] = "hell"
	store.save()
	store.load_profile()
	eq([store.data["demon_tokens"], store.data["settings"]["map"], store.owns("demon_pistol")], [50, "hell", true], "token iblis dan pilihan peta tersimpan")
	var f := FileAccess.open(store.path, FileAccess.WRITE)
	f.store_string('{"version": 1, "demon_tokens": -9, "settings": {"map": "bulan"}}')
	f.close()
	store.load_profile()
	eq([store.data["demon_tokens"], store.data["settings"]["map"]], [0, "graveyard"], "nilai rusak dibersihkan")
	for suffix in ["", ".bak", ".rusak", ".tmp"]:
		DirAccess.remove_absolute(store.path + suffix)
	# Denah Neraka berbeda, tetapi semua titik bangkit harus terjangkau dari titik mulai.
	var a = load("res://scenes/Cemetery.tscn").instantiate()
	var b = load("res://scripts/hell.gd").new()
	root.add_child(a)
	root.add_child(b)
	for arena in [a, b]:
		if not arena.is_node_ready():
			arena._ready()
	check(b._circles != a._circles and b.zones[0].spots != a.zones[0].spots, "denah Neraka bukan salinan pemakaman")
	for arena in [a, b]:
		eq(arena.zones.map(func(z): return [z.zone_id, z.unlock_wave, z.spots.size()]), [["north", 1, 6], ["south", 1, 6], ["east", 5, 5], ["west", 10, 5]], "kelompok bangkit seimbang")
		var lost := []
		for zone in arena.zones:
			for at in zone.spots:
				var from: Vector2i = arena._cell_of(Vector2(at.x, at.z))
				for i in 4:
					var to: Vector3 = arena.spawn_point(i)
					if arena.astar.get_id_path(from, arena._cell_of(Vector2(to.x, to.z))).is_empty() or not arena._is_free(Vector2(at.x, at.z)):
						lost.append(at)
		eq(lost, [], "titik bangkit bebas dan terjangkau")
		check(range(8).all(func(i): return arena._is_free(Vector2(arena.spawn_point(i).x, arena.spawn_point(i).z))), "titik mulai pemain bebas")
	a.free()
	b.free()


## Resolusi 3D turun bila frame terlambat, dan berhenti turun bila itu tidak menolong.
func test_auto_resolution() -> void:
	var view = load("res://scripts/render_view.gd").new()
	var run := func(ms: float, seconds: float):
		for i in int(seconds * 1000.0 / ms):
			view._adapt(ms / 1000.0)
	run.call(16.0, 5.0)
	eq(view.scale_now, 1.0, "resolusi tetap saat lancar")
	run.call(30.0, 1.7)
	check(view.scale_now < 1.0, "resolusi turun saat berat")
	run.call(16.0, 5.0)
	check(is_equal_approx(view.scale_now, 0.87) and view.auto, "bertahan setelah lancar")
	view.scale_now = 1.0
	view._before = 0.0
	run.call(30.0, 5.0)
	check(view.scale_now == 1.0 and not view.auto, "dikembalikan bila resolusi bukan penyebabnya")
	view.free()
