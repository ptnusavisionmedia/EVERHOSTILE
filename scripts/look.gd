class_name Look
extends RefCounted
## Bahan bersama untuk peta dan karakter. Cahaya lentera dan bayangan bulan
## dibaca dari gambar yang sudah dipanggang, bukan dihitung tiap frame.

const LIGHT := "res://assets/arena_light.png"
const MASK := "res://assets/arena_mask.png"
const TEX := "res://assets/tex/%s.png"

## Meter per pengulangan tekstur.
const TILE := {"stone": 1.7, "stone_dark": 1.7, "brick": 1.7, "slate": 2.0, "bark": 1.1, "marble": 2.2, "soil": 3.3, "grass": 4.2, "cobble": 3.5,
	"planks": 1.5, "tiles": 1.7, "flag": 2.1}

## Peta: cahaya panggang dan palet malamnya. Id pertama = peta bawaan.
const MAPS := {
	"graveyard": {"light": LIGHT, "hell": 0.0,
		"warm_tone": Vector3(1.0, 0.50, 0.13), "night_tone": Vector3(0.135, 0.075, 0.290), "moon_tone": Vector3(0.46, 0.52, 0.38), "shade_tone": Vector3(0.50, 0.45, 0.70)},
	"hell": {"light": "res://assets/hell_light.png", "hell": 1.0,
		"warm_tone": Vector3(1.0, 0.40, 0.03), "night_tone": Vector3(0.170, 0.030, 0.035), "moon_tone": Vector3(0.55, 0.32, 0.22), "shade_tone": Vector3(0.66, 0.38, 0.42)},
}

static var _mats := {}
static var map := "graveyard"
static var _lit: Array[WeakRef] = []   # bahan arena yang ikut berganti saat peta diganti


## `lobby`: bahan ruang lobby tidak ikut berganti palet.
static func _shader(name: String, lobby := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % name)
	m.set_shader_parameter("detail_map", load(TEX % "detail"))
	if lobby:
		if ResourceLoader.exists(LIGHT):
			m.set_shader_parameter("arena_light", load(LIGHT))
	else:
		_paint(m)
		_lit.append(weakref(m))
	return m


static func _paint(m: ShaderMaterial) -> void:
	var setup: Dictionary = MAPS[map]
	if ResourceLoader.exists(setup["light"]):
		m.set_shader_parameter("arena_light", load(setup["light"]))
	for key in setup:
		if key != "light":
			m.set_shader_parameter(key, setup[key])


static func set_map(id: String) -> void:
	if map == id or not MAPS.has(id):
		return
	map = id
	_lit = _lit.filter(func(ref: WeakRef): return ref.get_ref() != null)
	for ref in _lit:
		_paint(ref.get_ref())
	# Salinan tembus pandang menyimpan palet lama.
	for key in _mats.keys():
		if (key as String).begins_with("ghost"):
			_mats.erase(key)


## Bahan prajurit: "soldier" di lobby, "soldier_arena", "soldier_view" untuk tangan first person.
static func soldier(name: String) -> ShaderMaterial:
	if not _mats.has(name):
		var m := _shader(name, name == "soldier")
		m.set_shader_parameter("camo_map", load(TEX % "camo"))
		# Tangan first person memakai garis tepi di shadernya sendiri; selubung menggandakan segitiganya.
		if name != "soldier_view":
			m.next_pass = _shader("soldier_ink")
		_mats[name] = m
	return _mats[name]


## Permukaan bertekstur. flat_uv: untuk bidang datar di lantai.
static func surface(kind: String, flat_uv := false) -> ShaderMaterial:
	var key := kind + str(flat_uv)
	if not _mats.has(key):
		var m := _shader("stone")
		m.set_shader_parameter("tex_c", load(TEX % kind))
		m.set_shader_parameter("tile", 1.0 / float(TILE[kind]))
		m.set_shader_parameter("flat_uv", 1.0 if flat_uv else 0.0)
		m.set_meta("unwrap", true)
		m.set_meta("kind", kind)
		_mats[key] = m
	return _mats[key]


## Bahan ruang lobby: cahaya lampu ruang itu sendiri. kind "" = warna vertex (metal: logam).
static func room(kind: String, setup: Dictionary, metal := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/room.gdshader")
	m.set_shader_parameter("detail_map", load(TEX % "detail"))
	if kind != "":
		m.set_shader_parameter("tex_c", load(TEX % kind))
		m.set_shader_parameter("tile", 1.0 / float(TILE[kind]))
	m.set_shader_parameter("plain", kind == "")
	m.set_shader_parameter("metal", 1.0 if metal else 0.0)
	for key in setup:
		m.set_shader_parameter(key, setup[key])
	return m


static func ground() -> ShaderMaterial:
	if not _mats.has("ground"):
		var m := _shader("ground")
		if ResourceLoader.exists(MASK):
			m.set_shader_parameter("arena_mask", load(MASK))
		for kind in ["grass", "soil", "cobble"]:
			m.set_shader_parameter(kind + "_c", load(TEX % kind))
		_mats["ground"] = m
	return _mats["ground"]


static func hell_ground() -> ShaderMaterial:
	if not _mats.has("hell_ground"):
		var m := _shader("hell_ground")
		m.set_shader_parameter("arena_mask", load("res://assets/hell_mask.png"))
		for kind in ["stone_dark", "soil", "cobble"]:
			m.set_shader_parameter(kind + "_c", load(TEX % kind))
		_mats["hell_ground"] = m
	return _mats["hell_ground"]


static func lava() -> ShaderMaterial:
	if not _mats.has("lava"):
		var m := _shader("lava")
		m.set_meta("glow", true)
		_mats["lava"] = m
	return _mats["lava"]


static func grass() -> ShaderMaterial:
	if not _mats.has("blades"):
		_mats["blades"] = _shader("grass")
	return _mats["blades"]


static func crowd() -> ShaderMaterial:
	return _shader("crowd")


## Versi tembus pandang, disimpan selamanya supaya shader tidak dikompilasi ulang.
static func ghost(source: Material) -> Material:
	var key := "ghost%d" % source.get_instance_id()
	if not _mats.has(key):
		if source.has_meta("ink"):
			_mats[key] = _ink(true)
		elif source is ShaderMaterial and source.has_meta("unwrap"):
			var m := source.duplicate() as ShaderMaterial
			m.shader = load("res://shaders/stone_ghost.gdshader")
			_mats[key] = m
		elif source is StandardMaterial3D:
			var m := source.duplicate() as StandardMaterial3D
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			m.albedo_color.a = 0.28
			_mats[key] = m
		else:
			var m := StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			m.albedo_color.a = 0.28
			_mats[key] = m
	return _mats[key]


## Bahan pengganti untuk peta/karakter; null bila bahan asli dipakai apa adanya.
static func swap(source: Material, rim := 0.0) -> Material:
	var std := source as StandardMaterial3D
	if std == null or std.emission_enabled or std.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return null
	if not std.vertex_color_use_as_albedo and std.albedo_texture == null:
		return null
	var key := ("swap%d|%.1f" % [std.get_instance_id(), rim]) if std.albedo_texture else "flat|%.1f" % rim
	if not _mats.has(key):
		var m := _shader("figure")
		m.set_shader_parameter("rim", rim)
		if std.albedo_texture != null:
			m.set_shader_parameter("tex_c", std.albedo_texture)
			m.set_shader_parameter("tile", std.uv1_scale.x)
		_mats[key] = m
		# Bahan asli ditahan agar nomor instance-nya tidak dipakai ulang.
		_mats["keep" + key] = std
	return _mats[key]


static func _ink(hidden: bool) -> ShaderMaterial:
	var key := "ink%s" % hidden
	if not _mats.has(key):
		var m := _shader("ink")
		m.set_shader_parameter("hide", 1.0 if hidden else 0.0)
		m.set_meta("ink", true)
		_mats[key] = m
	return _mats[key]


## Tambahkan garis tinta: satu selubung terbalik untuk semua benda padat di mesh ini, jadi cukup
## satu perintah gambar tambahan. Tanah, pagar, dan benda gelap dilewati.
static func outline(mesh: ArrayMesh) -> ArrayMesh:
	var seen := {}
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var index := PackedInt32Array()
	for s in mesh.get_surface_count():
		var material := mesh.surface_get_material(s)
		var std := material as StandardMaterial3D
		if material.get_meta("kind", "grass") in ["grass", "soil", "cobble"] and (std == null or not std.vertex_color_use_as_albedo):
			continue
		var arrays := mesh.surface_get_arrays(s)
		var from: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var list: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var map := PackedInt32Array()
		map.resize(from.size())
		for i in from.size():
			if std != null and (arrays[Mesh.ARRAY_COLOR][i] as Color).v < 0.4:
				map[i] = -1
				continue
			# Titik di letak yang sama disatukan supaya selubungnya tidak terbelah di sudut.
			var key := Vector3i((from[i] * 500.0).round())
			if not seen.has(key):
				seen[key] = v.size()
				v.append(from[i])
				n.append(Vector3.ZERO)
			map[i] = seen[key]
		for t in range(0, list.size(), 3):
			var a := map[list[t]]
			var b := map[list[t + 1]]
			var c := map[list[t + 2]]
			if a < 0 or b < 0 or c < 0 or a == b or b == c or a == c:
				continue
			var face := (v[c] - v[a]).cross(v[b] - v[a]).normalized()
			# Dibobot sudut: kotak yang terbagi dua segitiga tetap melebar rata.
			n[a] += face * (v[b] - v[a]).angle_to(v[c] - v[a])
			n[b] += face * (v[a] - v[b]).angle_to(v[c] - v[b])
			n[c] += face * (v[a] - v[c]).angle_to(v[b] - v[c])
			index.append_array(PackedInt32Array([a, c, b]))
	index = hull_index(v, index, 0.09, 0.02)
	if index.is_empty():
		return mesh
	for i in n.size():
		n[i] = n[i].normalized() if n[i].length_squared() > 0.0001 else Vector3.UP
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_INDEX] = index
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	mesh.surface_set_material(mesh.get_surface_count() - 1, _ink(false))
	return mesh


static func dress(node: MeshInstance3D, rim := 0.0) -> void:
	if node.mesh == null:
		return
	for i in node.mesh.get_surface_count():
		var m := swap(node.mesh.surface_get_material(i), rim)
		if m != null:
			node.set_surface_override_material(i, m)


static var _slim := {}


## Gabungkan semua permukaan polos menjadi satu supaya cukup satu perintah gambar.
static func slim(mesh: ArrayMesh) -> ArrayMesh:
	if mesh == null:
		return null
	if _slim.has(mesh):
		return _slim[mesh]
	var out := ArrayMesh.new()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var index := PackedInt32Array()
	var flat: Material = null
	for i in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(i)
		var std := mesh.surface_get_material(i) as StandardMaterial3D
		if swap(std) == null or std.albedo_texture != null or arrays[Mesh.ARRAY_COLOR] == null:
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(i))
			continue
		var base := v.size()
		v.append_array(arrays[Mesh.ARRAY_VERTEX])
		n.append_array(arrays[Mesh.ARRAY_NORMAL])
		c.append_array(arrays[Mesh.ARRAY_COLOR])
		for k in arrays[Mesh.ARRAY_INDEX]:
			index.append(base + k)
		flat = std
	if flat != null:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_COLOR] = c
		arrays[Mesh.ARRAY_INDEX] = index
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(out.get_surface_count() - 1, flat)
	out = lean(out, 0.04)
	_slim[mesh] = out
	return out


## Permukaan untuk selubung tinta: benda yang lebih kecil dari `least` meter dibuang (garisnya
## tidak terbaca), sisanya disederhanakan. Benda dikenali dari titik-titik yang saling terhubung.
static func hull_index(v: PackedVector3Array, list: PackedInt32Array, least: float, error: float) -> PackedInt32Array:
	var up := PackedInt32Array()
	up.resize(v.size())
	for i in up.size():
		up[i] = i
	for t in range(0, list.size(), 3):
		var a := _root_of(up, list[t])
		up[_root_of(up, list[t + 1])] = a
		up[_root_of(up, list[t + 2])] = a
	var boxes := {}
	for i in list:
		var r := _root_of(up, i)
		boxes[r] = boxes[r].expand(v[i]) if boxes.has(r) else AABB(v[i], Vector3.ZERO)
	var keep := PackedInt32Array()
	for t in range(0, list.size(), 3):
		var size: Vector3 = boxes[_root_of(up, list[t])].size
		# Ukuran kedua terbesar: duri dan jahitan panjang yang tipis ikut dilewati.
		var order := [size.x, size.y, size.z]
		order.sort()
		if order[1] >= least:
			keep.append_array(list.slice(t, t + 3))
	if keep.is_empty() or error <= 0.0:
		return keep
	# Hanya titik yang terpakai yang boleh ikut: penyederhana Godot salah hitung bila ada titik sisa.
	var used := {}
	var old := PackedInt32Array()
	var points := PackedVector3Array()
	for i in keep.size():
		if not used.has(keep[i]):
			used[keep[i]] = old.size()
			old.append(keep[i])
			points.append(v[keep[i]])
		keep[i] = used[keep[i]]
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = keep
	var tool := ImporterMesh.new()
	tool.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	tool.generate_lods(60.0, 25.0, [])
	for k in tool.get_surface_lod_count(0):
		if tool.get_surface_lod_size(0, k) <= error:
			keep = tool.get_surface_lod_indices(0, k)
	for i in keep.size():
		keep[i] = old[keep[i]]
	return keep


static func _root_of(up: PackedInt32Array, i: int) -> int:
	while up[i] != i:
		i = up[i]
	return i


## Kurangi segitiga selama bentuknya tidak bergeser lebih dari `error` meter.
## Karakter hanya setinggi puluhan piksel dari kamera atas, jadi tidak terlihat bedanya.
static func lean(mesh: ArrayMesh, error: float) -> ArrayMesh:
	var out := ArrayMesh.new()
	var before := 0
	var after := 0
	for i in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(i)
		var flags := mesh.surface_get_format(i)
		var tool := ImporterMesh.new()
		tool.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, null, "", flags)
		tool.generate_lods(60.0, 25.0, [])
		before += arrays[Mesh.ARRAY_INDEX].size() / 3
		for k in tool.get_surface_lod_count(0):
			if tool.get_surface_lod_size(0, k) <= error:
				arrays[Mesh.ARRAY_INDEX] = tool.get_surface_lod_indices(0, k)
		after += arrays[Mesh.ARRAY_INDEX].size() / 3
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
		out.surface_set_material(i, mesh.surface_get_material(i))
	print_verbose("Look.lean: %d -> %d segitiga" % [before, after])
	return out


static var _halo: GradientTexture2D


## Pendar bulat yang memudar ke tepi, untuk lentera dan lampu gerbang.
static func halo() -> Texture2D:
	if _halo:
		return _halo
	var ramp := GradientTexture2D.new()
	ramp.fill = GradientTexture2D.FILL_RADIAL
	ramp.fill_from = Vector2(0.5, 0.5)
	ramp.fill_to = Vector2(1.0, 0.5)
	ramp.width = 64
	ramp.height = 64
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.25, Color(1, 1, 1, 0.34))
	g.add_point(0.6, Color(1, 1, 1, 0.07))
	ramp.gradient = g
	_halo = ramp
	return _halo
