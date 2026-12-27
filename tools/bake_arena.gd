extends SceneTree
## Memanggang cahaya peta ke assets/arena_light.png dan assets/arena_mask.png.
## Jalankan ulang bila tata letak peta, lentera, atau arah bulan berubah:
##   godot --headless --path . -s tools/bake_arena.gd
##   godot --headless --path . -s tools/bake_arena.gd -- hell     (peta Neraka)
##   godot --headless --path . --import

const SIZE := Vector2(96, 84)
const RES := 8                 # texel per meter
const MOON_RAYS := 5
const AO_RAYS := 6

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var start := Time.get_ticks_msec()
	var hell := "hell" in OS.get_cmdline_user_args()
	var arena = load("res://scripts/hell.gd").new() if hell else load("res://scenes/Cemetery.tscn").instantiate()
	root.add_child(arena)
	var lights: Array = []
	var solids := Node3D.new()
	root.add_child(solids)
	for node in arena.find_children("*", "MeshInstance3D", true, false):
		if node.has_meta("no_bake") or not node.is_visible_in_tree() or not node.mesh is ArrayMesh:
			continue
		_collect(node, solids, lights)
	await physics_frame
	await physics_frame
	var w := int(SIZE.x) * RES
	var h := int(SIZE.y) * RES
	var space := root.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1 << 20
	ray.hit_from_inside = false
	ray.hit_back_faces = true
	var moon: Vector3 = arena.sun.global_basis.z
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	# Lampu dikelompokkan per petak 4 m agar tiap titik hanya memeriksa yang dekat.
	var cells := {}
	for l in lights:
		var c := Vector2i(floori(l["p"].x / 4.0), floori(l["p"].z / 4.0))
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				var key := c + Vector2i(dx, dz)
				if not cells.has(key):
					cells[key] = []
				cells[key].append(l)
	var warm := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		for x in w:
			var at := Vector3((x + 0.5) / RES - SIZE.x / 2, 0.03, (y + 0.5) / RES - SIZE.y / 2)
			var clear := 0
			for i in MOON_RAYS:
				ray.from = at + Vector3(rng.randf_range(-0.07, 0.07), 0, rng.randf_range(-0.07, 0.07))
				ray.to = ray.from + (moon + Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.03, 0.03))) * 22.0
				if space.intersect_ray(ray).is_empty():
					clear += 1
			var open := 0.0
			for i in AO_RAYS:
				var a := (i + rng.randf()) * TAU / AO_RAYS
				var up := rng.randf_range(0.25, 0.95)
				var flat := sqrt(1.0 - up * up)
				ray.from = at
				ray.to = at + Vector3(cos(a) * flat, up, sin(a) * flat) * 1.7
				var hit := space.intersect_ray(ray)
				open += 1.0 if hit.is_empty() else 0.15
			var energy := 0.0
			for l in cells.get(Vector2i(floori(at.x / 4.0), floori(at.z / 4.0)), []):
				var to: Vector3 = l["p"] - at
				var d2 := to.length_squared()
				if d2 > 72.0:
					continue
				var dir := to / sqrt(d2)
				var give: float = l["e"] * maxf(0.0, dir.y) / (d2 + 0.12)
				if l["n"] != Vector3.ZERO:
					give *= maxf(0.0, -dir.dot(l["n"]))
				give *= 1.0 - d2 / 72.0
				if give < 0.003:
					continue
				ray.from = at
				ray.to = l["p"] + Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.05, 0.05))
				if space.intersect_ray(ray).is_empty():
					energy += give
			warm.set_pixel(x, y, Color(1.0 - exp(-energy), float(clear) / MOON_RAYS, open / AO_RAYS))
	# Haluskan bintik acak.
	var light: Image = _soften(warm)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets"))
	light.save_png("res://assets/hell_light.png" if hell else "res://assets/arena_light.png")
	_mask(arena, w, h).save_png("res://assets/hell_mask.png" if hell else "res://assets/arena_mask.png")
	print("panggang %d x %d, %d lampu, %.0f dtk" % [w, h, lights.size(), (Time.get_ticks_msec() - start) / 1000.0])
	quit()


## Permukaan menyala menjadi lampu, sisanya menjadi penghalang sinar.
func _collect(node: MeshInstance3D, solids: Node3D, lights: Array) -> void:
	var faces := PackedVector3Array()
	var groups := {}
	for s in node.mesh.get_surface_count():
		var arrays: Array = node.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var m := node.mesh.surface_get_material(s) as StandardMaterial3D
		if node.mesh.surface_get_material(s).has_meta("ink"):
			continue
		var glow: bool = m != null and m.emission_enabled or node.mesh.surface_get_material(s).has_meta("glow")
		for i in range(0, index.size(), 3):
			var a: Vector3 = node.global_transform * v[index[i]]
			var b: Vector3 = node.global_transform * v[index[i + 1]]
			var c: Vector3 = node.global_transform * v[index[i + 2]]
			if not glow:
				faces.append_array([a, b, c])
				continue
			var mid := (a + b + c) / 3.0
			var normal := (c - a).cross(b - a) / 2.0
			var key := Vector3i((mid / 0.55).floor())
			if not groups.has(key):
				groups[key] = {"p": Vector3.ZERO, "n": Vector3.ZERO, "a": 0.0}
			var g: Dictionary = groups[key]
			g["p"] += mid * normal.length()
			g["n"] += normal
			g["a"] += normal.length()
	for g in groups.values():
		if g["a"] < 0.0005:
			continue
		var p: Vector3 = g["p"] / g["a"]
		# Jendela memancar ke satu arah; lentera dan lilin ke segala arah.
		var facing: bool = g["n"].length() > g["a"] * 0.45
		var n: Vector3 = g["n"].normalized() if facing else Vector3.ZERO
		lights.append({"p": p + n * 0.22 + (Vector3.ZERO if facing else Vector3(0, -0.2 if p.y > 1.2 else 0.02, 0)), "n": n, "e": minf(g["a"] * (2.6 if facing else 30.0), 3.4 if facing else 7.5) if p.y > 1.2 or facing else 0.14})
	if faces.is_empty():
		return
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var body := StaticBody3D.new()
	body.collision_layer = 1 << 20
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	solids.add_child(body)


func _soften(src: Image) -> Image:
	var out := Image.create(src.get_width(), src.get_height(), false, Image.FORMAT_RGB8)
	for y in src.get_height():
		for x in src.get_width():
			var sum := Color(0, 0, 0)
			var total := 0.0
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var px := clampi(x + dx, 0, src.get_width() - 1)
					var py := clampi(y + dy, 0, src.get_height() - 1)
					var k := (2.0 - absf(dx)) * (2.0 - absf(dy))
					sum += src.get_pixel(px, py) * k
					total += k
			out.set_pixel(x, y, sum / total)
	return out


## R jalan, G tanah terbuka, B variasi besar (warna dan genangan).
func _mask(arena, w: int, h: int) -> Image:
	var out := Image.create(w, h, false, Image.FORMAT_RGB8)
	var broad := FastNoiseLite.new()
	broad.seed = 5
	broad.frequency = 0.11
	broad.fractal_octaves = 3
	var fine := FastNoiseLite.new()
	fine.seed = 9
	fine.frequency = 0.8
	for y in h:
		for x in w:
			var p := Vector2((x + 0.5) / RES - SIZE.x / 2, (y + 0.5) / RES - SIZE.y / 2)
			var wobble := fine.get_noise_2dv(p) * 0.22
			var path: float = arena.path_gap(p) + wobble
			var dirt := 1.0 - smoothstep(0.0, 1.5, path)
			for r in arena._rects:
				var q: Vector2 = (p - r.get_center()).abs() - r.size / 2.0
				dirt = maxf(dirt, 0.85 * (1.0 - smoothstep(0.1, 1.2, Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() + wobble)))
			for c in (arena._circles if arena.zone_defs != arena.ZONE_DEFS else []):
				dirt = maxf(dirt, 0.85 * (1.0 - smoothstep(0.1, 1.2, p.distance_to(Vector2(c.x, c.y)) - c.z + wobble)))
			for def in arena.zone_defs:
				for at in def["spots"]:
					var q := (p - Vector2(at[0], at[1])) * Vector2(1.0, 0.65)
					dirt = maxf(dirt, 1.0 - smoothstep(0.7, 1.7, q.length() + wobble * 2.0))
			for def in arena.locked:
				dirt = maxf(dirt, 1.0 - smoothstep(1.5, 4.5, p.distance_to(Vector2(def[0], def[1])) + wobble * 3.0))
			dirt = maxf(dirt, smoothstep(0.18, 0.5, broad.get_noise_2d(p.x + 70, p.y)))
			out.set_pixel(x, y, Color(1.0 - smoothstep(-0.35, 0.35, path), dirt, clampf(0.5 + broad.get_noise_2dv(p) * 0.95, 0, 1)))
	return out
