extends Node
## Suara sintetis orisinal yang dibuat saat start. Tanpa berkas eksternal.

const RATE := 22050
const BUSES := ["Music", "Effects", "Threats", "UI"]

var streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 7
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var limiter := AudioEffectHardLimiter.new()
	AudioServer.add_bus_effect(0, limiter)
	# nama: [durasi, frekuensi awal, frekuensi akhir, noise, volume]
	var defs := {
		"pistol": [0.16, 320, 60, 0.75, 0.7], "shotgun": [0.34, 160, 40, 0.85, 0.9], "rifle": [0.1, 260, 80, 0.75, 0.55],
		"minigun": [0.07, 200, 70, 0.8, 0.55],
		"knife": [0.14, 900, 300, 0.6, 0.35], "empty": [0.05, 1200, 900, 0.3, 0.3],
		"hit": [0.06, 700, 500, 0.2, 0.45], "head": [0.1, 1500, 900, 0.1, 0.5], "kill": [0.2, 500, 150, 0.1, 0.5],
		"hurt": [0.25, 180, 90, 0.4, 0.7], "groan": [0.7, 130, 80, 0.25, 0.4], "runner": [0.45, 500, 900, 0.3, 0.45],
		"slam": [0.6, 70, 30, 0.5, 0.9], "warn": [0.8, 90, 70, 0.1, 0.7], "siren": [1.2, 420, 780, 0.0, 0.45],
		"gate": [0.5, 200, 110, 0.5, 0.6], "wave": [0.6, 220, 440, 0.0, 0.45], "clear": [0.5, 440, 880, 0.0, 0.45],
		"buy": [0.18, 660, 1320, 0.0, 0.45], "deny": [0.2, 180, 140, 0.0, 0.45], "tick": [0.06, 900, 900, 0.0, 0.35],
		"down": [0.6, 400, 100, 0.1, 0.55], "revive": [0.5, 300, 900, 0.0, 0.45], "cash": [0.1, 1100, 1500, 0.0, 0.25],
		"step": [0.08, 100, 60, 0.8, 0.2],
	}
	for key in defs:
		var d: Array = defs[key]
		streams[key] = _synth(d[0], d[1], d[2], d[3], d[4])
	for i in 16:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	_music.stream = _drone()
	add_child(_music)
	_music.play()


func _wave_from(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav


func _synth(duration: float, from: float, to: float, noise: float, volume: float) -> AudioStreamWAV:
	var n := int(duration * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var low := 0.0
	for i in n:
		var t := float(i) / n
		phase += TAU * lerpf(from, to, t) / RATE
		low = lerpf(low, _rng.randf_range(-1, 1), 0.45)
		var tone := sin(phase) + 0.3 * sin(phase * 2.0)
		var env := minf(1.0, i / 60.0) * pow(1.0 - t, 1.6)
		out[i] = (tone * 0.75 * (1.0 - noise) + low * 1.6 * noise) * env * volume
	return _wave_from(out)


func _drone() -> AudioStreamWAV:
	var n := RATE * 8
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var pulse := 0.6 + 0.4 * sin(TAU * t * 0.25)
		out[i] = (sin(TAU * 55.0 * t) * 0.16 + sin(TAU * 82.5 * t) * 0.08 + sin(TAU * 110.0 * t) * 0.04) * pulse
	var wav := _wave_from(out)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = n
	return wav


func play(key: String, bus: String = "Effects", volume_db: float = 0.0, pitch_var: float = 0.06) -> void:
	if not streams.has(key):
		return
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = streams[key]
	p.bus = bus
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()


func apply_volumes(master: float, music: float, effects: float) -> void:
	_set_bus("Master", master)
	_set_bus("Music", music)
	_set_bus("Effects", effects)
	_set_bus("Threats", effects)
	_set_bus("UI", effects)


func _set_bus(bus: String, value: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(i, value <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.001, value)))


func set_paused(value: bool) -> void:
	_music.stream_paused = value
