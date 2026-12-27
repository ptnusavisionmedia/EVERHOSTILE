extends Node3D
## Token undead yang lepas dari zombie lalu terbang ke pemain yang membunuhnya.
## Hanya gambar: token sudah dicatat host saat zombie mati (match_sim.gd).

const MAX := 40
const HOP := 0.55              # detik melompat dari badan zombie
const FLIGHT := 0.5            # detik terbang ke pemain
const PIECES := 8              # token Raja Zombie dibagi menjadi beberapa keping

var game
var warm := 0
var pulse := 0.0               # 1 = token baru sampai; dibaca HUD

var _list: Array = []          # [asal, lompatan, umur, jumlah, putaran awal]
var _mm := MultiMesh.new()


func _ready() -> void:
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = load("res://assets/vfx/token.res")
	_mm.instance_count = MAX
	_mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = _mm
	node.material_override = SeaWeapons.arena_material()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(130, -5, -55), Vector3(100, 20, 110))
	add_child(node)


## Peta Neraka memakai koin iblis.
func set_demon(on: bool) -> void:
	_mm.mesh = load("res://assets/vfx/token_demon.res" if on else "res://assets/vfx/token.res")


func clear() -> void:
	_list.clear()
	pulse = 0.0


## Token yang belum sampai; HUD belum menghitungnya.
func flying() -> int:
	var sum := 0
	for one in _list:
		sum += one[3]
	return sum


func drop(at: Vector3, amount: int) -> void:
	var pieces := mini(mini(amount, PIECES), MAX - _list.size())
	for i in pieces:
		@warning_ignore("integer_division")
		var share := amount / pieces + int(i < amount % pieces)
		var a := randf() * TAU
		var wide := randf_range(0.3, 0.7) if pieces == 1 else randf_range(0.8, 1.9)
		_list.append([at + Vector3(0, 1.0, 0), Vector3(cos(a) * wide, 0, sin(a) * wide), -i * 0.05, share, randf() * TAU])
	if pieces > 0:
		game.audio.play_at("token_drop", at + Vector3(0, 1, 0), "Effects")


func _process(delta: float) -> void:
	pulse = maxf(0.0, pulse - delta * 3.5)
	var me = game.players.get(game.my_id)
	var used := 0
	var eye := get_viewport().get_camera_3d()
	for i in range(_list.size() - 1, -1, -1):
		var one: Array = _list[i]
		if not game.paused:
			one[2] += delta
		var age: float = one[2]
		if me == null or age >= HOP + FLIGHT:
			_list.remove_at(i)
			if me != null:
				pulse = 1.0
				game.audio.play("token", "UI")
			continue
		if age < 0.0 or eye == null:
			continue
		var hop := minf(age / HOP, 1.0)
		var at: Vector3 = one[0] + one[1] * hop + Vector3(0, sin(hop * PI) * 1.3 - 0.45 * hop, 0)
		var size := 1.7 * smoothstep(0.0, 0.2, hop)
		if age > HOP:
			var t := (age - HOP) / FLIGHT
			at = at.lerp(me.global_position + Vector3(0, 1.0, 0), t * t)
			size *= 1.0 - 0.5 * t
			if Engine.get_process_frames() % 2 == 0:
				game.fx.wisp(at, 0.24 * clampf(eye.global_position.distance_to(at) / 8.0, 0.1, 1.0))
		size *= clampf(eye.global_position.distance_to(at) / 6.0, 0.12, 1.0)
		_mm.set_instance_transform(used, Transform3D(Basis(Vector3.UP, one[4] + age * 9.0).scaled(Vector3.ONE * size), at))
		used += 1
	if warm > 0:
		warm -= 1
		_mm.set_instance_transform(used, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.1), game._focus + Vector3(0, -2.5, 0)))
		used = mini(used + 1, MAX)
	_mm.visible_instance_count = used
