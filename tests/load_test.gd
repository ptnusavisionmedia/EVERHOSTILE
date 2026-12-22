extends SceneTree
## Beban simulasi: 8 peserta, wave 30, 48 NPC (satu proses, tanpa jaringan).
## godot --headless --path . -s tests/load_test.gd

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var game = load("res://scenes/Main.tscn").instantiate()
	game.profile.path = "user://load_profile.json"
	root.add_child(game)
	await create_timer(0.5).timeout
	for id in range(2, 9):
		game.on_peer_joined(id, "Bot%d" % id)
	for id in range(1, 9):
		game.sim.set_ready(id, true)
	while game.sim.phase != "PREPARE":
		await physics_frame
	game.sim.god_mode = true
	await physics_frame
	game.sim.start_wave(30)
	var end := Time.get_ticks_msec() + 60000
	while game.enemies.size() < 48 and Time.get_ticks_msec() < end:
		await physics_frame
	var samples: Array = []
	for i in 1200:
		await physics_frame
		samples.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	samples.sort()
	print("NPC hidup %d, total musuh %d, physics p50 %.2f ms, p95 %.2f ms, memori %.0f MB" % [game.enemies.size(), game.sim.remaining(),
		samples[600], samples[1140], Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	DirAccess.remove_absolute("user://load_profile.json")
	quit(0 if game.enemies.size() == 48 else 1)
