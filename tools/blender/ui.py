"""Semua gambar antarmuka, dimodelkan 3D lalu dirender di Blender.

    blender -b -P tools/blender/ui.py -- <folder mentah>
    python tools/make_ui.py <folder mentah>

Bahannya mengikuti pemakaman: papan peti mati untuk panel, batu nisan bertepi kuningan untuk tombol,
medali batu bergelang emas untuk tombol sentuh, tulang gading untuk ikon. Satuan dunia = piksel
logika; tiap gambar dirender SKALA kali lebih rapat supaya tetap tajam di layar HP."""
import math
import os
import sys

import bpy
import bmesh
from mathutils import Matrix, Vector

OUT = sys.argv[sys.argv.index("--") + 1]
SKALA = 3


def linear(text, a=1.0):
    def f(c):
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return tuple(f(int(text[i:i + 2], 16) / 255) for i in (0, 2, 4)) + (a,)


_mats = {}


def mat(color, rough=0.6, metal=0.0, glow=0.0):
    key = (color, rough, metal, glow)
    if key not in _mats:
        m = bpy.data.materials.new("m%d" % len(_mats))
        m.use_nodes = True
        p = m.node_tree.nodes["Principled BSDF"]
        p.inputs["Base Color"].default_value = linear(color)
        p.inputs["Roughness"].default_value = rough
        p.inputs["Metallic"].default_value = metal
        if glow:
            p.inputs["Emission Color"].default_value = linear(color)
            p.inputs["Emission Strength"].default_value = glow
        _mats[key] = m
    return _mats[key]


GOLD = ("e8b04a", 0.34, 0.75)
BRASS = ("b8893f", 0.4, 0.7)
IRON = ("8b8296", 0.42, 0.65)
INK = ("140f12", 0.8, 0.0)
BONE = ("f6efdf", 0.45, 0.0, 0.12)


def add(mesh_of, material, bevel=0.0, segments=3):
    bm = bmesh.new()
    mesh_of(bm)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new("x")
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(mat(*material))
    ob = bpy.data.objects.new("x", mesh)
    bpy.context.collection.objects.link(ob)
    if bevel:
        mod = ob.modifiers.new("b", "BEVEL")
        mod.width = bevel
        mod.segments = segments
        mod.limit_method = "ANGLE"
        mod.angle_limit = math.radians(35)
        mod.harden_normals = False
    for f in mesh.polygons:
        f.use_smooth = True
    mesh.set_sharp_from_angle(angle=math.radians(38))
    return ob


def prism(points, z0, z1, material, bevel=0.0):
    """Bidang (x, y) berlawanan jarum jam, ditebalkan dari z0 ke z1."""
    def make(bm):
        low = [bm.verts.new((x, y, z0)) for x, y in points]
        high = [bm.verts.new((x, y, z1)) for x, y in points]
        bm.faces.new(low[::-1])
        bm.faces.new(high)
        for i in range(len(points)):
            j = (i + 1) % len(points)
            bm.faces.new((low[i], low[j], high[j], high[i]))
    return add(make, material, bevel)


def band(outer, inner, z0, z1, material, bevel=0.0):
    """Bingkai di antara dua garis tepi yang jumlah titiknya sama."""
    def make(bm):
        rings = [[bm.verts.new((x, y, z)) for x, y in pts] for pts, z in ((outer, z0), (outer, z1), (inner, z1), (inner, z0))]
        n = len(outer)
        for k in range(4):
            a, b = rings[k], rings[(k + 1) % 4]
            for i in range(n):
                j = (i + 1) % n
                bm.faces.new((a[i], a[j], b[j], b[i]))
    return add(make, material, bevel)


def chamfer(x0, y0, x1, y1, cut):
    c = max(0.01, cut)
    return [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]


def circle(cx, cy, r, n=72, a0=0.0, a1=360.0):
    full = a1 - a0 >= 360.0
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / (n if full else n - 1))),
             cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / (n if full else n - 1)))) for i in range(n)]


def disc(cx, cy, r, z0, z1, material, bevel=0.0):
    return prism(circle(cx, cy, r), z0, z1, material, bevel)


def hoop(cx, cy, r0, r1, z0, z1, material, bevel=0.0):
    return band(circle(cx, cy, r1), circle(cx, cy, r0), z0, z1, material, bevel)


def arc(cx, cy, r0, r1, a0, a1, z0, z1, material, bevel=0.0):
    return prism(circle(cx, cy, r1, 40, a0, a1) + circle(cx, cy, r0, 40, a0, a1)[::-1], z0, z1, material, bevel)


def ball(x, y, z, r, material, squash=1.0):
    def make(bm):
        bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=14, radius=r, matrix=Matrix.Translation((x, y, z)) @ Matrix.Diagonal((1, 1, squash, 1)))
    return add(make, material)


def gem(x, y, z, r, material, height=0.7):
    def make(bm):
        top = bm.verts.new((x, y, z + r * height))
        base = [bm.verts.new((x + dx * r, y + dy * r, z)) for dx, dy in ((1, 0), (0, 1), (-1, 0), (0, -1))]
        for i in range(4):
            bm.faces.new((base[i], base[(i + 1) % 4], top))
        bm.faces.new(base[::-1])
    ob = add(make, material)
    for f in ob.data.polygons:
        f.use_smooth = False
    return ob


def stroke(points, wide, z0, z1, material, bevel=0.0, closed=False):
    """Garis tebal mengikuti titik-titik, ujungnya bulat."""
    pts = [Vector(p) for p in points]
    pairs = list(zip(pts, pts[1:])) + ([(pts[-1], pts[0])] if closed else [])
    for a, b in pairs:
        d = (b - a).normalized()
        n = Vector((-d.y, d.x)) * wide * 0.5
        prism([tuple(a - n), tuple(b - n), tuple(b + n), tuple(a + n)], z0, z1, material, bevel)
    for p in pts:
        disc(p.x, p.y, wide * 0.5, z0, z1 - 0.05, material, bevel)


# --- Adegan -----------------------------------------------------------------

def fresh(wide, tall):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()
    s = bpy.context.scene
    # Cycles di CPU: EEVEE tanpa jendela kehabisan sumber daya GPU di PC ini.
    s.render.engine = "CYCLES"
    s.cycles.samples = 24
    s.cycles.use_denoising = False
    s.cycles.filter_width = 1.1
    s.render.film_transparent = True
    s.render.resolution_x, s.render.resolution_y = wide * SKALA, tall * SKALA
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGBA"
    s.view_settings.view_transform = "Standard"
    cam = bpy.data.cameras.new("c")
    cam.type = "ORTHO"
    cam.ortho_scale = max(wide, tall)
    eye = bpy.data.objects.new("c", cam)
    eye.location = (wide / 2, tall / 2, 1000)
    cam.clip_end = 2000
    s.collection.objects.link(eye)
    s.camera = eye
    # Matahari dari kiri atas: tepi atas terang, tepi bawah gelap, seperti ukiran.
    for name, turn, color, power in (("key", (-38, -32, 0), (1.0, 0.95, 0.86), 2.6), ("fill", (35, 40, 0), (0.62, 0.66, 1.0), 0.7)):
        sun = bpy.data.lights.new(name, "SUN")
        sun.color, sun.energy, sun.angle = color, power, math.radians(20)
        sun.use_shadow = False
        o = bpy.data.objects.new(name, sun)
        o.rotation_euler = [math.radians(a) for a in turn]
        s.collection.objects.link(o)
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.36, 0.33, 0.45, 1)
    bg.inputs["Strength"].default_value = 1.0
    s.world = world


def shoot(name):
    bpy.context.scene.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)


# --- Papan 9-potong ----------------------------------------------------------
# Hiasan hanya di sudut (18 piksel); tepi dan tengahnya rata supaya bisa diulang.

def slab(name, face, rim=BRASS, cut=8, pad=0, frame=4.0, lip=3, sunk=0, studs=None, planks=0, inner=None, rough=0.7, metal=0.0):
    size = 192
    fresh(size, size)
    a, b = pad, size - pad
    top, bottom = b - sunk, a
    prism(chamfer(a, bottom, b, top, cut), -6, 0, INK)
    # Bibir bawah memberi kesan tebal; saat ditekan hilang.
    if lip:
        prism(chamfer(a + 1.5, bottom + 1.5, b - 1.5, top - 1.5, cut - 1), 0, 3, (lip_of(face), 0.8, 0.0), 1.0)
    y0 = bottom + 1.5 + lip
    outer = chamfer(a + 1.5, y0, b - 1.5, top - 1.5, cut - 1)
    mid = chamfer(a + 1.5 + frame, y0 + frame, b - 1.5 - frame, top - 1.5 - frame, max(1.0, cut - 1 - frame * 0.6))
    band(outer, mid, 2, 7.5, rim, min(1.8, frame * 0.45))
    d = 1.5 + frame
    prism(chamfer(a + d - 0.5, y0 + frame - 0.5, b - d + 0.5, top - d + 0.5, max(1.0, cut - d * 0.6)), 1, 4, (face, rough, metal))
    if inner:
        k = d + 2.2
        band(chamfer(a + k, y0 + k - 1.5, b - k, top - k, max(1.0, cut - k * 0.5)),
             chamfer(a + k + 1.2, y0 + k - 0.3, b - k - 1.2, top - k - 1.2, max(1.0, cut - k * 0.5 - 0.7)), 4, 5.2, inner, 0.4)
    if planks:
        # Celah papan: tiga papan per ulangan supaya sambungannya tidak terlihat.
        m = 18 + pad
        period = (size - 2 * m) / planks
        for i in range(planks):
            x = m + period * (i + 0.5)
            prism([(x - 0.9, y0 + frame), (x + 0.9, y0 + frame), (x + 0.9, top - d), (x - 0.9, top - d)], 3.5, 4.6, INK)
            prism([(x + 0.9, y0 + frame), (x + 2.0, y0 + frame), (x + 2.0, top - d), (x + 0.9, top - d)], 3.5, 4.25, (lighter(face), rough, metal))
    if studs:
        k = 1.5 + frame * 0.5 + 3.4
        for x, y in ((a + k, y0 + k - 1.5), (b - k, y0 + k - 1.5), (a + k, top - k), (b - k, top - k)):
            disc(x, y, 4.4, 6, 8, rim, 0.8)
            if studs == "gem":
                gem(x, y, 8, 3.4, ("8f4dd6", 0.15, 0.3, 0.5), 0.9)
            else:
                ball(x, y, 8, 2.5, GOLD, 0.7)
    shoot(name)


def lip_of(color):
    return "%02x%02x%02x" % tuple(int(int(color[i:i + 2], 16) * 0.55) for i in (0, 2, 4))


def lighter(color):
    return "%02x%02x%02x" % tuple(min(255, int(int(color[i:i + 2], 16) * 1.3 + 8)) for i in (0, 2, 4))


def slabs():
    slab("panel", "2e2633", BRASS, cut=13, pad=12, frame=6, studs="gem", inner=BRASS, lip=4)
    slab("glass", "282130", IRON, cut=9, frame=2.5, lip=2)
    slab("btn", "4c4457", BRASS, frame=3.5, lip=4, studs=True)
    slab("btn_hover", "615770", GOLD, frame=3.5, lip=4, studs=True)
    slab("btn_down", "3a3344", GOLD, frame=3.5, lip=0, sunk=3, studs=True)
    slab("btn_off", "332f39", ("5d5866", 0.6, 0.4), frame=3, lip=3)
    slab("btn_on", "e2a634", ("fbd777", 0.32, 0.75), frame=4, lip=5, studs=True, rough=0.45, metal=0.35)
    slab("btn_pick", "5b3b7a", GOLD, frame=4.5, lip=3, studs="gem", inner=BRASS)
    slab("btn_danger", "a8302f", BRASS, frame=3.5, lip=4, studs=True)
    slab("cta", "eaa932", ("ffdc7d", 0.3, 0.8), cut=13, pad=8, frame=6, lip=6, studs="gem", inner=("a46a1c", 0.4, 0.6), rough=0.4, metal=0.35)
    slab("cta_hover", "f8bf47", ("ffeaa6", 0.26, 0.8), cut=13, pad=8, frame=6, lip=6, studs="gem", inner=("b57a26", 0.4, 0.6), rough=0.36, metal=0.35)


def small_slab(name, face, rim, frame, cut=7):
    fresh(64, 64)
    prism(chamfer(0, 0, 64, 64, cut), -4, 0, INK)
    outer = chamfer(1.2, 1.2, 62.8, 62.8, cut - 0.6)
    band(outer, chamfer(1.2 + frame, 1.2 + frame, 62.8 - frame, 62.8 - frame, cut - 2), 1, 4, rim, 0.9)
    prism(chamfer(frame, frame, 64 - frame, 64 - frame, cut - 2), 0, 2, (face, 0.75, 0.0))
    shoot(name)


def extras():
    small_slab("chip", "241d2b", BRASS, 2.2)
    small_slab("chip_on", "6a4a1c", GOLD, 3.0)
    fresh(64, 64)
    band(chamfer(0.5, 0.5, 63.5, 63.5, 9), chamfer(3.5, 3.5, 60.5, 60.5, 7.5), 0, 3, ("fff4cf", 0.3, 0.2, 0.5), 1.0)
    shoot("focus")
    for name, on in (("toggle_on", True), ("toggle_off", False)):
        fresh(46, 26)
        prism(rounded(0, 2, 46, 24), -4, 0, INK)
        band(rounded(1, 3, 45, 23), rounded(3, 5, 43, 21), 0, 4, BRASS, 0.8)
        prism(rounded(3, 5, 43, 21), 0, 1.5, ("79b53a" if on else "453f4c", 0.5, 0.0, 0.2 if on else 0.0))
        x = 34 if on else 12
        disc(x, 13, 9.8, 1, 6, INK, 0.8)
        disc(x, 13, 8.4, 3, 9, ("f7e6c0" if on else "a79fb0", 0.35, 0.4), 2.2)
        gem(x, 13, 9, 3.2, ("f0b43c" if on else "6d6577", 0.2, 0.6), 0.8)
        shoot(name)
    fresh(20, 20)
    disc(10, 10, 10, -3, 0, INK)
    disc(10, 10, 8.8, 0, 4, GOLD, 1.8)
    ball(10, 10, 4, 4.2, ("8f4dd6", 0.15, 0.3, 0.5), 0.8)
    shoot("knob")
    fresh(32, 32)
    prism([(16, 1), (31, 16), (16, 31), (1, 16)], -3, 0, INK)
    prism([(16, 3.5), (28.5, 16), (16, 28.5), (3.5, 16)], 0, 3, ("dcd6e6", 0.3, 0.6), 0.9)
    gem(16, 16, 3, 7.2, ("ffffff", 0.15, 0.35), 0.9)
    shoot("orn_gem")


def rounded(x0, y0, x1, y1):
    r = (y1 - y0) / 2
    return circle(x1 - r, y0 + r, r, 24, -90, 90) + circle(x0 + r, y0 + r, r, 24, 90, 270)


# --- Medali tombol sentuh dan stik ------------------------------------------

def medal(name, face, ring, jewel=None, glow=0.0):
    fresh(128, 128)
    disc(64, 64, 63.5, -10, 0, INK)
    hoop(64, 64, 52, 61.5, 0, 9, ring, 3.2)
    hoop(64, 64, 49.5, 52.5, 0, 5, INK)
    disc(64, 64, 50, 0, 3, (face, 0.55, 0.0, glow))
    hoop(64, 64, 43, 45.2, 2, 4.4, ring, 0.8)
    for i in range(4):
        a = math.radians(90 * i + 45)
        x, y = 64 + 56.6 * math.cos(a), 64 + 56.6 * math.sin(a)
        disc(x, y, 5.4, 8, 11, ring, 1.0)
        if jewel:
            gem(x, y, 11, 4.2, jewel, 0.9)
        else:
            ball(x, y, 11, 2.6, ring, 0.7)
    shoot(name)


def medals():
    purple = ("a760f0", 0.15, 0.3, 0.6)
    medal("round", "2d2537", BRASS, purple)
    medal("round_fire", "9c2a28", GOLD, ("ff6a4a", 0.15, 0.3, 0.8), 0.08)
    medal("round_on", "f0b43c", ("ffe29a", 0.28, 0.75), ("fff2c0", 0.15, 0.4, 0.8), 0.12)
    fresh(192, 192)
    disc(96, 96, 95, -4, 0, ("17111d", 0.9, 0.0))
    hoop(96, 96, 86, 93, 0, 6, BRASS, 2.2)
    hoop(96, 96, 57, 59, 0, 2.5, ("6d6080", 0.6, 0.4), 0.6)
    for i in range(4):
        a = math.radians(90 * i)
        c, s = math.cos(a), math.sin(a)
        pts = [(80, 0), (68, 9), (68, -9)]
        prism([(96 + x * c - y * s, 96 + x * s + y * c) for x, y in pts], 0, 5, GOLD, 1.2)
        gem(96 + 89.5 * math.cos(a + math.pi / 4), 96 + 89.5 * math.sin(a + math.pi / 4), 6, 5.5, ("a760f0", 0.15, 0.3, 0.6), 0.9)
    shoot("stick_base")
    fresh(96, 96)
    disc(48, 48, 47, -8, 0, INK)
    hoop(48, 48, 33, 45, 0, 10, GOLD, 4.0)
    disc(48, 48, 34, 0, 5, ("4a3a63", 0.4, 0.2))
    ball(48, 48, 2, 25, ("6b4e94", 0.28, 0.35), 0.55)
    gem(48, 48, 15, 9, ("c58cff", 0.12, 0.3, 0.7), 0.8)
    shoot("stick_knob")


# --- Ikon: gading timbul, diwarnai saat digambar -----------------------------
# Digambar di kotak 100 x 100, pusat (50, 50), jari-jari isi 40.

Z0, Z1 = 0, 9


def P(points, bevel=2.2):
    prism(points, Z0, Z1, BONE, bevel)


def L(points, wide=9.0, closed=False):
    stroke(points, wide, Z0, Z1, BONE, 1.6, closed)


def H(r0, r1, cx=50, cy=50):
    hoop(cx, cy, r0, r1, Z0, Z1, BONE, 1.8)


def D(x, y, r):
    disc(x, y, r, Z0, Z1, BONE, 2.0)


def A(r0, r1, a0, a1, cx=50, cy=50):
    arc(cx, cy, r0, r1, a0, a1, Z0, Z1, BONE, 1.6)


def hole(x, y, r):
    disc(x, y, r, Z1 - 1, Z1 + 0.8, INK)


def chevron(x, y, turn, long=22, wide=11):
    c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    pts = [(-9, long), (11, 0), (-9, -long)]
    L([(x + px * c - py * s, y + px * s + py * c) for px, py in pts], wide)


def skull_parts(x, y, k):
    D(x, y + 6 * k, 27 * k)
    P(chamfer(x - 15 * k, y - 30 * k, x + 15 * k, y - 6 * k, 6 * k))
    for side in (-1, 1):
        hole(x + side * 11 * k, y + 3 * k, 8.5 * k)
    prism([(x, y - 3 * k), (x - 4.5 * k, y - 13 * k), (x + 4.5 * k, y - 13 * k)], Z1 - 1, Z1 + 0.8, INK)
    for dx in (-7, 0, 7):
        prism(chamfer(x + dx * k - 1.2 * k, y - 29 * k, x + dx * k + 1.2 * k, y - 17 * k, 0.5), Z1 - 1, Z1 + 0.8, INK)


def cross(x, y, arm, thick):
    t = thick / 2
    P([(x - t, y - arm), (x + t, y - arm), (x + t, y - t), (x + arm, y - t), (x + arm, y + t), (x + t, y + t), (x + t, y + arm), (x - t, y + arm),
       (x - t, y + t), (x - arm, y + t), (x - arm, y - t), (x - t, y - t)])


def heart(x, y, k):
    pts = []
    for i in range(64):
        t = 2 * math.pi * i / 64
        pts.append((x + k * 16 * math.sin(t) ** 3, y + k * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))))
    P(pts[::-1])


def icon_fire():
    H(21, 29)
    for dx, dy in ((0, 1), (1, 0), (0, -1), (-1, 0)):
        L([(50 + dx * 24, 50 + dy * 24), (50 + dx * 42, 50 + dy * 42)], 8)
    D(50, 50, 9)


def icon_ads():
    H(25, 31)
    for dx, dy in ((0, 1), (1, 0), (0, -1), (-1, 0)):
        L([(50 + dx * 8, 50 + dy * 8), (50 + dx * 42, 50 + dy * 42)], 6)


def icon_interact():
    cross(50, 50, 36, 25)


def icon_health():
    heart(50, 52, 2.55)
    cross_ink = [(50, 68), (50, 36)], [(34, 52), (66, 52)]
    for a, b in cross_ink:
        stroke([a, b], 9, Z1 - 1, Z1 + 1.2, ("a02c34", 0.4, 0.1), 0.6)


def icon_sprint():
    # Sepatu bot bersayap angin.
    P([(48, 82), (70, 82), (70, 46), (86, 38), (88, 24), (46, 24), (46, 40), (50, 48)])
    prism(chamfer(45, 16, 89, 23, 2), Z0, Z1, BONE, 1.4)
    for y, x in ((68, 14), (52, 8), (36, 16)):
        L([(x, y), (x + 24, y)], 7)


def icon_upgrade():
    for y in (42, 68):
        chevron(50, y - 4, 90, 24)
    P(chamfer(40, 10, 60, 24, 3))


def icon_upgrade1():
    chevron(50, 56, 90, 28, 14)


def icon_skip():
    P([(14, 78), (14, 22), (46, 50)])
    P([(44, 78), (44, 22), (76, 50)])
    P(chamfer(77, 20, 89, 80, 4))


def icon_stop():
    P(chamfer(22, 22, 78, 78, 10))


def icon_view():
    P(chamfer(12, 22, 88, 70, 9))
    P(chamfer(34, 68, 66, 82, 6))
    hole(50, 46, 17)
    H(9, 14, 50, 46)
    hole(77, 60, 4)


def icon_turn():
    A(27, 37, 20, 320)
    P([(68, 40), (96, 46), (76, 68)])


def icon_ready():
    L([(16, 52), (40, 28), (84, 76)], 15)


def icon_menu():
    for y in (28, 50, 72):
        P(chamfer(14, y - 6.5, 86, y + 6.5, 6))


def icon_settings():
    pts = []
    for i in range(8):
        for da, r in ((-13, 31), (-8, 42), (8, 42), (13, 31)):
            a = math.radians(i * 45 + da)
            pts.append((50 + r * math.cos(a), 50 + r * math.sin(a)))
    P(pts)
    hole(50, 50, 14)
    H(14, 19)


def icon_home():
    P([(22, 14), (78, 14), (78, 62)] + circle(50, 62, 28, 24, 0, 180)[1:])
    stroke([(50, 72), (50, 36)], 8, Z1 - 1, Z1 + 1, INK)
    stroke([(38, 61), (62, 61)], 8, Z1 - 1, Z1 + 1, INK)
    P(chamfer(14, 8, 86, 18, 3))


def icon_weapons():
    for side in (-1, 1):
        L([(50 - side * 32, 20), (50 + side * 30, 82)], 10)
        L([(50 - side * 34, 44), (50 - side * 12, 22)], 8)
        P([(50 + side * 22, 74), (50 + side * 38, 90), (50 + side * 38, 74)])


def icon_training():
    H(32, 40)
    H(17, 24)
    D(50, 50, 9)


def icon_records():
    P([(28, 84), (72, 84), (69, 56), (58, 42), (54, 30), (46, 30), (42, 42), (31, 56)][::-1])
    P(chamfer(30, 12, 70, 24, 4))
    P(chamfer(43, 22, 57, 34, 2))
    for side in (-1, 1):
        A(11, 17, 0, 360, 50 + side * 27, 68)


def icon_clock():
    H(31, 40)
    L([(50, 70), (50, 50), (66, 40)], 8)


def icon_bolt():
    P([(58, 92), (24, 46), (45, 46), (38, 8), (76, 58), (53, 58)])


def icon_skull():
    skull_parts(50, 52, 1.25)


def icon_spec_prev():
    chevron(48, 50, 180, 28, 14)


def icon_spec_next():
    chevron(52, 50, 0, 28, 14)


def icon_solo():
    D(50, 68, 17)
    P([(20, 12), (80, 12), (78, 32), (66, 45), (50, 49), (34, 45), (22, 32)])


def icon_lan():
    # Tiga komputer tersambung.
    for x, y in ((50, 76), (23, 26), (77, 26)):
        P(chamfer(x - 16, y - 12, x + 16, y + 12, 4))
    L([(50, 66), (50, 50), (23, 50), (23, 36)], 6)
    L([(50, 50), (77, 50), (77, 36)], 6)


def icon_audio():
    P([(14, 36), (30, 36), (52, 16), (52, 84), (30, 64), (14, 64)])
    A(13, 20, -52, 52, 54, 50)
    A(28, 35, -52, 52, 54, 50)


def icon_gamepad():
    P(chamfer(10, 28, 90, 70, 18))
    stroke([(22, 49), (42, 49)], 7, Z1 - 1, Z1 + 1, INK)
    stroke([(32, 39), (32, 59)], 7, Z1 - 1, Z1 + 1, INK)
    hole(64, 43, 5.5)
    hole(75, 56, 5.5)


def icons():
    only = sys.argv[sys.argv.index("--") + 2:]
    for name, make in [(n[5:], f) for n, f in globals().items() if n.startswith("icon_") and (not only or n[5:] in only)]:
        fresh(100, 100)
        make()
        shoot("icons/" + name)


def coins():
    fresh(100, 100)
    disc(50, 50, 49, -8, 0, INK)
    hoop(50, 50, 36, 46, 0, 9, ("ffd451", 0.28, 0.75), 3.0)
    disc(50, 50, 37, 0, 4, ("e59a1c", 0.35, 0.7))
    gem(50, 50, 4, 22, ("ffe27a", 0.2, 0.7), 0.6)
    shoot("icons/coin")
    # icons/token.png dirender dari model 3D-nya: tools/blender/brand.py.


os.makedirs(os.path.join(OUT, "icons"), exist_ok=True)
if len(sys.argv) > sys.argv.index("--") + 2:
    icons()                 # hanya ikon yang disebut namanya
else:
    slabs()
    extras()
    medals()
    icons()
    coins()
print("SELESAI")
