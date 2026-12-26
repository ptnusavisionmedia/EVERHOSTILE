class_name TopDown
extends RefCounted
## Tampilan dari atas: kamera miring dan geometri tinggi dipotong rendah.
## Collider tidak diubah, jadi peluru dan zombie tetap terhalang seperti semula.

const PITCH := 62.0          # derajat dari horizontal
const FOV := 38.0
const CUT := 1.5             # tinggi visual maksimum bangunan
const LONG := 5.0            # benda panjang di atas potongan disembunyikan


static func cutaway(root: Node3D) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		_cut_mesh(node)
	for node in root.find_children("*", "Label3D", true, false):
		var l := node as Label3D
		if l.global_position.y > 0.5:
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.global_position.y = minf(l.global_position.y, CUT + 0.6)
			l.pixel_size *= 0.65


static func _cut_mesh(node: MeshInstance3D) -> void:
	var box: AABB = node.global_transform * node.get_aabb()
	var bottom := box.position.y
	var top := box.end.y
	if top <= CUT + 0.05:
		return
	if bottom >= CUT:
		if maxf(box.size.x, box.size.z) > LONG or bottom > 6.0:
			node.visible = false
		else:
			node.global_position.y -= top - CUT - 0.02
		return
	var height := CUT - bottom
	if node.mesh is BoxMesh and node.global_basis.y.is_equal_approx(Vector3.UP):
		var m := node.mesh.duplicate() as BoxMesh
		m.size.y = height
		node.mesh = m
	elif node.mesh is CylinderMesh and node.global_basis.y.is_equal_approx(Vector3.UP):
		var m := node.mesh.duplicate() as CylinderMesh
		m.height = height
		node.mesh = m
	else:
		return
	node.global_position.y -= (top - CUT) / 2.0


static func place_camera(cam: Camera3D, focus: Vector3, distance: float) -> void:
	var angle := deg_to_rad(PITCH)
	cam.fov = FOV
	cam.global_position = focus + Vector3(0, sin(angle), cos(angle)) * distance
	cam.rotation = Vector3(-angle, 0, 0)


## Arah hadap (yaw) dari vektor bidang XZ.
static func yaw_of(x: float, z: float) -> float:
	return atan2(-x, -z)
