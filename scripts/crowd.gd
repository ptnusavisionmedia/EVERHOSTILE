extends Node3D
## Menggambar semua zombie: dua MultiMesh per jenis (dekat dan jauh), jadi paling banyak
## delapan perintah gambar untuk puluhan zombie, garis tintanya sudah termasuk. Gerak anggota badan dihitung di shaders/crowd.gdshader.

const Models := preload("res://scripts/zombie_models.gd")
const CAPACITY := 80
## Batas penyederhanaan dalam meter untuk yang dekat lalu yang jauh. Garis tinta memakai
## segitiga yang sama dengan badannya, jadi tidak pernah menembus ke depan.
const LEAN := [0.034, 0.105]
const NEAR := 5.5             # meter dari kamera; lewat dari ini memakai versi ringkas
const NEAR_PHONE := 3.6
const ROOM := 1.15            # first person: jarak gambar terdekat, ditambah lebar badannya
const INK := 10.0             # nomor bagian ditambah ini = selubung garis tinta

const LEVEL := ["", "_far"]

var warm := 0        # sisa frame untuk menggambar semua jenis di bawah tanah (menyiapkan shader)
var _multi := {}


func _ready() -> void:
	for id in Cfg.ENEMIES.size() * 2:
		var kind: String = Cfg.ENEMIES.keys()[id / 2]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = mesh_of(kind, id % 2)
		mm.instance_count = CAPACITY
		mm.visible_instance_count = 0
		for i in CAPACITY:
			mm.set_instance_color(i, Color.WHITE)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(140, -4, -45), Vector3(80, 12, 90))
		add_child(node)
		_multi[kind + LEVEL[id % 2]] = mm


## zombies: daftar node enemy.gd, termasuk yang sedang mati.
## first_person: zombie yang menempel digambar sedikit lebih jauh, searah pandangan, supaya
## mukanya tidak menutup layar. Letak sebenarnya dan kotak kenanya tidak berubah.
func draw(zombies: Array, first_person := false) -> void:
	var used := {}
	for kind in _multi:
		used[kind] = 0
	var camera := get_viewport().get_camera_3d()
	var eye := camera.global_position if camera != null else Vector3.INF
	var near := NEAR_PHONE * NEAR_PHONE if OS.has_feature("mobile") else NEAR * NEAR
	for e in zombies:
		if not is_instance_valid(e) or not e.is_inside_tree():
			continue
		var key: String = e.type if e.global_position.distance_squared_to(eye) < near else e.type + "_far"
		var i: int = used[key]
		if i >= CAPACITY:
			continue
		var mm: MultiMesh = _multi[key]
		var at: Transform3D = e.global_transform.scaled_local(Vector3.ONE * e.size)
		if first_person:
			at.origin += _step_back(Vector2(at.origin.x - eye.x, at.origin.z - eye.z), Cfg.ENEMIES[e.type]["radius"])
		mm.set_instance_transform(i, at)
		mm.set_instance_custom_data(i, e.pose)
		used[key] = i + 1
	warm = maxi(0, warm - 1)
	for kind in _multi:
		if warm > 0 and used[kind] == 0:
			_multi[kind].set_instance_transform(0, Transform3D(Basis(), Vector3(180, -3, 10)))
			used[kind] = 1
		_multi[kind].visible_instance_count = used[kind]


static func _step_back(off: Vector2, radius: float) -> Vector3:
	var room := ROOM + radius * 1.4
	var far := off.length()
	if far >= room or far < 0.001:
		return Vector3.ZERO
	var out := off / far * (room - far) * 0.8
	return Vector3(out.x, 0, out.y)


static var _meshes := {}


## Satukan bagian-bagian zombie; sendi dan nomor bagian disimpan di CUSTOM0.
static func mesh_of(kind: String, level := 0) -> ArrayMesh:
	var id: String = kind + LEVEL[level]
	if _meshes.has(id):
		return _meshes[id]
	var look: Dictionary = preload("res://scripts/enemy.gd").LOOK[kind]
	var w: float = look["width"]
	var parts: Dictionary = Models.parts(kind)
	var plan: Array
	var hip := Vector3(w * 0.28, 0.8, 0)
	var shoulder := Vector3(w * 0.5 + 0.09, 1.4, 0)
	plan = [["upper", Vector3(0, 0.8, 0), 0], ["leg", hip * Vector3(-1, 1, 1), 1], ["leg", hip, 2],
		["arm_l" if parts.has("arm_l") else "arm", shoulder * Vector3(-1, 1, 1), 3], ["arm", shoulder, 4]]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var joint := PackedFloat32Array()
	var index := PackedInt32Array()
	for item in plan:
		var mesh := Look.lean(parts[item[0]], LEAN[level])
		var pivot: Vector3 = item[1]
		for s in mesh.get_surface_count():
			var m := mesh.surface_get_material(s) as StandardMaterial3D
			var glow := m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
			var arrays := mesh.surface_get_arrays(s)
			var base := v.size()
			v.append_array(arrays[Mesh.ARRAY_VERTEX])
			n.append_array(arrays[Mesh.ARRAY_NORMAL])
			for k in arrays[Mesh.ARRAY_VERTEX].size():
				var col: Color = arrays[Mesh.ARRAY_COLOR][k] if arrays[Mesh.ARRAY_COLOR] != null else m.albedo_color
				c.append(Color(col.r, col.g, col.b, 0.0 if glow else 1.0))
				joint.append_array([pivot.x, pivot.y, pivot.z, float(item[2])])
			for i in arrays[Mesh.ARRAY_INDEX]:
				index.append(base + i)
			if glow:
				continue
			# Selubung tinta: salinan terbalik yang dilebarkan di shader.
			base = v.size()
			v.append_array(arrays[Mesh.ARRAY_VERTEX])
			n.append_array(arrays[Mesh.ARRAY_NORMAL])
			for k in arrays[Mesh.ARRAY_VERTEX].size():
				c.append(Color.WHITE)
				joint.append_array([pivot.x, pivot.y, pivot.z, float(item[2]) + INK])
			var list := Look.hull_index(arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_INDEX], 0.10, 0.0)
			for i in range(0, list.size(), 3):
				index.append_array(PackedInt32Array([base + list[i], base + list[i + 2], base + list[i + 1]]))
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_COLOR] = c
	out[Mesh.ARRAY_CUSTOM0] = joint
	out[Mesh.ARRAY_INDEX] = index
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mat := Look.crowd()
	mat.set_shader_parameter("lean", float(look["lean"]))
	result.surface_set_material(0, mat)
	print_verbose("zombie %s: %d segitiga" % [id, index.size() / 3])
	_meshes[id] = result
	return result
