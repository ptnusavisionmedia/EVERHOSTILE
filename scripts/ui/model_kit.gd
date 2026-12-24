extends RefCounted
## Pembuat bentuk halus (profil berbevel, loft, tungkai) dan penggabung mesh per material.

## Saat true, bentuk bulat memakai lebih sedikit sisi (untuk model di arena yang tampil kecil).
static var coarse := false
static var _mats := {}
static var _textures := {}


## kind: "" polos, "camo" loreng, "wood" serat kayu.
static func mat(color: Color, rough := 0.7, metal := 0.0, kind := "", glow := 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f|%s|%.1f" % [color.to_html(), rough, metal, kind, glow]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if kind != "":
		m.albedo_color = Color.WHITE
		m.albedo_texture = _texture(kind, color)
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * (1.6 if kind == "camo" else 3.0)
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	_mats[key] = m
	return m


static func _texture(kind: String, base: Color) -> ImageTexture:
	var key := kind + base.to_html()
	if _textures.has(key):
		return _textures[key]
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var a := FastNoiseLite.new()
	a.seed = 7
	a.frequency = 0.035
	var b := FastNoiseLite.new()
	b.seed = 31
	b.frequency = 0.05
	for y in size:
		for x in size:
			var c := base
			if kind == "camo":
				if a.get_noise_2d(x, y) > 0.18:
					c = base.darkened(0.38)
				elif b.get_noise_2d(x, y) > 0.22:
					c = base.lightened(0.22)
				elif b.get_noise_2d(x + 90, y + 40) > 0.34:
					c = Color("4a3c2a")
				c = c.darkened(float((x * 7 + y * 13) % 5) * 0.012)
			else:
				var grain := sin(y * 0.55 + a.get_noise_2d(x * 0.6, y * 2.0) * 9.0)
				c = base.darkened(0.3) if grain > 0.55 else (base.lightened(0.08) if grain < -0.6 else base)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	_textures[key] = ImageTexture.create_from_image(img)
	return _textures[key]


static func node(parent: Node3D, mesh: Mesh, material: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scale := Vector3.ONE) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = material
	n.transform = Transform3D(Basis.from_euler(rot).scaled_local(scale), pos)
	parent.add_child(n)
	return n


static func _tri(v: PackedVector3Array, n: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
	var normal := (b - a).cross(c - a)
	if normal.length_squared() < 1e-12:
		return
	# Godot: sisi depan searah jarum jam.
	if normal.dot(outward) > 0.0:
		var t := b
		b = c
		c = t
	else:
		normal = -normal
	normal = -normal.normalized() if normal.dot(outward) < 0.0 else normal.normalized()
	for p in [a, b, c]:
		v.append(p)
		n.append(normal)


static func _mesh(v: PackedVector3Array, n: PackedVector3Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	var index := PackedInt32Array()
	for i in v.size():
		index.append(i)
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Profil samping (z, y) ditebalkan sepanjang X dengan tepi dibevel.
static func profile(points: Array, width: float, bevel := 0.006) -> ArrayMesh:
	var poly := PackedVector2Array(points)
	if Geometry2D.is_polygon_clockwise(poly):
		poly.reverse()
	var count := poly.size()
	var inset := PackedVector2Array()
	for i in count:
		var prev := (poly[i] - poly[(i - 1 + count) % count]).normalized()
		var next := (poly[(i + 1) % count] - poly[i]).normalized()
		var n1 := Vector2(-prev.y, prev.x)
		var n2 := Vector2(-next.y, next.x)
		var mid := (n1 + n2).normalized()
		inset.append(poly[i] + mid * bevel / maxf(0.35, mid.dot(n1)))
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var half := width * 0.5
	var inner := maxf(0.0, half - bevel)
	var caps := Geometry2D.triangulate_polygon(inset)
	var cap_points := inset
	if caps.is_empty():
		caps = Geometry2D.triangulate_polygon(poly)
		cap_points = poly
	for side in [-1.0, 1.0]:
		for i in range(0, caps.size(), 3):
			var p: Array = []
			for k in 3:
				var q: Vector2 = cap_points[caps[i + k]]
				p.append(Vector3(side * half, q.y, q.x))
			_tri(v, n, p[0], p[1], p[2], Vector3(side, 0, 0))
	for i in count:
		var j := (i + 1) % count
		var edge := (poly[j] - poly[i]).normalized()
		var out2 := Vector2(edge.y, -edge.x)
		var out := Vector3(0, out2.y, out2.x)
		for side in [-1.0, 1.0]:
			var a := Vector3(side * half, inset[i].y, inset[i].x)
			var b := Vector3(side * half, inset[j].y, inset[j].x)
			var c := Vector3(side * inner, poly[j].y, poly[j].x)
			var d := Vector3(side * inner, poly[i].y, poly[i].x)
			_tri(v, n, a, b, c, out + Vector3(side, 0, 0))
			_tri(v, n, a, c, d, out + Vector3(side, 0, 0))
		var e := Vector3(inner, poly[i].y, poly[i].x)
		var f := Vector3(inner, poly[j].y, poly[j].x)
		var g := Vector3(-inner, poly[j].y, poly[j].x)
		var h := Vector3(-inner, poly[i].y, poly[i].x)
		_tri(v, n, e, f, g, out)
		_tri(v, n, e, g, h, out)
	return _mesh(v, n)


## Kotak bersudut membulat (ukuran x, y, z).
static func rbox(size: Vector3, radius := 0.02) -> ArrayMesh:
	var r := minf(radius, minf(size.y, size.z) * 0.45)
	var points: Array = []
	for corner in [[1, 1, 0.0], [-1, 1, PI / 2], [-1, -1, PI], [1, -1, PI * 1.5]]:
		var center := Vector2(corner[0] * (size.z * 0.5 - r), corner[1] * (size.y * 0.5 - r))
		for i in 3:
			var angle: float = corner[2] + i * PI / 4.0
			points.append(center + Vector2(cos(angle), sin(angle)) * r)
	return profile(points, size.x, minf(r * 0.7, size.x * 0.3))


## Tumpukan cincin elips [y, radius_x, radius_z, geser_z] menjadi permukaan halus.
static func loft(rings: Array, segments := 20) -> ArrayMesh:
	if coarse:
		segments = mini(segments, 12)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var index := PackedInt32Array()
	for r in rings.size():
		var ring: Array = rings[r]
		var below: Array = rings[maxi(0, r - 1)]
		var above: Array = rings[mini(rings.size() - 1, r + 1)]
		var slope: float = (((below[1] + below[2]) - (above[1] + above[2])) * 0.5) / maxf(0.001, above[0] - below[0])
		for s in segments + 1:
			var a := TAU * s / segments
			v.append(Vector3(cos(a) * ring[1], ring[0], sin(a) * ring[2] + ring[3]))
			n.append(Vector3(cos(a) / maxf(0.01, ring[1]), 0, sin(a) / maxf(0.01, ring[2])).normalized().lerp(Vector3.UP * signf(slope), minf(0.8, absf(slope) * 0.5)).normalized())
	var row := segments + 1
	for r in rings.size() - 1:
		for s in segments:
			var i := r * row + s
			index.append_array(PackedInt32Array([i, i + 1, i + row, i + 1, i + row + 1, i + row]))
	for cap in [0, rings.size() - 1]:
		var center := v.size()
		var ring: Array = rings[cap]
		var up := Vector3.DOWN if cap == 0 else Vector3.UP
		v.append(Vector3(0, ring[0], ring[3]))
		n.append(up)
		var start := v.size()
		for s in segments + 1:
			v.append(v[cap * row + s])
			n.append(up)
		for s in segments:
			if cap == 0:
				index.append_array(PackedInt32Array([center, start + s + 1, start + s]))
			else:
				index.append_array(PackedInt32Array([center, start + s, start + s + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Garis halus melalui titik kendali (Catmull-Rom).
static func curve(control: Array, steps: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var last := control.size() - 1
	for i in steps:
		var t := float(i) / (steps - 1) * last
		var k := mini(int(t), last - 1)
		var a: Vector3 = control[maxi(0, k - 1)]
		var d: Vector3 = control[mini(last, k + 2)]
		out.append((control[k] as Vector3).cubic_interpolate(control[k + 1], a, d, t - k))
	return out


## Pipa berpenampang bulat mengikuti garis, tebalnya boleh berubah.
static func sweep(path, radii: Array, sides := 8) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var index := PackedInt32Array()
	var count: int = path.size()
	var side := Vector3.ZERO
	for i in count:
		var forward: Vector3 = (path[mini(count - 1, i + 1)] - path[maxi(0, i - 1)]).normalized()
		if i == 0:
			side = forward.cross(Vector3.UP if absf(forward.y) < 0.9 else Vector3.RIGHT)
		# Arah samping dibawa dari cincin sebelumnya supaya pipa tidak terpuntir.
		side = (side - forward * side.dot(forward)).normalized()
		var up := forward.cross(side)
		for s in sides + 1:
			var a := TAU * s / sides
			var out := side * cos(a) + up * sin(a)
			v.append(path[i] + out * float(radii[i]))
			n.append(out)
	var row := sides + 1
	for i in count - 1:
		for s in sides:
			var k := i * row + s
			index.append_array(PackedInt32Array([k, k + row, k + 1, k + 1, k + row, k + row + 1]))
	for end in [0, count - 1]:
		if float(radii[end]) < 0.002:
			continue
		var out: Vector3 = (path[0] - path[1] if end == 0 else path[count - 1] - path[count - 2]).normalized()
		var start := v.size()
		for s in sides:
			v.append(v[end * row + s])
			n.append(out)
		for s in range(1, sides - 1):
			index.append_array(PackedInt32Array([start, start + s, start + s + 1] if end == 0 else [start, start + s + 1, start + s]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Tungkai meruncing dari a ke b dengan sendi membulat.
static func limb(parent: Node3D, a: Vector3, b: Vector3, r1: float, r2: float, material: Material) -> void:
	var dir := b - a
	var cyl := CylinderMesh.new()
	cyl.bottom_radius = r1
	cyl.top_radius = r2
	cyl.height = dir.length()
	cyl.radial_segments = 8 if coarse else 16
	cyl.rings = 0
	cyl.cap_top = false
	cyl.cap_bottom = false
	var n := MeshInstance3D.new()
	n.mesh = cyl
	n.material_override = material
	n.transform = Transform3D(Basis(Quaternion(Vector3.UP, dir.normalized())), (a + b) * 0.5)
	parent.add_child(n)
	ball(parent, a, r1, material)
	ball(parent, b, r2, material)


static func ball(parent: Node3D, pos: Vector3, radius: float, material: Material, scale := Vector3.ONE) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 8 if coarse else 14
	s.rings = 4 if coarse else 8
	return node(parent, s, material, pos, Vector3.ZERO, scale)


static func rod(parent: Node3D, radius: float, length: float, pos: Vector3, material: Material, rot := Vector3(PI / 2, 0, 0), segments := 18) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = length
	c.radial_segments = mini(segments, 8) if coarse else segments
	c.rings = 0
	return node(parent, c, material, pos, rot)


## Gabungkan semua bagian menjadi satu mesh per material agar ringan digambar.
static func bake(source: Node3D) -> ArrayMesh:
	var groups := {}
	_collect(source, Transform3D.IDENTITY, groups)
	groups = _merge_flat(groups)
	var mesh := ArrayMesh.new()
	for material in groups:
		var g: Dictionary = groups[material]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = g["v"]
		arrays[Mesh.ARRAY_NORMAL] = g["n"]
		arrays[Mesh.ARRAY_INDEX] = g["i"]
		if g.has("c"):
			arrays[Mesh.ARRAY_COLOR] = g["c"]
		if g.has("uv"):
			arrays[Mesh.ARRAY_TEX_UV] = g["uv"]
		if material != null and material.has_meta("unwrap"):
			arrays = _unwrap(g)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	return mesh


## Material warna polos dengan kilap serupa digabung: warnanya pindah ke vertex.
static func _merge_flat(groups: Dictionary) -> Dictionary:
	var out := {}
	for material in groups:
		var m := material as StandardMaterial3D
		var ours := m != null and _flat.values().has(m)
		if m == null or m.albedo_texture != null or m.normal_texture != null or m.emission_enabled or (m.vertex_color_use_as_albedo and not ours) \
				or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED \
				or m.cull_mode != BaseMaterial3D.CULL_BACK:
			out[material] = groups[material]
			continue
		var rough := snappedf(m.roughness, 0.3)
		var metal := snappedf(m.metallic, 0.4)
		var flat_light := m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
		var key := "%.2f|%.2f|%d" % [rough, metal, int(flat_light)]
		if not _flat.has(key):
			var shared := StandardMaterial3D.new()
			shared.vertex_color_use_as_albedo = true
			shared.vertex_color_is_srgb = true
			shared.roughness = rough
			shared.metallic = metal
			shared.shading_mode = m.shading_mode
			_flat[key] = shared
		var target: Material = _flat[key]
		if not out.has(target):
			out[target] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "i": PackedInt32Array(), "c": PackedColorArray()}
		var g: Dictionary = out[target]
		var src: Dictionary = groups[material]
		var base: int = g["v"].size()
		var indices: PackedInt32Array = g["i"]
		for i in src["i"]:
			indices.append(base + i)
		g["i"] = indices
		var colors: PackedColorArray
		if ours:
			colors = src["c"]
		else:
			colors = PackedColorArray()
			colors.resize(src["v"].size())
			colors.fill(m.albedo_color)
		for part in [["v", src["v"]], ["n", src["n"]], ["c", colors]]:
			var array = g[part[0]]
			array.append_array(part[1])
			g[part[0]] = array
	return out


static var _flat := {}


static func _collect(node3d: Node3D, xform: Transform3D, groups: Dictionary) -> void:
	for child in node3d.get_children():
		if not child is Node3D:
			continue
		var t: Transform3D = xform * child.transform
		if child is MeshInstance3D and child.mesh != null:
			var normal_basis: Basis = t.basis.inverse().transposed()
			for s in child.mesh.get_surface_count():
				var material: Material = child.material_override if child.material_override else child.mesh.surface_get_material(s)
				if not groups.has(material):
					groups[material] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "i": PackedInt32Array()}
				var g: Dictionary = groups[material]
				var arrays: Array = child.mesh.surface_get_arrays(s)
				var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
				var base: int = g["v"].size()
				if arrays[Mesh.ARRAY_COLOR] != null and not (arrays[Mesh.ARRAY_COLOR] as PackedColorArray).is_empty():
					if not g.has("c"):
						g["c"] = PackedColorArray()
					var out_c: PackedColorArray = g["c"]
					out_c.append_array(arrays[Mesh.ARRAY_COLOR])
					g["c"] = out_c
				if arrays[Mesh.ARRAY_TEX_UV] != null and material is ShaderMaterial and not material.has_meta("unwrap"):
					if not g.has("uv"):
						g["uv"] = PackedVector2Array()
					var out_uv: PackedVector2Array = g["uv"]
					out_uv.append_array(arrays[Mesh.ARRAY_TEX_UV])
					g["uv"] = out_uv
				var out_v: PackedVector3Array = g["v"]
				var out_n: PackedVector3Array = g["n"]
				var out_i: PackedInt32Array = g["i"]
				out_v.append_array(t * verts)
				for normal in normals:
					out_n.append((normal_basis * normal).normalized())
				for index in indices:
					out_i.append(base + index)
				g["v"] = out_v
				g["n"] = out_n
				g["i"] = out_i
		_collect(child, t, groups)


## UV dan tangent dari arah muka terbesar (1 satuan UV = 1 meter), dibuat sekali
## di sini supaya shader cukup membaca satu tekstur per piksel.
static func _unwrap(g: Dictionary) -> Array:
	var src_v: PackedVector3Array = g["v"]
	var src_n: PackedVector3Array = g["n"]
	var src_i: PackedInt32Array = g["i"]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var tan := PackedFloat32Array()
	var index := PackedInt32Array()
	var seen := {}
	for t in range(0, src_i.size(), 3):
		var a := src_v[src_i[t]]
		var face := (src_v[src_i[t + 2]] - a).cross(src_v[src_i[t + 1]] - a)
		var size := face.abs()
		var axis := 0
		if size.y >= size.x and size.y >= size.z:
			# Atap: baris genteng mengikuti arah miring.
			axis = 2 if size.x > size.z and size.x > size.y * 0.1 else 1
		elif size.x < size.z:
			axis = 3
		var flip := 1.0
		match axis:
			0: flip = signf(face.x)
			1: flip = -1.0 if face.z < -size.y * 0.1 else 1.0
			2: flip = signf(face.x)
			3: flip = signf(face.z)
		for k in 3:
			var i := src_i[t + k]
			var key := i * 8 + axis * 2 + int(flip > 0.0)
			if not seen.has(key):
				seen[key] = v.size()
				var p := src_v[i]
				var normal := src_n[i]
				var side := Vector3.RIGHT
				var coord := Vector2.ZERO
				match axis:
					0:
						side = Vector3(0, 0, -flip)
						coord = Vector2(-p.z * flip, -p.y)
					1:
						side = Vector3(flip, 0, 0)
						coord = Vector2(p.x * flip, p.z * flip)
					2:
						side = Vector3(0, 0, -flip)
						coord = Vector2(-p.z * flip, p.x * flip)
					3:
						side = Vector3(flip, 0, 0)
						coord = Vector2(p.x * flip, -p.y)
				var tangent := (side - normal * side.dot(normal)).normalized()
				v.append(p)
				n.append(normal)
				uv.append(coord)
				tan.append_array([tangent.x, tangent.y, tangent.z, 1.0])
			index.append(seen[key])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TANGENT] = tan
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = index
	return arrays
