extends Node3D
## Menggambar semua zombie: dua MultiMesh per rupa (dekat dan jauh), jadi paling banyak
## delapan belas perintah gambar untuk puluhan zombie, garis tintanya sudah termasuk. Modelnya dari
## tools/blender/zombies.py; gerak anggota badan dihitung di shaders/crowd.gdshader.

## Rupa tiap jenis; dipilih dari nomor zombie, jadi sama di semua pemain.
const VARIANTS := {
	"walker": ["walker", "walker_nurse", "walker_farmer", "walker_chef"],
	"runner": ["runner", "runner_athlete"],
	"armored": ["armored", "armored_police"],
	"crusher": ["crusher"],
}
## Rupa di peta Neraka (tools/blender/demons.py); jenis dan perilakunya sama.
const DEMONS := {
	"walker": ["imp", "cultist"],
	"runner": ["stalker"],
	"armored": ["hellguard"],
	"crusher": ["archdemon"],
}
const CAPACITY := 80
const NEAR := 5.5             # meter dari kamera; lewat dari ini memakai versi ringkas
const NEAR_PHONE := 3.6
const ROOM := 1.15            # first person: jarak gambar terdekat, ditambah lebar badannya

const LEVEL := ["", "_far"]

var warm := 0        # sisa frame untuk menggambar semua jenis di bawah tanah (menyiapkan shader)
var hell := false    # peta Neraka: gambar iblis, bukan zombie
var _multi := {}


func _ready() -> void:
	for variant in _all():
		for level in 2:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true            # tanpa ini warna titik terbaca hitam di Compatibility
			mm.use_custom_data = true
			mm.mesh = mesh_of(variant, level)
			mm.instance_count = CAPACITY
			mm.visible_instance_count = 0
			for i in CAPACITY:
				mm.set_instance_color(i, Color.WHITE)
			var node := MultiMeshInstance3D.new()
			node.multimesh = mm
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.custom_aabb = AABB(Vector3(140, -4, -45), Vector3(80, 12, 90))
			add_child(node)
			_multi[variant + LEVEL[level]] = mm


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
	# Yang di luar pandangan tidak dikirim ke GPU sama sekali.
	var walls: Array = camera.get_frustum() if camera != null else []
	for e in zombies:
		if not is_instance_valid(e) or not e.is_inside_tree():
			continue
		var middle: Vector3 = e.global_position + Vector3(0, 1.2, 0)
		if walls.any(func(wall: Plane): return wall.distance_to(middle) > 2.2):
			continue
		var looks: Array = (DEMONS if hell else VARIANTS)[e.type]
		var key: String = looks[e.eid % looks.size()]
		if e.global_position.distance_squared_to(eye) >= near:
			key += "_far"
		var i: int = used[key]
		if i >= CAPACITY:
			continue
		var mm: MultiMesh = _multi[key]
		# Tinggi dan gemuknya sedikit beragam; kotak kenanya tetap.
		var at: Transform3D = e.global_transform.scaled_local(Vector3.ONE * e.size * (1.0 + (e.eid * 37 % 9 - 4) * 0.014))
		at.origin.y -= e.sink()
		if first_person:
			at.origin += _step_back(Vector2(at.origin.x - eye.x, at.origin.z - eye.z), Cfg.ENEMIES[e.type]["radius"])
		mm.set_instance_transform(i, at)
		mm.set_instance_custom_data(i, e.pose)
		used[key] = i + 1
	warm = maxi(0, warm - 1)
	for kind in _multi:
		if warm > 0 and used[kind] == 0 and DEMONS.values().any(func(list: Array): return kind.trim_suffix("_far") in list) == hell:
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


static func _all() -> Array:
	var out: Array = []
	for set_of in [VARIANTS, DEMONS]:
		for kind in set_of:
			out.append_array(set_of[kind])
	return out


## Jenis musuh (walker, runner, ...) dari nama rupa.
static func _type_of(variant: String) -> String:
	for set_of in [VARIANTS, DEMONS]:
		for kind in set_of:
			if variant in set_of[kind]:
				return kind
	return "walker"


static var _meshes := {}


static func mesh_of(variant: String, level := 0) -> ArrayMesh:
	var id: String = variant + LEVEL[level]
	if _meshes.has(id):
		return _meshes[id]
	var mesh: ArrayMesh = load("res://assets/zombies/%s.res" % id)
	var mat := Look.crowd()
	var look: Dictionary = preload("res://scripts/enemy.gd").LOOK[_type_of(variant)]
	mat.set_shader_parameter("lean", float(look["lean"]))
	mesh.surface_set_material(0, mat)
	_meshes[id] = mesh
	return mesh
