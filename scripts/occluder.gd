extends MeshInstance3D
## Bangunan tinggi: menjadi tembus pandang saat ada yang bersembunyi di belakangnya
## (dilihat dari kamera atas), agar penglihatan pemain tidak terhalang.

var area := Rect2()        # x,z lokal arena yang tertutup bangunan
var _faded := false


func setup(footprint: Rect2, height: float) -> void:
	var reach := height / tan(deg_to_rad(TopDown.PITCH)) + 0.8
	area = Rect2(footprint.position.x - 0.6, footprint.position.y - reach, footprint.size.x + 1.2, reach + footprint.size.y * 0.15)


func set_faded(value: bool) -> void:
	if value == _faded or mesh == null:
		return
	_faded = value
	for i in mesh.get_surface_count():
		if not value:
			set_surface_override_material(i, null)
			continue
		var clear := mesh.surface_get_material(i).duplicate() as StandardMaterial3D
		clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		clear.albedo_color.a = 0.28
		set_surface_override_material(i, clear)
