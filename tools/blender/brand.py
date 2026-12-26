"""Gambar merek dari model koin zombie yang sama dengan di arena (tools/blender/vfx.py).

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
import kit
import vfx
import undead as U
from kit import CLEAN, Mat, ball, box, cyl, lathe, ring, spike, sweep

OUT = sys.argv[sys.argv.index("--") + 1]
WANT = sys.argv[sys.argv.index("--") + 2:] or ["coin", "icon", "back", "fore", "splash"]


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


def glowdisc(y, z, r, color, power):
    ball((0, y, z), r, Mat(color, 0.6, -1.0, power), (1, 1, 0.05), sub=5)


def graves(m, floor, z, rows):
    """Deretan nisan: (x, lebar, tinggi, miring)."""
    stone = Mat("4a3a78", 0.8)
    mark = Mat("241a44", 0.9)
    for x, w, h, lean in rows:
        start = len(kit.PARTS)
        box((w, h, 0.05), (0, h / 2, 0), stone, 0.012)
        cyl(w / 2, 0.05, (0, h, 0), stone, "z", 24)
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


ICON_GRAVES = ((-0.34, 0.14, 0.20, 0.10), (0.33, 0.13, 0.24, -0.08), (-0.17, 0.09, 0.12, -0.05), (0.18, 0.10, 0.10, 0.07))


def icon_back(m):
    ball((0, 0, 0.80), 0.95, Mat("2a1650", 0.9, -1.0, 0.35), (1, 1, 0.02), sub=5)
    backdrop(m, 0.07, 0.235, -0.27, 1.4, ICON_GRAVES)


def icon_fore(m, scale=1.0):
    start = len(kit.PARTS)
    head = len(kit.PARTS)
    vfx.zombie_head(m)
    vfx.moved(head, (0, 0.012, 0), size=2.35)
    hand((-0.245, -0.33, -0.10), 0.95, 0.35)
    hand((0.250, -0.34, -0.10), 0.85, -0.38)
    vfx.moved(start, size=scale)


def icon():
    def make():
        m = U.palette()
        icon_back(m)
        icon_fore(m)
        # Bingkai emas melingkar tepi ikon.
        ring(0.385, 0.022, (0, 0, -0.2), m["gold"], sides=72, tube=10, wide=1.3)
    build(make)
    stage(512, 512, 0.83, solid=True)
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
        icon_fore(U.palette())
    build(make)
    stage(432, 432, 1.12)
    shoot("app_fore")


def splash():
    kit.reset(False)
    m = U.palette()
    rng = random.Random(7)
    ball((0, 0, 1.4), 3.0, Mat("1d1038", 0.9, -1.0, 0.5), (1, 0.7, 0.01), sub=5)
    backdrop(m, 0.20, 0.40, -0.42, 3.4, [(x, rng.uniform(0.09, 0.17), rng.uniform(0.09, 0.27), rng.uniform(-0.14, 0.14))
                                          for x in (-1.12, -0.93, -0.72, -0.54, -0.37, 0.38, 0.55, 0.71, 0.93, 1.13)])
    start = len(kit.PARTS)
    vfx.token()
    vfx.moved(start, (0, 0.14, -0.05), (0, 0.16, 0), 1.45)
    for x, size, lean in ((-0.60, 1.0, 0.28), (-0.38, 0.72, -0.12), (0.42, 0.8, 0.16), (0.66, 1.05, -0.30)):
        hand((x, -0.44, 0.12), size, lean)
        ball((x, -0.475, 0.10), 0.10 * size, Mat("2c1d4a", 0.9), (1.15, 0.26, 0.6), sub=4)
    for _ in range(46):
        at = (rng.uniform(-1.05, 1.05), rng.uniform(-0.3, 0.55), rng.uniform(-0.1, 0.5))
        ball(at, rng.uniform(0.003, 0.007), Mat(rng.choice(("b9ff5a", "d58cff", "ffd97a")), 0.3, -1.0, 2.0), sub=1)
    finish()
    stage(1920, 1080, 2.0, solid=True)
    shoot("splash")


os.makedirs(OUT, exist_ok=True)
for name in WANT:
    globals()[name]()
print("SELESAI")
