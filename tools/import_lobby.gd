extends SceneTree
## Ubah animasi lobby dari Blender (JSON) menjadi resource ringan.
## godot --headless --path . -s tools/import_lobby.gd -- <folder keluaran tools/blender/lobby_anim.py>


func _init() -> void:
	var from: String = OS.get_cmdline_user_args()[0]
	for kind in ["pistol", "shotgun", "rifle", "minigun"]:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from.path_join(kind + ".json")))
		var turns := PackedFloat32Array()      # tiap bingkai: quaternion semua tulang, lalu senjata
		var spots := PackedVector3Array()      # tiap bingkai: geseran pinggul, genggaman kanan
		for frame in data["frames"]:
			for q in frame["bones"] + [frame["turn"]]:
				turns.append_array(PackedFloat32Array(q))
			for key in ["hips", "gun"]:
				var v: Array = frame[key]
				spots.append(Vector3(v[0], v[1], v[2]))
		var out := Resource.new()
		out.set_meta("names", PackedStringArray(data["names"]))
		out.set_meta("fps", float(data["fps"]))
		out.set_meta("turns", turns)
		out.set_meta("spots", spots)
		var path := "res://assets/soldier/lobby_%s.res" % kind
		ResourceSaver.save(out, path, ResourceSaver.FLAG_COMPRESS)
		print("%s: %d bingkai, %d KB" % [path.get_file(), data["frames"].size(), FileAccess.get_file_as_bytes(path).size() / 1024])
	quit()
