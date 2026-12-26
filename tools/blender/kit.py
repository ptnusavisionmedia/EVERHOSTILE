"""Bengkel senjata untuk Blender (tanpa jendela). Dipakai oleh build_weapons.py.

Koordinat sama dengan game: X kanan, Y atas, laras ke -Z. Profil samping memakai (z, y).
Satu bahan = warna, kasar, jenis dan nyala; artinya ada di shaders/relic.gdshaderinc.
"""
import math
import random
import struct

import bpy
import bmesh
import numpy as np
from mathutils import Euler, Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

import alive

PLAIN, METAL, PEARL, CLEAN, TINTED = 0.0, 0.5, 1.0, -0.5, -1.0
LOW = False          # True saat membuat versi arena
PARTS = []
MATS = {}


class Mat:
    def __init__(self, color, rough, kind=PLAIN, glow=0.0, wear=None, paint=None):
        self.rgb = np.array([int(color[i:i + 2], 16) / 255 for i in (0, 2, 4)])
        self.rough, self.kind, self.glow, self.paint = rough, kind, glow, paint
        # Tepi yang sering tergesek: lebih terang dan lebih licin.
        self.worn = None
        if wear:
            self.worn = Mat(wear, max(0.12, rough - 0.14), kind, glow)
        self.name = "m%d" % len(MATS)
        MATS[self.name] = self
        self.slot = bpy.data.materials.new(self.name)


def reset(low):
    global LOW
    LOW = low
    PARTS.clear()
    MATS.clear()
    alive.reset()
    bpy.ops.wm.read_factory_settings(use_empty=True)


def core(ob):
    """Bagian kecil yang menentukan bentuk: tidak ikut dibuang dari versi arena."""
    ob["core"] = True
    return ob


def _sides(n):
    return max(5, round(n * 0.32)) if LOW else n


def _add(bm, mat, bevel=0.0, seg=2, small=False, keep=True):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new("part")
    bm.to_mesh(mesh)
    bm.free()
    ob = bpy.data.objects.new("part", mesh)
    bpy.context.scene.collection.objects.link(ob)
    if mat is not None:
        mesh.materials.append(mat.slot)
        mesh.materials.append((mat.worn or mat).slot)
    ob["bevel"], ob["seg"], ob["small"] = bevel, seg, small
    if keep and mat is not None:
        PARTS.append(ob)
    return ob


def _place(bm, pos, rot):
    m = Matrix.Translation(Vector(pos)) @ Euler(rot).to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)


# --- Bentuk dasar ------------------------------------------------------------

def soft(points, rounds=2, k=0.22):
    """Sudut dipotong berulang (Chaikin) supaya garis luarnya mengalir."""
    if LOW:
        rounds = min(rounds, 1)
    for _ in range(rounds):
        out = []
        for i, a in enumerate(points):
            b = points[(i + 1) % len(points)]
            out.append(tuple(p + (q - p) * k for p, q in zip(a, b)))
            out.append(tuple(p + (q - p) * (1 - k) for p, q in zip(a, b)))
        points = out
    return points


def _prism(points, make, a, b):
    bm = bmesh.new()
    one = [bm.verts.new(make(p, a)) for p in points]
    two = [bm.verts.new(make(p, b)) for p in points]
    bm.faces.new(one)
    bm.faces.new(reversed(two))
    for i in range(len(points)):
        j = (i + 1) % len(points)
        bm.faces.new((one[i], two[i], two[j], one[j]))
    return bm


def plate(points, width, mat, bevel=0.004, x=0.0, seg=2, small=False):
    """Pelat dari garis luar samping (z, y), tebalnya ke arah X."""
    bm = _prism(points, lambda p, w: (w, p[1], p[0]), x - width / 2, x + width / 2)
    return _add(bm, mat, bevel, seg, small)


def rail(section, z0, z1, mat, bevel=0.002, y=0.0, x=0.0, seg=2):
    """Penampang (x, y) ditarik sepanjang laras."""
    bm = _prism(section, lambda p, z: (p[0] + x, p[1] + y, z), z0, z1)
    return _add(bm, mat, bevel, seg)


def box(size, pos, mat, bevel=0.003, rot=(0, 0, 0), seg=2, small=False):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    _place(bm, pos, rot)
    return _add(bm, mat, min(bevel, min(size) * 0.45), seg, small)


FACING = {"z": (0, 0, 0), "x": (0, math.pi / 2, 0), "y": (-math.pi / 2, 0, 0)}


def lathe(profile, mat, pos=(0, 0, 0), axis="z", sides=32, squash=(1, 1), rot=None, fn=None):
    """Bubut: [(maju, jari-jari)]. Maju = ke -Z. Jari-jari 0 menutup ujungnya."""
    n = _sides(sides)
    bm = bmesh.new()
    rings = []
    for d, r in profile:
        if r <= 1e-6:
            rings.append([bm.verts.new((0, 0, -d))])
            continue
        ring = []
        for i in range(n):
            a = math.tau * i / n
            q = r * (fn(a, d) if fn else 1.0)
            ring.append(bm.verts.new((math.cos(a) * q * squash[0], math.sin(a) * q * squash[1], -d)))
        rings.append(ring)
    for one, two in zip(rings, rings[1:]):
        if len(one) == 1 and len(two) == 1:
            continue
        for i in range(n):
            j = (i + 1) % n
            if len(one) == 1:
                bm.faces.new((one[0], two[i], two[j]))
            elif len(two) == 1:
                bm.faces.new((one[i], two[0], one[j]))
            else:
                bm.faces.new((one[i], two[i], two[j], one[j]))
    for ring, flip in ((rings[0], False), (rings[-1], True)):
        if len(ring) > 1:
            bm.faces.new(reversed(ring) if flip else ring)
    _place(bm, pos, rot if rot else FACING[axis])
    return _add(bm, mat)


def cyl(r, length, pos, mat, axis="z", sides=24, chamfer=0.0015, rot=None):
    c = min(chamfer, r * 0.4, length * 0.4)
    h = length / 2
    return lathe([(-h, 0), (-h, r - c), (-h + c, r), (h - c, r), (h, r - c), (h, 0)], mat, pos, axis, sides, rot=rot)


def pipe(r, bore, z0, z1, mat, x=0.0, y=0.0, sides=28, chamfer=0.002, deep=0.05):
    """Laras berlubang; z0 pangkal, z1 mulut (lebih negatif)."""
    c = chamfer
    L = z0 - z1
    return lathe([(0, 0), (0, r), (L - c, r), (L, r - c), (L, bore + c * 0.6), (L - c, bore), (L - deep, bore), (L - deep, 0)], mat, (x, y, z0), "z", sides)


def ring(r, thick, pos, mat, axis="z", sides=28, tube=8, rot=None, wide=1.0):
    n, k = _sides(sides), max(4, _sides(tube)) if LOW else tube
    bm = bmesh.new()
    grid = [[bm.verts.new(((r + math.cos(b) * thick) * math.cos(a), (r + math.cos(b) * thick) * math.sin(a), math.sin(b) * thick * wide))
             for b in (math.tau * j / k for j in range(k))] for a in (math.tau * i / n for i in range(n))]
    for i in range(n):
        for j in range(k):
            bm.faces.new((grid[i][j], grid[(i + 1) % n][j], grid[(i + 1) % n][(j + 1) % k], grid[i][(j + 1) % k]))
    _place(bm, pos, rot if rot else FACING[axis])
    return _add(bm, mat)


def ball(pos, r, mat, scale=(1, 1, 1), rot=(0, 0, 0), sub=3, small=False):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1 if LOW else sub, radius=r)
    bmesh.ops.scale(bm, vec=scale, verts=bm.verts)
    _place(bm, pos, rot)
    return _add(bm, mat, small=small)


def spline(points, steps):
    """Catmull-Rom melewati semua titik."""
    if LOW:
        steps = max(len(points), round(steps * 0.4))
    p = [Vector(q) for q in points]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for i in range(steps + 1):
        t = i / steps * (len(points) - 1)
        k = min(int(t), len(points) - 2)
        f = t - k
        a, b, c, d = p[k:k + 4]
        out.append(0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return out


def _lerp_list(values, t):
    f = t * (len(values) - 1)
    k = min(int(f), len(values) - 2)
    return values[k] + (values[k + 1] - values[k]) * (f - k)


def sweep(points, radii, mat, steps=0, sides=10, flat=(1, 1), up=None, fn=None, small=False):
    """Tabung sepanjang jalur. `flat` memipihkan penampang; `fn(sudut, t)` mengubah jari-jari."""
    path = spline(points, steps) if steps else [Vector(p) for p in points]
    n = _sides(sides) if sides > 5 else sides
    bm = bmesh.new()
    rings = []
    side = None
    for i, at in enumerate(path):
        way = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        if side is None:
            ref = Vector(up) if up else (Vector((0, 1, 0)) if abs(way.y) < 0.9 else Vector((1, 0, 0)))
            side = way.cross(ref).normalized()
        side = (side - way * side.dot(way)).normalized()
        over = side.cross(way)
        t = i / (len(path) - 1)
        r = _lerp_list(radii, t)
        rings.append([bm.verts.new(at + (side * math.cos(a) * flat[0] + over * math.sin(a) * flat[1]) * max(r, 1e-4) * (fn(a, t) if fn else 1.0))
                      for a in (math.tau * k / n for k in range(n))])
    for one, two in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((one[i], two[i], two[j], one[j]))
    bm.faces.new(rings[0])
    bm.faces.new(reversed(rings[-1]))
    return _add(bm, mat, small=small)


def spike(a, b, r, mat, sides=7, bend=(0, 0, 0)):
    a, b = Vector(a), Vector(b)
    return sweep([a, a.lerp(b, 0.45) + Vector(bend), b], [r, r * 0.62, 0.0003], mat, 0 if LOW else 6, sides)


def crystal(a, b, r, mat, sides=6, twist=0.0):
    """Kristal bersegi dengan bidang tajam."""
    sides = max(4, sides - 2) if LOW else sides
    a, b = Vector(a), Vector(b)
    way = (b - a).normalized()
    side = way.orthogonal().normalized()
    over = way.cross(side)
    bm = bmesh.new()
    rings = []
    for t, k in ((0, 0.6), (0.18, 1.0), (0.66, 0.84)):
        rings.append([bm.verts.new(a.lerp(b, t) + (side * math.cos(q) + over * math.sin(q)) * r * k)
                      for q in (math.tau * i / sides + twist * t for i in range(sides))])
    tip = bm.verts.new(b)
    for one, two in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new((one[i], two[i], two[j], one[j]))
    for i in range(sides):
        bm.faces.new((rings[-1][i], tip, rings[-1][(i + 1) % sides]))
    bm.faces.new(rings[0])
    ob = _add(bm, mat, r * 0.05, 1)
    ob["flat"] = True
    return ob


def blade(stations, mat, edge, bevel=0.0):
    """Bilah berpenampang nyata. Tiap stasiun: (z, punggung, garis asah, mata, tebal)."""
    bm = bmesh.new()
    rings = []
    for z, top, grind, cut, t in stations:
        h = t / 2
        s = top - min(0.004, (top - grind) * 0.3)
        rings.append([bm.verts.new(p) for p in ((-h * 0.5, top, z), (-h, s, z), (-h, grind, z), (0, cut, z), (h, grind, z), (h, s, z), (h * 0.5, top, z))])
    faces = []
    for one, two in zip(rings, rings[1:]):
        for i in range(7):
            j = (i + 1) % 7
            f = bm.faces.new((one[i], two[i], two[j], one[j]))
            if i in (2, 3):
                faces.append(f)
    bm.faces.new(rings[0])
    bm.faces.new(reversed(rings[-1]))
    for f in faces:
        f.material_index = 1
    ob = _add(bm, mat)
    ob.data.materials[1] = edge.slot
    ob["flat"] = 22
    return ob


def studs(corners, nx, ny, height, mat, x=0.0, side=1):
    """Tekstur anti selip: kisi piramida kecil pada bidang samping. Sudut (z, y) berurutan keliling."""
    if LOW:
        return None
    a, b, c, d = [Vector((0, p[1], p[0])) for p in corners]
    bm = bmesh.new()
    at = lambda u, v: a.lerp(b, u).lerp(d.lerp(c, u), v) + Vector((x, 0, 0))
    for i in range(nx):
        for j in range(ny):
            q = [bm.verts.new(at((i + u) / nx, (j + v) / ny)) for u, v in ((0.08, 0.08), (0.92, 0.08), (0.92, 0.92), (0.08, 0.92))]
            top = bm.verts.new(at((i + 0.5) / nx, (j + 0.5) / ny) + Vector((side * height, 0, 0)))
            for k in range(4):
                bm.faces.new((q[k], q[(k + 1) % 4], top) if side > 0 else (q[(k + 1) % 4], q[k], top))
    mesh = bpy.data.meshes.new("studs")
    # Arah muka sudah benar; tidak dihitung ulang karena pelatnya terbuka.
    bm.normal_update()
    if bm.faces[:][0].normal.x * side < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    ob = bpy.data.objects.new("studs", mesh)
    bpy.context.scene.collection.objects.link(ob)
    mesh.materials.append(mat.slot)
    ob["bevel"], ob["seg"], ob["small"], ob["flat"] = 0.0, 1, True, True
    PARTS.append(ob)
    return ob


def text(word, z, y, size, mat, x, side=1, raise_=0.0012):
    """Tulisan timbul di sisi senjata."""
    if LOW:
        return None
    c = bpy.data.curves.new("t", "FONT")
    c.body, c.size, c.extrude, c.align_x, c.align_y = word, size, raise_, "CENTER", "CENTER"
    c.resolution_u = 2
    ob = bpy.data.objects.new("t", c)
    bpy.context.scene.collection.objects.link(ob)
    mesh = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(ob)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    m = Matrix(((0, 0, side, x), (0, 1, 0, y), (-side, 0, 0, z), (0, 0, 0, 1)))
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
    ob = _add(bm, mat, small=True)
    ob["flat"] = True
    return ob


def sheet(rows, mat, thick=0.0025):
    """Selaput tipis dari kisi titik: sirip, sayap, kain."""
    if LOW:
        rows = [r[::2] if len(r) > 4 else r for r in (rows[::2] + ([rows[-1]] if len(rows) % 2 == 0 else []) if len(rows) > 3 else rows)]
    bm = bmesh.new()
    grid = [[bm.verts.new(p) for p in r] for r in rows]
    for one, two in zip(grid, grid[1:]):
        for i in range(len(one) - 1):
            bm.faces.new((one[i], one[i + 1], two[i + 1], two[i]))
    ob = _add(bm, mat)
    _apply(ob, "SOLIDIFY", thickness=thick, offset=0.0, use_even_offset=False)
    ob["bevel"], ob["seg"], ob["small"], ob["smooth"] = 0.0, 1, False, False
    return ob


def fan(ribs, mat, thick=0.0025, dip=0.18, across=6):
    """Selaput di antara tulang-tulang; tepinya melengkung masuk seperti sayap kelelawar."""
    curves = [spline(r, 8) for r in ribs]
    for one, two in zip(curves, curves[1:]):
        rows = []
        for i in range(len(one)):
            t = i / (len(one) - 1)
            row = []
            for k in range(across + 1):
                u = k / across
                sag = 1.0 - dip * 4 * u * (1 - u) * t
                a = one[0].lerp(one[i], sag) if i else one[0]
                b = two[0].lerp(two[i], sag) if i else two[0]
                row.append(a.lerp(b, u))
            rows.append(row)
        if (rows[0][0] - rows[0][-1]).length < 1e-4:
            rows = rows[1:]
        sheet(rows, mat, thick)


def runes(count, z0, z1, y, size, mat, x, seed=1, both=True):
    """Deret aksara buatan yang menyala."""
    if LOW:
        return
    rng = random.Random(seed)
    dots = [(-0.5, 1), (0.5, 1), (-0.5, 0), (0.5, 0), (-0.5, -1), (0.5, -1), (0, 0.5), (0, -0.5)]
    for i in range(count):
        z = z0 + (z1 - z0) * (i / max(1, count - 1))
        strokes = [(4, 0)] + [tuple(rng.sample(range(8), 2)) for _ in range(2)]
        for a, b in strokes:
            p, q = dots[a], dots[b]
            for s in ((1, -1) if both else (1,)):
                A = Vector((s * x, y + p[1] * size, z + p[0] * size))
                B = Vector((s * x, y + q[1] * size, z + q[0] * size))
                d = B - A
                box((0.0016, size * 0.24, d.length + size * 0.2), tuple((A + B) / 2), mat, 0, (-math.atan2(d.y, d.z), 0, 0), small=True)


# --- Operasi -----------------------------------------------------------------

def _apply(ob, kind, **settings):
    m = ob.modifiers.new("m", kind)
    for k, v in settings.items():
        setattr(m, k, v)
    dep = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(ob.evaluated_get(dep), preserve_all_data_layers=True, depsgraph=dep)
    ob.modifiers.clear()
    old = ob.data
    ob.data = mesh
    bpy.data.meshes.remove(old)
    return ob


def cut(ob, *tools, detail=True):
    """Potong `ob` dengan bentuk lain. Potongan kecil dilewati pada versi arena."""
    if LOW and detail:
        for t in tools:
            bpy.data.objects.remove(t)
        return ob
    for t in tools:
        _apply(ob, "BOOLEAN", operation="DIFFERENCE", object=t, solver="EXACT")
        bpy.data.objects.remove(t)
    return ob


def fuse(obs, voxel=0.004, smooth=6, mat=None, tris=6000, bump=None):
    """Lebur beberapa bentuk menjadi satu kulit organik, seperti tanah liat."""
    base = obs[0]
    bm = bmesh.new()
    for o in obs:
        bm.from_mesh(o.data)
        if o in PARTS:
            PARTS.remove(o)
    slot = mat.slot if mat else base.data.materials[0]
    for o in obs:
        bpy.data.objects.remove(o)
    mesh = bpy.data.meshes.new("fused")
    bm.to_mesh(mesh)
    bm.free()
    ob = bpy.data.objects.new("fused", mesh)
    bpy.context.scene.collection.objects.link(ob)
    _apply(ob, "REMESH", mode="VOXEL", voxel_size=voxel * (1.7 if LOW else 1.0), use_smooth_shade=True)
    if smooth:
        _apply(ob, "SMOOTH", factor=0.5, iterations=max(1, smooth // (2 if LOW else 1)))
    if bump and not LOW:
        me = ob.data
        co = np.zeros(len(me.vertices) * 3)
        no = np.zeros(len(me.vertices) * 3)
        me.vertices.foreach_get("co", co)
        me.vertices.foreach_get("normal", no)
        co, no = co.reshape(-1, 3), no.reshape(-1, 3)
        d = np.array([bump(Vector(c), Vector(n)) for c, n in zip(co, no)])
        me.vertices.foreach_set("co", (co + no * d[:, None]).ravel())
        me.update()
    ob.data.materials.clear()
    ob.data.materials.append(slot)
    count = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    goal = tris * (0.12 if LOW else 1.0)
    if count > goal:
        _apply(ob, "DECIMATE", ratio=goal / count)
    ob["bevel"], ob["seg"], ob["small"], ob["smooth"] = 0.0, 1, False, True
    PARTS.append(ob)
    return ob


def mirror(make):
    """Panggil `make(sisi)` untuk kanan (+1) dan kiri (-1)."""
    for s in (1, -1):
        make(s)


# --- Hasil akhir --------------------------------------------------------------

def _finish(ob):
    if ob["bevel"] > 0 and not LOW:
        _apply(ob, "BEVEL", width=ob["bevel"], segments=ob["seg"], limit_method="ANGLE", angle_limit=math.radians(38),
               material=1 if len(ob.data.materials) > 1 else -1, use_clamp_overlap=True, miter_outer="MITER_ARC")
    me = ob.data
    flat = ob.get("flat", False)
    if flat is True:
        me.shade_flat()
        return
    me.shade_smooth()
    if not ob.get("smooth"):
        me.set_sharp_from_angle(angle=math.radians(flat if flat else 42))
        _apply(ob, "WEIGHTED_NORMAL", keep_sharp=True, weight=60)


def _occlusion(tris, pts, nrm, reach, rays):
    tree = BVHTree.FromPolygons([tuple(p) for p in tris.reshape(-1, 3)], [(i, i + 1, i + 2) for i in range(0, len(tris) * 3, 3)])
    rng = random.Random(3)
    dirs = []
    for i in range(rays):
        u, a = (i + 0.5) / rays, i * 2.399963 + rng.random() * 0.2
        r = math.sqrt(u)
        dirs.append((r * math.cos(a), r * math.sin(a), math.sqrt(1 - u)))
    out = np.ones(len(pts))
    for k, (p, n) in enumerate(zip(pts, nrm)):
        n = Vector(n)
        t = n.orthogonal().normalized()
        b = n.cross(t)
        o = Vector(p) + n * 0.0008
        lost = 0.0
        for x, y, z in dirs:
            hit = tree.ray_cast(o, t * x + b * y + n * z, reach)
            if hit[0] is not None:
                lost += 1.0 - (hit[3] / reach) * 0.75
        out[k] = 1.0 - lost / rays
    return out


def export(path, budget, least=0):
    """Satukan semua bagian, panggang bayangan celah ke warna, lalu tulis berkas mentah untuk Godot."""
    for ob in list(PARTS):
        if LOW and (ob["small"] or max(ob.dimensions) < 0.022):
            PARTS.remove(ob)
            continue
        _finish(ob)
    tris = lambda o: sum(len(p.vertices) - 2 for p in o.data.polygons)
    if LOW:
        # Bagian terkecil tidak terbaca dari kamera arena: dibuang lebih dulu, baru bentuk besarnya disederhanakan.
        for ob in sorted([o for o in PARTS if not o.get("core")], key=lambda o: sorted(o.dimensions)[1] * max(o.dimensions)):
            if sum(map(tris, PARTS)) <= budget * 1.25 or max(ob.dimensions) > 0.13:
                break
            PARTS.remove(ob)
    for _ in range(4):
        total = sum(map(tris, PARTS))
        if total <= budget:
            break
        least = least or (24 if LOW else 150)
        heavy = [o for o in PARTS if tris(o) > least and (LOW or not o.get("keep"))]
        spare = sum(map(tris, heavy))
        if not spare:
            break
        ratio = max(0.3, (budget * 0.98 - (total - spare)) / spare)
        for ob in heavy:
            soft_skin = ob.get("smooth")
            _apply(ob, "DECIMATE", ratio=max(ratio ** 0.5 if soft_skin and not LOW else ratio, least * 0.8 / tris(ob)))
            if soft_skin:
                ob.data.shade_smooth()
            elif ob.get("flat") is not True:
                ob.data.shade_smooth()
                ob.data.set_sharp_from_angle(angle=math.radians(50))
    pos, nrm, col, info, act = [], [], [], [], []
    for ob in PARTS:
        me = ob.data
        me.calc_loop_triangles()
        n = len(me.loop_triangles)
        loops = np.zeros(n * 3, dtype=np.int64)
        me.loop_triangles.foreach_get("loops", loops)
        slots = np.zeros(n, dtype=np.int64)
        me.loop_triangles.foreach_get("material_index", slots)
        verts = np.zeros(len(me.loops), dtype=np.int64)
        me.loops.foreach_get("vertex_index", verts)
        co = np.zeros(len(me.vertices) * 3)
        me.vertices.foreach_get("co", co)
        cn = np.zeros(len(me.loops) * 3)
        me.corner_normals.foreach_get("vector", cn)
        p = co.reshape(-1, 3)[verts[loops]]
        q = cn.reshape(-1, 3)[loops]
        c = np.zeros((n * 3, 4))
        u = np.zeros((n * 3, 2))
        names = [m.name for m in me.materials]
        for s in np.unique(slots):
            m = MATS[names[min(s, len(names) - 1)]]
            pick = np.repeat(slots == s, 3)
            c[pick, :3], c[pick, 3], u[pick] = m.rgb, m.glow, (m.rough, m.kind)
            if m.paint:
                # Cat boleh mengembalikan 4 angka; angka keempat adalah nyala (retakan lava, bintik cahaya).
                shade = np.array([np.clip(m.paint(Vector(a), Vector(b), m.rgb), 0, 1) for a, b in zip(p[pick], q[pick])])
                c[np.ix_(pick, range(shade.shape[1]))] = shade
        pos.append(p); nrm.append(q); col.append(c); info.append(u)
        act.append(np.concatenate(alive.solve(ob, p), axis=1))
    pos, nrm, col, info, act = map(np.concatenate, (pos, nrm, col, info, act))
    size = np.linalg.norm(np.cross(pos[1::3] - pos[0::3], pos[2::3] - pos[0::3]), axis=1)
    good = np.repeat(size > 1e-10, 3)
    pos, nrm, col, info, act = pos[good], nrm[good], col[good], info[good], act[good]
    key = np.concatenate([np.round(pos, 5), np.round(nrm, 2), np.round(col, 3), np.round(info, 2)], axis=1)
    moving = bool(np.abs(act).max() > 0)
    if moving:
        key = np.concatenate([key, np.round(act, 4)], axis=1)
    _, first, index = np.unique(key, axis=0, return_index=True, return_inverse=True)
    index = index.reshape(-1, 3)[:, ::-1]          # Godot: muka depan searah jarum jam
    v, n, c, u = pos[first], nrm[first], col[first], info[first]
    ao = _occlusion(pos.reshape(-1, 3, 3), v, n, 0.07, 20 if LOW else 36)
    lit = c[:, 3] < 0.5
    c[lit, :3] *= (0.34 + 0.66 * np.clip(ao[lit], 0, 1) ** 1.15)[:, None]
    with open(path, "wb") as f:
        f.write(struct.pack("<ii", len(v), index.size))
        f.write(v.astype("<f4").tobytes())
        f.write(n.astype("<f4").tobytes())
        f.write(np.clip(c, 0, 1).astype("<f4").tobytes())
        f.write(u.astype("<f4").tobytes())
        f.write(index.astype("<i4").tobytes())
        if moving:
            # Hanya senjata yang bergerak membawa data ini; bentuknya sama dengan CUSTOM0..2 di Godot.
            a = act[first]
            f.write(a[:, :4].astype("<f2").tobytes())
            f.write(a[:, 4:8].astype("<f2").tobytes())
            f.write(np.round(a[:, 8:] * 127).astype("i1").tobytes())
    lo, hi = v.min(0), v.max(0)
    print("%s: %d segitiga, %d titik, z %.3f..%.3f, y %.3f..%.3f, lebar %.3f" % (path.split("/")[-1], len(index), len(v), lo[2], hi[2], lo[1], hi[1], hi[0] - lo[0]))
