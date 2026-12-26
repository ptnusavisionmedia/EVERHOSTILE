"""Dinding gudang senjata di belakang senjata yang dipamerkan (halaman Senjata).

    blender -b --factory-startup -P tools/blender/armory.py -- assets/brand

Keluaran: armory.jpg, dipakai shaders/showroom.gdshader. Lebar 4.9 m, tinggi 3.4 m, pusat di tinggi 1.5 m."""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Vector

OUT = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
_mats = {}


def srgb(hexa):
    return tuple((int(hexa[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)) + (1.0,)


def mat(hexa, rough=0.85, metal=0.0, glow=0.0):
    key = (hexa, rough, metal, glow)
    if key not in _mats:
        m = bpy.data.materials.new(hexa)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = srgb(hexa)
        b.inputs["Roughness"].default_value = rough
        b.inputs["Metallic"].default_value = metal
        if glow:
            b.inputs["Emission Color"].default_value = srgb(hexa)
            b.inputs["Emission Strength"].default_value = glow
        _mats[key] = m
    return _mats[key]


def obj(name, bm, m, at=(0, 0, 0), rot=(0, 0, 0), bevel=0.0):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    o.location, o.rotation_euler = at, rot
    scene.collection.objects.link(o)
    if bevel:
        mod = o.modifiers.new("b", "BEVEL")
        mod.width, mod.segments = bevel, 2
    return o


def box(size, m, at, rot=(0, 0, 0), bevel=0.012):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    return obj("box", bm, m, at, rot, bevel)


def cone(r1, r2, length, m, at, rot=(0, 0, 0), sides=16, bevel=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=r1, radius2=r2, depth=length)
    return obj("cone", bm, m, at, rot, bevel)


def ball(r, m, at, scale=(1, 1, 1)):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=r)
    bmesh.ops.scale(bm, vec=scale, verts=bm.verts)
    return obj("ball", bm, m, at)


def plate(points, thick, m, at=(0, 0, 0), rot=(0, 0, 0), bevel=0.008):
    """Bidang (x, z) yang ditebalkan ke arah kamera."""
    bm = bmesh.new()
    front = [bm.verts.new((x, -thick / 2, z)) for x, z in points]
    back = [bm.verts.new((x, thick / 2, z)) for x, z in points]
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    n = len(points)
    for i in range(n):
        bm.faces.new((front[i], back[i], back[(i + 1) % n], front[(i + 1) % n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return obj("plate", bm, m, at, rot, bevel)


def ring(radius, tube, m, at):
    bpy.ops.mesh.primitive_torus_add(major_radius=radius, minor_radius=tube, location=at, rotation=(math.pi / 2, 0, 0))
    bpy.context.object.data.materials.append(m)
    return bpy.context.object


# --- Tembok batu -------------------------------------------------------------
box((6.0, 0.1, 4.4), mat("140e1c", 1.0), (0, 0.2, 1.5))
z, row = -0.3, 0
while z < 3.3:
    tall = random.uniform(0.24, 0.31)
    x = -2.7 + (row % 2) * 0.22
    while x < 2.6:
        wide = random.uniform(0.34, 0.66)
        cx, cz = x + wide / 2, z + tall / 2
        niche = abs(cx) < 1.05 and (cz < 1.7 or math.hypot(cx, cz - 1.7) < 1.05)
        tone = random.choice(("4a4260", "544a6c", "443c58", "5a5070"))
        if niche:
            tone = random.choice(("292338", "2e2740", "241f33"))
        box((wide - 0.025, 0.2, tall - 0.025), mat(tone), (cx, (0.14 if niche else random.uniform(-0.02, 0.03)), cz), bevel=0.035)
        x += wide
    z += tall
    row += 1

# Kusen lengkung ceruk: batu baji berjajar, dengan batu kunci bertengkorak.
for i in range(13):
    a = math.pi * (i + 0.5) / 13
    box((0.26, 0.3, 0.22), mat("75688c" if i % 2 else "665a7d"), (math.cos(a) * 1.16, -0.1, 1.7 + math.sin(a) * 1.16), (0, math.pi / 2 - a, 0), 0.04)
for side in (-1, 1):
    for k in range(7):
        box((0.22 + 0.06 * (k % 2), 0.3, 0.255), mat("75688c" if k % 2 else "665a7d"), (side * 1.16, -0.1, -0.1 + k * 0.265), bevel=0.04)


def skull(at, s):
    bone, dark = mat("cfc3a4", 0.6), mat("17101f")
    x, y, z = at
    ball(0.11 * s, bone, (x, y, z), (1.0, 0.8, 0.92))
    box((0.11 * s, 0.09 * s, 0.07 * s), bone, (x, y - 0.015 * s, z - 0.105 * s), bevel=0.018 * s)
    for side in (-1, 1):
        ball(0.033 * s, dark, (x + side * 0.042 * s, y - 0.082 * s, z - 0.006 * s))
        ball(0.011 * s, mat("9dff4f", glow=6.0), (x + side * 0.042 * s, y - 0.11 * s, z - 0.006 * s))
    for k in (-1, 0, 1):
        box((0.008 * s, 0.02, 0.05 * s), dark, (x + k * 0.03 * s, y - 0.064 * s, z - 0.112 * s), bevel=0)


skull((0, -0.3, 2.88), 1.5)

# --- Senjata pajangan --------------------------------------------------------
steel, edge_, brass = mat("8d94a8", 0.32, 0.85), mat("c3cbdc", 0.22, 0.9), mat("b0843a", 0.35, 0.9)
wood, leather = mat("5a3622", 0.7), mat("3a2130", 0.6)


def held(parts, at, lean):
    root = bpy.data.objects.new("held", None)
    scene.collection.objects.link(root)
    root.location, root.rotation_euler = at, (0, lean, 0)
    for o in parts:
        o.parent = root


def sword(at, lean, y):
    held([
        plate([(-0.055, -0.1), (0.055, -0.1), (0.05, 0.62), (0, 0.78), (-0.05, 0.62)], 0.022, steel),
        box((0.012, 0.028, 0.6), edge_, (0, 0, 0.25), bevel=0.003),
        box((0.3, 0.05, 0.055), brass, (0, 0, -0.13)),
        cone(0.028, 0.028, 0.22, leather, (0, 0, -0.27)),
        ball(0.045, brass, (0, 0, -0.4)),
        ball(0.022, mat("d8406a", 0.2, glow=1.5), (0, -0.045, -0.13)),
    ], (at[0], y, at[2]), lean)


def axe(at, lean, y):
    blade = [(0.02, 0.62), (0.2, 0.74), (0.27, 0.58), (0.27, 0.46), (0.2, 0.32), (0.02, 0.44)]
    held([
        cone(0.03, 0.026, 1.15, wood, (0, 0, 0.15)),
        plate(blade, 0.03, steel),
        plate([(-x, z) for x, z in blade], 0.03, steel),
        cone(0.045, 0.045, 0.2, brass, (0, 0, 0.53)),
        cone(0.035, 0.0, 0.14, edge_, (0, 0, 0.8)),
        cone(0.036, 0.036, 0.2, leather, (0, 0, -0.33)),
    ], (at[0], y, at[2]), lean)


def spear(x, y):
    cone(0.022, 0.022, 2.1, wood, (x, y, 0.95))
    plate([(0, 0.36), (0.085, 0.09), (0.03, 0.0), (-0.03, 0.0), (-0.085, 0.09)], 0.025, steel, (x, y, 2.0))
    cone(0.038, 0.03, 0.09, brass, (x, y, 1.98))
    plate([(0, 0), (0.16, -0.05), (0.11, -0.12), (0.17, -0.2), (0.0, -0.16)], 0.012, mat("8c2d52"), (x + 0.02, y - 0.01, 1.92))


# Kiri: dua pedang bersilang di balik perisai. Kanan: dua kapak bersilang.
for side, weapon in ((-1, sword), (1, axe)):
    cx, cz = side * 1.55, 1.62
    weapon((cx, 0, cz), math.radians(38), -0.2)
    weapon((cx, 0, cz), math.radians(-38), -0.15)
    cone(0.27, 0.27, 0.05, wood, (cx, -0.24, cz), (math.pi / 2, 0, 0), 40, 0.01)
    ring(0.27, 0.028, steel, (cx, -0.27, cz))
    ring(0.12, 0.014, brass, (cx, -0.275, cz))
    ball(0.075, brass, (cx, -0.27, cz), (1, 0.6, 1))
    for i in range(8):
        a = math.tau * i / 8
        ball(0.02, edge_, (cx + math.cos(a) * 0.2, -0.275, cz + math.sin(a) * 0.2))
    # Bekas cakar monster di perisai.
    for k in (-1, 0, 1):
        box((0.014, 0.012, 0.26), mat("1c1018"), (cx + k * 0.07 + 0.03, -0.268, cz - 0.02), (0, math.radians(28), 0), 0.003)
    spear(side * 2.1, -0.18)

    # Panji bergambar mata monster.
    bx = side * 1.62
    cone(0.018, 0.018, 0.56, brass, (bx, -0.2, 2.98), (0, math.pi / 2, 0))
    plate([(-0.23, 0), (0.23, 0), (0.23, -0.64), (0.11, -0.56), (0, -0.76), (-0.11, -0.56), (-0.23, -0.64)], 0.02, mat("5b2670"), (bx, -0.2, 2.96))
    ball(0.11, mat("e8d9a0", 0.4), (bx, -0.215, 2.66), (1.35, 0.25, 0.75))
    ball(0.05, mat("ffb020", 0.3, glow=2.5), (bx, -0.245, 2.66), (0.45, 0.3, 1.35))
    for k in (-1, 1):
        plate([(-0.14, 0.02 * k), (0, 0.13 * k), (0.14, 0.02 * k), (0, 0.09 * k)], 0.012, mat("c99a3e", 0.4, 0.7), (bx, -0.22, 2.66))

    # Obor di kusen.
    tx = side * 1.14
    box((0.09, 0.2, 0.09), mat("2a2530", 0.5, 0.8), (tx, -0.32, 1.5))
    cone(0.045, 0.085, 0.14, mat("2a2530", 0.5, 0.8), (tx, -0.42, 1.55))
    cone(0.025, 0.03, 0.28, wood, (tx, -0.42, 1.4))
    for r, h, c, g, dy in ((0.07, 0.24, "ff5a10", 4.0, 0), (0.045, 0.19, "ffb020", 7.0, -0.04), (0.022, 0.11, "fff0a0", 9.0, -0.075)):
        cone(r, 0.0, h, mat(c, glow=g), (tx, -0.42 + dy, 1.62 + h / 2), sides=12)
    lamp = bpy.data.lights.new("fire", "POINT")
    lamp.energy, lamp.color, lamp.shadow_soft_size = 22, (1.0, 0.55, 0.2), 0.08
    o = bpy.data.objects.new("fire", lamp)
    o.location = (tx, -0.72, 1.75)
    scene.collection.objects.link(o)

    # Rantai menggantung.
    for n in range(12):
        ring(0.045, 0.011, mat("4c4858", 0.4, 0.85), (side * 0.82, -0.14, 3.2 - n * 0.072)).rotation_euler = (math.pi / 2, 0, (n % 2) * 1.2)

    # Tumpukan tengkorak di kaki tembok.
    for dx, dz, s in ((1.42, 0.1, 1.1), (1.65, 0.08, 0.95), (1.54, 0.27, 0.9)):
        skull((side * dx, -0.34, dz), s)

# --- Kamera dan cahaya -------------------------------------------------------
cam = bpy.data.cameras.new("cam")
cam.type, cam.ortho_scale = "ORTHO", 4.9
c = bpy.data.objects.new("cam", cam)
c.location, c.rotation_euler = (0, -8, 1.5), (math.pi / 2, 0, 0)
scene.collection.objects.link(c)
scene.camera = c
for energy, color, rot in ((1.5, (0.75, 0.7, 1.0), (55, 0, -25)), (0.5, (0.6, 0.5, 1.0), (70, 0, 45))):
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy, sun.color, sun.angle = energy, color, 0.15
    o = bpy.data.objects.new("sun", sun)
    o.rotation_euler = tuple(math.radians(v) for v in rot)
    scene.collection.objects.link(o)
world = bpy.data.worlds.new("w")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.10, 0.07, 0.18, 1)
scene.world = world
r = scene.render
r.engine = "CYCLES"
scene.cycles.samples = 96
scene.cycles.use_denoising = True
r.resolution_x, r.resolution_y = 1176, 816
scene.view_settings.view_transform = "Standard"
r.image_settings.file_format = "JPEG"
r.image_settings.quality = 92
r.filepath = os.path.join(OUT, "armory.jpg")
bpy.ops.render.render(write_still=True)
print("SELESAI")
