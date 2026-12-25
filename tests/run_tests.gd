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
	test_shop()
	test_ammo_and_slots()
	test_loadout()
	test_arsenal()
	test_skip_wave()
	test_assist_down_revive()
	test_defeat_and_queue()
	test_boss_wave()
	test_auto_resolution()
	test_profile()
	test_savings()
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
	eq(Cfg.enemy_hp("crusher", 10, 4), 2240, "HP boss W10 P4")
	eq(Cfg.enemy_hp("armored", 10, 1), 159, "HP armored W10")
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
	eq([Cfg.enemy_speed("walker", 1), Cfg.enemy_speed("walker", 40), Cfg.enemy_speed("runner", 40)], [4.6, 7.5, 11.5], "kecepatan awal dan batas")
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
		eq(sim.players[1]["cash"], expected, "saldo")
		sim.tick(20.01)
	eq(sim.completed, 3, "3 wave")


func test_shop() -> void:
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
	check(not sim.buy(1, "heal", "b", sim.match_id, sim.phase_seq)["ok"], "HP penuh ditolak")
	check(not sim.buy(1, "upgrade2", "c", sim.match_id, sim.phase_seq)["ok"], "upgrade II ditolak")
	pl["cash"] = 500
	check(not sim.buy(1, "upgrade1", "d", sim.match_id, sim.phase_seq)["ok"], "saldo kurang")
	sim.tick(20.01)
	check(not sim.buy(1, "heal", "e", sim.match_id, sim.phase_seq)["ok"], "toko tutup")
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
		if sim.try_attack(1) == "pistol":
			fired += 1
	eq(fired, 500, "peluru tak terbatas tanpa isi ulang")
	eq(sim.try_attack(1), "", "cooldown")
	check(not sim.switch_slot(1, "shotgun"), "senjata yang belum dimiliki ditolak")
	check(sim.switch_slot(1, "knife") and sim.switch_slot(1, "pistol"), "belati dan kembali")


func test_loadout() -> void:
	var sim := make(2)
	sim.set_loadout(1, "rifle")
	sim.set_loadout(1, "bazooka")
	sim.set_loadout(1, "knife")
	eq(sim.peers[1]["loadout"], "rifle", "pilihan tidak sah diabaikan")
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
	for id in ["shotgun", "pistol", "knife", "rifle"]:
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
	eq(Cfg.WEAPONS.size(), Cfg.FAMILIES.size() * Cfg.SLOTS.size(), "tiap keluarga lengkap")
	for family in Cfg.FAMILIES:
		for slot in Cfg.SLOTS:
			var id := Cfg.weapon_id(family, slot)
			check(Cfg.WEAPONS.has(id) and Cfg.kind(id) == slot and Cfg.family(id) == family, "id " + id)
			check((Cfg.cost(id) > 0) == (family == "arcane"), "harga " + id)
			eq(Cfg.WEAPONS[id]["price"], Cfg.WEAPONS[slot]["price"], "harga tahap " + id)
			if family == "arcane":
				var w: Dictionary = Cfg.WEAPONS[id]
				var base: Dictionary = Cfg.WEAPONS[slot]
				var gain: float = (w["damage"] * w["pellets"] / w["cooldown"]) / (base["damage"] * base["pellets"] / base["cooldown"])
				check(gain > 1.05 and gain < 1.6, "%s lebih kuat tapi wajar (%.2fx)" % [id, gain])
	var sim := make()
	sim.set_loadout(1, "classic_pistol", {"shotgun": "arcane_shotgun", "rifle": "classic_minigun", "minigun": 7, "knife": "arcane_knife"})
	sim.set_ready(1, true)
	sim.tick(5.01)
	sim.tick(10.01)
	var pl: Dictionary = sim.players[1]
	eq(pl["arsenal"], {"pistol": "classic_pistol", "shotgun": "arcane_shotgun", "rifle": "rifle", "minigun": "minigun", "knife": "arcane_knife"}, "pilihan salah kelas atau rusak kembali ke bawaan")
	eq(sim.try_attack(1), "classic_pistol", "menembak dengan pistol klasik")
	eq(MatchSim.next_weapon(pl), "arcane_shotgun", "tahap berikut memakai pilihan")
	pl["cash"] = 400
	check(sim.upgrade_weapon(1, 0) and MatchSim.held(pl) == "arcane_shotgun", "naik tahap ke Naga Api")
	eq(pl["cash"], 0, "harga tahap sama untuk semua keluarga")
	sim.tick(1.0)
	eq(sim.try_attack(1), "arcane_shotgun", "menembak dengan Naga Api")
	check(sim.switch_slot(1, "knife") and MatchSim.held(pl) == "arcane_knife", "Pedang Bulan di tangan")


func test_skip_wave() -> void:
	var sim := begin()
	var first: int = sim.remaining()
	check(sim.set_rush(1, true), "skip wave menyala")
	eq(sim.wave, 2, "wave berikutnya langsung datang")
	check(sim.remaining() > first, "zombie bertambah")
	sim.set_rush(1, false)
	sim.set_rush(1, true)
	eq(sim.wave, 2, "tekan berulang tidak menumpuk")
	for i in 400:
		spawn_all(sim)
		for eid in sim.enemies.keys():
			sim.damage_enemy(eid, 1, 999999)
		sim.tick(0.05)
		if sim.wave >= 6:
			break
	check(sim.wave >= 6 and sim.phase == "WAVE", "terus berdatangan tanpa jeda (wave %d)" % sim.wave)
	check(sim.completed >= 4 and sim.players[1]["cash"] > 0, "wave yang lewat dihitung dan dibayar (%d)" % sim.completed)
	sim.set_rush(1, false)
	for i in 400:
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
	sim.damage_enemy(eid, 1, 20)
	sim.damage_enemy(eid, 2, 20)
	var out := sim.damage_enemy(eid, 3, 34)
	eq(out["applied"], 20, "kontribusi dibatasi")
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
	sim.damage_enemy(eid, 1, 40)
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


func test_savings() -> void:
	var sim := begin()
	clear_wave(sim)
	var pl: Dictionary = sim.players[1]
	var cash: int = pl["cash"]
	check(cash > 0 and pl["earned"] == cash, "koin yang didapat dihitung untuk tabungan")
	pl["cash"] = 400
	sim.upgrade_weapon(1, 0)
	eq(pl["earned"], cash, "belanja di pertandingan tidak mengurangi tabungan")

	var store := ProfileStore.new()
	store.path = "user://test_savings.json"
	for suffix in ["", ".bak", ".rusak", ".tmp"]:
		DirAccess.remove_absolute(store.path + suffix)
	store.load_profile()
	check(store.owns("rifle") and store.owns("classic_rifle") and not store.owns("arcane_rifle"), "laut dan klasik gratis, arkana dibeli")
	store.data["coins"] = 5999
	check(not store.buy("arcane_pistol"), "koin kurang satu ditolak")
	store.data["coins"] = 6500
	check(not store.buy("classic_rifle") and not store.buy("bazooka"), "senjata gratis atau tidak dikenal tidak bisa dibeli")
	check(store.buy("arcane_pistol") and store.data["coins"] == 500, "beli Tongkat Petir")
	check(not store.buy("arcane_pistol") and store.data["coins"] == 500, "tidak bisa dibeli dua kali")
	store.data["settings"]["arsenal"]["pistol"] = "arcane_pistol"
	store.data["settings"]["loadout"] = "arcane_pistol"
	store.save()
	store.load_profile()
	eq([store.data["coins"], store.data["owned"], store.data["settings"]["loadout"]], [500, ["arcane_pistol"], "arcane_pistol"], "pembelian tersimpan")
	var f := FileAccess.open(store.path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "coins": -50, "owned": ["rifle", "x", 3, "arcane_knife", "arcane_knife"],
		"settings": {"loadout": "arcane_minigun", "arsenal": {"knife": "arcane_knife", "shotgun": "arcane_shotgun", "rifle": 5}}}))
	f.close()
	store.load_profile()
	eq([store.data["coins"], store.data["owned"]], [0, ["arcane_knife"]], "tabungan dan kepemilikan rusak dibersihkan")
	eq([store.data["settings"]["loadout"], store.data["settings"]["arsenal"]["shotgun"], store.data["settings"]["arsenal"]["knife"]], ["pistol", "shotgun", "arcane_knife"], "senjata yang belum dibeli tidak bisa dipakai")
	f = FileAccess.open(store.path, FileAccess.WRITE)
	f.store_string('{"version": 1, "settings": {"loadout": "rifle"}}')
	f.close()
	store.load_profile()
	eq([store.data["coins"], store.data["settings"]["loadout"], store.data["settings"]["arsenal"]["rifle"]], [0, "rifle", "rifle"], "profil lama tetap terbaca")
	store.read_only = true
	store.data["coins"] = 9000
	check(not store.buy("arcane_pistol") and store.data["coins"] == 9000 and not store.owns("arcane_pistol"), "gagal simpan: koin kembali")
	for suffix in ["", ".bak", ".rusak", ".tmp"]:
		DirAccess.remove_absolute(store.path + suffix)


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
