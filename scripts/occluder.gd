extends MeshInstance3D
## Bangunan tinggi: menjadi tembus pandang saat ada yang bersembunyi di belakangnya
## (dilihat dari kamera atas), agar penglihatan pemain tidak terhalang.

var area := Rect2()        # x,z lokal arena yang tertutup bangunan
var _faded := false

var _solid: Array = []


func _ready() -> void:
	Look.dress(self)
	for i in mesh.get_surface_count():
		_solid.append(get_surface_override_material(i))


## Salinan kecil versi transparan, digambar sekali supaya shader-nya siap.
func warm_up_copy() -> MeshInstance3D:
	var copy := MeshInstance3D.new()
	copy.mesh = mesh
	for i in mesh.get_surface_count():
		copy.set_surface_override_material(i, Look.ghost(get_active_material(i)))
	copy.scale = Vector3.ONE * 0.05
	return copy


func setup(footprint: Rect2, height: float) -> void:
	var reach := height / tan(deg_to_rad(TopDown.PITCH)) + 0.8
	area = Rect2(footprint.position.x - 0.6, footprint.position.y - reach, footprint.size.x + 1.2, reach + footprint.size.y * 0.15)


func set_faded(value: bool) -> void:
	if value == _faded or _solid.is_empty():
		return
	_faded = value
	for i in mesh.get_surface_count():
		set_surface_override_material(i, Look.ghost(_solid[i] if _solid[i] else mesh.surface_get_material(i)) if value else _solid[i])
