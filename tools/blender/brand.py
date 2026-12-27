"""Gambar merek: ikon koin (model arena, tools/blender/vfx.py), dan logo serta layar pembuka berisi
bermacam makhluk yang akan dilawan: raja iblis, naga, manusia serigala, malaikat maut, gurita, zombie.

    blender -b --factory-startup -P tools/blender/brand.py -- <folder keluaran> [coin icon back fore splash]

coin   : ikon koin untuk antarmuka (icons/token.png)
icon   : ikon aplikasi; back dan fore : dua lapis ikon adaptif Android
splash : layar pembuka dan loading; judulnya ditulis tools/make_brand.py"""
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import beasts
import kit
import vfx
import undead as U
from kit import CLEAN, Mat, ball, box, cyl, lathe, ring, spike, sweep

OUT = sys.argv[sys.argv.index("--") + 1]
WANT = sys.argv[sys.argv.index("--") + 2:] or ["coin", "demon_coin", "icon", "back", "fore", "splash"]


def linear(v):
    return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4


def dress():
    """Bahan game (warna, kasar, nyala) dipasang ke bahan Blender."""
    for mat in kit.MATS.values():
        m = mat.slot
        m.use_nodes = True
        p = m.node_tree.nodes["Principled BSDF"]
        color = tuple(linear(float(v)) for v in mat.rgb) + (1.0,)
        p.inputs["Base Color"].default_value = color
        p.inputs["Roughness"].default_value = max(0.08, mat.rough)
        gold = mat.rgb[0] > 0.8 and 0.6 < mat.rgb[1] < 0.8 and mat.rgb[2] < 0.35
        p.inputs["Metallic"].default_value = 0.8 if gold else 0.0
        if mat.glow:
            p.inputs["Emission Color"].default_value = color
            p.inputs["Emission Strength"].default_value = 1.1


def finish():
    for ob in kit.PARTS:
        kit._finish(ob)
    dress()


def stage(wide, tall, span, look=(0, 0), solid=None):
    """Kamera tegak lurus dari depan (-Z), atas = +Y. `span` = lebar pandang dalam satuan model."""
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.samples = 64
    s.cycles.use_denoising = False
    s.render.film_transparent = solid is None
    s.render.resolution_x, s.render.resolution_y = wide, tall
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGBA"
    s.view_settings.view_transform = "Standard"
    cam = bpy.data.cameras.new("c")
    cam.type = "ORTHO"
    cam.ortho_scale = span
    cam.sensor_fit = "HORIZONTAL"
    eye = bpy.data.objects.new("c", cam)
    eye.location = (look[0], look[1], -20)
    eye.rotation_euler = (0, math.pi, 0)
    s.collection.objects.link(eye)
    s.camera = eye

    def sun(way, color, power):
        light = bpy.data.lights.new("s", "SUN")
        light.color, light.energy, light.angle = color, power, math.radians(14)
        o = bpy.data.objects.new("s", light)
        o.rotation_euler = Vector(way).normalized().to_track_quat("-Z", "Y").to_euler()
        s.collection.objects.link(o)
    # Utama dari kiri atas depan, isian ungu dari kanan, pinggiran hijau dari bawah belakang.
    sun((-0.6, -0.7, 1.0), (1.0, 0.94, 0.82), 2.6)
    sun((0.9, -0.1, 0.6), (0.62, 0.45, 1.0), 1.1)
    sun((0.3, 0.8, -0.35), (0.5, 1.0, 0.35), 1.6)
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.30, 0.24, 0.45, 1)
    s.world = world


def shoot(name):
    bpy.context.scene.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)


def build(make):
    kit.reset(False)
    make()
    finish()


def coin():
    build(vfx.token)
    os.makedirs(os.path.join(OUT, "icons"), exist_ok=True)
    stage(300, 300, 0.405)
    shoot("icons/token")


def demon_coin():
    build(vfx.token_demon)
    os.makedirs(os.path.join(OUT, "icons"), exist_ok=True)
    stage(300, 300, 0.475)
    shoot("icons/token_demon")


def glowdisc(y, z, r, color, power):
    ball((0, y, z), r, Mat(color, 0.6, -1.0, power), (1, 1, 0.05), sub=5)


def graves(m, floor, z, rows):
    """Deretan nisan: (x, lebar, tinggi, miring)."""
    stone = Mat("4a3a78", 0.8)
    mark = Mat("241a44", 0.9)
    for x, w, h, lean in rows:
        start = len(kit.PARTS)
        box((w, h, 0.05), (0, h / 2, 0), stone, 0.012)
        cyl(w / 2, 0.044, (0, h, 0), stone, "z", 24)
        box((w * 0.13, h * 0.5, 0.02), (0, h * 0.72, -0.03), mark, 0.004)
        box((w * 0.46, w * 0.13, 0.02), (0, h * 0.82, -0.03), mark, 0.004)
        vfx.moved(start, (x, floor, z), (0, 0, lean))


def backdrop(m, moon_y, moon_r, floor, width, rows):
    glowdisc(moon_y, 0.62, moon_r * 1.5, "4a2a80", 0.55)
    glowdisc(moon_y, 0.58, moon_r, "d9a6f5", 0.8)
    graves(m, floor, 0.40, rows)
    box((width, 0.5, 0.06), (0, floor - 0.25, 0.30), Mat("1c1236", 0.9), 0)


def hand(at, size, lean):
    """Tangan zombie menyembul dari tanah."""
    skin = Mat("58a83a", 0.6)
    cloth = Mat("5a2a9a", 0.8)
    start = len(kit.PARTS)
    sweep([(0, -0.06, 0), (0.004, 0.06, 0)], [0.036, 0.030], cloth, 0, 10)
    sweep([(0.004, 0.05, 0), (0, 0.13, 0)], [0.024, 0.022], skin, 0, 10)
    ball((0, 0.152, 0), 0.040, skin, (1, 1.05, 0.5), sub=3)
    for dx, tip, up in ((-0.030, -0.070, 0.090), (-0.011, -0.026, 0.112), (0.011, 0.018, 0.114), (0.030, 0.062, 0.096)):
        sweep([(dx, 0.170, 0), (dx + tip * 0.35, 0.170 + up * 0.55, -0.010), (dx + tip * 0.45, 0.170 + up, -0.028)], [0.012, 0.010, 0.004], skin, 8, 8)
    sweep([(-0.032, 0.140, 0), (-0.072, 0.168, -0.008), (-0.082, 0.205, -0.022)], [0.014, 0.011, 0.004], skin, 8, 8)
    vfx.moved(start, at, (0, 0, lean), size)


# --- Makhluk ------------------------------------------------------------------
# Semua dibangun menghadap -Z di sekitar titik nol, lalu dipindah dengan vfx.moved.

def fangs(points, mat, r=0.011):
    for a, b in points:
        spike(a, b, r, mat, 8)


def demon():
    """Raja iblis bertanduk domba: emblem utama."""
    skin, deep, horn = Mat("b3243f", 0.55), Mat("5c0e28", 0.7), Mat("e8d3a6", 0.45)
    tooth, eye, black = Mat("fff3d6", 0.4), Mat("ffd21f", 0.3, -1.0, 2.6), Mat("12050c", 0.9)
    parts = [ball((0, 0.02, 0.02), 0.15, skin, (1.02, 1.0, 0.85)), ball((0, -0.075, -0.035), 0.105, skin, (1.08, 0.8, 0.95))]
    for q in (1, -1):
        parts += [ball((q * 0.075, -0.025, -0.075), 0.058, skin, (1.1, 0.85, 0.9)),
                  sweep([(q * 0.012, 0.062, -0.125), (q * 0.07, 0.088, -0.13), (q * 0.145, 0.105, -0.075)], [0.024, 0.031, 0.015], skin, 10, 10),
                  ball((q * 0.028, -0.032, -0.135), 0.025, skin)]
    parts.append(sweep([(0, 0.06, -0.115), (0, -0.02, -0.148), (0, -0.035, -0.15)], [0.02, 0.026, 0.03], skin, 8, 10))
    kit.fuse(parts, 0.006, 4, skin, 12000)
    # Rongga mata, mata menyala, pupil celah.
    for q in (1, -1):
        ball((q * 0.062, 0.028, -0.122), 0.036, deep, (1.3, 0.82, 0.55), (0, 0, q * 0.32))
        ball((q * 0.062, 0.026, -0.141), 0.025, eye, (1.35, 0.72, 0.6), (0, 0, q * 0.32))
        ball((q * 0.06, 0.026, -0.158), 0.011, black, (0.34, 1.35, 0.5))
        ball((q * 0.017, -0.036, -0.157), 0.008, black, (1, 0.7, 0.6))
    # Mulut menganga dan taring.
    ball((0, -0.098, -0.118), 0.062, black, (1.35, 0.55, 0.5))
    ball((0, -0.115, -0.122), 0.036, Mat("e0306a", 0.5), (1.2, 0.4, 0.8))
    fangs([((q * 0.055, -0.068, -0.148), (q * 0.05, -0.122, -0.158)) for q in (1, -1)], tooth, 0.014)
    fangs([((q * 0.044, -0.132, -0.142), (q * 0.047, -0.083, -0.162)) for q in (1, -1)], tooth, 0.011)
    fangs([((x, -0.066, -0.155), (x, -0.09, -0.16)) for x in (-0.028, -0.009, 0.01, 0.029)], tooth, 0.008)
    fangs([((x, -0.13, -0.148), (x, -0.108, -0.158)) for x in (-0.02, 0.0, 0.02)], tooth, 0.007)
    ridge = lambda a, t: 1.0 + 0.12 * math.sin(t * 70) * (1 - t)
    for q in (1, -1):
        # Tanduk domba: naik, memutar ke belakang, ujungnya maju lagi.
        sweep([(q * 0.085, 0.11, -0.01), (q * 0.17, 0.215, 0.02), (q * 0.285, 0.21, 0.04), (q * 0.33, 0.10, 0.02), (q * 0.285, 0.015, -0.035), (q * 0.215, 0.035, -0.09)],
              [0.052, 0.046, 0.036, 0.026, 0.015, 0.001], horn, 60, 14, fn=ridge)
        sweep([(q * 0.14, 0.0, 0.02), (q * 0.215, -0.015, 0.02), (q * 0.275, -0.075, 0.0)], [0.032, 0.022, 0.001], skin, 12, 10, flat=(1, 0.45))
        for i, (x, y) in enumerate(((0.045, -0.135), (0.092, -0.098))):
            spike((q * x, y, -0.07), (q * (x + 0.012), y - 0.07 + i * 0.01, -0.075), 0.018, horn, 8)
    for x, h in ((0.0, 0.105), (-0.045, 0.072), (0.045, 0.072)):
        spike((x, 0.135, -0.05), (x * 1.5, 0.135 + h, -0.035), 0.022, horn, 8)
    kit.crystal((0, 0.092, -0.135), (0, 0.13, -0.142), 0.018, Mat("ff5a8a", 0.2, -1.0, 2.0))


def wolf():
    """Manusia serigala."""
    fur, dim, pale = Mat("5a6a96", 0.75), Mat("2f3858", 0.8), Mat("aab4d4", 0.7)
    tooth, eye, black = Mat("fff3d6", 0.4), Mat("ff3a2a", 0.3, -1.0, 2.6), Mat("0d0a14", 0.6)
    parts = [ball((0, 0.02, 0.02), 0.125, fur, (1.05, 1.0, 0.9)),
             sweep([(0, -0.005, -0.06), (0, -0.035, -0.17), (0, -0.04, -0.235)], [0.072, 0.048, 0.033], fur, 12, 12)]
    for q in (1, -1):
        parts += [sweep([(q * 0.01, 0.06, -0.105), (q * 0.06, 0.082, -0.1), (q * 0.11, 0.10, -0.05)], [0.02, 0.025, 0.012], fur, 8, 8),
                  ball((q * 0.085, -0.04, -0.035), 0.055, fur, (1.15, 0.85, 0.9))]
    kit.fuse(parts, 0.006, 4, fur, 7000)
    kit.fuse([sweep([(0, -0.07, -0.02), (0, -0.115, -0.12), (0, -0.13, -0.195)], [0.052, 0.033, 0.022], pale, 10, 10)], 0.005, 3, pale, 2000)
    ball((0, -0.085, -0.12), 0.048, black, (0.95, 0.42, 1.6))
    ball((0, -0.02, -0.262), 0.024, black, (1.25, 0.85, 0.8))
    for q in (1, -1):
        ball((q * 0.055, 0.035, -0.11), 0.022, eye, (1.45, 0.6, 0.6), (0, 0, q * 0.45))
        ball((q * 0.054, 0.035, -0.125), 0.008, black, (0.35, 1.3, 0.5))
        sweep([(q * 0.075, 0.095, 0.02), (q * 0.12, 0.185, 0.02), (q * 0.145, 0.265, 0.03)], [0.05, 0.028, 0.001], fur, 12, 8, flat=(1, 0.45))
        sweep([(q * 0.08, 0.11, -0.005), (q * 0.117, 0.18, -0.004), (q * 0.137, 0.235, 0.012)], [0.026, 0.015, 0.001], Mat("d5607e", 0.7), 8, 8, flat=(1, 0.3))
        spike((q * 0.032, -0.058, -0.212), (q * 0.03, -0.112, -0.22), 0.01, tooth, 8)
        spike((q * 0.026, -0.12, -0.18), (q * 0.027, -0.078, -0.195), 0.008, tooth, 8)
        for i in range(4):
            y = 0.02 - i * 0.045
            spike((q * 0.105, y, 0.02), (q * (0.215 - i * 0.012), y - 0.035, 0.04), 0.032, fur if i % 2 else dim, 6)
    for x in (-0.06, -0.02, 0.025, 0.065):
        spike((x, 0.11, -0.02), (x * 1.7, 0.19 - abs(x) * 0.4, -0.01), 0.026, dim, 6)


def wyrm():
    """Kepala naga dari samping: moncong ke kanan layar."""
    start = len(kit.PARTS)
    beasts.dragon_head((0, 0, 0), 1.0, Mat("2f8f6a", 0.5), Mat("c9a24a", 0.55), Mat("fff3d6", 0.4), Mat("ffb020", 0.3, -1.0, 2.4), Mat("e8d3a6", 0.45), tris=14000, open_=1.5)
    vfx.moved(start, (0, 0, 0), (0, math.radians(62), 0))


def reaper():
    """Tengkorak bertudung dengan mata menyala."""
    bone, black, glow = Mat("e4dcc4", 0.6), Mat("140c1e", 0.9), Mat("7dff6a", 0.3, -1.0, 3.0)
    cloth = Mat("3b2266", 0.85)
    start = len(kit.PARTS)
    beasts.skull((0, 0, 0), 0.095, bone, black, glow, rot=(0, math.pi, 0), tris=5000)
    for q in (1, -1):
        sweep([(0, 0.175, 0.02), (q * 0.10, 0.13, 0.0), (q * 0.145, 0.0, -0.01), (q * 0.135, -0.13, 0.0), (q * 0.20, -0.23, 0.03)],
              [0.035, 0.055, 0.055, 0.06, 0.02], cloth, 24, 10, flat=(1, 0.55))
    ball((0, 0.02, 0.085), 0.15, cloth, (1.05, 1.15, 0.6))


def tentacle(points, r, color="7a2f9a"):
    skin, sucker = Mat(color, 0.45), Mat("ff9ac0", 0.5)
    path = kit.spline(points, 40)
    sweep(path, [r, r * 0.82, r * 0.6, r * 0.38, r * 0.2, 0.004], skin, 0, 14)
    for i in range(3, 36, 3):
        t = i / 40
        at = path[i]
        width = r * (1 - t * 0.9)
        kit.ring(width * 0.34, width * 0.14, (at.x, at.y, at.z - width * 0.95), sucker, "z", 14, 6)


def put(make, at, size=1.0, turn=(0, 0, 0)):
    start = len(kit.PARTS)
    make()
    vfx.moved(start, at, turn, size)


# --- Susunan ------------------------------------------------------------------

def halo(y, r, moon):
    glowdisc(y, 0.62, r * 1.55, "3a1c6e", 0.55)
    glowdisc(y, 0.58, r, moon, 0.9)


def icon_back(m):
    ball((0, 0, 0.80), 0.95, Mat("220f42", 0.9, -1.0, 0.45), (1, 1, 0.02), sub=5)
    halo(0.02, 0.27, "7a2a78")
    for i in range(12):
        a = math.tau * (i + 0.5) / 12
        spike((math.cos(a) * 0.30, 0.02 + math.sin(a) * 0.30, 0.45), (math.cos(a) * 0.62, 0.02 + math.sin(a) * 0.62, 0.55), 0.045, Mat("4a1a66", 0.8, -1.0, 0.5), 4)


def icon_fore(scale=1.0):
    start = len(kit.PARTS)
    put(demon, (0, 0.012, -0.05), 1.03)
    for q in (1, -1):
        tentacle([(q * 0.09, -0.46, 0.05), (q * 0.27, -0.31, -0.02), (q * 0.335, -0.17, -0.05), (q * 0.27, -0.10, -0.07), (q * 0.235, -0.165, -0.08)], 0.055)
    vfx.moved(start, size=scale)


def icon():
    def make():
        m = U.palette()
        icon_back(m)
        icon_fore()
    build(make)
    stage(512, 512, 0.78, solid=True)
    shoot("app_icon")


def back():
    def make():
        icon_back(U.palette())
    build(make)
    stage(432, 432, 0.95, solid=True)
    shoot("app_back")


def fore():
    # Android memotong tepi: isi dijaga di dua pertiga tengah.
    def make():
        icon_fore()
    build(make)
    stage(432, 432, 1.14)
    shoot("app_fore")


def splash():
    kit.reset(False)
    m = U.palette()
    rng = random.Random(7)
    ball((0, 0, 1.4), 3.0, Mat("1a0d34", 0.9, -1.0, 0.55), (1, 0.7, 0.01), sub=5)
    halo(0.14, 0.40, "8a2f86")
    graves(m, -0.40, 0.40, [(x, rng.uniform(0.09, 0.16), rng.uniform(0.09, 0.24), rng.uniform(-0.14, 0.14))
                            for x in (-1.1, -0.9, -0.68, -0.46, -0.24, 0.0, 0.24, 0.47, 0.69, 0.91, 1.11)])
    box((3.4, 0.5, 0.06), (0, -0.66, 0.30), Mat("150c2a", 0.9), 0)
    # Kamera dari -Z: x positif tampil di kiri layar.
    put(demon, (0, 0.17, -0.05), 1.18)
    put(wyrm, (0.66, 0.17, 0.12), 1.02)
    put(wolf, (-0.55, 0.11, 0.02), 1.18, (0, -0.22, 0.05))
    put(reaper, (-0.83, 0.28, 0.26), 0.9, (0, -0.3, -0.12))
    put(lambda: vfx.zombie_head(m), (0.36, -0.13, -0.06), 1.12, (0, 0.2, 0.14))
    for q, lift in ((1, 0.0), (-1, 0.04)):
        tentacle([(q * 1.02, -0.62, 0.0), (q * 0.93, -0.30, -0.02), (q * 1.0, -0.06 + lift, -0.04), (q * 0.89, 0.06 + lift, -0.06), (q * 0.82, -0.02 + lift, -0.08)], 0.065)
        tentacle([(q * 0.78, -0.62, 0.05), (q * 0.68, -0.38, -0.02), (q * 0.72, -0.24, -0.05), (q * 0.64, -0.19, -0.07)], 0.042, "5a2a86")
    for x, size, lean in ((-0.36, 0.72, -0.22), (-0.17, 0.5, 0.1), (0.52, 0.62, 0.2)):
        hand((x, -0.43, -0.05), size, lean)
    for _ in range(60):
        at = (rng.uniform(-1.05, 1.05), rng.uniform(-0.3, 0.55), rng.uniform(-0.1, 0.5))
        ball(at, rng.uniform(0.002, 0.006), Mat(rng.choice(("ff8a3a", "d58cff", "ffd97a")), 0.3, -1.0, 2.0), sub=1)
    finish()
    stage(1920, 1080, 2.0, solid=True)
    shoot("splash")


os.makedirs(OUT, exist_ok=True)
for name in WANT:
    globals()[name]()
print("SELESAI")
