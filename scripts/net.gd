extends Node
## ENet LAN. Host berwenang penuh; client hanya mengirim permintaan.

const JOIN_TIMEOUT := 10.0

var game
var accepted := {}           # peer yang sudah lolos pemeriksaan versi
var connected := false
var _joining := 0.0
var _input_seq := 0


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func(): game.go_solo("Gagal terhubung ke host", true))
	multiplayer.server_disconnected.connect(func(): game.go_solo("Host keluar. Kembali ke lobby lokal.", true))


func host(port: int) -> String:
	close()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, Cfg.MAX_PLAYERS - 1)
	if err != OK:
		return "Tidak bisa membuka port %d (%s)" % [port, error_string(err)]
	multiplayer.multiplayer_peer = peer
	connected = true
	return ""


func join(ip: String, port: int) -> String:
	close()
	if not ip.is_valid_ip_address() and ip != "localhost":
		return "Alamat IP tidak valid"
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, port)
	if err != OK:
		return "Tidak bisa menghubungi (%s). Periksa izin jaringan." % error_string(err)
	multiplayer.multiplayer_peer = peer
	_joining = JOIN_TIMEOUT
	return ""


func close() -> void:
	_joining = 0.0
	connected = false
	accepted.clear()
	var peer := multiplayer.multiplayer_peer
	if peer is ENetMultiplayerPeer:
		peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func _process(delta: float) -> void:
	if _joining > 0.0:
		_joining -= delta
		if _joining <= 0.0:
			game.go_solo("Waktu habis saat menghubungkan", true)


func _on_peer_connected(_id: int) -> void:
	pass


func _on_peer_disconnected(id: int) -> void:
	if accepted.erase(id):
		game.on_peer_left(id)


func _on_connected() -> void:
	hello.rpc_id(1, Cfg.PROTOCOL, Cfg.BUILD, str(game.profile.data["settings"]["player_name"]))


@rpc("any_peer", "reliable")
func hello(protocol: int, build: String, player_name: String) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	var reason := ""
	if protocol != Cfg.PROTOCOL or build != Cfg.BUILD:
		reason = "Versi berbeda (host %s)" % Cfg.BUILD
	elif accepted.size() >= Cfg.MAX_PLAYERS - 1:
		reason = "Sesi penuh"
	if reason != "":
		reject.rpc_id(id, reason)
		return
	accepted[id] = true
	welcome.rpc_id(id)
	game.on_peer_joined(id, player_name.strip_edges().left(16))


@rpc("authority", "reliable")
func welcome() -> void:
	_joining = 0.0
	connected = true
	game.on_joined()


@rpc("authority", "reliable")
func reject(reason: String) -> void:
	game.go_solo.call_deferred(reason, true)


@rpc("any_peer", "reliable")
func request(kind: String, data: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and accepted.has(id):
		game.handle_request(id, kind, data)


@rpc("any_peer", "unreliable_ordered", "call_remote", 1)
func move_input(seq: int, move: Vector2, yaw: float, pitch: float, sprint: bool, ads: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and accepted.has(id):
		game.handle_input(id, seq, move, yaw, pitch, sprint, ads)


func send_input(move: Vector2, yaw: float, pitch: float, sprint: bool, ads: bool) -> void:
	_input_seq += 1
	move_input.rpc_id(1, _input_seq, move, yaw, pitch, sprint, ads)


@rpc("authority", "reliable")
func state(data: Dictionary) -> void:
	game.apply_state(data)


@rpc("authority", "unreliable_ordered", "call_remote", 2)
func snapshot(phase_seq: int, player_data: PackedFloat64Array, enemy_data: PackedFloat32Array) -> void:
	game.apply_snapshot(phase_seq, player_data, enemy_data)


@rpc("authority", "reliable")
func fx(kind: String, data: Dictionary) -> void:
	game.show_fx(kind, data)


## Efek tembakan boleh hilang, jadi tidak perlu dikirim ulang.
@rpc("authority", "unreliable", "call_remote", 3)
func shot(data: Dictionary) -> void:
	game.show_shot(data)
