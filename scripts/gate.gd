extends Node3D
## Modul gerbang. +Z lokal menghadap ke dalam arena, lorong memanjang ke -Z.

const Cemetery := preload("res://scripts/cemetery_kit.gd")
const DEPTH := 10.0
const HALF := 2.7
const MARKERS := [Vector3(-1.5, 0, -8.5), Vector3(0, 0, -8.5), Vector3(1.5, 0, -8.5)]
## Sekat: pusat x, z dan lebar.
const BAFFLES := [Vector3(-1.1, -3.5, 3.2), Vector3(1.1, -6.0, 3.2)]

var gate_id := ""
var unlock_wave := 1
var active := false
var warning := false

var _door: Node3D
var _lamp: MeshInstance3D
var _glow: StandardMaterial3D
var _bulb: MeshInstance3D
var _sound: AudioStreamPlayer3D
var _time := 0.0


func setup(id: String, wave: int) -> void:
	gate_id = id
	name = id
	unlock_wave = wave


func _ready() -> void:
	_solid(Vector3(HALF * 2 + 1.0, 0.4, DEPTH), Vector3(0, -0.2, -DEPTH / 2))
	var n := Node3D.new()
	Cemetery._box(n, Vector3(HALF * 2, 0.02, DEPTH), Vector3(0, 0.01, -DEPTH / 2), Cemetery.surface("soil"), Vector3.ZERO, 0.0)
	for x in [-HALF - 0.25, HALF + 0.25]:
		_solid(Vector3(0.5, 4.0, DEPTH), Vector3(x, 2.0, -DEPTH / 2))
		Cemetery._box(n, Vector3(0.5, 1.1, DEPTH), Vector3(x, 0.55, -DEPTH / 2), Cemetery.surface("brick"))
		Cemetery._box(n, Vector3(0.62, 0.14, DEPTH), Vector3(x, 1.17, -DEPTH / 2), Cemetery.surface("stone"))
		for i in 3:
			Cemetery.pillar(n, Vector3(x, 0, -i * 4.7), 1.5)
	_solid(Vector3(HALF * 2 + 1.0, 4.0, 0.5), Vector3(0, 2.0, -DEPTH - 0.25))
	Cemetery._box(n, Vector3(HALF * 2 + 1.0, 1.4, 0.5), Vector3(0, 0.7, -DEPTH - 0.25), Cemetery.surface("brick"))
	for b in BAFFLES:
		_solid(Vector3(b.z, 3.0, 0.3), Vector3(b.x, 1.5, b.y))
		Cemetery._box(n, Vector3(b.z, 1.15, 0.3), Vector3(b.x, 0.575, b.y), Cemetery.surface("stone_dark"))
		Cemetery._box(n, Vector3(b.z + 0.1, 0.1, 0.4), Vector3(b.x, 1.2, b.y), Cemetery.surface("stone"))
	# Tiang gapura dan lengkung besi.
	for x in [-HALF - 0.25, HALF + 0.25]:
		Cemetery.pillar(n, Vector3(x, 0, 0), 2.8)
	for i in 12:
		var a := PI - PI * i / 12.0
		var b := PI - PI * (i + 1) / 12.0
		for lift in [3.0, 3.35]:
			Cemetery.fence_bar(n, Vector3(cos(a) * HALF, lift + sin(a) * 0.9, 0), Vector3(cos(b) * HALF, lift + sin(b) * 0.9, 0), 0.08)
		Cemetery.fence_bar(n, Vector3(cos(a) * HALF, 3.0 + sin(a) * 0.9, 0), Vector3(cos(a) * HALF, 3.35 + sin(a) * 0.9, 0), 0.04)
	Cemetery.cross(n, Vector3(0, 4.25, 0), 0.8, Cemetery.iron())
	var arch := MeshInstance3D.new()
	arch.mesh = Cemetery.finish(n)
	Look.dress(arch)
	add_child(arch)
	# Pembatas khusus: menahan pemain dan peluru, musuh bisa keluar.
	var shape := BoxShape3D.new()
	shape.size = Vector3(HALF * 2, 5.0, 0.2)
	Build.body(self, shape, Vector3(0, 2.5, 0), Build.GATEBLOCK)
	_door = Node3D.new()
	_door.name = "DoorVisual"
	add_child(_door)
	var bars := Node3D.new()
	Cemetery.fence(bars, Vector3(-HALF, 0, -0.1), Vector3(HALF, 0, -0.1), 0.05, 2.3)
	var door_mesh := MeshInstance3D.new()
	door_mesh.mesh = Cemetery.finish(bars)
	Look.dress(door_mesh)
	_door.add_child(door_mesh)
	Build.label(self, gate_id, Vector3(0, 4.3, 0.25), 0.7, Color("e5e7e8"))
	_bulb = Build.vbox(self, Vector3(0.5, 0.25, 0.25), Vector3(0, 3.9, 0.3), Color("d93636"), 2.0)
	# Cahaya merah di tanah: satu bidang pendar, jauh lebih murah dari lampu sungguhan.
	_glow = StandardMaterial3D.new()
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow.albedo_texture = Look.halo()
	var pool := PlaneMesh.new()
	pool.size = Vector2(9, 9)
	pool.material = _glow
	_lamp = MeshInstance3D.new()
	_lamp.mesh = pool
	_lamp.position = Vector3(0, 0.07, 1.2)
	_lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lamp)
	_sound = AudioStreamPlayer3D.new()
	_sound.name = "AudioStreamPlayer3D"
	_sound.bus = "Threats"
	_sound.max_distance = 60.0
	_sound.position = Vector3(0, 2, 0)
	add_child(_sound)
	for m in MARKERS:
		var marker := Marker3D.new()
		marker.position = m
		add_child(marker)
	set_active(unlock_wave <= 1)


func _solid(size: Vector3, pos: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	Build.body(self, shape, pos, Build.WORLD)


func set_active(value: bool) -> void:
	active = value
	_door.position.y = 3.0 if value else 0.0
	_door.visible = not value


func play(stream: AudioStream) -> void:
	_sound.stream = stream
	_sound.play()


func marker_world(index: int) -> Vector3:
	return global_transform * (MARKERS[index % 3] as Vector3)


func mouth_world() -> Vector3:
	return global_transform * Vector3(0, 0, 1.2)


func _process(delta: float) -> void:
	_time += delta
	var blink := warning and fmod(_time, 0.5) < 0.25
	_lamp.visible = blink or active
	_glow.albedo_color = Color(0.85, 0.12, 0.08, 0.8 if blink else 0.28)
	_bulb.visible = blink or active
