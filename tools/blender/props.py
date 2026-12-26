"""Perabot lobby dan ruangannya (bukan peta, bukan senjata).

    blender -b --factory-startup -P tools/blender/props.py -- <folder mentah> [nama...]
    godot --headless --path . -s tools/import_props.gd -- <folder mentah>

Ukuran dan titik nolnya dipakai scripts/ui/props.gd. Nama bahan = nama permukaan:
t:<tekstur>, p:<hex> cat, m:<hex> logam, g:<hex>:<terang> menyala; "skin"/"brain" diganti saat dipasang.
"""
import math
import os
import random
import struct
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit  # noqa: E402

_slots = {}


def mat(slot):
    if slot not in _slots:
        part = slot.split(":")
        hexa = part[1] if part[0] in ("p", "m", "g") else "8a5a30"
        _slots[slot] = kit.Mat(hexa, 0.8)
    return _slots[slot]


WOOD, IRON, BRONZE, BRASS, GOLD = "t:planks", "m:7468b8", "m:e08a4a", "m:ffc64a", "m:ffcc33"
BONE, HOLE, DARK = "p:ffeccb", "p:3a1c4a", "p:5b1536"


def turned(profile, slot, pos=(0, 0, 0), sides=16, squash=(1, 1), fn=None):
    """Bubut tegak: [(tinggi, jari-jari)]."""
    return kit.lathe(profile, mat(slot), pos, sides=sides, squash=squash, rot=(math.pi / 2, 0, 0), fn=fn)


def box(size, pos, slot, bevel=0.006, rot=(0, 0, 0)):
    return kit.box(size, pos, mat(slot), bevel, rot, seg=1)


def ball(pos, r, slot, scale=(1, 1, 1), sub=2, rot=(0, 0, 0)):
    return kit.ball(pos, r, mat(slot), scale, rot, sub)


def tube(points, radii, slot, sides=6, steps=0):
    return kit.sweep(points, radii, mat(slot), steps, sides)


def ring(r, thick, pos, slot, axis="y", sides=20, tube_sides=5):
    return kit.ring(r, thick, pos, mat(slot), axis, sides, tube_sides)


def gem(pos, r, slot, up=(0, 1, 0)):
    a, up = Vector(pos), Vector(up).normalized()
    return kit.crystal(a - up * r * 0.4, a + up * r, r, mat(slot), 6)


# --- Perabot ----------------------------------------------------------------

def barrel():
    """Papan-papan lengkung bercelah, empat simpai berpaku, tutup papan, dan keran."""
    bulge = lambda y: 0.25 + 0.085 * math.sin(math.pi * y / 0.72)
    n = 14
    for i in range(n):
        a0, a1 = math.tau * (i + 0.04) / n, math.tau * (i + 0.96) / n
        rows = [[(math.cos(a) * bulge(y), y, math.sin(a) * bulge(y)) for a in (a0, (a0 + a1) / 2, a1)] for y in (0, 0.16, 0.36, 0.56, 0.72)]
        kit.sheet(rows, mat(WOOD), 0.026)
    for y in (0.07, 0.22, 0.5, 0.65):
        ring(bulge(y) + 0.008, 0.013, (0, y, 0), IRON, sides=24, tube_sides=4)
        for i in range(7):
            a = math.tau * (i + 0.3) / 7
            ball((math.cos(a) * (bulge(y) + 0.021), y, math.sin(a) * (bulge(y) + 0.021)), 0.009, BRONZE, sub=1)
    turned([(0.01, 0.24), (0.03, 0.24)], "p:5a361e", sides=14)
    for i in range(5):
        x = -0.168 + i * 0.084
        deep = 2 * math.sqrt(max(0.235 ** 2 - x * x, 0.004))
        box((0.079, 0.022, deep), (x, 0.69, 0), WOOD, 0.004)
    tube([(0, 0.17, 0.29), (0, 0.17, 0.38), (0, 0.13, 0.4)], [0.022, 0.02, 0.016], BRONZE, 7)
    box((0.07, 0.016, 0.016), (0, 0.2, 0.37), BRONZE)


def crate():
    """Peti 0.6 x 0.5 x 0.6: papan terpisah, rangka, palang silang, siku besi berpaku."""
    w, h, d = 0.6, 0.5, 0.6
    box((w - 0.08, h - 0.08, d - 0.08), (0, h / 2, 0), "p:4a2c1a", 0.0)
    for i in range(4):
        y = 0.065 + i * 0.123
        for side in (-1, 1):
            box((w - 0.04, 0.115, 0.03), (0, y, side * (d / 2 - 0.02)), WOOD)
            box((0.03, 0.115, d - 0.04), (side * (w / 2 - 0.02), y, 0), WOOD)
    for i in range(5):
        box((0.112, 0.03, d - 0.03), (-0.236 + i * 0.118, h - 0.015, 0), WOOD)
    for side in (-1, 1):
        box((0.07, 0.66, 0.025), (0, h / 2, side * d / 2), "p:a0683a", 0.005, (0, 0, side * 0.86))
        for sz in (-1, 1):
            x, z = side * (w / 2 - 0.015), sz * (d / 2 - 0.015)
            box((0.07, h + 0.02, 0.07), (x, h / 2, z), BRONZE, 0.008)
            for y in (0.05, h / 2, h - 0.05):
                ball((x, y, z + sz * 0.038), 0.011, IRON, sub=1)


def _skull(sub, teeth):
    """Tengkorak: rongga mata dan hidung dicekungkan, tulang pipi, rahang, dan gigi."""
    ob = ball((0, 0.118, -0.012), 0.1, BONE, (0.9, 0.94, 1.08), sub)
    sockets = [(Vector((s * 0.036, 0.104, 0.092)), 0.036) for s in (-1, 1)] + [(Vector((0, 0.064, 0.1)), 0.018)]
    for v in ob.data.vertices:
        for at, r in sockets:
            d = (Vector((v.co.x, v.co.y)) - at.xy).length
            if d < r and v.co.z > 0.02:
                v.co.z -= (1 - d / r) ** 0.5 * 0.035
        if v.co.y < 0.09 and v.co.z < 0:
            v.co.y += (0.09 - v.co.y) * 0.35
    ob.data.update()
    for at, r in sockets:
        ball((at.x, at.y, at.z - 0.022), r * 0.82, HOLE, (1, 0.95, 0.55), 1 if sub < 2 else 2)
    for s in (-1, 1):
        tube([(s * 0.085, 0.082, 0.02), (s * 0.062, 0.062, 0.078), (s * 0.026, 0.058, 0.088)], [0.016, 0.017, 0.012], BONE, 5)
        tube([(s * 0.062, 0.138, 0.07), (s * 0.03, 0.146, 0.094), (s * 0.006, 0.132, 0.1)], [0.008, 0.012, 0.009], BONE, 5)
    box((0.082, 0.03, 0.06), (0, 0.042, 0.055), BONE, 0.008)
    box((0.07, 0.012, 0.012), (0, 0.022, 0.082), HOLE, 0.0)
    tube([(-0.056, 0.05, 0.012), (-0.048, 0.008, 0.05), (0, 0.002, 0.078), (0.048, 0.008, 0.05), (0.056, 0.05, 0.012)],
         [0.014, 0.012, 0.015, 0.012, 0.014], BONE, 5)
    for i in range(teeth):
        x = (i - (teeth - 1) / 2) * 0.062 / max(teeth - 1, 1)
        box((0.009, 0.017, 0.008), (x, 0.027, 0.086), BONE, 0.0)
        box((0.008, 0.012, 0.008), (x * 0.9, 0.016, 0.082), BONE, 0.0)


def skull():
    _skull(3, 6)


def skull_low():
    """Untuk rak yang berisi puluhan tengkorak."""
    ob = ball((0, 0.115, -0.012), 0.1, BONE, (0.9, 0.94, 1.08), 2)
    ob.data.update()
    for s in (-1, 1):
        ball((s * 0.036, 0.104, 0.08), 0.029, HOLE, (1, 0.95, 0.55), 1)
    ball((0, 0.063, 0.092), 0.014, HOLE, (0.8, 1.1, 0.5), 1)
    box((0.09, 0.055, 0.07), (0, 0.038, 0.048), BONE, 0.0)
    for x in (-0.022, 0.0, 0.022):
        box((0.005, 0.026, 0.004), (x, 0.028, 0.085), HOLE, 0.0)


def coins():
    """Tumpukan koin jari-jari 0.25 dengan permata."""
    rng = random.Random(5)
    for i in range(30):
        a, d = rng.random() * math.tau, math.sqrt(rng.random()) * 0.25
        h = (1 - d / 0.25) * 0.14
        ob = turned([(0, 0), (0, 0.034), (0.009, 0.03), (0.009, 0)], "m:ffd84a" if i % 3 else "m:ffb62e", (math.cos(a) * d, h + 0.006, math.sin(a) * d), 7)
        ob["bevel"] = 0.0
        ob.rotation_euler = (0, 0, 0)
    turned([(0, 0.24), (0.062, 0.15), (0.125, 0.03)], "m:f0a828", sides=11)
    for x, y, z, c in ((0.07, 0.11, 0.08, "g:ff4a6a:0.9"), (-0.1, 0.08, 0.05, "g:49e6ff:0.9"), (0.02, 0.15, -0.04, "g:8cff3c:0.9")):
        gem((x, y, z), 0.032, c, (x, 1, z))


def _lid(x, v):
    """Titik pada tutup peti (engsel di z=-0.25 lokal): v 0 = belakang, 1 = depan."""
    return (x, math.sin(v * math.pi) * 0.2, 0.25 - math.cos(v * math.pi) * 0.25)


def chest():
    """Peti harta terbuka 0.8 x 0.5, tutup lengkung berpapan, simpai kuningan berpaku, gembok."""
    for i in range(3):
        for side in (-1, 1):
            box((0.8, 0.114, 0.028), (0, 0.07 + i * 0.12, side * 0.236), WOOD)
            box((0.028, 0.114, 0.46), (side * 0.386, 0.07 + i * 0.12, 0), WOOD)
    box((0.76, 0.03, 0.46), (0, 0.025, 0), "p:3a2012", 0.0)
    for x in (-0.37, -0.13, 0.13, 0.37):
        for side in (-1, 1):
            box((0.05, 0.38, 0.016), (x, 0.19, side * 0.256), BRASS, 0.004)
            for y in (0.05, 0.19, 0.33):
                ball((x, y, side * 0.268), 0.011, GOLD, sub=1)
    for side in (-1, 1):
        box((0.82, 0.04, 0.035), (0, 0.375, side * 0.236), BRASS, 0.006)
        tube([(side * 0.41, 0.24, -0.08), (side * 0.45, 0.19, 0), (side * 0.41, 0.24, 0.08)], [0.013, 0.013, 0.013], IRON, 6, 6)
    box((0.14, 0.16, 0.03), (0, 0.29, 0.27), GOLD, 0.012)
    ball((0, 0.3, 0.287), 0.022, HOLE, (1, 1, 0.3), 1)
    box((0.012, 0.045, 0.006), (0, 0.27, 0.287), HOLE, 0.0)
    # Tutup: dibuka 66 derajat ke belakang.
    c, s = math.cos(-1.15), math.sin(-1.15)
    open_ = lambda p: (p[0], 0.38 + p[1] * c - p[2] * s, -0.25 + p[1] * s + p[2] * c)
    for k in range(5):
        rows = [[open_(_lid(x, v)) for x in (-0.4, 0.4)] for v in (k / 5 + 0.008, (k + 0.5) / 5, (k + 1) / 5 - 0.008)]
        kit.sheet(rows, mat(WOOD), 0.024)
    for x in (-0.37, -0.13, 0.13, 0.37):
        arc = [open_((x, _lid(x, v)[1] * 1.08 + 0.004, _lid(x, v)[2])) for v in [i / 8 for i in range(9)]]
        tube(arc, [0.022] * 9, BRASS, 5)
    for side in (-0.39, 0.39):
        fill = [[open_((side, 0, _lid(side, v)[2])), open_((side, _lid(side, v)[1], _lid(side, v)[2]))] for v in (0.02, 0.25, 0.5, 0.75, 0.98)]
        kit.sheet(fill, mat(WOOD), 0.02)
    rng = random.Random(9)
    box((0.72, 0.05, 0.42), (0, 0.32, 0), "m:f0a828", 0.02)
    for i in range(40):
        x, z = rng.uniform(-0.33, 0.33), rng.uniform(-0.18, 0.18)
        ob = turned([(0, 0), (0, 0.033), (0.009, 0.029), (0.009, 0)], "m:ffd84a", (x, 0.345 + (0.18 - abs(z)) * 0.3 * rng.random(), z), 8)
        ob["bevel"] = 0.0
    gem((-0.18, 0.39, 0.06), 0.045, "g:ff4a6a:0.9")
    gem((0.2, 0.39, -0.03), 0.04, "g:49e6ff:0.9", (0.4, 1, 0))
    ring(0.06, 0.012, (0.05, 0.39, 0.1), GOLD, sides=14)


def lantern():
    """Lentera gantung enam sisi; titik nol di tengah kaca."""
    turned([(-0.215, 0), (-0.21, 0.035), (-0.19, 0.04), (-0.175, 0.13), (-0.15, 0.135), (-0.135, 0.1), (-0.125, 0.1)], BRONZE, sides=6)
    turned([(0.13, 0.1), (0.14, 0.15), (0.155, 0.145), (0.2, 0.085), (0.23, 0.035), (0.245, 0.03), (0.25, 0)], BRONZE, sides=6)
    turned([(-0.125, 0.062), (-0.06, 0.082), (0.06, 0.082), (0.125, 0.062)], "g:ffc063:2.2", sides=6)
    for y in (-0.122, 0.0, 0.122):
        ring(0.103, 0.008, (0, y, 0), IRON if y == 0 else BRONZE, sides=6, tube_sides=4)
    for i in range(6):
        a = math.tau * i / 6
        c, s = math.cos(a), math.sin(a)
        tube([(c * 0.103, -0.13, s * 0.103), (c * 0.122, 0, s * 0.122), (c * 0.103, 0.13, s * 0.103)], [0.009, 0.009, 0.009], BRONZE, 4, 4)
    ring(0.032, 0.008, (0, 0.275, 0), IRON, "x", 10, 4)


def torch():
    """Obor dinding; titik nol di mulut cawan, dinding di +X."""
    box((0.03, 0.34, 0.15), (0.215, -0.22, 0), IRON, 0.008)
    for y in (-0.09, -0.35):
        ball((0.195, y, 0), 0.018, BRONZE, sub=1)
    tube([(0.205, -0.3, 0), (0.1, -0.27, 0), (0.0, -0.14, 0)], [0.022, 0.02, 0.02], IRON, 6, 8)
    turned([(-0.36, 0), (-0.34, 0.028), (-0.16, 0.042), (-0.1, 0.055)], "p:7a4a2c", sides=8)
    for y in (-0.3, -0.25, -0.2):
        ring(0.037, 0.008, (0, y, 0), "p:c9a06a", sides=8, tube_sides=4)
    turned([(-0.11, 0.05), (-0.07, 0.075), (-0.045, 0.08)], IRON, sides=8)
    ring(0.108, 0.011, (0, 0.015, 0), IRON, sides=12, tube_sides=4)
    for i in range(6):
        a = math.tau * i / 6
        c, s = math.cos(a), math.sin(a)
        tube([(c * 0.06, -0.06, s * 0.06), (c * 0.106, 0.0, s * 0.106), (c * 0.12, 0.075, s * 0.12)], [0.011, 0.01, 0.003], IRON, 4, 5)
    turned([(-0.05, 0.072), (0.0, 0.055), (0.02, 0)], "g:ff8a2a:1.8", sides=8)


def _jar(colour):
    liquid = "g:%s:1.3" % colour
    turned([(0, 0), (0, 0.06), (0.025, 0.086), (0.11, 0.094), (0.17, 0.06), (0.195, 0.042), (0.22, 0.042)], liquid, sides=12)
    ring(0.046, 0.009, (0, 0.215, 0), GOLD, sides=12, tube_sides=4)
    turned([(0.22, 0.045), (0.25, 0.052), (0.285, 0.038), (0.29, 0)], "p:b06a3c", sides=9)
    ring(0.093, 0.006, (0, 0.135, 0), GOLD, sides=14, tube_sides=4)
    box((0.085, 0.07, 0.012), (0, 0.075, 0.09), BONE, 0.004, (-0.06, 0, 0))
    ball((0, 0.077, 0.098), 0.016, HOLE, (1, 1, 0.3), 1)
    for x, y, r in ((0.035, 0.15, 0.012), (-0.02, 0.175, 0.008)):
        ball((x, y, 0.078), r, BONE, sub=1)


def jar_green():
    _jar("8cff3c")


def jar_violet():
    _jar("c05cff")


def jar_cyan():
    _jar("49e6ff")


def crystals():
    """Gugus kristal setinggi 1 satuan di atas batu."""
    rng = random.Random(11)
    colours = ["g:c05cff:1.2", "g:8f6bff:1.2", "g:ff7be0:1.2"]
    for i in range(8):
        a = math.tau * i / 7 + rng.random() * 0.3
        tall = 0.78 if i == 0 else rng.uniform(0.26, 0.52)
        base = Vector((0, 0.03, 0)) if i == 0 else Vector((math.cos(a) * 0.2, 0.02, math.sin(a) * 0.2))
        way = Vector((0.04, 1, 0.02)) if i == 0 else Vector((math.cos(a) * 0.5, 1, math.sin(a) * 0.5)).normalized()
        kit.crystal(base, base + way * tall, tall * (0.14 if i == 0 else 0.17), mat(colours[i % 3]), 6, 0.3)
    for i in range(6):
        a = math.tau * i / 6 + 0.5
        ball((math.cos(a) * 0.23, 0.035, math.sin(a) * 0.23), 0.09, "p:4a3a78", (1.1, 0.55, 0.9), 1, (0, a, 0.2))


def _face(z, big, skin):
    """Wajah zombie kartun pada bidang z, pusat di titik nol."""
    for s in (-1, 1):
        r = 0.072 if s < 0 else 0.054
        ball((s * 0.093, 0.035, z), r, "p:fff36b", (1, 1, 0.55))
        ball((s * 0.088, 0.03, z + r * 0.5), 0.025, "p:5a0f2e", (1, 1, 0.6), 1)
        ball((s * 0.082, 0.04, z + r * 0.5 + 0.016), 0.008, "p:ffffff", sub=1)
        tube([(s * 0.035, 0.105 + (0.0 if s < 0 else 0.015), z + 0.025), (s * 0.1, 0.13, z + 0.03), (s * 0.17, 0.115, z - 0.01)], [0.012, 0.022, 0.012], "p:4c7a24", 5)
    ball((0, -0.02, z + 0.02), 0.034, skin, (0.9, 0.8, 0.9))
    for s in (-1, 1):
        ball((s * 0.012, -0.03, z + 0.047), 0.007, DARK, sub=1)
    ball((0, -0.115, z - 0.012), 0.11, DARK, (1.05, 0.46, 0.4))
    for i, x in enumerate((-0.072, -0.03, 0.028, 0.07)):
        box((0.028, 0.04 if i % 2 else 0.03, 0.022), (x, -0.085, z + 0.028), "p:fff3cf", 0.005, (0, 0, 0.1 * (i - 1.5)))
    for x in (-0.045, 0.045):
        box((0.026, 0.03, 0.022), (x, -0.147, z + 0.026), "p:fff3cf", 0.005)
    tube([(-0.11, -0.165, z + 0.012), (0, -0.175, z + 0.03), (0.11, -0.16, z + 0.012)], [0.012, 0.018, 0.012], skin, 5, 6)
    # Jahitan di pipi.
    tube([(0.14, 0.0, z - 0.012), (0.175, -0.085, z - 0.03)], [0.005, 0.005], DARK, 4)
    for k in range(3):
        c = Vector((0.15 + k * 0.011, -0.022 - k * 0.026, z - 0.012))
        tube([c + Vector((-0.02, -0.009, 0)), c + Vector((0.02, 0.009, 0))], [0.004, 0.004], DARK, 4)


def _brain(y, z):
    for s in (-1, 1):
        ball((s * 0.072, y, z), 0.092, "brain", (0.95, 0.72, 1.0))
        pts = [(s * (0.03 + 0.085 * k / 6), y + 0.055 + 0.012 * math.sin(k * 2.3), z + 0.045 * math.cos(k * 1.9)) for k in range(7)]
        tube(pts, [0.016] * 7, "brain", 5)


def trophy_head():
    """Kepala zombie pajangan; titik nol di tengah wajah."""
    ball((0, 0, 0), 0.24, "skin", (1, 1.06, 0.8), 3)
    for s in (-1, 1):
        ball((s * 0.245, 0.0, -0.01), 0.064, "skin", (0.55, 1.0, 0.7))
        ball((s * 0.262, 0.0, 0.02), 0.028, DARK, (0.4, 1.0, 0.6), 1)
    _brain(0.228, 0.01)
    ring(0.168, 0.016, (0, 0.183, -0.005), "p:4c7a24", sides=18)
    _face(0.172, True, "skin")


def dummy():
    """Boneka sasaran: kaki papan, tiang, badan zombie dari papan dicat, dan papan bidik."""
    for x in (-0.25, 0.25):
        box((0.38, 0.09, 0.13), (x, 0.045, 0), WOOD, 0.012)
    box((0.13, 0.09, 0.8), (0, 0.05, 0), WOOD, 0.012)
    box((0.1, 0.8, 0.1), (0, 0.45, -0.03), WOOD, 0.012)
    for s in (-1, 1):
        tube([(s * 0.32, 0.07, -0.03), (0, 0.55, -0.03)], [0.025, 0.025], IRON, 6)
        ball((s * 0.32, 0.09, -0.02), 0.03, BRONZE, sub=1)
    outline = [(0.2, 0.68), (0.27, 1.02), (0.43, 1.2), (0.47, 1.42), (0.38, 1.53), (0.12, 1.57), (-0.12, 1.57), (-0.38, 1.53), (-0.47, 1.42), (-0.43, 1.2), (-0.27, 1.02), (-0.2, 0.68)]
    # Ujung baju robek.
    hem = [(-0.13, 0.75), (-0.07, 0.66), (0.0, 0.73), (0.08, 0.65), (0.14, 0.73)]
    kit.plate(outline + hem, 0.09, mat("p:ff7a2f"), 0.012, 0.0, 1).rotation_euler = (0, math.pi / 2, 0)
    for y in (0.79, 1.5):
        box((0.44 if y < 1 else 0.7, 0.055, 0.11), (0, y, 0), IRON)
        for x in (-0.17, 0.17):
            ball((x * (1 if y < 1 else 1.7), y, 0.058), 0.016, BRONZE, sub=1)
    head = (0, 1.8, 0)
    before = list(kit.PARTS)
    ball((0, 0, 0), 0.24, "p:a9e04a", (1.0, 1.04, 0.55), 3)
    _brain(0.215, 0.0)
    _face(0.115, False, "p:a9e04a")
    for ob in [o for o in kit.PARTS if o not in before]:
        ob.location = head
    for s in (-1, 1):
        tube([(s * 0.43, 1.43, -0.02), (s * 0.42, 1.4, 0.1), (s * 0.41, 1.39, 0.21)], [0.082, 0.088, 0.095], "p:ff7a2f", 8)
        tube([(s * 0.42, 1.41, 0.12), (s * 0.405, 1.37, 0.3), (s * 0.4, 1.36, 0.43)], [0.056, 0.046, 0.05], "p:a9e04a", 8)
        ball((s * 0.4, 1.355, 0.47), 0.07, "p:a9e04a", (1.0, 0.75, 1.0))
        for k in range(3):
            x = s * 0.4 + (k - 1) * 0.04
            tube([(x, 1.355, 0.5), (x, 1.36, 0.55), (x, 1.32, 0.585)], [0.019, 0.017, 0.01], "p:a9e04a", 5)
    z = 0.046
    for r, c in ((0.27, "fff3dc"), (0.215, "f0304c"), (0.155, "fff3dc"), (0.1, "f0304c"), (0.045, "ffe04a")):
        kit.cyl(r, 0.008, (0, 1.26, z), mat("p:" + c), "z", 26)
        z += 0.006
    ring(0.275, 0.012, (0, 1.26, 0.048), BRONZE, "z", 28)
    for k, (x, y) in enumerate(((0.07, 1.3), (-0.12, 1.17), (0.02, 1.08))):
        ball((x, y, z + 0.004), 0.018, "p:3a1c4a", (1, 1, 0.3), 1)


def banner():
    """Panji 1 x 1 (lebar x tinggi badan kain), tiang di y=0: skalakan x=w, y=h."""
    tube([(-0.62, 0, 0), (0.62, 0, 0)], [0.04, 0.04], GOLD, 8)
    for s in (-1, 1):
        ball((s * 0.65, 0, 0), 0.07, GOLD)
        gem((s * 0.71, 0, 0), 0.035, "g:c05cff:1.1", (s, 0, 0))
        tube([(s * 0.56, 0, 0.02), (s * 0.57, -0.16, 0.05)], [0.008, 0.008], GOLD, 4)
        turned([(-0.1, 0.035), (-0.02, 0.02), (0, 0.012)], "p:ffcc33", (s * 0.57, -0.17, 0.05), 7)
    at = lambda u, v, width, drop, lift: ((u - 0.5) * width, -v * (drop + 0.3 * (1 - abs(u - 0.5) * 2) * v), 0.02 + lift + math.sin(u * 11) * 0.035 * v)
    for width, drop, lift, slot, thick in ((1.0, 1.0, 0.0, "p:ffcc33", 0.012), (0.87, 0.95, 0.022, "p:7a3fe0", 0.012)):
        kit.sheet([[at(u / 14, v / 8, width, drop, lift) for u in range(15)] for v in range(9)], mat(slot), thick)
    for u in (0.0, 0.25, 0.5, 0.75, 1.0):
        x, y, z = at(u, 1.0, 1.0, 1.0, 0.0)
        ball((x, y - 0.03, z), 0.032, GOLD, sub=1)
    # Lambang: tengkorak bermahkota.
    cy, z = -0.5, 0.085
    ball((0, cy + 0.05, z), 0.17, BONE, (1, 0.92, 0.22))
    box((0.17, 0.13, 0.05), (0, cy - 0.12, z), BONE, 0.02)
    for s in (-1, 1):
        ball((s * 0.068, cy + 0.035, z + 0.034), 0.05, "p:35106e", (1, 0.9, 0.25))
        tube([(s * 0.13, cy - 0.17, z - 0.005), (s * -0.19, cy - 0.3, z - 0.005)], [0.022, 0.022], BONE, 5)
        ball((s * -0.2, cy - 0.31, z - 0.005), 0.035, BONE, (1, 1, 0.5), 1)
    ball((0, cy - 0.04, z + 0.04), 0.02, "p:35106e", (0.8, 1.2, 0.3), 1)
    for x in (-0.042, 0.0, 0.042):
        box((0.014, 0.065, 0.014), (x, cy - 0.155, z + 0.026), "p:35106e", 0.0)
    box((0.26, 0.05, 0.04), (0, cy + 0.215, z + 0.012), GOLD, 0.008)
    for x, h in ((-0.105, 0.09), (0.0, 0.13), (0.105, 0.09)):
        kit.spike((x, cy + 0.23, z + 0.012), (x * 1.2, cy + 0.23 + h, z + 0.012), 0.038, mat(GOLD), 6)
        ball((x * 1.2, cy + 0.23 + h, z + 0.012), 0.017, GOLD, sub=1)
    gem((0, cy + 0.215, z + 0.034), 0.022, "g:ff4a6a:1.0", (0, 0, 1))


def cauldron():
    """Kuali ramuan berpaku dengan tiga kaki cakar, cincin pegangan, ramuan bergelembung, sendok tulang."""
    iron = "m:54479a"
    turned([(0.13, 0), (0.14, 0.12), (0.2, 0.29), (0.3, 0.37), (0.4, 0.385), (0.5, 0.33), (0.555, 0.34), (0.575, 0.36), (0.61, 0.36), (0.615, 0.3), (0.585, 0.29)], iron, sides=22)
    for y, r in ((0.29, 0.372), (0.49, 0.345)):
        ring(r, 0.014, (0, y, 0), "m:3c3474", sides=24)
        for i in range(10):
            a = math.tau * i / 10
            ball((math.cos(a) * (r + 0.012), y, math.sin(a) * (r + 0.012)), 0.017, GOLD, sub=1)
    for i in range(3):
        a = math.tau * i / 3 + 0.4
        c, s = math.cos(a), math.sin(a)
        tube([(c * 0.25, 0.25, s * 0.25), (c * 0.36, 0.13, s * 0.36), (c * 0.38, 0.02, s * 0.38)], [0.05, 0.034, 0.042], iron, 7, 6)
    for s in (-1, 1):
        ball((s * 0.355, 0.51, 0), 0.04, GOLD, (0.7, 1, 1), 1)
        ring(0.065, 0.014, (s * 0.385, 0.45, 0), iron, "x", 14)
    turned([(0.585, 0.3), (0.6, 0.2), (0.612, 0)], "g:8cff3c:1.7", sides=18)
    for x, z, r in ((0.1, 0.08, 0.05), (-0.12, -0.02, 0.038), (0.0, -0.13, 0.03), (-0.04, 0.12, 0.022), (0.17, -0.09, 0.02)):
        ball((x, 0.605, z), r, "g:b4ff6a:1.5", sub=1)
    for s, x in ((1, 0.29), (-1, -0.24)):
        tube([(x, 0.6, 0.17 * s), (x * 1.1, 0.56, 0.21 * s)], [0.03, 0.018], "g:8cff3c:1.7", 6)
        ball((x * 1.12, 0.53, 0.22 * s), 0.022, "g:8cff3c:1.7", (1, 1.3, 1), 1)
    tube([(0.05, 0.55, 0), (0.22, 0.8, 0.025), (0.38, 1.0, 0.05)], [0.022, 0.024, 0.026], BONE, 7)
    for dx in (-0.028, 0.028):
        ball((0.38 + dx, 1.015, 0.05), 0.034, BONE, sub=1)


def zombie_arm():
    """Tangan zombie meraih dari liang, tinggi telapak 0.62; lengan baju robek."""
    tube([(0, 0, 0), (-0.02, 0.2, 0.0), (0.02, 0.33, 0.01)], [0.1, 0.088, 0.085], "p:ff7a2f", 9, 6)
    for i in range(6):
        a = math.tau * i / 6
        kit.spike((0.02 + math.cos(a) * 0.068, 0.32, 0.01 + math.sin(a) * 0.068), (0.02 + math.cos(a) * 0.082, 0.4 + 0.02 * (i % 2), 0.01 + math.sin(a) * 0.082), 0.024, mat("p:ff7a2f"), 4)
    tube([(0.0, 0.26, 0.01), (-0.04, 0.44, 0.02), (-0.09, 0.62, 0.06)], [0.064, 0.044, 0.048], "p:a9e04a", 9, 8)
    ball((-0.09, 0.665, 0.062), 0.082, "p:a9e04a", (1.0, 1.0, 0.55))
    ball((-0.03, 0.47, 0.066), 0.02, "p:7a2a4a", (0.8, 1.4, 0.4), 1)
    for i in range(5):
        a = -1.0 + i * 0.45
        k = Vector((-0.09 + math.sin(a) * 0.075, 0.67 + math.cos(a) * 0.07, 0.062))
        mid = k + Vector((math.sin(a) * 0.062, math.cos(a) * 0.075, 0.022))
        tip = mid + Vector((math.sin(a) * 0.02, math.cos(a) * 0.028, 0.07))
        tube([k, mid, tip], [0.027, 0.022, 0.015], "p:a9e04a", 6, 6)
        ball(mid, 0.025, "p:a9e04a", sub=1)
        kit.spike(tip, tip + Vector((0, -0.008, 0.038)), 0.011, mat("p:6a5a2a"), 4)


def _cup(coop):
    body = "m:c4d8ff" if coop else GOLD
    trim = GOLD if coop else "m:ffd98a"
    jewel = "g:ff9a5a:1.4" if coop else "g:49e6ff:1.4"
    turned([(0, 0), (0, 0.25), (0.07, 0.25), (0.09, 0.22), (0.095, 0)], "p:5a3aa8", sides=8)
    flute = lambda a, d: 1.0 + 0.045 * abs(math.sin(a * 8))
    turned([(0.09, 0.2), (0.12, 0.2), (0.16, 0.13), (0.21, 0.055), (0.27, 0.04), (0.3, 0.075), (0.33, 0.085), (0.36, 0.075), (0.39, 0.045), (0.43, 0.06)], body, sides=28)
    turned([(0.42, 0.05), (0.46, 0.13), (0.53, 0.21), (0.6, 0.252)], body, sides=48, fn=flute)
    turned([(0.6, 0.252), (0.68, 0.272), (0.75, 0.28), (0.88, 0.285), (0.96, 0.3), (0.985, 0.32), (1.005, 0.315), (1.0, 0.29)], body, sides=32)
    for y, r, t in ((0.62, 0.262, 0.014), (0.73, 0.282, 0.012), (0.945, 0.305, 0.016), (0.33, 0.085, 0.012), (0.12, 0.2, 0.012)):
        ring(r, t, (0, y, 0), trim, sides=32)
    for i in range(10):
        a = math.tau * i / 10
        o = Vector((math.cos(a), 0, math.sin(a)))
        leaf = [Vector((0, 0.45, 0)) + o * 0.12, Vector((0, 0.53, 0)) + o * 0.23, Vector((0, 0.62, 0)) + o * 0.266]
        tube(leaf, [0.014, 0.03, 0.004], trim, 5, 6)
        gem(Vector((0, 0.84, 0)) + o * 0.286, 0.028, jewel if i % 2 == 0 else trim, o)
        ball(Vector((0, 0.79, 0)) + Vector((math.cos(a + 0.314), 0, math.sin(a + 0.314))) * 0.284, 0.012, trim, sub=1)
    for s in (-1, 1):
        tube([(s * 0.26, 0.6, 0), (s * 0.42, 0.6, 0), (s * 0.5, 0.78, 0), (s * 0.44, 0.98, 0), (s * 0.34, 0.96, 0), (s * 0.36, 0.87, 0)],
             [0.022, 0.028, 0.022, 0.018, 0.016, 0.012], trim, 8, 22)
        ball((s * 0.36, 0.87, 0), 0.028, trim)
    turned([(1.0, 0.3), (1.04, 0.27), (1.09, 0.18), (1.12, 0.08), (1.15, 0.045), (1.16, 0)], body, sides=28)
    ring(0.185, 0.012, (0, 1.088, 0), trim, sides=24)
    if coop:
        for i in range(5):
            a = math.tau * i / 5
            end = (math.cos(a) * 0.13, 1.25, math.sin(a) * 0.13)
            tube([(0, 1.16, 0), (end[0] * 0.6, 1.27, end[2] * 0.6), end], [0.022, 0.016, 0.006], trim, 6, 6)
            ball(end, 0.02, BONE, sub=1)
        ball((0, 1.21, 0), 0.06, jewel)
    else:
        for x in (-1, 0, 1):
            top = 1.36 if x == 0 else 1.31
            tube([(x * 0.07, 1.2, 0), (x * 0.085, top, 0)], [0.012, 0.012], trim, 6)
            kit.spike((x * 0.085, top, 0), (x * 0.09, top + 0.07, 0), 0.026, mat(trim), 6)
        tube([(-0.07, 1.2, 0), (0.07, 1.2, 0)], [0.012, 0.012], trim, 6)
        tube([(0, 1.13, 0), (0, 1.22, 0)], [0.016, 0.014], trim, 6)
        ball((0, 1.16, 0), 0.04, jewel)


def cup_solo():
    _cup(False)


def cup_coop():
    _cup(True)


PROPS = [barrel, crate, skull, skull_low, coins, chest, lantern, torch, jar_green, jar_violet, jar_cyan, crystals,
         trophy_head, dummy, banner, cauldron, zombie_arm, cup_solo, cup_coop]


def write(path):
    """Satu permukaan per bahan: nama, titik, normal, indeks."""
    groups = {}
    names = {m.name: slot for slot, m in _slots.items()}
    bpy.context.view_layer.update()
    for ob in kit.PARTS:
        kit._finish(ob)
    bpy.context.view_layer.update()
    for ob in kit.PARTS:
        me = ob.data
        me.calc_loop_triangles()
        move = ob.matrix_world
        turn = move.to_3x3().inverted().transposed()
        group = groups.setdefault(names[me.materials[0].name], ({}, [], []))
        seen, verts, index = group
        normals = me.corner_normals
        for tri in me.loop_triangles:
            corner = []
            for loop in tri.loops:
                p = move @ me.vertices[me.loops[loop].vertex_index].co
                n = (turn @ Vector(normals[loop].vector)).normalized()
                key = (round(p.x, 5), round(p.y, 5), round(p.z, 5), round(n.x, 2), round(n.y, 2), round(n.z, 2))
                if key not in seen:
                    seen[key] = len(verts)
                    verts.append((p, n))
                corner.append(seen[key])
            if len(set(corner)) == 3:
                index.extend(reversed(corner))      # Godot: muka depan searah jarum jam
    total = 0
    with open(path, "wb") as f:
        f.write(struct.pack("<i", len(groups)))
        for slot, (_, verts, index) in groups.items():
            word = slot.encode()
            f.write(struct.pack("<i", len(word)) + word)
            f.write(struct.pack("<ii", len(verts), len(index)))
            for k in (0, 1):
                f.write(b"".join(struct.pack("<fff", *v[k]) for v in verts))
            f.write(struct.pack("<%di" % len(index), *index))
            total += len(index) // 3
    return total


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    os.makedirs(args[0], exist_ok=True)
    for make in PROPS:
        if args[1:] and make.__name__ not in args[1:]:
            continue
        _slots.clear()
        kit.reset(False)
        make()
        print("%s: %d segitiga" % (make.__name__, write(os.path.join(args[0], make.__name__ + ".bin"))))
    print("SELESAI")


main()
