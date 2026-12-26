extends SceneTree
## Ubah hasil tools/blender/zombies.py menjadi mesh Godot di assets/zombies.
## godot --headless --path . -s tools/import_zombies.gd -- <folder keluaran Blender>


func _init() -> void:
	var from: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute("res://assets/zombies")
	for file in DirAccess.get_files_at(from):
		if not file.ends_with(".bin"):
			continue
		var f := FileAccess.open(from.path_join(file), FileAccess.READ)
		var count := f.get_32()
		var size := f.get_32()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = f.get_buffer(count * 12).to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL] = f.get_buffer(count * 12).to_vector3_array()
		arrays[Mesh.ARRAY_COLOR] = f.get_buffer(count * 16).to_color_array()
		arrays[Mesh.ARRAY_CUSTOM0] = f.get_buffer(count * 16).to_float32_array()
		arrays[Mesh.ARRAY_INDEX] = f.get_buffer(size * 4).to_int32_array()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var path := "res://assets/zombies/" + file.get_basename() + ".res"
		ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
		print("%s: %d segitiga, %d KB" % [path.get_file(), size / 3, FileAccess.get_file_as_bytes(path).size() / 1024])
	quit()
