class_name Look
extends RefCounted
## Bahan bersama untuk peta dan karakter. Cahaya lentera dan bayangan bulan
## dibaca dari gambar yang sudah dipanggang, bukan dihitung tiap frame.

const LIGHT := "res://assets/arena_light.png"
const MASK := "res://assets/arena_mask.png"
const TEX := "res://assets/tex/%s.png"

## Meter per pengulangan tekstur.
const TILE := {"stone": 1.7, "stone_dark": 1.7, "brick": 1.7, "slate": 2.0, "bark": 1.1, "marble": 2.2, "soil": 2.2, "grass": 2.8, "cobble": 2.5}

static var _mats := {}


static func _shader(name: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % name)
	if ResourceLoader.exists(LIGHT):
		m.set_shader_parameter("arena_light", load(LIGHT))
	m.set_shader_parameter("detail_map", load(TEX % "detail"))
	return m


## Permukaan bertekstur. flat_uv: untuk bidang datar di lantai.
static func surface(kind: String, flat_uv := false) -> ShaderMaterial:
	var key := kind + str(flat_uv)
	if not _mats.has(key):
		var m := _shader("stone")
		m.set_shader_parameter("tex_c", load(TEX % kind))
		m.set_shader_parameter("tex_n", load(TEX % (kind + "_n")))
		m.set_shader_parameter("tile", 1.0 / float(TILE[kind]))
		m.set_shader_parameter("flat_uv", 1.0 if flat_uv else 0.0)
		m.set_meta("unwrap", true)
		_mats[key] = m
	return _mats[key]


static func ground() -> ShaderMaterial:
	if not _mats.has("ground"):
		var m := _shader("ground")
		if ResourceLoader.exists(MASK):
			m.set_shader_parameter("arena_mask", load(MASK))
		for kind in ["grass", "soil", "cobble"]:
			m.set_shader_parameter(kind + "_c", load(TEX % kind))
			if kind != "soil":
				m.set_shader_parameter(kind + "_n", load(TEX % (kind + "_n")))
		_mats["ground"] = m
	return _mats["ground"]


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
		if source is ShaderMaterial and source.has_meta("unwrap"):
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
	var key := "swap%d|%.1f" % [std.get_instance_id(), rim]
	if not _mats.has(key):
		var m := _shader("figure")
		m.set_shader_parameter("shine", clampf(1.0 - std.roughness + std.metallic * 0.35, 0.05, 0.9))
		m.set_shader_parameter("rim", rim)
		if std.albedo_texture != null:
			m.set_shader_parameter("tex_c", std.albedo_texture)
			m.set_shader_parameter("tile", std.uv1_scale.x)
		_mats[key] = m
		# Bahan asli ditahan agar nomor instance-nya tidak dipakai ulang.
		_mats["keep" + key] = std
	return _mats[key]


static func dress(node: MeshInstance3D, rim := 0.0) -> void:
	if node.mesh == null:
		return
	for i in node.mesh.get_surface_count():
		var m := swap(node.mesh.surface_get_material(i), rim)
		if m != null:
			node.set_surface_override_material(i, m)
