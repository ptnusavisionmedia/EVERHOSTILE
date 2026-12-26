extends RefCounted
## Perabot lobby dari Blender (tools/blender/props.py). Tiap permukaan mesh bernama bahannya,
## lalu bahan itu dibuat di sini, jadi tetap ikut digabung dan digaris tepi bersama ruangannya.

const Kit := preload("res://scripts/ui/model_kit.gd")

static var _parts := {}


## `swap` mengganti nama bahan, misalnya {"skin": "p:a9e04a"}.
static func put(parent: Node, name: String, pos := Vector3.ZERO, yaw := 0.0, size := Vector3.ONE, swap := {}) -> Node3D:
	var g := Node3D.new()
	g.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(size), pos)
	parent.add_child(g)
	for part in _load(name):
		Kit.node(g, part[1], _material(swap.get(part[0], part[0])))
	return g


static func _load(name: String) -> Array:
	if not _parts.has(name):
		var whole: ArrayMesh = load("res://assets/props/%s.res" % name)
		var out := []
		for s in whole.get_surface_count():
			var one := ArrayMesh.new()
			one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, whole.surface_get_arrays(s))
			out.append([whole.surface_get_name(s), one])
		_parts[name] = out
	return _parts[name]


static func _material(slot: String) -> Material:
	var bits := slot.split(":")
	match bits[0]:
		"t":
			return Look.surface(bits[1])
		"m":
			return Kit.mat(Color(bits[1]), 0.3, 0.8)
		"g":
			return Kit.mat(Color(bits[1]), 0.3, 0.0, "", float(bits[2]))
	return Kit.mat(Color(bits[1]), 0.9)
