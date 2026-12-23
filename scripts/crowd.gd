extends Node3D
## Menggambar semua iblis: satu MultiMesh per jenis, jadi satu perintah gambar
## untuk puluhan iblis. Gerak anggota badan dihitung di shaders/crowd.gdshader.

const Demons := preload("res://scripts/demon_models.gd")
const CAPACITY := 80
const EMBER := {"walker": Color("ff5a1a"), "runner": Color("ff6a10"), "armored": Color("ff3a10"), "crusher": Color("ff2050")}

var warm := 0        # sisa frame untuk menggambar semua jenis di bawah tanah (menyiapkan shader)
var _multi := {}


func _ready() -> void:
	for kind in Cfg.ENEMIES:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = mesh_of(kind)
		mm.instance_count = CAPACITY
		mm.visible_instance_count = 0
		for i in CAPACITY:
			mm.set_instance_color(i, Color.WHITE)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(140, -4, -45), Vector3(80, 12, 90))
		add_child(node)
		_multi[kind] = mm


## demons: daftar node enemy.gd, termasuk yang sedang mati.
func draw(demons: Array) -> void:
	var used := {}
	for kind in _multi:
		used[kind] = 0
	for e in demons:
		if not is_instance_valid(e) or not e.is_inside_tree():
			continue
		var i: int = used[e.type]
		if i >= CAPACITY:
			continue
		var mm: MultiMesh = _multi[e.type]
		mm.set_instance_transform(i, e.global_transform.scaled_local(Vector3.ONE * e.size))
		mm.set_instance_custom_data(i, e.pose)
		used[e.type] = i + 1
	warm = maxi(0, warm - 1)
	for kind in _multi:
		if warm > 0 and used[kind] == 0:
			_multi[kind].set_instance_transform(0, Transform3D(Basis(), Vector3(180, -3, 10)))
			used[kind] = 1
		_multi[kind].visible_instance_count = used[kind]


static var _meshes := {}


## Satukan bagian-bagian iblis; sendi dan nomor bagian disimpan di CUSTOM0.
static func mesh_of(kind: String) -> ArrayMesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var look: Dictionary = preload("res://scripts/enemy.gd").LOOK[kind]
	var w: float = look["width"]
	var parts: Dictionary = Demons.parts(kind)
	var plan: Array = []
	if kind == "runner":
		plan = [["upper", Vector3(0, 0.72, 0), 0], ["leg", Vector3(-0.16, 0.66, 0.3), 1], ["leg", Vector3(0.16, 0.66, 0.3), 2],
			["arm", Vector3(-0.19, 0.68, -0.26), 3], ["arm", Vector3(0.19, 0.68, -0.26), 4]]
	else:
		var hip := Vector3(w * 0.28, 0.8, 0)
		var shoulder := Vector3(w * 0.5 + 0.09, 1.4, 0)
		plan = [["upper", Vector3(0, 0.8, 0), 0], ["leg", hip * Vector3(-1, 1, 1), 1], ["leg", hip, 2],
			["arm_l" if parts.has("arm_l") else "arm", shoulder * Vector3(-1, 1, 1), 3], ["arm", shoulder, 4]]
		if parts.has("wing_l"):
			plan.append(["wing_l", Vector3(-0.1, 1.3, 0.17), 5])
			plan.append(["wing_r", Vector3(0.1, 1.3, 0.17), 6])
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var joint := PackedFloat32Array()
	var index := PackedInt32Array()
	for item in plan:
		var mesh: ArrayMesh = parts[item[0]]
		var pivot: Vector3 = item[1]
		for s in mesh.get_surface_count():
			var m := mesh.surface_get_material(s) as StandardMaterial3D
			var glow := m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
			var arrays := mesh.surface_get_arrays(s)
			var base := v.size()
			v.append_array(arrays[Mesh.ARRAY_VERTEX])
			n.append_array(arrays[Mesh.ARRAY_NORMAL])
			for col in arrays[Mesh.ARRAY_COLOR]:
				c.append(Color(col.r, col.g, col.b, 0.0 if glow else 1.0))
				uv.append(Vector2(0.55 if kind == "armored" else 0.38, 0))
				joint.append_array([pivot.x, pivot.y, pivot.z, float(item[2])])
			for i in arrays[Mesh.ARRAY_INDEX]:
				index.append(base + i)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_COLOR] = c
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_CUSTOM0] = joint
	out[Mesh.ARRAY_INDEX] = index
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mat := Look.crowd()
	mat.set_shader_parameter("hound", 1.0 if kind == "runner" else 0.0)
	mat.set_shader_parameter("lean", 0.0 if kind == "runner" else float(look["lean"]))
	mat.set_shader_parameter("ember", EMBER[kind])
	result.surface_set_material(0, mat)
	result = Look.lean(result, 0.085)
	_meshes[kind] = result
	return result
