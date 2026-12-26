class_name SeaWeapons
extends RefCounted
## Bahan senjata (lobby dan arena) dan alat rakit kecil yang dipakai model skill.
## Model senjatanya sendiri dibuat di Blender: tools/blender/.
## Hasil rakitan dipanggang menjadi satu mesh dengan satu bahan.

const Kit := preload("res://scripts/ui/model_kit.gd")

## Jenis bahan (UV.y pada shaders/relic.gdshaderinc).
const PLAIN := 0.0
const METAL := 0.5
const PEARL := 1.0
const CLEAN := -0.5         # logam bersih tanpa karat laut
const TINTED := -1.0        # nyala memakai warnanya sendiri, bukan warna air

static var _mats := {}
static var _lobby: ShaderMaterial
static var _arena: ShaderMaterial
static var _view: ShaderMaterial


## Bahan senjata beserta garis tintanya.
static func _inked(shader: String) -> ShaderMaterial:
	var m := Look._shader(shader)
	m.next_pass = Look._shader("relic_ink")
	return m


static func lobby_material() -> ShaderMaterial:
	if _lobby == null:
		_lobby = _inked("relic")
	return _lobby


static func arena_material() -> ShaderMaterial:
	if _arena == null:
		_arena = _inked("relic_arena")
	return _arena


## Senjata di tangan saat first person.
static func view_material() -> ShaderMaterial:
	if _view == null:
		_view = Look._shader("relic_view")
	return _view


## Hentakan (0..1) dan putaran tambahan untuk satu senjata; lihat shaders/relic_motion.gdshaderinc.
static func react(gun: GeometryInstance3D, fire: float, wound: float) -> void:
	gun.set_instance_shader_parameter("fire", fire)
	gun.set_instance_shader_parameter("wound", wound)


## Pilihan "kurangi gerak": senjata fantasy diam di pose aslinya.
static func set_still(still: bool) -> void:
	for m in [lobby_material(), arena_material(), view_material()]:
		m.set_shader_parameter("life", 0.0 if still else 1.0)
		if m.next_pass != null:
			(m.next_pass as ShaderMaterial).set_shader_parameter("life", 0.0 if still else 1.0)


# --- Bahan -------------------------------------------------------------------

static func _m(hex: String, rough: float, kind := PLAIN, glow := 0.0) -> Material:
	var key := "%s|%.2f|%.1f|%.1f" % [hex, rough, kind, glow]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.set_meta("relic", [Color(Color(hex), glow), Vector2(rough, kind)])
		_mats[key] = m
	return _mats[key]


# --- Bentuk ------------------------------------------------------------------

## Bentuk bubut sepanjang laras: [jarak ke depan dari z, jari-jari].
static func _turned(n: Node3D, z: float, y: float, rings: Array, material: Material, sides := 18) -> void:
	var list: Array = []
	for r in rings:
		list.append([r[0], r[1], r[1], 0.0])
	Kit.node(n, Kit.loft(list, sides), material, Vector3(0, y, z), Vector3(-PI / 2, 0, 0))


static func _hoop(n: Node3D, at: Vector3, radius: float, thick: float, material: Material, rot := Vector3(PI / 2, 0, 0), sides := 18) -> void:
	var t := TorusMesh.new()
	t.inner_radius = radius - thick
	t.outer_radius = radius + thick
	t.rings = sides
	t.ring_segments = 6
	Kit.node(n, t, material, at, rot)


static func _spike(n: Node3D, from: Vector3, to: Vector3, radius: float, material: Material, sides := 6) -> void:
	Kit.node(n, Kit.sweep([from, from.lerp(to, 0.5), to], [radius, radius * 0.62, 0.0008], sides), material)


# --- Panggang ------------------------------------------------------------------

static func _bake(source: Node3D) -> ArrayMesh:
	var groups := {}
	Kit._collect(source, Transform3D.IDENTITY, groups)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var index := PackedInt32Array()
	for material in groups:
		var g: Dictionary = groups[material]
		var info: Array = material.get_meta("relic")
		var base := v.size()
		v.append_array(g["v"])
		n.append_array(g["n"])
		var colors := PackedColorArray()
		colors.resize(g["v"].size())
		colors.fill(info[0])
		c.append_array(colors)
		var kinds := PackedVector2Array()
		kinds.resize(g["v"].size())
		kinds.fill(info[1])
		uv.append_array(kinds)
		for i in g["i"]:
			index.append(base + i)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = index
	# Titik yang sama persis disatukan supaya data di GPU lebih kecil.
	var st := SurfaceTool.new()
	st.create_from_arrays(arrays)
	st.deindex()
	st.index()
	st.optimize_indices_for_cache()
	st.set_material(lobby_material())
	return st.commit()
