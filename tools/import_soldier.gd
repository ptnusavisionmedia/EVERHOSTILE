extends SceneTree
## Ubah hasil tools/blender/soldier.py menjadi mesh berangka di assets/soldier.
## godot --headless --path . -s tools/import_soldier.gd -- <folder keluaran Blender>


func _init() -> void:
	var from: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute("res://assets/soldier")
	for file in DirAccess.get_files_at(from):
		if not file.ends_with(".bin"):
			continue
		var f := FileAccess.open(from.path_join(file), FileAccess.READ)
		var count := f.get_32()
		var size := f.get_32()
		var bones: Array = []
		for i in f.get_32():
			var name := f.get_buffer(16).get_string_from_ascii()
			var parent := f.get_32()
			bones.append([name, parent if parent < 1000 else -1, Vector3(f.get_float(), f.get_float(), f.get_float())])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = f.get_buffer(count * 12).to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL] = f.get_buffer(count * 12).to_vector3_array()
		arrays[Mesh.ARRAY_COLOR] = f.get_buffer(count * 16).to_color_array()
		arrays[Mesh.ARRAY_TEX_UV] = f.get_buffer(count * 8).to_vector2_array()
		var which := f.get_buffer(count * 16).to_int32_array()
		var weight := f.get_buffer(count * 16).to_float32_array()
		arrays[Mesh.ARRAY_INDEX] = f.get_buffer(size * 4).to_int32_array()
		var st := SurfaceTool.new()
		st.create_from_arrays(arrays)
		st.optimize_indices_for_cache()
		arrays[Mesh.ARRAY_INDEX] = st.commit_to_arrays()[Mesh.ARRAY_INDEX]
		# Letak dan arah diam, supaya tekstur tidak meluncur saat badan bergerak.
		var at := PackedByteArray()
		var face := PackedByteArray()
		at.resize(count * 8)
		face.resize(count * 4)
		for i in count:
			var p: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
			var n: Vector3 = arrays[Mesh.ARRAY_NORMAL][i]
			for k in 3:
				at.encode_half(i * 8 + k * 2, p[k])
				face.encode_s8(i * 4 + k, roundi(clampf(n[k], -1.0, 1.0) * 127.0))
		# Tulang dan bobot dibaca shader sendiri (soldier.gdshaderinc), bukan rangka bawaan Godot.
		var joint := PackedByteArray()
		var pull := PackedByteArray()
		joint.resize(count * 4)
		pull.resize(count * 4)
		for i in count * 4:
			joint[i] = which[i]
			pull[i] = roundi(clampf(weight[i], 0.0, 1.0) * 255.0)
		arrays[Mesh.ARRAY_CUSTOM2] = joint
		arrays[Mesh.ARRAY_CUSTOM3] = pull
		arrays[Mesh.ARRAY_CUSTOM0] = at
		arrays[Mesh.ARRAY_CUSTOM1] = face
		var flags: int = Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		flags |= Mesh.ARRAY_CUSTOM_RGBA8_SNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
		flags |= Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT
		flags |= Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		mesh.set_meta("bones", bones)
		var path := "res://assets/soldier/%s.res" % file.get_basename()
		ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
		print("%s: %d segitiga, %d tulang, %d KB" % [path.get_file(), size / 3, bones.size(), FileAccess.get_file_as_bytes(path).size() / 1024])
	quit()
