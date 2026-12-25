extends SceneTree
## Membuat ruang lobby dari scripts/ui/rooms.gd dan menyimpannya sebagai scene jadi,
## supaya game cukup memuat. Jalankan lagi setelah mengubah rooms.gd:
## godot --headless --path . -s tools/bake_rooms.gd


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var rooms = load("res://scripts/ui/rooms.gd")
	DirAccess.make_dir_recursive_absolute("res://assets/rooms")
	for id in rooms.NAMES:
		var root: Node3D = rooms.make(id)
		root.name = id.capitalize()
		var triangles := 0
		var surfaces := 0
		for node in root.get_children():
			node.owner = root
			if node is MeshInstance3D:
				for i in node.mesh.get_surface_count():
					surfaces += 1
					var arrays: Array = node.mesh.surface_get_arrays(i)
					var count: int = (arrays[Mesh.ARRAY_VERTEX].size() if arrays[Mesh.ARRAY_INDEX] == null else arrays[Mesh.ARRAY_INDEX].size()) / 3
					triangles += count
					if count > 8000:
						print("   %s permukaan %d: %d segitiga" % [node.name, i, count])
		var scene := PackedScene.new()
		scene.pack(root)
		var path: String = rooms.BAKED % id
		var error := ResourceSaver.save(scene, path, ResourceSaver.FLAG_COMPRESS)
		print("%s: %s, %d permukaan, %d segitiga, %.1f MB" % [path, error_string(error), surfaces, triangles, FileAccess.get_file_as_bytes(path).size() / 1048576.0])
		root.free()
	quit()
