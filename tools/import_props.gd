extends SceneTree
## Ubah hasil tools/blender/props.py menjadi mesh Godot di assets/props (satu permukaan per bahan).
## godot --headless --path . -s tools/import_props.gd -- <folder keluaran Blender>


func _init() -> void:
	var from: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute("res://assets/props")
	for file in DirAccess.get_files_at(from):
		if not file.ends_with(".bin"):
			continue
		var f := FileAccess.open(from.path_join(file), FileAccess.READ)
		var mesh := ArrayMesh.new()
		for s in f.get_32():
			var slot := f.get_buffer(f.get_32()).get_string_from_utf8()
			var count := f.get_32()
			var size := f.get_32()
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = f.get_buffer(count * 12).to_vector3_array()
			arrays[Mesh.ARRAY_NORMAL] = f.get_buffer(count * 12).to_vector3_array()
			arrays[Mesh.ARRAY_INDEX] = f.get_buffer(size * 4).to_int32_array()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			mesh.surface_set_name(s, slot)
		ResourceSaver.save(mesh, "res://assets/props/%s.res" % file.get_basename(), ResourceSaver.FLAG_COMPRESS)
	quit()
