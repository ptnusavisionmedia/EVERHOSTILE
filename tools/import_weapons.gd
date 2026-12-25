extends SceneTree
## Ubah hasil Blender menjadi mesh Godot di assets/weapons.
## godot --headless --path . -s tools/import_weapons.gd -- <folder keluaran Blender> [folder di assets]
## Senjata: tanpa folder. Peluru dan skill (tools/blender/vfx.py): vfx.


func _init() -> void:
	var from: String = OS.get_cmdline_user_args()[0]
	var into := "res://assets/" + (OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "weapons")
	DirAccess.make_dir_recursive_absolute(into)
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
		arrays[Mesh.ARRAY_TEX_UV] = f.get_buffer(count * 8).to_vector2_array()
		arrays[Mesh.ARRAY_INDEX] = f.get_buffer(size * 4).to_int32_array()
		var st := SurfaceTool.new()
		st.create_from_arrays(arrays)
		st.optimize_indices_for_cache()
		var mesh: ArrayMesh
		if f.get_position() < f.get_length():
			# Senjata fantasy: cara tiap titik bergerak (tools/blender/alive.py).
			arrays[Mesh.ARRAY_INDEX] = st.commit_to_arrays()[Mesh.ARRAY_INDEX]
			var kinds := [Mesh.ARRAY_CUSTOM_RGBA_HALF, Mesh.ARRAY_CUSTOM_RGBA_HALF, Mesh.ARRAY_CUSTOM_RGBA8_SNORM]
			var flags := 0
			for i in 3:
				arrays[Mesh.ARRAY_CUSTOM0 + i] = f.get_buffer(count * (8 if i < 2 else 4))
				flags |= kinds[i] << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + i * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
			mesh = ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		else:
			mesh = st.commit()
		var path := into.path_join(file.get_basename() + ".res")
		ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
		print("%s: %d segitiga, %d KB" % [path.get_file(), size / 3, FileAccess.get_file_as_bytes(path).size() / 1024])
	quit()
