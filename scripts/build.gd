class_name Build
extends RefCounted
## Pembantu geometri primitif. Material dipakai bersama.

const WORLD := 1
const PLAYER := 2
const ENEMY := 4
const HIT := 8
const INTERACT := 16
const TARGET := 32
const GATEBLOCK := 64

static var _mats := {}


static func mat(color: Color, emission: float = 0.0, metallic: float = 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f" % [color.to_html(), emission, metallic]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.75
	m.metallic = metallic
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[key] = m
	return m


static func mesh(parent: Node3D, shape_mesh: Mesh, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape_mesh
	node.material_override = material
	node.position = pos
	node.rotation = rot
	parent.add_child(node)
	return node


static func vbox(parent: Node3D, size: Vector3, pos: Vector3, color: Color, emission: float = 0.0, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return mesh(parent, m, pos, mat(color, emission), rot)


static func cyl(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color, rot: Vector3 = Vector3.ZERO, emission: float = 0.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 16
	return mesh(parent, m, pos, mat(color, emission), rot)


static func body(parent: Node3D, shape: Shape3D, pos: Vector3, layer: int) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.collision_layer = layer
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = shape
	sb.add_child(cs)
	parent.add_child(sb)
	return sb


## Balok padat: mesh + collider.
static func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, layer: int = WORLD) -> StaticBody3D:
	var shape := BoxShape3D.new()
	shape.size = size
	var sb := body(parent, shape, pos, layer)
	vbox(sb, size, Vector3.ZERO, color)
	return sb


static func area(parent: Node3D, shape: Shape3D, pos: Vector3, layer: int) -> Area3D:
	var a := Area3D.new()
	a.position = pos
	a.collision_layer = layer
	a.collision_mask = 0
	a.monitoring = false
	var cs := CollisionShape3D.new()
	cs.shape = shape
	a.add_child(cs)
	parent.add_child(a)
	return a


static func label(parent: Node3D, text: String, pos: Vector3, size: float = 0.35, color: Color = Color("e5e7e8"), yaw: float = 0.0, billboard: bool = false) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.rotation.y = yaw
	l.pixel_size = size / 64.0
	l.font_size = 64
	l.outline_size = 12
	l.modulate = color
	l.double_sided = false
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(l)
	return l


static func lamp(parent: Node3D, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	parent.add_child(light)
	return light
