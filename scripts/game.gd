extends Node
## Akar game: dunia, input lokal, AI, combat dan sinkronisasi.
## Solo dan host memakai MatchSim yang sama; client hanya membaca `view`.

const PlayerScene := preload("res://scenes/Player.tscn")
const EnemyScene := preload("res://scenes/Enemy.tscn")
const ArenaScene := preload("res://scenes/Cemetery.tscn")
const HudScene := preload("res://scenes/HUD.tscn")
const Fit := preload("res://scripts/ui/fit.gd")
const ArenaScript := preload("res://scripts/cemetery.gd")
const HellScript := preload("res://scripts/hell.gd")
## Warna latar dan cahaya sekitar tiap peta.
const SKIES := {"graveyard": [Color(0.135, 0.075, 0.290), Color("9d8fd8")], "hell": [Color(0.170, 0.030, 0.035), Color("d8826a")]}
const NetScript := preload("res://scripts/net.gd")
const AudioScript := preload("res://scripts/audio.gd")
const EffectsScript := preload("res://scripts/effects.gd")
const MAX_CORPSES := 20
const Models3D := preload("res://scripts/ui/models3d.gd")

const ARENA_ORIGIN := Vector3(180, 0, 0)
const TYPES := ["walker", "runner", "armored", "crusher"]
const HIT_RANK := ["", "hit", "head", "kill"]
const ARENA_PHASES := ["PREPARE", "WAVE", "SHOP", "RESULTS"]

var mode := "solo"          # solo, host, client
var my_id := 1
var sim: MatchSim
var view := {}
var profile := ProfileStore.new()
var banked := 0             # token pertandingan ini yang sudah masuk tabungan
var map_id := "graveyard"   # peta yang sedang terpasang
var _arenas := {}           # peta -> arena yang disimpan saat tidak dipakai
var _bank_match := -1
var new_record := false
var last_ip := ""
var last_port := Cfg.PORT

var world: Node3D
var arena
var players_root: Node3D
var enemies_root: Node3D
var effects_root: Node3D
var fx
var skills
var tokens
var _count_seen := -1
var _corpses: Array = []
var crowd: Node3D
var shots_shown := 0        # jumlah efek tembakan yang digambar
var _ip_cache := ""
var _ip_time := -100000
var spectator_cam: Camera3D
var hud
var net
var audio
var players := {}           # id -> node
var enemies := {}           # eid -> node

var paused := false
var watching := false
var spectate_target := 0
var returned := false
var connecting := false
var net_error := []           # pesan Txt
var _ready_pending := -1      # -1 tidak ada, 0/1 nilai yang diminta
var _ready_timeout := 0.0
var _ready_lock := 0.0
var ads := false
var touch_ui := false

var _seen_seq := -1
var _seen_match := -1
var _seen_phase := ""
var _seen_respawn := 0
var _cd := 0.0
var _fire_queued := false
var _reviving := false
var _spawns: Array = []
var _zone_history: Array = []
var _zone_used := {}
var _spot_used := {}
var _route_fail := 0.0
var _net_timer := 0.0
var _state_timer := 0.0
var _last_count := -1
var _layout_editing := false
var _growl_timer := 1.0
var _mouse_fire := false
var _wave_seen := Vector2i.ZERO
var _mouse_ads := false
var _mouse_aim := false      # true setelah mouse dipakai
var _aim_line: MeshInstance3D
var seeker := preload("res://scripts/seeker.gd").new()      # memilih zombie yang dikejar peluru
var viewmodel                 # viewmodel.gd: senjata di layar first person
var _blend := 0.0             # 0 = kamera atas, 1 = first person
var _sky: MeshInstance3D      # hanya digambar saat first person
var _zoom := 0.0              # membidik saat first person
var _from := Vector3.ZERO     # posisi pemain dua langkah fisika terakhir, agar kamera mulus
var _to := Vector3.ZERO
var _eye := 1.6
var _top := Transform3D.IDENTITY
var _focused := true
var homing := preload("res://scripts/homing.gd").new()
var _target_ring: MeshInstance3D
var _focus := Vector3.ZERO


func _ready() -> void:
	if get_tree().current_scene == self:
		get_tree().quit_on_go_back = false
	_register_actions()
	seeker.game = self
	homing.game = self
	if profile.path == "":
		profile.path = "user://profile.json"
	profile.load_profile()
	audio = AudioScript.new()
	audio.name = "AudioDirector"
	add_child(audio)
	_build_world()
	net = NetScript.new()
	net.name = "Net"
	net.game = self
	add_child(net)
	hud = HudScene.instantiate()
	hud.name = "Interface"
	hud.setup(self)
	add_child(hud)
	hud.touch.pressed.connect(_on_touch_pressed)
	hud.touch.released.connect(_on_touch_released)
	apply_settings()
	_new_solo()
	if get_tree().current_scene == self:
		_prepare_maps()
	if profile.status != "":
		hud.toast([profile.status], 6.0)


func _register_actions() -> void:
	var keys := {"move_forward": KEY_W, "move_back": KEY_S, "move_left": KEY_A, "move_right": KEY_D, "sprint": KEY_SHIFT,
		"slot_pistol": KEY_1, "slot_shotgun": KEY_2, "slot_rifle": KEY_3, "slot_minigun": KEY_4, "interact": KEY_E,
		"ready_toggle": KEY_F, "fire_key": KEY_SPACE, "camera_view": KEY_V, "skip_wave": KEY_G, "upgrade_weapon": KEY_Q, "upgrade_health": KEY_H, "menu": KEY_ESCAPE, "spectate_next": KEY_RIGHT, "spectate_prev": KEY_LEFT}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var ev := InputEventKey.new()
			ev.physical_keycode = keys[action]
			InputMap.action_add_event(action, ev)
	for pair in [["fire", MOUSE_BUTTON_LEFT], ["aim", MOUSE_BUTTON_RIGHT]]:
		if not InputMap.has_action(pair[0]):
			InputMap.add_action(pair[0])
			var ev := InputEventMouseButton.new()
			ev.button_index = pair[1]
			InputMap.action_add_event(pair[0], ev)


## Tinggi gambar 3D (piksel) tiap preset grafis.
const LINES := {"hemat": 540, "lancar": 720, "seimbang": 1080, "tinggi": 2160}
## Layar HP kecil dan rapat: 900 garis tetap tajam. 780 garis menambah FPS tetapi terlihat buram.
const LINES_PHONE := {"hemat": 540, "lancar": 720, "seimbang": 900, "tinggi": 1080}

var environment: Environment
var render        # render_view.gd: gambar 3D beresolusi terbatas


func _build_world() -> void:
	world = Node3D.new()
	world.name = "World"
	add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.135, 0.075, 0.290)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("9d8fd8")
	e.ambient_light_energy = 0.75
	# Tanpa kurva film: warna kartun tampil persis seperti dilukis.
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	# Pendar layar penuh hanya di preset Tinggi: di PC uji 46 -> 36 FPS.
	e.glow_intensity = 0.7
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 0.85
	environment = e
	env.environment = e
	world.add_child(env)
	arena = ArenaScene.instantiate()
	arena.name = "Arena"
	arena.position = ARENA_ORIGIN
	world.add_child(arena)
	players_root = Node3D.new()
	players_root.name = "Players"
	world.add_child(players_root)
	enemies_root = Node3D.new()
	enemies_root.name = "Enemies"
	world.add_child(enemies_root)
	crowd = preload("res://scripts/crowd.gd").new()
	crowd.name = "Crowd"
	world.add_child(crowd)
	effects_root = Node3D.new()
	effects_root.name = "Effects"
	world.add_child(effects_root)
	fx = EffectsScript.new()
	fx.name = "Fx"
	world.add_child(fx)
	skills = preload("res://scripts/skills.gd").new()
	skills.name = "Skills"
	skills.game = self
	world.add_child(skills)
	tokens = preload("res://scripts/tokens.gd").new()
	tokens.name = "Tokens"
	tokens.game = self
	world.add_child(tokens)
	spectator_cam = Camera3D.new()
	world.add_child(spectator_cam)
	spectator_cam.current = true
	spectator_cam.near = 0.02
	spectator_cam.far = 160.0
	TopDown.place_camera(spectator_cam, ARENA_ORIGIN, 20.0)
	_top = spectator_cam.global_transform
	viewmodel = preload("res://scripts/viewmodel.gd").new()
	viewmodel.name = "ViewModel"
	world.add_child(viewmodel)
	var dome := SphereMesh.new()
	dome.radius = 140.0
	dome.height = 280.0
	dome.radial_segments = 24
	dome.rings = 12
	dome.material = Look._shader("night_sky")
	_sky = Build.mesh(world, dome, Vector3.ZERO, dome.material)
	_sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sky.visible = false
	audio.listener = AudioListener3D.new()
	world.add_child(audio.listener)
	audio.listener.make_current()
	render = preload("res://scripts/render_view.gd").new()
	render.name = "RenderView"
	add_child(render)
	render.setup(spectator_cam)
	arena.set_wave(0)
	TopDown.cutaway(arena)
	var line := BoxMesh.new()
	line.size = Vector3(0.028, 0.02, 3.2)
	_aim_line = Build.mesh(world, line, Vector3.ZERO, Build.mat(Color(0.75, 0.85, 1.0, 0.16), 0.4))
	_aim_line.visible = false
	var ring := TorusMesh.new()
	ring.inner_radius = 0.5
	ring.outer_radius = 0.6
	ring.rings = 24
	ring.ring_segments = 4
	_target_ring = Build.mesh(world, ring, Vector3.ZERO, Build.mat(Color("ff5a3c"), 1.6))
	_target_ring.visible = false


# --- Mode sesi --------------------------------------------------------------

func _clear_session() -> void:
	if _bank_match >= 0:
		_bank_tokens()
		_bank_match = -1
		banked = 0
		profile.save()
	for id in players.keys():
		_remove_player(id)
	for eid in enemies.keys():
		_remove_enemy(eid, false)
	_spawns.clear()
	_clear_effects()
	view = {}
	sim = null
	_seen_seq = -1
	_seen_match = -1
	_seen_phase = ""
	watching = false
	returned = false
	paused = false
	connecting = false
	_ready_pending = -1
	arena.set_wave(0)


## Bangun peta yang belum dipilih selagi layar loading masih menutupi, supaya pindah peta
## di lobby tidak tersendat.
func _prepare_maps() -> void:
	var here := map_id
	for other in Look.MAPS:
		if other != here:
			_set_map(other)
			hud.lobby.stage.build_all()
			_set_map(here)


func _exit_tree() -> void:
	for node in _arenas.values():
		node.free()
	_arenas.clear()


## Ganti dunia permainan: arena, palet, musuh, token, dan sebutan di layar.
func _set_map(id: String) -> void:
	if id == map_id or not Look.MAPS.has(id):
		return
	map_id = id
	Look.set_map(id)
	Txt.hell = id == "hell"
	if hud != null and hud.lobby != null:
		hud.lobby.stage.set_map(id)
	# Arena yang ditinggalkan disimpan utuh di luar pohon; membangunnya ulang makan waktu detik.
	var old = arena
	var spot: int = old.get_index()
	var parent: Node = old.get_parent()
	parent.remove_child(old)
	_arenas["graveyard" if id == "hell" else "hell"] = old
	var fresh := not _arenas.has(id)
	if fresh:
		arena = HellScript.new() if id == "hell" else ArenaScene.instantiate()
		arena.name = "Arena"
		arena.position = ARENA_ORIGIN
	else:
		arena = _arenas[id]
		_arenas.erase(id)
	parent.add_child(arena)
	parent.move_child(arena, spot)
	if fresh:
		TopDown.cutaway(arena)
	arena.set_wave(0)
	arena.set_detail(profile.data["settings"]["preset"] == "hemat")
	arena.set_far(_sky.visible)
	crowd.hell = id == "hell"
	tokens.set_demon(id == "hell")
	environment.background_color = SKIES[id][0]
	environment.ambient_light_color = SKIES[id][1]
	Txt.refresh(get_tree())


## Peta pilihan pemain ini. Hanya host (dan solo) yang menentukan peta sesi.
func pick_map(id: String) -> void:
	if not Look.MAPS.has(id) or mode == "client" or sim == null or not sim.phase in ["LOBBY", "COUNTDOWN"]:
		return
	profile.data["settings"]["map"] = id
	profile.save()
	sim.set_map(id)
	view = sim.public_state(my_id)
	_set_map(id)
	if mode == "host":
		_send_state()


func _make_sim() -> void:
	sim = MatchSim.new()
	sim.map = str(profile.data["settings"]["map"])
	sim.spawn_requested.connect(_on_spawn_requested)
	sim.enemy_removed.connect(_on_enemy_removed)
	sim.event.connect(_on_sim_event)


func _new_solo() -> void:
	_clear_session()
	mode = "solo"
	my_id = 1
	_make_sim()
	sim.add_peer(1, str(profile.data["settings"]["player_name"]))
	sim.set_loadout(1, str(profile.data["settings"]["loadout"]), profile.data["settings"]["arsenal"])
	view = sim.public_state(my_id)
	_set_map(sim.map)


func go_solo(message: Array, failed := false) -> void:
	net.close()
	_new_solo()
	net_error = message if failed else []
	hud.close()
	hud.toast(message, 5.0)


func host_lan(port: int) -> void:
	if not _can_switch_mode():
		return
	var err: Array = net.host(port)
	if not err.is_empty():
		hud.toast(err, 5.0)
		net_error = err
		return
	last_port = port
	net_error = []
	_new_solo()
	mode = "host"
	hud.close()
	var ip := _local_ip()
	hud.toast(["lan.created", [ip, port]] if ip != "" else ["lan.host_no_ip"], 8.0)


func join_lan(ip: String, port: int) -> void:
	if not _can_switch_mode():
		return
	last_ip = ip
	last_port = port
	var err: Array = net.join(ip, port)
	if not err.is_empty():
		hud.toast(err, 5.0)
		net_error = err
		return
	net_error = []
	connecting = true
	hud.close()
	hud.toast(["lan.connecting", [ip, port]], 10.0)


func cancel_connect() -> void:
	if not connecting:
		return
	net.close()
	connecting = false
	hud.toast(["lan.cancelled"])


func on_joined() -> void:
	_clear_session()
	mode = "client"
	my_id = multiplayer.get_unique_id()
	hud.close()
	hud.toast(["lan.connected"], 3.0)
	_send_loadout()


func on_peer_joined(id: int, player_name: String) -> void:
	sim.add_peer(id, player_name if player_name != "" else "Operator %d" % sim.peers.size())
	hud.toast(["lan.peer_joined", [sim.peers[id]["name"]]])
	_send_state()


func on_peer_left(id: int) -> void:
	if sim == null:
		return
	if sim.peers.has(id):
		hud.toast(["lan.peer_left", [sim.peers[id]["name"]]])
	sim.remove_peer(id)
	_remove_player(id)


func _can_switch_mode() -> bool:
	if connecting:
		return false
	if view.get("phase", "LOBBY") != "LOBBY":
		hud.toast(["lan.lobby_only"])
		return false
	return true


## Alamat LAN rumah/kantor didahulukan daripada 172.x (sering adapter virtual).
func _local_ip() -> String:
	var now := Time.get_ticks_msec()
	if now - _ip_time > 3000:
		_ip_time = now
		_ip_cache = _find_local_ip()
	return _ip_cache


func _find_local_ip() -> String:
	var addresses := IP.get_local_addresses()
	for prefix in ["192.168.", "10.", "172."]:
		for ip in addresses:
			if not ip.begins_with(prefix):
				continue
			var parts: PackedStringArray = ip.split(".")
			if prefix != "172." or (parts.size() == 4 and int(parts[1]) >= 16 and int(parts[1]) <= 31):
				return ip
	return ""


func connection_status() -> String:
	if connecting:
		return Txt.t("lan.connecting", [last_ip, last_port])
	match mode:
		"host":
			var ip := _local_ip()
			if ip == "":
				return Txt.t("lan.host_no_ip")
			return Txt.t("lan.host_ok", [ip, last_port, sim.peers.size(), Cfg.MAX_PLAYERS])
		"client":
			return Txt.t("lan.joined", [last_ip, last_port])
	var mine := _local_ip()
	return Txt.t("lan.solo_ip", [mine]) if mine != "" else Txt.t("lan.solo_no_ip")


func leave_to_lobby() -> void:
	if mode == "solo":
		sim.reset_to_lobby()
		hud.close()
	else:
		go_solo(["lan.left"])


func quit_game() -> void:
	_bank_tokens()
	net.close()
	profile.save()
	audio.silence()
	# Beri waktu pemutar suara berhenti supaya keluar dengan bersih.
	await get_tree().create_timer(0.1).timeout
	get_tree().quit()


# --- Pemain dan musuh -------------------------------------------------------

func _add_player(id: int) -> void:
	var p = PlayerScene.instantiate()
	p.setup(id, id == my_id)
	players_root.add_child(p)
	players[id] = p


func _remove_player(id: int) -> void:
	if players.has(id):
		players_root.remove_child(players[id])
		players[id].queue_free()
		players.erase(id)


func _add_enemy(eid: int, type: String, pos: Vector3):
	var e = EnemyScene.instantiate()
	e.setup(eid, type)
	e.position = pos
	enemies_root.add_child(e)
	e.net_pos = pos
	enemies[eid] = e
	return e


## Tanah kubur terbongkar saat zombie bangkit (host dan client).
func _unearth(e) -> void:
	fx.grave_burst(e.global_position, e.type == "crusher")
	audio.play_at("rise", e.global_position + Vector3(0, 0.6, 0))


func _remove_enemy(eid: int, killed: bool) -> void:
	if not enemies.has(eid):
		return
	var e = enemies[eid]
	enemies.erase(eid)
	e.show_ring(Vector3.ZERO, false)
	if not killed:
		e.queue_free()
		return
	e.collision_layer = 0
	e.collision_mask = 0
	for child in e.get_children():
		if child is Area3D:
			child.collision_layer = 0
	e.reparent(effects_root)
	e.set_process(false)
	fx.death(e.global_position, e.type == "crusher")
	audio.play_at("die_" + e.type, e.global_position)
	audio.play_at("burn", e.global_position)
	_corpses = _corpses.filter(func(c): return is_instance_valid(c) and not c.is_queued_for_deletion())
	_corpses.append(e)
	if _corpses.size() > MAX_CORPSES:
		_corpses.pop_front().queue_free()
	var tween: Tween = e.create_tween()
	tween.tween_property(e, "rotation:x", -PI / 2, 0.35)
	tween.parallel().tween_property(e, "pose:a", -1.0, 1.1).from(-0.05)
	tween.tween_interval(1.0)
	tween.tween_property(e, "position:y", -0.6, 0.6)
	tween.tween_callback(e.queue_free)


func _clear_effects() -> void:
	fx.clear()
	skills.clear()
	tokens.clear()
	audio.clear()
	for c in _corpses:
		if is_instance_valid(c):
			c.queue_free()
	_corpses.clear()


func _on_enemy_removed(eid: int, killed: bool) -> void:
	_remove_enemy(eid, killed)


func my_data() -> Dictionary:
	return view.get("players", {}).get(my_id, {})


func _in_match() -> bool:
	return not my_data().is_empty() and view.get("phase", "") in ["PREPARE", "WAVE", "SHOP", "RESULTS"] and not returned


func _spawn_index(id: int) -> int:
	var ids: Array = view.get("players", {}).keys()
	ids.sort()
	return maxi(0, ids.find(id))


# --- Siklus utama ------------------------------------------------------------

func _sync_avatars() -> void:
	var ids: Array = view["players"].keys() if view["phase"] in ARENA_PHASES else []
	for id in players.keys():
		if not ids.has(id):
			_remove_player(id)
	for id in ids:
		if not players.has(id):
			_add_player(id)
			players[id].place(ARENA_ORIGIN + ArenaScript.spawn_point(_spawn_index(id)), 0.0)


func _physics_process(delta: float) -> void:
	if sim != null and not paused:
		sim.tick(delta)
		_tick_spawns(delta)
		_tick_enemies(delta)
		_tick_revives()
		_tick_remote_players(delta)
	if sim != null:
		view = sim.public_state(my_id)
	elif not view.is_empty():
		view["time_left"] = maxf(0.0, view["time_left"] - delta)
		if view["phase"] == "WAVE":
			view["active_time"] += delta
		for eid in enemies:
			enemies[eid].interpolate(delta)
		for id in players:
			if id != my_id:
				var p = players[id]
				p.global_position = p.global_position.lerp(p.net_pos, minf(1.0, delta * 14.0))
	if view.is_empty():
		return
	_set_map(str(view.get("map", "graveyard")))
	_sync_avatars()
	_check_transitions()
	if not paused:
		_tick_local(delta)
		skills.step(delta)
	if mode == "host":
		_net_timer -= delta
		if _net_timer <= 0.0:
			_net_timer = 1.0 / 15.0
			_send_snapshot()
		_state_timer -= delta
		if _state_timer <= 0.0:
			_state_timer = 0.2
			_send_state()


func _check_transitions() -> void:
	var seq: int = view["phase_seq"]
	var me := my_data()
	if not me.is_empty() and me["respawn_seq"] != _seen_respawn:
		_seen_respawn = me["respawn_seq"]
		if _seen_respawn > 0 and players.has(my_id):
			players[my_id].place(ARENA_ORIGIN + ArenaScript.spawn_point(_spawn_index(my_id)), 0.0)
			hud.toast(["say.back"])
	if sim != null:
		for id in view["players"]:
			if id == my_id or not players.has(id):
				continue
			var data: Dictionary = view["players"][id]
			if data["respawn_seq"] != players[id].get_meta("respawn", 0):
				players[id].set_meta("respawn", data["respawn_seq"])
				if data["respawn_seq"] > 0:
					players[id].place(ARENA_ORIGIN + ArenaScript.spawn_point(_spawn_index(id)), 0.0)
	if seq == _seen_seq and view["match_id"] == _seen_match:
		return
	var previous := _seen_phase
	_seen_seq = seq
	_seen_match = view["match_id"]
	_seen_phase = view["phase"]
	_on_phase(previous, _seen_phase)
	if mode == "host":
		_send_state()


func _on_phase(previous: String, phase: String) -> void:
	if phase == "PREPARE":
		_clear_effects()
		_warm_up()
	elif phase == "LOBBY":
		_clear_effects()
	_release_input()
	match phase:
		"COUNTDOWN":
			audio.play("tick", "UI")
		"PREPARE":
			audio.play("start", "UI")
			returned = false
			# Menyusul setelah pesan persiapan terbaca.
			get_tree().create_timer(3.5).timeout.connect(func():
				if _in_match() and view["phase"] == "PREPARE":
					hud.toast(["say.hold_touch" if touch_ui else "say.hold_key"], 7.0))
			new_record = false
			_seen_respawn = 0
			_zone_history.clear()
			_zone_used.clear()
			_spot_used.clear()
			arena.set_wave(1)
			for id in players:
				players[id].set_meta("respawn", 0)
				if view["players"].has(id) and (sim != null or id == my_id):
					players[id].place(ARENA_ORIGIN + ArenaScript.spawn_point(_spawn_index(id)), 0.0)
			if not my_data().is_empty():
				watching = false
				hud.close()
				hud.toast(["say.prepare"], 6.0)
		"WAVE":
			arena.set_wave(view["wave"])
		"SHOP":
			arena.warn_next(view["wave"] + 1, true)
			var me := my_data()
			if not me.is_empty():
				_bank_tokens()
				profile.save()
				# Checkpoint rekor setelah tiap wave.
				if profile.submit(view["category"], view["completed"], int(view["active_time"] * 1000.0)):
					new_record = true
				hud.toast(["say.break"], 4.0)
		"RESULTS":
			_bank_tokens()
			profile.save()
			var r: Dictionary = view["results"]
			if not r.is_empty() and r["players"].has(my_id):
				if profile.submit(r["category"], r["completed"], r["active_ms"]):
					new_record = true
				hud.open("results")
				audio.play("record" if new_record else "defeat", "UI")
			arena.set_wave(0)
		"LOBBY":
			arena.set_wave(0)
			if previous in ["PREPARE", "WAVE", "SHOP", "RESULTS"]:
				watching = false
				returned = false
				if hud.modal_name in ["results"]:
					hud.close()


func return_from_results() -> void:
	returned = true
	_release_input()
	hud.close()
	if mode == "solo":
		sim.reset_to_lobby()


# --- Input lokal -------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseMotion:
		_mouse_aim = true
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and first_person():
			var s: Dictionary = profile.data["settings"]
			turn_camera(event.screen_relative * 0.13 * lerpf(1.0, s["ads_sensitivity"], _zoom))
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_mouse_aim = true
			_mouse_fire = event.pressed and not touch_ui
			if _mouse_fire:
				_fire_queued = true
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_mouse_ads = event.pressed
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and hud.modal_name == "" and not paused:
			cycle_weapon(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		return
	if event is InputEventKey and event.echo:
		return
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_F11:
		toggle_fullscreen()
	elif event.is_action_pressed("menu"):
		back_pressed()
	elif hud.modal_name != "" or paused:
		return
	elif event.is_action_pressed("ready_toggle"):
		toggle_ready()
	elif event.is_action_pressed("upgrade_weapon"):
		upgrade_weapon()
	elif event.is_action_pressed("upgrade_health"):
		upgrade_health()
	elif event.is_action_pressed("skip_wave"):
		toggle_rush()
	elif event.is_action_pressed("fire_key"):
		_fire_queued = true
	elif event.is_action_pressed("camera_view"):
		toggle_view()
	elif _slot_of(event) != "":
		select_slot(_slot_of(event))
	elif event.is_action_pressed("interact"):
		interact_pressed()
	elif event.is_action_released("interact"):
		interact_released()
	elif event.is_action_pressed("spectate_next"):
		cycle_spectate(1)
	elif event.is_action_pressed("spectate_prev"):
		cycle_spectate(-1)
	elif OS.is_debug_build() and sim != null and event is InputEventKey and event.pressed:
		if event.physical_keycode == KEY_F9:
			for eid in sim.enemies.keys():
				sim.damage_enemy(eid, my_id, 999999)
		elif event.physical_keycode == KEY_F10:
			sim.god_mode = not sim.god_mode
			hud.toast("DEBUG kebal: %s" % sim.god_mode)


## F11: layar penuh atau jendela 1280 x 720 di tengah layar.
func toggle_fullscreen() -> void:
	if OS.has_feature("mobile"):
		return
	var window := get_window()
	if window.mode == Window.MODE_FULLSCREEN:
		window.mode = Window.MODE_WINDOWED
		window.size = Vector2i(1280, 720)
		window.move_to_center()
	else:
		window.mode = Window.MODE_FULLSCREEN


func _on_touch_pressed(action: String) -> void:
	audio.play("tick", "UI", -12.0)
	match action:
		"fire", "fire_left":
			_fire_queued = true
		"view":
			toggle_view()
		"ads":
			ads = true if profile.data["settings"]["hold_ads"] else not ads
		"pistol", "shotgun", "rifle", "minigun":
			select_slot(action)
		"interact":
			interact_pressed()
		"health":
			upgrade_health()
		"ready":
			toggle_ready()
		"skip":
			toggle_rush()
		"upgrade":
			upgrade_weapon()
		"spec_prev":
			cycle_spectate(-1)
		"spec_next":
			cycle_spectate(1)
		"menu":
			back_pressed()


func _on_touch_released(action: String) -> void:
	if action == "interact":
		interact_released()
	elif action == "ads" and profile.data["settings"]["hold_ads"]:
		ads = false


func _release_input() -> void:
	_mouse_fire = false
	_mouse_ads = false
	_fire_queued = false
	ads = false
	if hud:
		hud.touch.release_all()
	if _reviving:
		_send_revive(false, 0)


# --- Kamera -------------------------------------------------------------------

## Pemain sendiri sedang dilihat dari matanya. Penonton, yang gugur, dan lobby memakai kamera atas.
func first_person() -> bool:
	return profile.data["settings"]["camera_view"] == "fps" and _in_match() and not watching and players.has(my_id) and my_data()["life"] != "dead"


func toggle_view() -> void:
	if not _in_match() or watching or hud.modal_name != "" or paused:
		return
	var next := "top" if profile.data["settings"]["camera_view"] == "fps" else "fps"
	set_camera_view(next)
	profile.save()
	audio.play("tick", "UI")
	hud.toast(["say.view_" + next], 1.6)


func set_camera_view(value: String) -> void:
	profile.data["settings"]["camera_view"] = value
	ads = false
	# Ganti kamera tidak mematikan tembak otomatis.
	var keep: bool = hud.touch.firing
	hud.touch.release_all()
	hud.touch.firing = keep
	if players.has(my_id):
		players[my_id].pitch = 0.0


## Putar kamera first person; `amount` dalam derajat (kanan dan bawah positif).
func turn_camera(amount: Vector2) -> void:
	if not players.has(my_id) or hud.modal_name != "" or paused:
		return
	var p = players[my_id]
	var turn := amount * deg_to_rad(profile.data["settings"]["look_sensitivity"])
	p.yaw = wrapf(p.yaw - turn.x, -PI, PI)
	p.pitch = clampf(p.pitch - turn.y, -1.4, 1.4)
	p.apply_look()


## Mouse hanya dikunci selama benar-benar bermain; panel, jeda, dan pindah jendela melepasnya.
func wants_mouse() -> bool:
	return first_person() and _focused and not touch_ui and not paused and not _layout_editing and hud.modal_name == "" and view["phase"] != "RESULTS"


func _update_mouse() -> void:
	var want := wants_mouse()
	if want != (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if want else Input.MOUSE_MODE_VISIBLE


## Tiap frame: gabungkan kamera atas dan first person, lalu letakkan senjata di depannya.
func _update_view(delta: float) -> void:
	_update_mouse()
	var on := first_person()
	hud.touch.look_mode = on
	if on:
		var drag: Vector2 = hud.touch.take_look()
		if drag != Vector2.ZERO:
			turn_camera(drag * 0.30 * lerpf(1.0, profile.data["settings"]["ads_sensitivity"], _zoom))
	_blend = move_toward(_blend, 1.0 if on else 0.0, delta / 0.3)
	if not world.visible or not players.has(my_id):
		_blend = 0.0
		_show_sky(false)
		viewmodel.visible = false
		return
	var p = players[my_id]
	p.hide_body(_blend > 0.55)
	_show_sky(_blend > 0.0)
	if _blend <= 0.0:
		viewmodel.visible = false
		return
	var s: Dictionary = profile.data["settings"]
	_zoom = move_toward(_zoom, 1.0 if on and _aiming() and not p.sprinting else 0.0, 0.0 if paused else delta / 0.16)
	_eye = lerpf(_eye, p.eye_position().y - p.global_position.y, minf(1.0, delta * 10.0))
	var at: Vector3 = _from.lerp(_to, Engine.get_physics_interpolation_fraction()) if not paused else _to
	var shake: float = p.shake * 0.011
	var eye := Transform3D(Basis.from_euler(Vector3(p.pitch + randf_range(-1, 1) * shake, p.yaw + randf_range(-1, 1) * shake, 0)), at + Vector3(0, _eye, 0))
	var wide: float = lerpf(s["fov"], minf(s["fov"], Cfg.WEAPONS[p.weapon]["ads_fov"]), _zoom)
	var mix := smoothstep(0.0, 1.0, _blend)
	spectator_cam.global_transform = eye if _blend >= 1.0 else _top.interpolate_with(eye, mix)
	spectator_cam.fov = lerpf(TopDown.FOV, wide, mix)
	spectator_cam.h_offset = 0.0
	spectator_cam.v_offset = 0.0
	_sky.global_position = spectator_cam.global_position
	viewmodel.equip(p.weapon, fx.low)
	viewmodel.follow(spectator_cam.global_transform, p, Vector2(p.velocity.x, p.velocity.z).length(), _zoom, 0.0 if paused else delta, _blend > 0.9, spectator_cam.fov)


func _show_sky(on: bool) -> void:
	if _sky.visible != on:
		_sky.visible = on
		arena.set_far(on)


## Lingkaran di kaki zombie yang sedang dikejar peluru (kamera atas).
func _show_target() -> void:
	var on: bool = seeker.target != 0 and enemies.has(seeker.target) and not first_person()
	_target_ring.visible = on
	if on:
		var e = enemies[seeker.target]
		var wide: float = 2.0 if e.type == "crusher" else 1.0
		_target_ring.scale = Vector3(wide, 0.15, wide)
		_target_ring.global_position = Vector3(e.global_position.x, 0.08, e.global_position.z)


## Tanda sasaran di layar first person: x, y dan setengah lebarnya; nol bila tidak terlihat.
func _lock_mark() -> Vector3:
	if seeker.target == 0 or not enemies.has(seeker.target) or _blend < 1.0:
		return Vector3.ZERO
	var e = enemies[seeker.target]
	var at: Vector3 = e.torso.global_position
	if spectator_cam.is_position_behind(at):
		return Vector3.ZERO
	var spot := spectator_cam.unproject_position(at)
	var edge := spectator_cam.unproject_position(at + spectator_cam.global_basis.x * (0.9 if e.type == "crusher" else 0.5))
	return Vector3(spot.x, spot.y, clampf(spot.distance_to(edge), 10.0, 150.0))


# --- Tembakan ------------------------------------------------------------------

## Tombol tembak sedang ditahan (mouse, Spasi, atau layar sentuh).
func fire_held() -> bool:
	if hud.modal_name != "" or paused:
		return false
	return _mouse_fire or Input.is_action_pressed("fire_key") or hud.touch.held("fire") or hud.touch.held("fire_left")


## Arah hadap saat kamera dari atas: kursor di PC, geseran atau arah jalan di layar sentuh.
## Menembak tidak pernah mengubah arah hadap.
func _update_aim(p, move: Vector2, delta: float) -> void:
	if hud.modal_name != "" or paused:
		return
	var touch = hud.touch
	if touch.enabled:
		if touch.aim_vector != Vector2.ZERO:
			p.yaw = TopDown.yaw_of(touch.aim_vector.x, touch.aim_vector.y)
		elif move.length() > 0.2:
			p.yaw = rotate_toward(p.yaw, TopDown.yaw_of(move.x, move.y), 18.0 * delta)
	elif _mouse_aim and _blend <= 0.0:
		var mouse := get_viewport().get_mouse_position()
		var from := spectator_cam.project_ray_origin(mouse)
		var ray := spectator_cam.project_ray_normal(mouse)
		if ray.y < -0.01:
			var point := from + ray * ((1.1 - from.y) / ray.y)
			var to: Vector3 = point - p.global_position
			if Vector2(to.x, to.z).length() > 0.3:
				p.yaw = TopDown.yaw_of(to.x, to.z)
	p.pitch = 0.0
	p.apply_look()


func _aiming() -> bool:
	return ads or _mouse_ads


func back_pressed() -> void:
	if _layout_editing:
		end_layout_edit(false)
	elif DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) and DisplayServer.virtual_keyboard_get_height() > 0:
		DisplayServer.virtual_keyboard_hide()
	elif hud.modal_name != "":
		hud.close()
	elif watching:
		stop_watching()
	elif not _in_match() and hud.lobby.page != "home":
		hud.lobby.show_page("home")
	elif not _in_match():
		if connecting:
			cancel_connect()
		elif mode != "solo":
			hud.open("leave")
		else:
			hud.open("quit")
	else:
		_release_input()
		hud.open("pause")


func on_modal_changed() -> void:
	var open: bool = hud.modal_name != ""
	var in_arena: bool = view.get("phase", "") in ARENA_PHASES
	paused = mode == "solo" and ((in_arena and hud.modal_name in ["pause", "settings", "lan", "quit"]) or hud.resume_only())
	audio.set_paused(paused)
	enemies_root.process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
	_release_input()
	hud.touch.blocked = open


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		back_pressed()
	elif what == NOTIFICATION_APPLICATION_PAUSED or (what == NOTIFICATION_APPLICATION_FOCUS_OUT and OS.has_feature("mobile")):
		if hud == null:
			return
		profile.save()
		_release_input()
		if mode == "solo" and view.get("phase", "LOBBY") != "LOBBY":
			hud.open_resume()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and hud != null:
		_focused = false
		_release_input()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused = true


# --- Aksi --------------------------------------------------------------------

## Bangunan menjadi tembus pandang bila pemain atau zombie dekat berada di baliknya.
func _update_occlusion() -> void:
	if not world.visible:
		return
	var points: Array = []
	if _blend > 0.5:
		arena.update_occlusion(points)
		return
	for id in players:
		if players[id].visual.visible:
			points.append(players[id].global_position)
	var near: int = points.size()
	for eid in enemies:
		var at: Vector3 = enemies[eid].global_position
		for i in near:
			if at.distance_squared_to(points[i]) < 100.0:
				points.append(at)
				break
	arena.update_occlusion(points)

## Gambar semua jenis zombie dan efek sekali di awal agar tidak tersendat saat muncul.
func _warm_up() -> void:
	# Senjata semua tahap disiapkan sekarang, bukan saat upgrade.
	for id in players:
		for weapon in view["players"].get(id, {}).get("arsenal", {}).values():
			Models3D.weapon_arena_mesh(weapon)
			Models3D.hold_of(weapon)
			viewmodel.rest(weapon)
			if id == my_id:
				Models3D.weapon_mesh(weapon)
	var at := ARENA_ORIGIN + Vector3(0, 0, 10)
	fx.warm_up(at)
	skills.warm = 20
	tokens.warm = 20
	# Versi transparan bangunan juga disiapkan sekarang.
	for node in arena.occluders:
		var ghost: MeshInstance3D = node.warm_up_copy()
		ghost.position = at + Vector3(0, -3.0, 0)
		effects_root.add_child(ghost)
		get_tree().create_timer(0.3).timeout.connect(ghost.queue_free)
	crowd.warm = 20


func _update_effects() -> void:
	fx.paused = paused
	var list: Array = []
	if world.visible:
		for id in players:
			var p = players[id]
			if p.visual.visible:
				var at: Vector3 = p.global_position
				list.append(Vector4(at.x, at.y, at.z, 1.1))
		for eid in enemies:
			var e = enemies[eid]
			var at: Vector3 = e.global_position
			list.append(Vector4(at.x, at.y, at.z, Cfg.ENEMIES[e.type]["radius"] * 3.4 * e.risen))
	fx.set_blobs(list)


## Langkah kaki dan suara zombie. Dihitung dari yang terlihat di layar, jadi host dan
## client LAN mendengar hal yang sama tanpa pesan jaringan tambahan.
func _update_sounds(delta: float) -> void:
	audio.in_arena = world.visible
	# Tiga detik terakhir sebelum mulai.
	var left := int(ceil(view.get("time_left", 0.0))) if view.get("phase", "") in ["COUNTDOWN", "PREPARE"] else -1
	if left != _count_seen:
		_count_seen = left
		if left >= 1 and left <= 3:
			audio.play("count", "UI")
	audio.in_wave = view.get("phase", "") == "WAVE"
	var me := my_data()
	var well: bool = not me.is_empty() and me["life"] == "active"
	audio.health = clampf(float(me["hp"]) / me["max_hp"], 0.0, 1.0) if well else 1.0
	if not world.visible or paused:
		return
	# First person: kiri dan kanan mengikuti arah kamera.
	audio.listener.global_transform = Transform3D(Basis(Vector3.UP, players[my_id].yaw if first_person() else 0.0), _focus + Vector3(0, 1.0, 0))
	for id in players:
		var p = players[id]
		var at: Vector3 = p.global_position
		var moved: float = Vector2(at.x - p.step_from.x, at.z - p.step_from.z).length()
		if moved > 4.0 or p.down or not p.visual.visible:
			p.step_from = at
		elif moved >= 1.5:
			p.step_from = at
			var local := at - ARENA_ORIGIN
			var stone: bool = arena.path_gap(Vector2(local.x, local.z)) < 0.0
			var key := "step_stone" if stone else "step_grass"
			if id == my_id:
				audio.play(key)
			else:
				audio.play_at(key, at, "Effects")
	for e in enemies.values():
		if e.type == "crusher" and e.anim == 0:
			# Langkah Raja Zombie menggetarkan tanah.
			var gone: float = e.global_position.distance_to(e.step_from)
			if gone >= 1.9:
				if gone < 5.0:
					audio.play_at("step_crusher", e.global_position)
				e.step_from = e.global_position
		if e.anim == e.heard:
			continue
		if e.anim == 1:
			audio.play_at("warn" if e.type == "crusher" else "attack_" + e.type, e.global_position)
		elif e.anim == 2 and e.type == "crusher":
			audio.play_at("slam", e.global_position)
		e.heard = e.anim
	_growl_timer -= delta
	if _growl_timer > 0.0 or enemies.is_empty():
		return
	# Makin ramai makin sering, tetapi tidak pernah menjadi dengung.
	_growl_timer = randf_range(0.7, 1.3) * clampf(4.0 / sqrt(enemies.size()), 0.55, 2.5)
	var all := enemies.values()
	var near = all.pick_random()
	for i in 2:
		var other = all.pick_random()
		if other.global_position.distance_squared_to(_focus) < near.global_position.distance_squared_to(_focus):
			near = other
	audio.play_at("growl_" + near.type, near.global_position)


func upgrade_weapon() -> void:
	var me := my_data()
	if me.is_empty() or hud.modal_name != "" or not _in_match():
		return
	audio.play("tick", "UI")
	var data := {"tier": int(me.get("tier", 0))}
	if mode == "client":
		net.request.rpc_id(1, "upgrade", data)
	else:
		sim.upgrade_weapon(my_id, data["tier"])


func upgrade_health() -> void:
	var me := my_data()
	if me.is_empty() or hud.modal_name != "" or not _in_match():
		return
	audio.play("tick", "UI")
	var data := {"level": int(me.get("hp_level", 0))}
	if mode == "client":
		net.request.rpc_id(1, "health", data)
	else:
		sim.upgrade_health(my_id, data["level"])


func toggle_rush() -> void:
	if not view.get("phase", "") in ["WAVE", "SHOP"] or not _in_match() or hud.modal_name != "":
		return
	var value: bool = not view.get("rush", false)
	audio.play("tick", "UI")
	if mode == "client":
		net.request.rpc_id(1, "rush", {"value": value})
	else:
		sim.set_rush(my_id, value)


## Wave bisa bertambah tanpa pergantian fase saat skip wave: buka gerbang dan simpan rekor.
func _sync_wave() -> void:
	if view.get("phase", "") != "WAVE":
		_wave_seen = Vector2i.ZERO
		return
	var now := Vector2i(view["wave"], view["completed"])
	if now == _wave_seen:
		return
	arena.set_wave(now.x)
	if _wave_seen != Vector2i.ZERO and now.y > _wave_seen.y and not my_data().is_empty():
		if profile.submit(view["category"], now.y, int(view["active_time"] * 1000.0)):
			new_record = true
	_wave_seen = now

func toggle_ready() -> void:
	if not view.get("phase", "") in ["LOBBY", "COUNTDOWN"] or _ready_pending != -1 or _ready_lock > 0.0:
		return
	if not view["peers"].has(my_id):
		return
	var value: bool = not view["peers"][my_id]["ready"]
	_ready_pending = int(value)
	_ready_timeout = 3.0
	_ready_lock = 0.25
	audio.play("ready" if value else "tick", "UI")
	if mode == "client":
		net.request.rpc_id(1, "ready", {"value": value})
	else:
		sim.set_ready(my_id, value)


func _tick_ready(delta: float) -> void:
	_ready_lock = maxf(0.0, _ready_lock - delta)
	if _ready_pending == -1:
		return
	_ready_timeout -= delta
	var confirmed: bool = view.get("peers", {}).get(my_id, {}).get("ready", false) == (_ready_pending == 1)
	if confirmed or not view.get("phase", "") in ["LOBBY", "COUNTDOWN"]:
		_ready_pending = -1
	elif _ready_timeout <= 0.0:
		_ready_pending = -1
		hud.toast(["lan.ready_lost"])


func menu_action(action: String) -> void:
	if action == "ready":
		toggle_ready()
		return
	if action.begins_with("name:"):
		var id := int(action.trim_prefix("name:"))
		hud.toast(str(view.get("peers", {}).get(id, {}).get("name", "")))
		return
	audio.play("page" if action in ["home", "weapons", "training", "records"] and hud.lobby.page != action else "tick", "UI")
	match action:
		"language":
			set_language("en" if Txt.lang == "id" else "id")
		"watch":
			toggle_spectate()
		"solo":
			if connecting:
				cancel_connect()
			elif mode != "solo":
				hud.open("leave")
		"home", "weapons", "training", "records":
			hud.lobby.show_page(action)
		"lan", "settings", "leave":
			hud.open(action)
		"cancel_connect":
			cancel_connect()
		"retry":
			join_lan(last_ip, last_port)


func stop_watching() -> void:
	watching = false
	_release_input()


func _slot_of(event: InputEvent) -> String:
	for id in Cfg.TIERS:
		if event.is_action_pressed("slot_" + id):
			return id
	return ""


## Roda mouse: berpindah di antara senjata yang dimiliki.
func cycle_weapon(step: int) -> void:
	var me := my_data()
	if me.is_empty() or not _in_match():
		return
	var owned: Array = Cfg.TIERS.filter(func(id): return me["weapons"].has(id))
	select_slot(owned[posmod(owned.find(me["slot"]) + step, owned.size())])


## Senjata yang dibawa untuk kelasnya, dipilih di halaman Senjata. Dipakai di
## pertandingan setelah naik ke tahap itu.
func set_loadout(weapon: String) -> void:
	if not Cfg.WEAPONS.has(weapon) or not profile.owns(weapon):
		return
	var s: Dictionary = profile.data["settings"]
	s["arsenal"][Cfg.kind(weapon)] = weapon
	s["loadout"] = weapon
	profile.save()
	audio.equip(weapon)
	_send_loadout()


## Beli senjata di lobby dengan token undead, lalu langsung dipakai.
func buy_weapon(weapon: String) -> bool:
	if not profile.buy(weapon):
		audio.play("deny", "UI")
		return false
	audio.play("unlock", "UI")
	set_loadout(weapon)
	return true


## Token yang didapat di pertandingan masuk tabungan, juga bila pemain keluar di tengah jalan.
func _bank_tokens() -> void:
	var me := my_data()
	if me.is_empty():
		return
	if _bank_match != int(view["match_id"]):
		_bank_match = int(view["match_id"])
		banked = 0
	var earned := int(me.get("tokens", 0))
	if earned > banked:
		profile.data["demon_tokens" if str(view.get("map", "")) == "hell" else "tokens"] += earned - banked
		banked = earned


func _send_loadout() -> void:
	var weapon: String = profile.data["settings"]["loadout"]
	var arsenal: Dictionary = profile.data["settings"]["arsenal"]
	if mode == "client":
		net.request.rpc_id(1, "loadout", {"weapon": weapon, "arsenal": arsenal})
	elif sim != null:
		sim.set_loadout(my_id, weapon, arsenal)
		if mode == "host":
			_send_state()


func select_slot(slot: String) -> void:
	ads = false
	if not _in_match():
		return
	if mode == "client":
		net.request.rpc_id(1, "slot", {"slot": slot})
	else:
		sim.switch_slot(my_id, slot)


func _downed_ally() -> int:
	var me = players.get(my_id)
	if me == null or view.get("phase", "") != "WAVE":
		return 0
	for id in view["players"]:
		if id != my_id and players.has(id) and view["players"][id]["life"] == "down":
			if me.global_position.distance_to(players[id].global_position) <= Cfg.REVIVE_RANGE:
				return id
	return 0


func interact_pressed() -> void:
	if _reviving and profile.data["settings"]["tap_revive"]:
		_send_revive(false, 0)
		return
	if _in_match():
		var ally := _downed_ally()
		if ally != 0:
			_send_revive(true, ally)


func interact_released() -> void:
	if _reviving and not profile.data["settings"]["tap_revive"]:
		_send_revive(false, 0)


func _send_revive(start: bool, target: int) -> void:
	_reviving = start
	if mode == "client":
		if net.connected:
			net.request.rpc_id(1, "revive", {"start": start, "target": target})
	elif sim != null:
		handle_request(my_id, "revive", {"start": start, "target": target})


func toggle_spectate() -> void:
	if watching:
		stop_watching()
		return
	if _in_match() or not view.get("phase", "") in ["PREPARE", "WAVE", "SHOP"] or view.get("players", {}).is_empty():
		hud.toast(["lan.no_match"])
		return
	watching = true


func cycle_spectate(step: int) -> void:
	var ids := _spectate_candidates()
	if ids.is_empty():
		return
	var i := ids.find(spectate_target)
	spectate_target = ids[wrapi(i + step, 0, ids.size())]


func _spectate_candidates() -> Array:
	var out: Array = []
	for id in view.get("players", {}):
		if id != my_id and players.has(id) and view["players"][id]["life"] == "active":
			out.append(id)
	return out


# --- Pemain lokal ------------------------------------------------------------

func _tick_local(delta: float) -> void:
	var in_match := _in_match()
	var phase: String = view["phase"]
	if watching and (in_match or not phase in ["PREPARE", "WAVE", "SHOP"]):
		watching = false
	_update_avatars()
	# Menu dan penonton tidak mengendalikan avatar apa pun.
	if watching or not in_match or not players.has(my_id):
		_aim_line.visible = false
		_fire_queued = false
		seeker.reset()
		_target_ring.visible = false
		if watching:
			_update_camera(delta, null, false, false)
		return
	var p = players[my_id]
	var s: Dictionary = profile.data["settings"]
	var me := my_data()
	var dead: bool = me["life"] == "dead"
	p.down = me["life"] == "down"
	var modal: bool = hud.modal_name != ""
	_cd = maxf(0.0, _cd - delta)

	var touch = hud.touch
	var move := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var want_sprint := Input.is_action_pressed("sprint")
	if touch.enabled:
		if touch.move_vector != Vector2.ZERO:
			move = touch.move_vector
		want_sprint = want_sprint or touch.stick_sprint
	if modal:
		move = Vector2.ZERO
		want_sprint = false
	var fp := first_person()
	if fp:
		# Maju berarti ke arah kamera.
		move = move.rotated(-p.yaw)
	var attacking := fire_held()
	var frozen: bool = dead or phase == "RESULTS"
	# Di layar sentuh tembakan menyala terus, jadi menembak tidak boleh menahan lari.
	var run: bool = want_sprint and (touch.enabled or not attacking)
	p.shooting = attacking
	var armed: bool = me["life"] == "active" and phase == "WAVE"
	if not frozen and not fp:
		_update_aim(p, move, delta)
	var weapon := MatchSim.held(me)
	if armed and not modal and (attacking or _fire_queued):
		seeker.track(p, weapon, delta, fp)
	else:
		seeker.reset()
	_show_target()
	_from = p.global_position
	p.move(delta, move, run and not _reviving, _aiming(), frozen)
	_to = p.global_position
	if _from.distance_squared_to(_to) > 1.0:
		_from = _to
	if p.sprinting:
		ads = false

	if weapon != p.weapon:
		audio.equip(weapon)
	p.set_weapon(weapon)

	# Serangan
	if armed and not modal and (_fire_queued or attacking):
		_try_fire(p, weapon)
	_fire_queued = false

	if mode == "client":
		_net_timer -= delta
		if _net_timer <= 0.0:
			_net_timer = 1.0 / 30.0
			net.send_input(move if not frozen else Vector2.ZERO, p.yaw, p.pitch, run, _aiming())

	# Visual dan kamera
	p.animate(delta)
	_update_camera(delta, p, in_match, dead)
	_aim_line.visible = not fp and not frozen and not p.down and not attacking
	if _aim_line.visible:
		var forward := Basis(Vector3.UP, p.yaw) * Vector3.FORWARD
		_aim_line.global_position = p.global_position + Vector3(0, 0.06, 0) + forward * 2.6
		_aim_line.rotation.y = p.yaw


## p bernilai null untuk pengunjung yang menonton.
func _update_camera(delta: float, p, in_match: bool, dead: bool) -> void:
	var target: Vector3 = p.global_position if p != null else _focus
	if dead or (watching and not in_match):
		var ids := _spectate_candidates()
		if not ids.is_empty():
			if not ids.has(spectate_target):
				spectate_target = ids[0]
			target = players[spectate_target].global_position
	elif _aiming() and p != null and not first_person():
		# Membidik: kamera mengintip ke arah hadap.
		target += Basis(Vector3.UP, p.yaw) * Vector3.FORWARD * 4.0
	if _focus.distance_to(target) > 15.0:
		_focus = target
	_focus = _focus.lerp(target, minf(1.0, delta * 8.0))
	TopDown.place_camera(spectator_cam, _focus, profile.data["settings"]["cam_distance"])
	var shake: float = p.shake if p != null else 0.0
	spectator_cam.h_offset = randf_range(-1, 1) * shake * 0.08
	spectator_cam.v_offset = randf_range(-1, 1) * shake * 0.08
	_top = spectator_cam.global_transform
	if not spectator_cam.current:
		spectator_cam.current = true
	if p != null:
		p.visual.visible = not dead


func _update_avatars() -> void:
	for id in players:
		var p = players[id]
		if id == my_id:
			p.collision_layer = 0 if _in_match() and my_data()["life"] == "dead" else Build.PLAYER
			continue
		var data: Dictionary = view["players"].get(id, {})
		var life: String = data.get("life", "active")
		if data.has("arsenal") and MatchSim.held(data) != p.weapon:
			p.set_weapon(MatchSim.held(data))
		p.down = life == "down"
		p.animate(get_physics_process_delta_time())
		p.visual.visible = life != "dead"
		p.collision_layer = 0 if life == "dead" else Build.PLAYER
		var label: String = view["peers"].get(id, {}).get("name", "")
		if life == "down":
			label = "%s  ↓%d" % [label, int(ceil(data.get("down_left", 0.0)))]
		p.name_tag.text = label
		p.name_tag.no_depth_test = life == "down"


func _try_fire(p, weapon: String) -> void:
	if _cd > 0.0 or _reviving:
		return
	_cd = Cfg.WEAPONS[weapon]["cooldown"]
	p.sprinting = false
	var origin: Vector3 = p.global_position + Vector3(0, 1.1, 0)
	var dir: Vector3 = Basis(Vector3.UP, p.yaw) * Vector3.FORWARD
	if first_person():
		dir = p.look_dir()
		if seeker.target == 0:
			# Tanpa sasaran, peluru menuju titik di tengah layar.
			var eye: Vector3 = p.eye_position()
			var far: Vector3 = eye + dir * float(Cfg.WEAPONS[weapon]["range"])
			var hit := _ray(eye, far, Build.WORLD | Build.HIT)
			var point: Vector3 = hit["position"] if not hit.is_empty() else far
			if point.distance_to(eye) > 1.5:
				dir = (point - origin).normalized()
	p.kick(weapon, profile.data["settings"]["camera_shake"])
	audio.shot(my_id, weapon, p.global_position, true)
	if mode == "client":
		# Semburan langsung tampil; jejak dan kena datang dari host.
		_muzzle_fire(p, weapon, dir)
	var shot := {"origin": origin, "dir": dir, "target": seeker.target}
	if mode == "client":
		net.request.rpc_id(1, "attack", shot)
	else:
		handle_request(my_id, "attack", shot)


## Mulut laras yang terlihat: senjata di layar first person, atau yang dipegang badan.
func muzzle_of(p) -> Vector3:
	if p.pid != my_id or not viewmodel.visible:
		return p.muzzle_world()
	var eye := spectator_cam.global_position
	var tip: Vector3 = viewmodel.muzzle_world()
	# Menempel tembok: efek diletakkan di depan tembok, bukan di dalamnya.
	var wall := _ray(eye, tip, Build.WORLD)
	return tip if wall.is_empty() else eye.lerp(wall["position"], 0.85)


func _muzzle_fire(p, weapon: String, dir: Vector3) -> void:
	fx.near = 0.22 if p.pid == my_id and viewmodel.visible else 1.0
	fx.fire(weapon, muzzle_of(p), dir)
	fx.near = 1.0


# --- Permintaan (host dan solo) ---------------------------------------------

func handle_request(id: int, kind: String, data: Dictionary) -> void:
	if sim == null:
		return
	match kind:
		"ready":
			sim.set_ready(id, bool(data.get("value", false)))
		"loadout":
			var arsenal = data.get("arsenal")
			sim.set_loadout(id, str(data.get("weapon", "")), arsenal if arsenal is Dictionary else {})
			_send_state()
		"upgrade":
			sim.upgrade_weapon(id, int(data.get("tier", -1)))
		"health":
			sim.upgrade_health(id, int(data.get("level", -1)))
		"rush":
			sim.set_rush(id, bool(data.get("value", false)))
		"slot":
			sim.switch_slot(id, str(data.get("slot", "")))
		"attack":
			if data.get("origin") is Vector3 and data.get("dir") is Vector3:
				_resolve_attack(id, data["origin"], data["dir"], data["target"] if data.get("target") is int else 0)
		"revive":
			if bool(data.get("start", false)):
				var target := int(data.get("target", 0))
				if _revive_possible(id, target):
					sim.start_revive(id, target)
			else:
				sim.stop_revive(id)


func handle_input(id: int, seq: int, move: Vector2, yaw: float, pitch: float, sprint: bool, aim: bool) -> void:
	var p = players.get(id)
	if p == null or seq <= p.input_seq or not (move.is_finite() and is_finite(yaw) and is_finite(pitch)):
		return
	p.input_seq = seq
	p.input_move = move.limit_length(1.0)
	p.yaw = wrapf(yaw, -PI, PI)
	p.pitch = clampf(pitch, -1.49, 1.49)
	p.rotation.y = p.yaw
	p.input_sprint = sprint
	p.input_ads = aim
	p.input_age = 0.0


func _tick_remote_players(delta: float) -> void:
	for id in players:
		if id == my_id:
			continue
		var p = players[id]
		p.input_age += delta
		if p.input_age > 0.5:
			p.input_move = Vector2.ZERO
		var data: Dictionary = view.get("players", {}).get(id, {})
		var life: String = data.get("life", "active")
		p.down = life == "down"
		p.move(delta, p.input_move, p.input_sprint, p.input_ads, life == "dead")


# --- Combat ------------------------------------------------------------------

var _query := PhysicsRayQueryParameters3D.new()


func _ray(from: Vector3, to: Vector3, mask: int, exclude: Array = []) -> Dictionary:
	# Satu objek dipakai berulang: menembak tidak membuat sampah memori.
	var q := _query
	q.from = from
	q.to = to
	q.collision_mask = mask
	q.collide_with_areas = true
	q.exclude = Array(exclude, TYPE_RID, "", null)
	return world.get_world_3d().direct_space_state.intersect_ray(q)


func _spread(dir: Vector3, weapon: String, rng: RandomNumberGenerator) -> Vector3:
	if Cfg.kind(weapon) == "minigun":
		return dir.rotated(Vector3.UP, deg_to_rad(Cfg.MINIGUN_SPREAD) * (rng.randf() - rng.randf()))
	if Cfg.kind(weapon) != "shotgun":
		return dir
	var side := dir.cross(Vector3.UP).normalized()
	var up := side.cross(dir).normalized()
	var angle := rng.randf() * TAU
	var radius := tan(deg_to_rad(5.0)) * sqrt(rng.randf())
	return (dir + (side * cos(angle) + up * sin(angle)) * radius).normalized()


## Zombie yang cukup dekat dengan garis tembak untuk dikejar peluru; dihitung sekali per tembakan.
func _seek_list(from: Vector3, dir: Vector3, reach: float) -> Array:
	var out: Array = []
	for eid in enemies:
		var e = enemies[eid]
		if e.rising() or not sim.enemies.has(eid):
			continue
		var to: Vector3 = e.torso.global_position - from
		var along := to.dot(dir)
		# Lebih longgar dari batas sebenarnya karena pelet menyebar.
		if along > 1.0 and along < reach and Vector2(to.x - dir.x * along, to.z - dir.z * along).length() < Cfg.SEEK_MAX + along * 0.1:
			out.append(e.torso.global_position + Vector3(0, 0.15, 0))
	return out


## Jalur melengkung ke zombie terdekat dari garis tembak, atau {} bila tidak ada yang pantas.
## Yang jalurnya tertutup tembok dilewati; paling banyak tiga calon dicoba.
func _seek(from: Vector3, dir: Vector3, reach: float, spots: Array) -> Dictionary:
	var near: Array = []
	for spot: Vector3 in spots:
		var to := spot - from
		var along := to.dot(dir)
		if along < 1.0 or along > reach:
			continue
		var off := Vector2(to.x - dir.x * along, to.z - dir.z * along).length() / Cfg.seek_reach(along)
		if off < 1.0:
			near.append([off, spot])
	near.sort_custom(func(a, b): return a[0] < b[0])
	for i in mini(near.size(), 3):
		var curve := _curve(from, dir, near[i][1], reach)
		if not curve.is_empty():
			return curve
	return {}


## Peluru keluar searah laras lalu melengkung ke `goal`; {} bila lengkungnya menyentuh tembok.
func _curve(from: Vector3, dir: Vector3, goal: Vector3, reach: float) -> Dictionary:
	var bend := from + dir * (goal - from).dot(dir) * 0.5
	var path: Array = [from]
	for t: float in [0.35, 0.7, 1.0]:
		var at := from * (1.0 - t) * (1.0 - t) + bend * 2.0 * t * (1.0 - t) + goal * t * t
		if not _ray(path.back(), at, Build.WORLD).is_empty():
			return {}
		path.append(at)
	return _with_tail(path, bend, reach - from.distance_to(goal))


## Sisa jalur lurus setelah sasaran, supaya peluru tetap tembus ke zombie di belakangnya.
func _with_tail(path: Array, bend: Vector3, left: float) -> Dictionary:
	var goal: Vector3 = path.back()
	var end := goal + (goal - bend).normalized() * clampf(left, 0.1, Cfg.SEEK_TAIL)
	var wall := _ray(goal, end, Build.WORLD)
	path.append(end if wall.is_empty() else wall["position"])
	return {"path": path, "bend": bend, "goal": goal, "wall": not wall.is_empty()}


## Peluru yang mengejar satu zombie: melengkung bila bisa, kalau tidak lurus ke badannya.
func _chase(from: Vector3, dir: Vector3, goal: Vector3, reach: float) -> Dictionary:
	if (goal - from).dot(dir) > 1.0:
		var curve := _curve(from, dir, goal, reach)
		if not curve.is_empty():
			return curve
	return _with_tail([from, goal], from, reach - from.distance_to(goal))


## `dir` = arah laras. `target` = eid zombie yang dikejar peluru, 0 bila tidak ada.
## Peluru pengejar dihitung lurus dari pemain ke zombienya; tikungannya hanya gambar (show_shot).
func _resolve_attack(id: int, origin: Vector3, dir: Vector3, target := 0) -> void:
	var p = players.get(id)
	if p == null or not origin.is_finite() or not dir.is_finite() or dir.length_squared() < 0.5:
		return
	if origin.distance_to(p.eye_position()) > 1.5:
		origin = p.eye_position()
	dir = dir.normalized()
	var face := dir
	var goal := Vector3.INF
	if target != 0 and sim.enemies.has(target) and sim.players.has(id):
		goal = homing.aim(origin, face, target, Cfg.WEAPONS[MatchSim.held(sim.players[id])]["range"])
	var locked := goal != Vector3.INF
	if locked:
		dir = (goal - origin).normalized()
	skills.fired(id, dir)
	var weapon := sim.try_attack(id)
	if weapon == "":
		return
	if id != my_id:
		audio.shot(id, weapon, p.global_position, false)
	var def: Dictionary = Cfg.WEAPONS[weapon]
	var level: int = sim.players[id]["upgrade"]
	var totals := {}
	var head := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = sim.rng.randi()
	var side := dir.cross(Vector3.UP).normalized()
	var muzzle := origin + side * 0.18 - Vector3(0, 0.14, 0) + dir * 0.4
	# Jalur ke sasaran sudah pasti bersih dari mata pemain.
	var muzzle_block := _ray(origin, muzzle, Build.WORLD) if not locked else {}
	var ends := PackedVector3Array()
	var kinds := PackedByteArray()      # 0 meleset, 1 benda, 2 badan, 3 kepala
	var wounds := PackedVector3Array()  # titik kena pada zombie yang ditembus
	var wound_heads := PackedByteArray()
	var bends := PackedVector3Array()   # dua titik per peluru: belokan dan sasaran; kosong bila semua lurus
	var spots = null
	var seek_range := minf(Cfg.SEEK_RANGE, def["range"])
	for i in def["pellets"]:
		var d := _spread(dir, weapon, rng)
		var end: Vector3 = origin + d * float(def["range"])
		# Hanya tembok dan gerbang yang menghentikan peluru.
		var wall := muzzle_block
		if wall.is_empty():
			wall = _ray(origin, end, Build.WORLD, [p.get_rid()])
			var point: Vector3 = wall["position"] if not wall.is_empty() else end
			var barrier := _ray(muzzle, point, Build.WORLD)
			if not barrier.is_empty() and barrier["position"].distance_to(point) > 0.1:
				wall = barrier
		var stop: Vector3 = wall["position"] if not wall.is_empty() else end
		ends.append(stop)
		kinds.append(0 if wall.is_empty() else 1)
		if not muzzle_block.is_empty():
			continue
		var last: Vector3 = origin + d * maxf(0.0, (stop - origin).dot(d))
		var skip: Array = [p.get_rid()]
		var path: Array = [origin, last]
		# Sasaran terkunci yang tidak persis di garis tembak dikejar, walau ada zombie lain di depan laras.
		var chase := false
		if locked:
			var to := goal - origin
			chase = (to - d * to.dot(d)).length() > 0.5
		var hit := _ray(origin, last, Build.HIT, skip) if not chase else {}
		if hit.is_empty():
			# Meleset: kejar zombie di dekat garis tembak. Tembakan yang sudah kena tidak dibelokkan.
			var curve := {}
			if locked:
				curve = _chase(origin, d, goal, def["range"])
			else:
				if spots == null:
					spots = _seek_list(origin, dir, seek_range)
				if not spots.is_empty():
					curve = _seek(origin, d, seek_range, spots)
			if curve.is_empty():
				continue
			path = curve["path"]
			ends[i] = path.back()
			kinds[i] = 1 if curve["wall"] else 0
			if bends.is_empty():
				bends.resize(int(def["pellets"]) * 2)
			bends[i * 2] = curve["bend"]
			bends[i * 2 + 1] = curve["goal"]
			hit = _ray(path[0], path[1], Build.HIT, skip)
		var leg := 0
		var depth := -1
		while depth < Cfg.PIERCE_MAX - 1:
			if hit.is_empty():
				leg += 1
				if leg >= path.size() - 1:
					break
				hit = _ray(path[leg], path[leg + 1], Build.HIT, skip)
				continue
			depth += 1
			var eid: int = hit["collider"].get_meta("eid")
			# Tiap zombie hanya kena sekali per peluru, jadi kepala dan badannya dilewati bersama.
			skip.append(hit["rid"])
			if enemies.has(eid):
				skip.append_array(enemies[eid].hit_rids)
			var part: String = hit["collider"].get_meta("part")
			if not bends.is_empty() and bends[i * 2] != Vector3.ZERO:
				part = "torso"
			var at: Vector3 = hit["position"]
			var far := origin.distance_to(at)
			hit = _ray(path[leg], path[leg + 1], Build.HIT, skip) if depth < Cfg.PIERCE_MAX - 1 else {}
			if not sim.enemies.has(eid):
				continue
			if not totals.has(eid) and wounds.size() < 14:
				wounds.append(at)
				wound_heads.append(1 if part == "head" else 0)
			totals[eid] = totals.get(eid, 0.0) + Cfg.pierce_factor(depth) * Cfg.pellet_damage(weapon, level, far, part, sim.enemies[eid]["type"])
			if part == "head":
				head[eid] = true
	var shot := {"id": id, "weapon": weapon, "dir": face, "ends": ends, "kinds": kinds, "wounds": wounds, "heads": wound_heads, "bends": bends,
		"locked": locked}
	show_shot(shot)
	if mode == "host":
		for peer in net.accepted:
			net.shot.rpc_id(peer, shot)
	# Satu tanda kena per tembakan, yang terpenting, walau banyak zombie tertembus.
	var best := ""
	var fallen := Vector3.ZERO
	for eid in totals:
		var place: Vector3 = enemies[eid].global_position if enemies.has(eid) else p.global_position
		var kind := _apply_hit(eid, id, int(round(totals[eid])), head.has(eid))
		if HIT_RANK.find(kind) > HIT_RANK.find(best):
			best = kind
		if kind == "kill":
			fallen = place
	if best != "":
		var note := {"kind": best}
		if best == "kill" and Cfg.SKILLS.get(weapon, {}).get("key", "") == "grave":
			note["soul"] = fallen
		_deliver(id, "hit", note)


## Damage dari skill; tidak mengisi skill berikutnya.
func skill_hit(eid: int, attacker: int, amount: int) -> String:
	# Yang masih bangkit dari kubur belum bisa dilukai.
	if enemies.has(eid) and enemies[eid].rising():
		return ""
	if enemies.has(eid):
		enemies[eid].hit_flash()
	var out := sim.damage_enemy(eid, attacker, amount, true)
	return "" if out["applied"] <= 0 else ("kill" if out["killed"] else "hit")


## Host: keluarkan skill di layar sendiri dan di semua client.
func cast_skill(data: Dictionary) -> void:
	show_fx("skill", data)
	if mode == "host":
		for peer in net.accepted:
			net.fx.rpc_id(peer, "skill", data)


## Mengembalikan "hit", "head", "kill", atau "" bila tidak ada damage.
func _apply_hit(eid: int, attacker: int, amount: int, head: bool) -> String:
	# Yang masih bangkit dari kubur belum bisa dilukai.
	if enemies.has(eid) and enemies[eid].rising():
		return ""
	if enemies.has(eid):
		enemies[eid].hit_flash()
	var out := sim.damage_enemy(eid, attacker, amount)
	if out["applied"] <= 0:
		return ""
	return "kill" if out["killed"] else ("head" if head else "hit")


## Kirim efek ke pemain tertentu (lokal atau jarak jauh).
func _deliver(id: int, kind: String, data: Dictionary) -> void:
	if id == my_id:
		show_fx(kind, data)
	elif mode == "host" and net.accepted.has(id):
		net.fx.rpc_id(id, kind, data)


func _on_sim_event(kind: String, data: Dictionary) -> void:
	var to: int = data.get("to", 0)
	if kind == "token" and enemies.has(data["eid"]):
		data["at"] = enemies[data["eid"]].global_position
	if to != 0:
		_deliver(to, kind, data)
		return
	show_fx(kind, data)
	if mode == "host":
		for peer in net.accepted:
			net.fx.rpc_id(peer, kind, data)


func show_fx(kind: String, data: Dictionary) -> void:
	match kind:
		"toast":
			# Nomor wave sudah tampil di atas; cukup suaranya.
			var words = data.get("text", "")
			if not (words is Array and words[0] in ["say.wave_start", "say.wave_next"]):
				hud.toast(words, 2.4)
			var sound := str(data.get("sound", ""))
			if sound != "":
				audio.play(sound, "Threats" if sound in ["siren", "down", "warn", "boss"] else "UI")
		"hit":
			var k := str(data.get("kind", "hit"))
			hud.reticle.mark(k)
			if data.get("soul") is Vector3 and players.has(my_id):
				skills.collect(data["soul"], my_id)
			audio.play("kill" if k == "kill" else ("head" if k == "head" else "hit"), "UI")
		"skill":
			skills.start(data)
			if int(data.get("id", 0)) == my_id and Cfg.SKILLS.has(data.get("weapon", "")):
				hud.combat_panel.announce(Cfg.SKILLS[data["weapon"]]["key"])
		"hurt":
			hud.reticle.hurt_time = 0.5
			audio.play("hurt")
		"cash":
			audio.play("cash", "UI")
			hud.toast(["hud.coins", [int(data.get("amount", 0))]], 1.2)
		"token":
			if data.get("at") is Vector3 and players.has(my_id):
				tokens.drop(data["at"], int(data.get("amount", 1)))
		"sound":
			audio.play(str(data.get("key", "tick")), "Threats", float(data.get("db", 0.0)))


const TURN_SEEN := 0.06        # radian; di bawah ini jejak peluru digambar lurus


## Gambar satu tembakan; dipakai solo, host dan client.
func show_shot(data: Dictionary) -> void:
	var id: int = data.get("id", 0)
	var weapon := str(data.get("weapon", ""))
	var p = players.get(id)
	if p == null or not Cfg.WEAPONS.has(weapon):
		return
	shots_shown += 1
	var dir: Vector3 = data.get("dir", Vector3.FORWARD)
	var muzzle := muzzle_of(p)
	if mode == "client" and id != my_id:
		audio.shot(id, weapon, p.global_position, false)
		p.kick(weapon, 0.0)
	elif mode != "client" and id != my_id:
		p.kick(weapon, 0.0)
	if not (mode == "client" and id == my_id):
		_muzzle_fire(p, weapon, dir)
	var ends: PackedVector3Array = data.get("ends", PackedVector3Array())
	var kinds: PackedByteArray = data.get("kinds", PackedByteArray())
	var bends: PackedVector3Array = data.get("bends", PackedVector3Array())
	var pierced: PackedVector3Array = data.get("wounds", PackedVector3Array())
	var locked: bool = data.get("locked", false) and not ends.is_empty()
	var goal := pierced[0] if ends.size() == 1 and not pierced.is_empty() else (ends[0] if locked else muzzle)
	var turn := dir.angle_to(goal - muzzle) if locked and goal.distance_to(muzzle) > 0.05 else 0.0
	var clear := 0.0
	if turn > TURN_SEEN:
		# Tikungannya tidak digambar menembus tembok di depan laras.
		clear = minf(goal.distance_to(muzzle), 9.0)
		var wall := _ray(muzzle, muzzle + dir * clear, Build.WORLD)
		if not wall.is_empty():
			clear = muzzle.distance_to(wall["position"]) * 0.8
	for i in mini(ends.size(), kinds.size()):
		var end := ends[i]
		var line := end - muzzle
		if i < 6 and turn > TURN_SEEN:
			# Laras tidak persis menghadap zombienya: peluru menikung sendiri.
			fx.snake(weapon, fx.swerve(muzzle, goal if ends.size() == 1 else end, end, dir, clear))
		elif line.dot(dir) > 0.0 and i < 6:
			# Sasaran menempel: tidak ada jejak ke belakang.
			if bends.size() >= i * 2 + 2:
				fx.tracer(weapon, muzzle, end, bends[i * 2], bends[i * 2 + 1])
			else:
				fx.tracer(weapon, muzzle, end)
		if i == 0 and Cfg.kind(weapon) == "minigun" and line.length() > 1.0:
			fx.spray(weapon, muzzle, dir, line.length() if turn < TURN_SEEN else 3.0)
		if kinds[i] == 1:
			fx.impact(end, dir, weapon, line.length() / fx.TRACER_SPEED)
			audio.impact(weapon, end)
		elif kinds[i] >= 2:
			fx.blood(end, dir, kinds[i] == 3, weapon)
			if mode == "client":
				_flash_enemy_at(end)
	var push := (goal - muzzle).normalized() if locked and goal.distance_to(muzzle) > 0.05 else dir
	var wounds: PackedVector3Array = data.get("wounds", PackedVector3Array())
	var heads: PackedByteArray = data.get("heads", PackedByteArray())
	for i in mini(wounds.size(), heads.size()):
		fx.blood(wounds[i], push, heads[i] == 1, weapon)
		if mode == "client":
			_flash_enemy_at(wounds[i])


func _flash_enemy_at(at: Vector3) -> void:
	for e in enemies.values():
		if Vector2(e.global_position.x - at.x, e.global_position.z - at.z).length_squared() < 0.8:
			e.hit_flash()
			return


# --- Spawn dan AI (host/solo) -----------------------------------------------

func _targets() -> Array:
	var out: Array = []
	for id in sim.active_ids():
		if players.has(id):
			out.append(players[id])
	return out


const SPAWN_CLEAR := 7.2     # jarak minimum kubur dari pemain


func _on_spawn_requested(slot: int, type: String) -> void:
	var targets := _targets()
	var open: Array = []       # kubur yang kosong dan cukup jauh: [kelompok, nomor]
	var crowded: Array = []    # cukup jauh tetapi sedang dipakai
	var fallback: Array = []
	var fallback_d := -1.0
	for zone in arena.zones:
		if not zone.active:
			continue
		if not targets.is_empty() and arena.find_path(zone.spot_world(0), targets[0].global_position).is_empty():
			continue
		for i in zone.spots.size():
			var at: Vector3 = zone.spot_world(i)
			var nearest := INF
			for t in targets:
				nearest = minf(nearest, t.global_position.distance_to(at))
			if nearest > fallback_d:
				fallback_d = nearest
				fallback = [zone, i]
			if nearest >= SPAWN_CLEAR:
				(crowded if _grave_busy(at) else open).append([zone, i])
	if fallback.is_empty():
		sim.fail_spawn(slot)
		_route_fail += Cfg.spawn_interval(sim.wave, sim.wave_players)
		if OS.is_debug_build():
			push_warning("Tidak ada kubur valid untuk slot %d" % slot)
		if _route_fail >= 15.0:
			sim.abort_match(["end.error"])
		return
	_route_fail = 0.0
	var delay := 0.35
	var pick: Array = fallback
	if open.is_empty() and crowded.is_empty():
		delay = 2.0
		sim.event.emit("toast", {"text": ["say.zone_forced", [["zone." + fallback[0].zone_id]]], "sound": "warn", "to": 0})
	else:
		var list: Array = open if not open.is_empty() else crowded
		if open.is_empty():
			delay = 0.8
		pick = _pick_grave(list)
	var zone = pick[0]
	_zone_history.append(zone.zone_id)
	_zone_used[zone.zone_id] = Time.get_ticks_msec()
	_spot_used["%s%d" % [zone.zone_id, pick[1]]] = Time.get_ticks_msec()
	if type == "crusher":
		delay = 3.0
		sim.event.emit("toast", {"text": ["say.boss", [["zone." + zone.zone_id]]], "sound": "boss", "to": 0})
	_spawns.append({"slot": slot, "type": type, "at": zone.spot_world(pick[1]), "delay": delay, "match": sim.match_id})


## Kelompok yang paling lama tidak dipakai (tidak tiga kali beruntun), lalu kubur terlamanya.
func _pick_grave(list: Array) -> Array:
	var zones: Array = []
	for entry in list:
		if not zones.has(entry[0]):
			zones.append(entry[0])
	zones.sort_custom(func(a, b): return _zone_used.get(a.zone_id, 0) < _zone_used.get(b.zone_id, 0))
	var zone = zones[0]
	if _zone_history.size() >= 2 and _zone_history[-1] == zone.zone_id and _zone_history[-2] == zone.zone_id and zones.size() > 1:
		zone = zones[1]
	var mine: Array = list.filter(func(entry): return entry[0] == zone)
	mine.sort_custom(func(a, b): return _spot_used.get("%s%d" % [zone.zone_id, a[1]], 0) < _spot_used.get("%s%d" % [zone.zone_id, b[1]], 0))
	# Acak di antara dua yang paling lama supaya urutannya tidak bisa dihafal.
	return mine[randi() % mini(2, mine.size())]


## Kubur sedang dipakai: ada zombie yang masih di situ atau sudah dijadwalkan.
func _grave_busy(at: Vector3) -> bool:
	for s in _spawns:
		if s["at"].distance_to(at) < 1.0:
			return true
	for e in enemies.values():
		if e.global_position.distance_to(at) < 1.0:
			return true
	return false


func _tick_spawns(delta: float) -> void:
	for i in range(_spawns.size() - 1, -1, -1):
		var s: Dictionary = _spawns[i]
		if s["match"] != sim.match_id or not sim.pending.has(s["slot"]):
			_spawns.remove_at(i)
			continue
		s["delay"] -= delta
		if s["delay"] > 0.0:
			continue
		_spawns.remove_at(i)
		var eid := sim.confirm_spawn(s["slot"])
		if eid == 0:
			continue
		var type: String = sim.enemies[eid]["type"]
		var e = _add_enemy(eid, type, s["at"])
		e.state = "rise"
		e.timer = e.RISE[type]
		e.set_anim(e.RISING)
		e.path_timer = 0.0
		e.think_timer = randf() * 0.5
		var targets := _targets()
		if not targets.is_empty():
			var to: Vector3 = targets[randi() % targets.size()].global_position - e.global_position
			e.rotation.y = atan2(-to.x, -to.z)
			e.net_yaw = e.rotation.y
		_unearth(e)


var _crowd_at := PackedVector2Array()
var _crowd_turn := 0
const FAR_STEP := 7.0        # meter; zombie yang lebih jauh melangkah bergiliran tiap dua hitungan


func _tick_enemies(delta: float) -> void:
	if view.get("phase", "") != "WAVE" or enemies.is_empty():
		return
	var targets := _targets()
	_crowd_at.resize(enemies.size())
	var i := 0
	for e in enemies.values():
		_crowd_at[i] = Vector2(e.global_position.x, e.global_position.z)
		i += 1
	_crowd_turn += 1
	for eid in enemies.keys():
		if not enemies.has(eid) or sim.phase != "WAVE":
			return
		var e = enemies[eid]
		# Zombie jauh cukup setengah jumlah hitungan fisika; jarak tempuhnya tetap sama.
		var lazy: bool = e.state == "chase" or e.state == "rise"
		if lazy:
			for t in targets:
				if e.global_position.distance_squared_to(t.global_position) < FAR_STEP * FAR_STEP:
					lazy = false
					break
		if lazy:
			if (eid + _crowd_turn) % 2 == 0:
				_think(e, targets, delta * 2.0, 2.0)
		else:
			_think(e, targets, delta)


## stride = berapa hitungan fisika yang ditempuh sekali langkah.
func _think(e, targets: Array, delta: float, stride := 1.0) -> void:
	var def: Dictionary = Cfg.ENEMIES[e.type]
	e.cooldown = maxf(0.0, e.cooldown - delta)
	e.path_timer -= delta
	e.think_timer -= delta
	var target = players.get(e.target_id)
	var valid: bool = target != null and targets.has(target)
	if e.think_timer <= 0.0 or not valid:
		e.think_timer = 0.5
		var best = null
		var best_d := INF
		for t in targets:
			var d: float = e.global_position.distance_squared_to(t.global_position)
			if d < best_d:
				best = t
				best_d = d
		if best == null:
			e.velocity = Vector3.ZERO
			return
		# Ganti sasaran hanya bila yang baru minimal 25% lebih dekat.
		if not valid or sqrt(best_d) < e.global_position.distance_to(target.global_position) * 0.75:
			target = best
			e.target_id = best.pid
	var to: Vector3 = target.global_position - e.global_position
	to.y = 0
	var move := Vector3.ZERO
	match e.state:
		"windup":
			e.timer -= delta
			e.rotation.y = lerp_angle(e.rotation.y, atan2(-to.x, -to.z), minf(1.0, delta * 4.0))
			if e.timer <= 0.0:
				_enemy_strike(e, targets)
				if e.state == "windup":
					e.state = "recover"
					e.timer = 0.3
					e.anim = 2
		"recover":
			e.timer -= delta
			if e.timer <= 0.0:
				e.state = "chase"
				e.anim = 0
		"rise":
			e.timer -= delta
			if e.timer <= 0.0:
				e.state = "chase"
				e.set_anim(0)
				e.path_timer = 0.0
		_:
			var reach: float = 2.5 if e.type == "crusher" else Cfg.ATTACK_RANGE
			if to.length() <= reach and _watches(e, target):
				if e.cooldown <= 0.0:
					e.state = "windup"
					e.timer = Cfg.enemy_windup(e.type, sim.wave)
					e.cooldown = def["cooldown"]
					e.anim = 1
					e.stuck_time = 0.0
					if e.type == "crusher":
						e.slam_center = target.global_position
						e.show_ring(e.slam_center, true)
			else:
				move = _follow(e, target.global_position)
	# Pemisahan antar-NPC.
	if move != Vector3.ZERO:
		e.push_turn += 1
		if e.push_turn % 4 == 0:
			e.push = _separation(e)
		move = (move + e.push * 1.2).normalized()
		e.rotation.y = lerp_angle(e.rotation.y, atan2(-move.x, -move.z), minf(1.0, delta * 8.0))
	e.velocity = move * Cfg.enemy_speed(e.type, sim.wave)
	# Pusaran Kraken dan tangan kubur menahan zombie; langkahnya sendiri hampir tidak berarti.
	var grip: Vector3 = skills.grip(e)
	if grip != Vector3.ZERO:
		e.velocity = e.velocity * 0.2 + grip
		e.stuck_time = 0.0
	if e.velocity != Vector3.ZERO:
		e.velocity *= stride
		e.move_and_slide()
		e.velocity /= stride
		e.global_position.y = 0.0
	_check_stuck(e, delta)


## Dorongan menjauh dari zombie lain. Tiap zombie menghitungnya sekali per 4 langkah
## (15 kali per detik), bergiliran, memakai daftar posisi yang dikumpulkan sekali.
func _separation(e) -> Vector3:
	var here := Vector2(e.global_position.x, e.global_position.z)
	var push := Vector2.ZERO
	for at in _crowd_at:
		var away := here - at
		var d2 := away.length_squared()
		if d2 < 0.64 and d2 > 0.0001:
			var d := sqrt(d2)
			push += away / d * (0.8 - d)
	return Vector3(push.x, 0, push.y)


func _follow(e, goal: Vector3) -> Vector3:
	if e.path_timer <= 0.0 or e.path.is_empty():
		e.path_timer = 0.5 + randf() * 0.2
		e.path = arena.find_path(e.global_position, goal)
	while not e.path.is_empty():
		var step: Vector3 = e.path[0] - e.global_position
		step.y = 0
		if step.length() > 0.35:
			return step.normalized()
		e.path.remove_at(0)
	return Vector3.ZERO


func _sees(e, target) -> bool:
	return _ray(e.global_position + Vector3(0, 1.2, 0), target.global_position + Vector3(0, 1.0, 0), Build.WORLD).is_empty()


## Penghalang di antara zombie dan sasaran cukup dilihat 15 kali per detik saat berdiri dekat;
## pukulannya sendiri selalu memeriksa ulang.
func _watches(e, target) -> bool:
	if e.sight_turn <= 0 or e.sight_of != target.pid:
		e.sight_turn = 4
		e.sight_of = target.pid
		e.sight = _sees(e, target)
	e.sight_turn -= 1
	return e.sight


func _enemy_strike(e, targets: Array) -> void:
	var def: Dictionary = Cfg.ENEMIES[e.type]
	if e.type == "crusher":
		e.show_ring(e.slam_center, false)
		fx.slam(e.slam_center)
		for t in targets:
			var flat: Vector3 = t.global_position - e.slam_center
			flat.y = 0
			if flat.length() <= Cfg.CRUSHER_RADIUS and _ray(e.slam_center + Vector3(0, 1, 0), t.global_position + Vector3(0, 1, 0), Build.WORLD).is_empty():
				sim.damage_player(t.pid, def["damage"])
		return
	var target = players.get(e.target_id)
	if target == null:
		return
	var to: Vector3 = target.global_position - e.global_position
	to.y = 0
	if to.length() <= Cfg.ATTACK_RANGE + 0.15 and _sees(e, target):
		sim.damage_player(target.pid, def["damage"])


func _check_stuck(e, delta: float) -> void:
	if e.state == "windup" or e.state == "recover" or e.cooldown > 0.0:
		return
	var goal = players.get(e.target_id)
	if goal != null and e.global_position.distance_to(goal.global_position) < 3.0:
		e.stuck_time = 0.0
		return
	var before: float = e.stuck_time
	e.stuck_time += delta
	if e.global_position.distance_to(e.last_pos) > 0.6:
		e.stuck_time = 0.0
		e.last_pos = e.global_position
	elif before < 3.0 and e.stuck_time >= 3.0:
		e.path_timer = 0.0
		e.state = "chase"
	elif e.stuck_time >= 8.0:
		sim.requeue_enemy(e.eid)


func _tick_revives() -> void:
	for id in sim.players:
		var target: int = sim.players[id]["target"]
		if target != 0 and not _revive_possible(id, target):
			sim.stop_revive(id)
	if _reviving and sim.players.get(my_id, {}).get("target", 0) == 0:
		_reviving = false


func _revive_possible(helper: int, target: int) -> bool:
	if not players.has(helper) or not players.has(target):
		return false
	var a: Vector3 = players[helper].global_position
	var b: Vector3 = players[target].global_position
	if a.distance_to(b) > Cfg.REVIVE_RANGE:
		return false
	return _ray(a + Vector3(0, 1, 0), b + Vector3(0, 0.5, 0), Build.WORLD).is_empty()


# --- Sinkronisasi ------------------------------------------------------------

func _send_state() -> void:
	for peer in net.accepted:
		net.state.rpc_id(peer, sim.public_state(peer))


func _send_snapshot() -> void:
	if net.accepted.is_empty():
		return
	var pd := PackedFloat64Array()
	for id in players:
		var p = players[id]
		pd.append_array(PackedFloat64Array([id, p.global_position.x, p.global_position.z, p.yaw]))
	var ed := PackedFloat32Array()
	for eid in enemies:
		var e = enemies[eid]
		ed.append_array(PackedFloat32Array([eid, TYPES.find(e.type), e.global_position.x, e.global_position.z, e.rotation.y, e.anim,
			e.slam_center.x, e.slam_center.z]))
	for peer in net.accepted:
		net.snapshot.rpc_id(peer, sim.phase_seq, pd, ed)


func apply_state(data: Dictionary) -> void:
	if mode == "client":
		view = data


func apply_snapshot(phase_seq: int, pd: PackedFloat64Array, ed: PackedFloat32Array) -> void:
	if mode != "client" or view.is_empty() or phase_seq != view["phase_seq"]:
		return
	var seen := {}
	for i in range(0, pd.size(), 4):
		var id := int(pd[i])
		seen[id] = true
		var pos := Vector3(pd[i + 1], 0, pd[i + 2])
		if not players.has(id):
			_add_player(id)
			players[id].global_position = pos
		var p = players[id]
		p.net_pos = pos
		if id == my_id:
			# Prediksi lokal dikoreksi hanya bila melenceng jauh.
			var error: float = p.global_position.distance_to(pos)
			if error > 2.0:
				p.global_position = pos
			elif error > 0.6:
				p.global_position = p.global_position.lerp(pos, 0.15)
		else:
			p.yaw = pd[i + 3]
			p.rotation.y = p.yaw
			if p.global_position.distance_to(pos) > 20.0:
				p.global_position = pos
	for id in players.keys():
		if not seen.has(id) and id != my_id:
			_remove_player(id)
	var alive := {}
	for i in range(0, ed.size(), 8):
		var eid := int(ed[i])
		alive[eid] = true
		var pos := Vector3(ed[i + 2], 0, ed[i + 3])
		if not enemies.has(eid):
			_add_enemy(eid, TYPES[int(ed[i + 1])], pos)
		var e = enemies[eid]
		e.net_pos = pos
		e.net_yaw = ed[i + 4]
		if e.type == "crusher" and e.anim == 1 and int(ed[i + 5]) == 2:
			fx.slam(e.slam_center)
		if e.set_anim(int(ed[i + 5])):
			_unearth(e)
		e.show_ring(Vector3(ed[i + 6], 0, ed[i + 7]), e.anim == 1)
	for eid in enemies.keys():
		if not alive.has(eid):
			_remove_enemy(eid, view["phase"] == "WAVE")


# --- Tampilan ----------------------------------------------------------------

func format_time(seconds: float) -> String:
	@warning_ignore("integer_division")
	return "%02d:%02d" % [int(seconds) / 60, int(seconds) % 60]


func _process(delta: float) -> void:
	if hud == null:
		return
	_tick_ready(delta)
	world.visible = watching or _in_match()
	render.set_active(world.visible)
	_sync_wave()
	_bank_tokens()
	_update_view(delta)
	_update_occlusion()
	_update_effects()
	_update_sounds(delta)
	if world.visible:
		crowd.draw(enemies.values() + _corpses, first_person())
	hud.refresh(_hud_info(delta))


func _hud_info(delta: float) -> Dictionary:
	var phase: String = view.get("phase", "")
	var left := int(ceil(view.get("time_left", 0.0)))
	if phase == "COUNTDOWN" and left != _last_count and left <= 5:
		audio.play("tick", "UI")
	_last_count = left
	var in_match := _in_match()
	var info := {"delta": delta, "arrows": [], "hp": 0}
	var shown := {"menu": true}
	var touch = hud.touch
	if phase == "COUNTDOWN":
		var mine: bool = view["peers"].get(my_id, {}).get("ready", false)
		info["overlay"] = {"time": Txt.t("lobby.starts", [format_time(left)]), "cancel": mine}
	if not watching and (not in_match or not players.has(my_id)):
		info["menu"] = _menu_data()
		touch.shown = {}
		return info
	var peers: Dictionary = view["peers"]
	var me := my_data()
	if watching:
		info["wave"] = Txt.t("hud.watch_wave", [view["wave"]]) if phase == "WAVE" else Txt.t("hud.watch_prepare" if phase == "PREPARE" else "hud.watch_break")
		info["center"] = Txt.t("hud.watching", [peers.get(spectate_target, {}).get("name", "")])
		info["watch_return"] = true
		shown["spec_prev"] = true
		shown["spec_next"] = true
	else:
		var p = players[my_id]
		shown["stick"] = true
		info["combat"] = true
		info["hp"] = me["hp"]
		info["down"] = me["life"] == "down"
		var squad: Array = []
		for id in view["players"]:
			if id == my_id:
				continue
			var d: Dictionary = view["players"][id]
			var note := ""
			if d["life"] == "down":
				note = Txt.t("hud.down_short", [int(ceil(d["down_left"]))])
			elif d["life"] == "dead":
				note = Txt.t("hud.dead_short")
			squad.append({"name": peers.get(id, {}).get("name", "?"), "hp": d["hp"], "max_hp": d["max_hp"], "note": note, "color": players[id].suit_color().lightened(0.25) if players.has(id) else Color.GRAY})
		var panel := {"hp": me["hp"], "max_hp": me["max_hp"], "squad": squad, "clock": format_time(view["active_time"]), "cash": me["cash"],
				"tokens": maxi(0, int(me.get("tokens", 0)) - tokens.flying()), "demon": map_id == "hell"}
		info["panel"] = panel
		if phase == "WAVE":
			panel["wave_no"] = view["wave"]
			panel["left"] = view["remaining"]
		match phase:
			"PREPARE":
				info["wave"] = Txt.t("hud.prepare", [left])
			"SHOP":
				info["wave"] = Txt.t("hud.cleared", [view["wave"]])
				info["banner"] = Txt.t("hud.break", [left])
				if view["wave"] + 1 in [5, 10] and left <= 5:
					info["banner"] = Txt.t("hud.zone_east" if view["wave"] + 1 == 5 else "hud.zone_west", [left])
			"RESULTS":
				info["wave"] = Txt.t("hud.finished")
		if view["boss_max"] > 0:
			panel["boss"] = float(view["boss_hp"]) / view["boss_max"]
		var weapon := MatchSim.held(me)
		panel["title"] = info.get("wave", "")
		panel["weapon"] = Txt.weapon(weapon)
		panel["tier_no"] = me.get("tier", 0)
		panel["slot"] = me["slot"]
		panel["arsenal"] = me["arsenal"]
		touch.arsenal = me["arsenal"]
		panel["owned"] = me["weapons"]
		panel["gun"] = weapon
		var skill: Dictionary = Cfg.SKILLS.get(weapon, {})
		if not skill.is_empty():
			panel["skill"] = skill["key"]
			panel["charge"] = float(me.get("charge", 0)) / skill["need"]
		if phase in ["PREPARE", "WAVE", "SHOP"] and me["life"] == "active":
			var tier: int = me.get("tier", 0)
			var next := MatchSim.next_weapon(me)
			if next != "":
				var price: int = Cfg.WEAPONS[next]["price"]
				panel["price"] = price
				info["upgrade_ok"] = me["cash"] >= price
				info["upgrade"] = Txt.t("hud.upgrade", [Txt.weapon(next).to_upper(), price])
				# Di layar sentuh tombolnya baru muncul saat koin cukup, seperti di PC.
				shown["upgrade"] = info["upgrade_ok"]
				touch.labels["upgrade"] = str(price)
				touch.glowing["upgrade"] = info["upgrade_ok"]
		if phase in ["PREPARE", "WAVE", "SHOP"] and me["life"] == "active" and MatchSim.hp_offer(me):
			var price := MatchSim.hp_price(me)
			info["health"] = {"price": price, "ok": me["cash"] >= price, "full": me["hp_level"] >= Cfg.HP_PRICES.size()}
			shown["health"] = true
			touch.labels["health"] = str(price)
			touch.glowing["health"] = me["cash"] >= price
		if phase in ["WAVE", "SHOP"] and me["life"] == "active":
			shown["skip"] = true
			info["rush"] = view.get("rush", false)
			touch.glowing["skip"] = info["rush"]
			touch.labels["skip"] = Txt.t("touch.stop" if info["rush"] else "touch.skip")
		if me["life"] == "active":
			var fp := first_person()
			info["crosshair"] = _mouse_ads and not fp
			info["fps"] = fp
			info["lock"] = _lock_mark() if fp else Vector3.ZERO
			panel["view"] = "fps" if fp else "top"
			if phase == "PREPARE":
				panel["hint"] = true
			for key in ["fire", "view"]:
				shown[key] = true
			if fp:
				shown["ads"] = true
			else:
				shown["aim"] = true      # first person membidik dengan geseran kamera
			for id in me["weapons"]:
				shown[id] = true
			for id in Cfg.TIERS:
				touch.glowing[id] = me["slot"] == id
			var ally := _downed_ally()
			if me["target"] != 0 and view["players"].has(me["target"]):
				info["progress"] = view["players"][me["target"]]["revive_prog"] / Cfg.REVIVE_TIME
				info["prompt"] = Txt.t("hud.helping", [Cfg.REVIVE_TIME - view["players"][me["target"]]["revive_prog"]])
				shown["interact"] = true
			elif ally != 0:
				info["prompt"] = Txt.t("hud.help" if touch.enabled else "hud.help_key", [peers.get(ally, {}).get("name", "")])
				shown["interact"] = true
		elif me["life"] == "down":
			info["center"] = Txt.t("hud.down", [int(ceil(me["down_left"]))])
			if me["helper"] != 0:
				info["center"] = Txt.t("hud.helped")
				info["progress"] = me["revive_prog"] / Cfg.REVIVE_TIME
		else:
			info["center"] = Txt.t("hud.dead", [peers.get(spectate_target, {}).get("name", "")])
			shown["spec_prev"] = true
			shown["spec_next"] = true
		# Panah untuk maksimal tiga musuh terakhir.
		if phase == "WAVE" and view["remaining"] <= 3:
			for eid in enemies:
				var to: Vector3 = enemies[eid].global_position - p.global_position
				info["arrows"].append(atan2(to.x, -to.z))
				if info["arrows"].size() >= 3:
					break
		elif phase == "PREPARE":
			for zone in arena.zones:
				if zone.active:
					var to: Vector3 = zone.center_world() - p.global_position
					info["arrows"].append(atan2(to.x, -to.z))

		if first_person():
			_threat_arrows(info["arrows"], p)

	if profile.data["settings"]["left_fire"] and shown.has("fire"):
		shown["fire_left"] = true
	touch.shown = shown
	return info


## First person: putar panah ke arah kamera, lalu tambah zombie dekat yang berada di luar layar.
func _threat_arrows(arrows: Array, p) -> void:
	for i in arrows.size():
		arrows[i] += p.yaw
	var near: Array = []
	for eid in enemies:
		var to: Vector3 = enemies[eid].global_position - p.global_position
		var d := Vector2(to.x, to.z).length()
		if d < 7.0:
			var angle := wrapf(atan2(to.x, -to.z) + p.yaw, -PI, PI)
			if absf(angle) > 0.75:
				near.append([d, angle])
	near.sort_custom(func(a, b): return a[0] < b[0])
	for row in near:
		if arrows.size() >= 4:
			break
		if not arrows.any(func(a: float): return absf(angle_difference(a, row[1])) < 0.5):
			arrows.append(row[1])


func _menu_data() -> Dictionary:
	var phase: String = view.get("phase", "")
	var lan: bool = mode != "solo" or connecting
	var best_record: Dictionary = profile.data["best_solo"]
	var d := {"lan": lan, "rows": [], "name": str(profile.data["settings"]["player_name"]),
		"record": Txt.t("lobby.record_time", [best_record["completed"], format_time(best_record["active_ms"] / 1000.0)]) if best_record["completed"] > 0 else Txt.t("lobby.record_none"),
		"primary": Txt.t("lobby.ready"), "action": "ready", "style": "go", "enabled": true,
		"error": Txt.say(net_error), "retry": not net_error.is_empty() and last_ip != "" and mode == "solo" and not connecting,
		"cancel_connect": connecting, "leave": mode != "solo",
		"session": Txt.t("lobby.offline" if not lan else ("lobby.connecting" if connecting else ("lobby.session_host" if mode == "host" else "lobby.session_joined")))}
	if connecting or view.is_empty():
		d.merge({"title": Txt.t("lobby.lan_title"), "status": Txt.t("lan.connecting", [last_ip, last_port]) if connecting else Txt.t("lobby.loading"),
			"primary": Txt.t("lobby.connecting" if connecting else "loading"), "enabled": false}, true)
		d["cancel_connect"] = connecting
		return d
	var peers: Dictionary = view["peers"]
	var members: Dictionary = view["players"]
	var team: Array = []
	var order: Array = peers.keys()
	order.sort()
	for id in order:
		team.append({"id": id, "name": peers[id]["name"], "ok": members.has(id) if phase in ARENA_PHASES else peers[id]["ready"], "me": id == my_id,
			"weapon": peers[id].get("loadout", "classic_pistol")})
	d["team"] = team
	var running: bool = phase in ARENA_PHASES
	var am_ready: bool = peers.get(my_id, {}).get("ready", false)
	var count := 0
	var ids: Array = peers.keys()
	ids.sort()
	for id in ids:
		if peers[id]["ready"]:
			count += 1
	if not lan:
		d["title"] = Txt.t("lobby.solo_title")
		d["status"] = Txt.t("lobby.solo_status")
		d["info"] = Txt.t("lobby.solo_info")
	else:
		d["title"] = Txt.t("lobby.team")
		d["count"] = "%d / %d" % [peers.size(), Cfg.MAX_PLAYERS]
		d["status"] = Txt.t("lobby.running", [members.size(), peers.size() - members.size()]) if running else Txt.t("lobby.ready_count", [count])
		for id in ids:
			var ok: bool = members.has(id) if running else peers[id]["ready"]
			var state := "ready" if ok else "waiting"
			if running:
				state = "playing" if ok else ("watching" if id == my_id and watching else "lobby")
			var tags := PackedStringArray()
			if id == 1:
				tags.append(Txt.t("lobby.tag_host"))
			if id == my_id:
				tags.append(Txt.t("lobby.tag_me"))
			d["rows"].append({"id": id, "name": peers[id]["name"], "tag": " • ".join(tags), "state": Txt.t("lobby.state_" + state), "ok": ok})
		if mode == "host":
			var ip := _local_ip()
			d["info"] = Txt.t("lobby.host_ip", [ip, last_port]) if ip != "" else Txt.t("lan.no_ip")
	if phase in ["LOBBY", "COUNTDOWN"]:
		if phase == "COUNTDOWN":
			d["countdown"] = Txt.t("lobby.starts", [format_time(ceil(view["time_left"]))])
		if _ready_pending != -1:
			d["primary"] = Txt.t("lobby.updating")
			d["enabled"] = false
		elif am_ready:
			d["primary"] = Txt.t("lobby.unready")
			d["style"] = "cancel"
		return d
	var stage := Txt.t("lobby.stage_prepare") if phase == "PREPARE" else (Txt.t("lobby.stage_wave", [view["wave"]]) if phase != "RESULTS" else Txt.t("lobby.stage_results"))
	d["countdown"] = Txt.t("lobby.busy", [stage])
	d["style"] = "cancel"
	if returned and members.has(my_id):
		d["primary"] = Txt.t("lobby.wait_end")
		d["enabled"] = false
	elif phase != "RESULTS" and not members.is_empty():
		d["primary"] = Txt.t("lobby.watch")
		d["action"] = "watch"
		d["style"] = "go"
	else:
		d["primary"] = Txt.t("lobby.wait_players")
		d["enabled"] = false
	return d


# --- Pengaturan ---------------------------------------------------------------

func apply_settings() -> void:
	var s: Dictionary = profile.data["settings"]
	if Txt.lang != s["language"]:
		Txt.set_language(s["language"])
		Txt.refresh(get_tree())
	audio.apply_volumes(s["master"], s["music"], s["effects"])
	fit_screen()
	touch_ui = DisplayServer.is_touchscreen_available() and OS.has_feature("mobile") or s["force_touch"]
	Input.emulate_touch_from_mouse = s["force_touch"] and not OS.has_feature("mobile")
	var t = hud.touch
	t.enabled = touch_ui
	t.visible = touch_ui
	t.layout = s["touch_layout"]
	t.opacity = minf(1.0, s["touch_opacity"] + (0.3 if s["high_contrast"] else 0.0))
	t.left_handed = s["left_handed"]
	t.queue_redraw()
	hud.reticle.reduce_flashes = s["reduce_flashes"]
	hud.lobby.reduce_motion = s["reduce_flashes"]
	SeaWeapons.set_still(s["reduce_flashes"])
	if get_tree().current_scene == self:
		Engine.max_fps = 60
	arena.set_detail(s["preset"] == "hemat")
	fx.low = s["preset"] == "hemat"
	hud.lobby.stage.set_quality(s["preset"])
	environment.glow_enabled = s["preset"] == "tinggi"
	render.configure((LINES_PHONE if OS.has_feature("mobile") else LINES)[s["preset"]], not fx.low, s["preset"] == "tinggi", not fx.low)
	fx.reduce_flashes = s["reduce_flashes"]
	hud.update_safe_area()


## Ukuran UI mengikuti layar; dipanggil lagi saat jendela atau layar lipat berubah ukuran.
func fit_screen() -> void:
	if get_tree().current_scene != self and Fit.fake_dpi <= 0.0:
		return
	var window := get_window()
	var want: float = Fit.factor(Vector2(window.size), profile.data["settings"]["ui_scale"])
	if not is_equal_approx(window.content_scale_factor, want):
		window.content_scale_factor = want


func save_settings() -> void:
	profile.save()
	if sim != null and sim.peers.has(my_id):
		sim.peers[my_id]["name"] = profile.data["settings"]["player_name"]


func reset_settings() -> void:
	var language: String = profile.data["settings"]["language"]
	var loadout: String = profile.data["settings"]["loadout"]
	var arsenal: Dictionary = profile.data["settings"]["arsenal"]
	profile.data["settings"] = ProfileStore.defaults()["settings"]
	profile.data["settings"]["language"] = language
	profile.data["settings"]["loadout"] = loadout
	profile.data["settings"]["arsenal"] = arsenal
	apply_settings()
	hud.open("settings")


## Ganti bahasa seketika dan simpan pilihannya.
func set_language(value: String) -> void:
	profile.data["settings"]["language"] = value if Txt.LANGS.has(value) else "id"
	apply_settings()
	profile.save()
	if hud.modal_name == "settings":
		hud.open("settings")


func begin_layout_edit() -> void:
	profile.data["settings"]["force_touch"] = true if not OS.has_feature("mobile") else profile.data["settings"]["force_touch"]
	apply_settings()
	hud.begin_edit()
	_layout_editing = true
	hud.touch.editing = true
	hud.touch.blocked = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func end_layout_edit(reset: bool) -> void:
	if reset:
		profile.data["settings"]["touch_layout"] = {}
		apply_settings()
	_layout_editing = false
	hud.touch.editing = false
	hud.touch.release_all()
	hud.end_edit()
	profile.save()
