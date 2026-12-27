extends Node3D
## Kelompok kubur tempat zombie bangkit. Tiap kubur terbuka ada di lapangan yang bisa dilalui;
## cahaya hijau di tanah menandai kelompok yang sudah aktif, kedip merah menandai yang segera aktif.

var zone_id := ""
var unlock_wave := 1
var active := false
var warning := false
var spots: Array[Vector3] = []     # koordinat lokal arena: titik tengah tiap kubur

var idle_tone := Color(0.25, 1.0, 0.35)    # warna kubur aktif; peta Neraka memakai jingga
var warn_tone := Color(0.9, 0.15, 0.1)

var _glow: StandardMaterial3D
var _lamps: MeshInstance3D
var _time := 0.0


func setup(id: String, wave: int, at: Array) -> void:
	zone_id = id
	name = "Zone_" + id
	unlock_wave = wave
	for p in at:
		spots.append(Vector3(p[0], 0, p[1]))


func _ready() -> void:
	# Satu bidang pendar untuk semua kubur di kelompok ini: satu perintah gambar.
	_glow = StandardMaterial3D.new()
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow.albedo_texture = Look.halo()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in spots:
		var c := [Vector3(-1.2, 0.075, -1.7), Vector3(1.2, 0.075, -1.7), Vector3(1.2, 0.075, 1.7), Vector3(-1.2, 0.075, 1.7)]
		var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_uv(uv[i])
			st.set_normal(Vector3.UP)
			st.add_vertex(p + c[i])
	var mesh := st.commit()
	mesh.surface_set_material(0, _glow)
	_lamps = MeshInstance3D.new()
	_lamps.mesh = mesh
	_lamps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamps.set_meta("no_bake", true)
	add_child(_lamps)
	set_active(unlock_wave <= 1)


func set_active(value: bool) -> void:
	active = value


func spot_world(index: int) -> Vector3:
	return global_transform * spots[index % spots.size()]


## Titik tengah kelompok, untuk panah penunjuk arah.
func center_world() -> Vector3:
	var sum := Vector3.ZERO
	for p in spots:
		sum += p
	return global_transform * (sum / maxf(1.0, spots.size()))


func _process(delta: float) -> void:
	_time += delta
	var blink := warning and fmod(_time, 0.5) < 0.25
	_lamps.visible = blink or active
	_glow.albedo_color = Color(warn_tone, 0.75) if blink else Color(idle_tone, 0.2 + 0.08 * sin(_time * 2.2))
