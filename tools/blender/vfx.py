"""Model peluru, ledakan, dan benda skill untuk Blender (tanpa jendela).

blender -b --factory-startup -P tools/blender/vfx.py -- <folder keluaran> [nama ...]

bolt_*  : peluru tiap senjata, hidung ke -Z, ekor ke +Z. Shader menekuk ekornya mengikuti jalur.
burst_* : semburan laras dan hantaman tiap unsur, terbuka ke +Z, jari-jari sekitar 1.
Lainnya : roket, peluncur, tengkorak (-Z), tentakel dan mulut Kraken (berdiri ke +Y).
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Euler, Matrix, Vector, noise

import kit
from kit import CLEAN, METAL, PEARL, PLAIN, TINTED, Mat, ball, box, crystal, cyl, lathe, pipe, ring, sheet, spike, sweep

BACK = Vector((0, 0, 1))


def glow(color):
    return Mat(color, 0.1, TINTED, 1.0)


def heat(hot, mid, cool, a, b, along=False):
    """Nyala yang mendingin: dari pangkal (a) ke ujung (b), diukur ke belakang atau dari pusat."""
    c = [Vector([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]) for h in (hot, mid, cool)]

    def paint(p, n, _):
        t = min(1, max(0, ((p.z if along else p.length) - a) / (b - a)))
        return tuple(c[0].lerp(c[1], t * 2) if t < 0.5 else c[1].lerp(c[2], t * 2 - 1))
    return Mat(mid, 0.1, TINTED, 1.0, paint=paint)


def turn(x, y, a):
    return Vector((x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a), 0))


def moved(start, pos=(0, 0, 0), rot=(0, 0, 0), size=1.0):
    """Pindahkan semua bagian yang dibuat sejak indeks `start`."""
    m = Matrix.Translation(Vector(pos)) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((size, size, size, 1))
    for ob in kit.PARTS[start:]:
        ob.data.transform(m)
        ob["bevel"] = ob["bevel"] * size


def swirl(mat, z0, z1, r0, r1, turns, count, thick, phase=0.0, steps=18, sides=5, flat=(1, 1)):
    """Pita berpilin di belakang peluru; menebal di tengah lalu habis di ekor."""
    for k in range(count):
        path = []
        for i in range(steps + 1):
            t = i / steps
            path.append(turn(r0 + (r1 - r0) * math.sin(t * math.pi * 0.62) / math.sin(math.pi * 0.62), 0, phase + math.tau * k / count + turns * math.tau * t) + BACK * (z0 + (z1 - z0) * t))
        sweep(path, [thick * 0.35, thick, thick * 0.8, thick * 0.45, 0.0006], mat, 0, sides, flat)


def zigzag(a, b, r, mat, rng, parts=6, jitter=0.12, fork=0):
    """Petir padat: garis patah meruncing, boleh bercabang."""
    a, b = Vector(a), Vector(b)
    path = [a]
    for i in range(1, parts):
        path.append(a.lerp(b, i / parts) + Vector([rng.uniform(-jitter, jitter) for _ in range(3)]))
    path.append(b)
    sweep(path, [r, r * 0.8, r * 0.55, 0.0006], mat, 0, 4)
    for _ in range(fork):
        k = rng.randrange(1, parts - 1)
        way = (path[k + 1] - path[k]).normalized() + Vector([rng.uniform(-0.8, 0.8) for _ in range(3)])
        zigzag(path[k], path[k] + way * (b - a).length * 0.3, r * 0.5, mat, rng, 3, jitter * 0.5)


def flame(at, way, out, size, mat, bend=0.5, sides=6):
    """Lidah api: gemuk di bawah, melengkung, lancip di ujung."""
    at, way, out = Vector(at), Vector(way).normalized(), Vector(out)
    sweep([at, at + way * size * 0.35 + out * size * bend * 0.6, at + way * size * 0.72 + out * size * bend * 0.35, at + way * size + out * size * bend * 0.8],
          [size * 0.055, size * 0.095, size * 0.050, 0.0008], mat, 8, sides, fn=lambda a, t: 1.0 + 0.35 * math.cos(a * 2 + t * 5))


# --- Peluru laut --------------------------------------------------------------

def bolt_pistol():
    """Duri Karang: tombak karang berkait dengan pusaran air."""
    ivory = Mat("ffe9c8", 0.4, PLAIN, paint=lambda p, n, c: (1.0, 0.86 - 0.62 * min(1, max(0, (p.z + 0.40) * 2.0)), 0.70 - 0.60 * min(1, max(0, (p.z + 0.40) * 2.0))))
    coral = Mat("ff5a2c", 0.5)
    water, foam = glow("22c8ff"), glow("c9f7ff")
    lathe([(0.52, 0), (0.44, 0.013), (0.28, 0.034), (0.10, 0.050), (0.0, 0.044), (-0.05, 0.060), (-0.10, 0.044), (-0.16, 0.02), (-0.18, 0)], ivory, sides=12,
          fn=lambda a, d: 1.0 + 0.14 * math.cos(a * 6 + d * 16))
    for row, z in enumerate((-0.30, -0.17, -0.03)):
        for k in range(4):
            a = math.tau * k / 4 + row * 0.78
            o = turn(1, 0, a)
            spike(o * 0.03 + BACK * z, o * (0.115 + row * 0.025) + BACK * (z + 0.15), 0.014, coral, 5, tuple(o * 0.025))
    for k in range(3):
        o = turn(1, 0, math.tau * k / 3)
        sweep([o * 0.03 + BACK * 0.08, o * 0.11 + BACK * 0.20, o * 0.15 + BACK * 0.34], [0.016, 0.012, 0.004], coral, 5, 5)
        ball(o * 0.155 + BACK * 0.35, 0.018, foam, sub=1)
    swirl(water, -0.12, 1.55, 0.07, 0.15, 1.7, 3, 0.030)
    rng = random.Random(4)
    for i in range(9):
        o = turn(rng.uniform(0.05, 0.17), 0, rng.uniform(0, 6.3))
        ball(o + BACK * (0.3 + i * 0.13), rng.uniform(0.012, 0.028), foam, sub=1)


def bolt_shotgun():
    """Kerang Badai: keong berduri yang berputar."""
    shell = Mat("ffb27a", 0.35, PLAIN, paint=lambda p, n, c: Vector((0.62, 0.22, 0.62)).lerp(Vector((1.0, 0.78, 0.50)), 0.5 + 0.5 * math.sin(math.atan2(p.y, p.x) + p.z * 42)))
    horn, water, foam = Mat("ffe7b8", 0.35), glow("2fb6ff"), glow("d4f8ff")
    lathe([(0.24, 0), (0.20, 0.022), (0.14, 0.052), (0.11, 0.046), (0.05, 0.090), (0.015, 0.080), (-0.05, 0.128), (-0.10, 0.118), (-0.13, 0.05), (-0.14, 0)], shell, sides=16,
          fn=lambda a, d: 1.0 + 0.10 * math.sin(a + d * 42))
    for k in range(10):
        t = k / 9
        o = turn(1, 0, k * 1.25)
        r = 0.045 + 0.08 * t
        spike(o * r + BACK * (-0.12 + 0.18 * t), o * (r + 0.07) + BACK * (-0.08 + 0.18 * t), 0.014, horn, 5)
    ring(0.075, 0.014, (0, 0, 0.13), foam, sides=12, tube=5)
    swirl(water, 0.08, 1.0, 0.10, 0.17, 1.2, 3, 0.034)


def bolt_rifle():
    """Tombak Leviathan: trisula dengan dua ular laut melilit di belakangnya."""
    steel = Mat("bff6ff", 0.2, PEARL)
    gold = Mat("f0b548", 0.3, METAL)
    teal, violet = Mat("12b8a0", 0.35, PLAIN, 0.0), Mat("7a35e0", 0.35, PLAIN, 0.0)
    light, foam = glow("22ffd0"), glow("d6fff6")
    crystal((0, 0, -0.18), (0, 0, -0.66), 0.040, steel, 4)
    crystal((0, 0, -0.20), (0, 0, -0.50), 0.020, light, 4)
    for s in (1, -1):
        sweep([(s * 0.02, 0, -0.10), (s * 0.12, 0, -0.14), (s * 0.135, 0, -0.30), (s * 0.095, 0, -0.50)], [0.024, 0.024, 0.020, 0.0008], steel, 8, 5, (1, 0.7))
        spike((s * 0.13, 0, -0.26), (s * 0.19, 0, -0.14), 0.013, steel, 4)
    lathe([(0.20, 0.022), (0.12, 0.046), (0.05, 0.030), (0.0, 0.040), (-0.10, 0.020), (-0.4, 0.012), (-0.42, 0)], gold, sides=10)
    for k, m in enumerate((teal, violet)):
        path = [turn(0.045 + 0.05 * math.sin(i / 20 * math.pi), 0, math.pi * k + i / 20 * 8.5) + BACK * (-0.05 + i / 20 * 1.15) for i in range(21)]
        sweep(path, [0.034, 0.030, 0.024, 0.014, 0.001], m, 0, 6, fn=lambda a, t: 1.0 + 0.16 * math.sin(t * 90))
        o = path[0]
        ball(o + Vector((0, 0, -0.03)), 0.044, m, (0.9, 0.75, 1.35), sub=2)
        for s in (1, -1):
            ball(o + Vector((s * 0.026, 0.018, -0.055)), 0.010, light, sub=1)
    swirl(light, 0.10, 2.2, 0.05, 0.12, 2.4, 2, 0.022, 0.8, 22)
    swirl(foam, 0.10, 1.4, 0.03, 0.07, 1.6, 1, 0.014)


def bolt_minigun():
    """Pusaran Kraken: cumi kecil berlengan delapan."""
    skin = Mat("8a2be8", 0.35, PLAIN, paint=lambda p, n, c: Vector((0.95, 0.18, 0.70)).lerp(Vector((0.30, 0.14, 0.95)), min(1, max(0, p.z * 2.4 + 0.75))))
    eye, dark, water = glow("ffe45a"), Mat("14061f", 0.4), glow("2f7bff")
    lathe([(0.40, 0), (0.36, 0.018), (0.24, 0.066), (0.12, 0.084), (0.02, 0.068), (-0.03, 0.074), (-0.09, 0.050), (-0.11, 0)], skin, sides=14)
    for s in (1, -1):
        kit.plate([(-0.37, 0), (-0.27, 0.12), (-0.16, 0.08), (-0.18, 0.02)], 0.012, skin, 0.002)
        moved(len(kit.PARTS) - 1, rot=(0, 0, -s * math.pi / 2))
        ball((s * 0.066, 0.02, 0.015), 0.026, eye, sub=2)
        ball((s * 0.088, 0.022, 0.012), 0.011, dark, sub=1)
    for k in range(8):
        a = math.tau * k / 8
        long = 0.95 if k % 4 == 1 else 0.62
        path = [turn(0.045 + 0.075 * math.sin(t * 2.4), 0, a + 0.9 * t) + BACK * (0.07 + long * t) for t in (i / 10 for i in range(11))]
        sweep(path, [0.022, 0.019, 0.012, 0.007, 0.014 if long > 0.9 else 0.001], skin, 0, 5)
    swirl(water, 0.02, 1.3, 0.09, 0.15, 1.5, 3, 0.022, 0.5)
    for k in range(7):
        ball(turn(0.076, 0, k * 2.4) + BACK * (-0.24 + k * 0.035), 0.009, glow("5af0ff"), sub=1)


# --- Peluru klasik --------------------------------------------------------------

def _slug(r, nose, body, jacket, tip, hot, core, trail, tip_at=0.35):
    """Proyektil bubut: ogif, alur ulir, dasar mengecil, lalu panas dan gelombang kejut."""
    curve = [(body + nose * t, r * math.sqrt(max(0.0, 1 - t ** 1.9))) for t in (1.0, 0.93, 0.8, 0.62, 0.4, 0.2, 0.0)]
    mix = lambda p, n, c: tuple(tip) if -p.z > body + nose * (1 - tip_at) else tuple(c)
    paint = Mat(jacket, 0.22, METAL, paint=mix if tip else None)
    lathe(curve + [(body * 0.55, r), (body * 0.52, r * 0.90), (body * 0.44, r * 0.90), (body * 0.41, r), (0, r), (-r * 0.8, r * 0.80), (-r * 0.8, 0)], paint, sides=16)
    for k in range(6):
        o = turn(r * 1.0, 0, math.tau * k / 6)
        box((r * 0.10, r * 0.10, body * 0.34), tuple(o - BACK * body * 0.2), Mat("6a3a18", 0.4, METAL), 0, (0, 0.25, 0))
    lathe([(-r * 0.5, 0), (-r * 0.6, r * 0.75), (-trail * 0.35, r * 0.55), (-trail, 0)], hot, sides=8)
    lathe([(-r * 0.7, 0), (-r * 0.85, r * 0.98), (-trail * 0.10, r * 0.7), (-trail * 0.4, 0)], core, sides=8)


def bolt_classic_pistol():
    _slug(0.055, 0.12, 0.13, "e08a3c", None, glow("ff8a1e"), glow("fff0b0"), 1.0)
    ring(0.085, 0.006, (0, 0, 0.02), glow("ffb84a"), sides=14, tube=4)
    swirl(glow("ff6a14"), 0.05, 0.9, 0.05, 0.07, 1.4, 2, 0.012)


def bolt_classic_shotgun():
    lead = Mat("aab4c2", 0.3, METAL)
    hot, core = glow("ff7a16"), glow("ffe9a0")
    rng = random.Random(2)
    for i in range(4):
        o = turn(0.0 if i == 0 else 0.10, 0, i * 2.09)
        z = 0.0 if i == 0 else rng.uniform(0.06, 0.2)
        start = len(kit.PARTS)
        ball((0, 0, 0), 0.052 if i == 0 else 0.038, lead, sub=2)
        r = 0.045 if i == 0 else 0.032
        lathe([(-0.01, 0), (-0.03, r), (-0.24, r * 0.6), (-0.75, 0)], hot, sides=7)
        lathe([(-0.02, 0), (-0.035, r * 1.15), (-0.12, r * 0.8), (-0.32, 0)], core, sides=7)
        moved(start, tuple(o + BACK * z))


def bolt_classic_rifle():
    _slug(0.042, 0.24, 0.20, "d98a3a", (0.15, 0.85, 0.35), glow("ff9a26"), glow("fff6c4"), 1.8, 0.35)
    for k, z in enumerate((0.0, 0.16)):
        ring(0.075 + k * 0.03, 0.005, (0, 0, z), glow("ffc766"), sides=14, tube=4)
    swirl(glow("ff7a18"), 0.05, 1.5, 0.04, 0.065, 2.2, 2, 0.010, 0, 22)


def bolt_classic_minigun():
    _slug(0.062, 0.24, 0.24, "caa04a", (1.0, 0.12, 0.04), glow("ff5a10"), glow("ffe28a"), 1.5, 0.45)
    ring(0.064, 0.010, (0, 0, -0.03), Mat("7a4a1e", 0.35, METAL), sides=14, tube=5)
    swirl(glow("ff3c0a"), 0.06, 1.3, 0.06, 0.10, 1.8, 3, 0.014)


# --- Peluru arkana ---------------------------------------------------------------

def bolt_arcane_pistol():
    """Kristal badai: petir melompat dari cincin emas ke ekornya."""
    gem, core = glow("3f8cff"), glow("e6f3ff")
    gold = Mat("f2bf4e", 0.25, METAL)
    crystal((0, 0, 0.16), (0, 0, -0.42), 0.062, gem, 6, 0.6)
    crystal((0, 0, 0.10), (0, 0, -0.30), 0.036, core, 4)
    for k, (z, tilt) in enumerate(((-0.10, 0.45), (0.03, -0.45))):
        ring(0.115, 0.010, (0, 0, z), gold, sides=18, tube=5, rot=(tilt, 0.2, 0))
    for k in range(4):
        o = turn(1, 0, math.tau * k / 4)
        spike(o * 0.10 - BACK * 0.04, o * 0.17 - BACK * 0.14, 0.014, gold, 4)
    rng = random.Random(8)
    for k in range(5):
        a = math.tau * k / 5
        zigzag(turn(0.06, 0, a), turn(0.10, 0, a + 0.8) + BACK * rng.uniform(0.9, 1.5), 0.022, core if k % 2 else gem, rng, 8, 0.055, 2)


def dragon_head(scale, hide, horn, eye, tooth, dark):
    start = len(kit.PARTS)
    # Tengkorak, moncong berongga hidung, rahang terbuka.
    ball((0, 0.02, 0.02), 0.12, hide, (0.95, 0.85, 1.15), sub=2)
    lathe([(0.30, 0), (0.285, 0.040), (0.24, 0.056), (0.12, 0.072), (0.0, 0.085), (-0.02, 0)], hide, (0, 0.035, 0), sides=12, squash=(0.95, 0.62), rot=(0.10, 0, 0))
    lathe([(0.24, 0), (0.22, 0.034), (0.12, 0.052), (0.0, 0.070), (-0.02, 0)], hide, (0, -0.060, 0.02), sides=10, squash=(0.95, 0.40), rot=(-0.42, 0, 0))
    lathe([(0.20, 0), (0.12, 0.05), (0.0, 0.06), (-0.02, 0)], dark, (0, -0.018, 0.0), sides=8, squash=(0.9, 0.5), rot=(-0.16, 0, 0))
    for s in (1, -1):
        ball((s * 0.026, 0.070, -0.272), 0.013, dark, sub=1)
        ball((s * 0.075, 0.068, -0.055), 0.026, eye, (0.7, 0.8, 1.2), sub=2)
        sweep([(s * 0.03, 0.090, -0.13), (s * 0.085, 0.105, -0.06), (s * 0.11, 0.085, 0.04)], [0.012, 0.022, 0.012], hide, 5, 5)
        sweep([(s * 0.06, 0.09, 0.05), (s * 0.12, 0.17, 0.16), (s * 0.13, 0.19, 0.30), (s * 0.09, 0.25, 0.42)], [0.034, 0.028, 0.018, 0.001], horn, 8, 6, fn=lambda a, t: 1 + 0.10 * math.sin(t * 60))
        sweep([(s * 0.10, 0.0, 0.06), (s * 0.18, 0.0, 0.16), (s * 0.20, -0.02, 0.28)], [0.024, 0.016, 0.001], horn, 6, 5)
        for i in range(4):
            z = -0.25 + i * 0.055
            spike((s * (0.030 + i * 0.008), 0.012 - i * 0.004, z), (s * (0.032 + i * 0.008), -0.045, z - 0.008), 0.010, tooth, 4)
            spike((s * (0.024 + i * 0.008), -0.115 + i * 0.022, z + 0.055), (s * (0.028 + i * 0.008), -0.060 + i * 0.016, z + 0.045), 0.008, tooth, 4)
    moved(start, size=scale)


def bolt_arcane_shotgun():
    """Naga Api: kepala naga dari bara dengan surai api."""
    hide = Mat("d8330c", 0.5, PLAIN, paint=lambda p, n, c: (1.0, 0.30 + 0.35 * noise.noise(p * 26), 0.04, 0.75 if noise.noise(p * 34) > 0.12 else 0.0))
    yellow, orange = glow("ffe06a"), glow("ff7a0c")
    fires = [heat("fff0a0", "ff8a10", "e01a04", 0.02, 0.62 + 0.14 * k, True) for k in range(3)]
    dragon_head(0.85, hide, Mat("3a1712", 0.4), yellow, Mat("fff0d0", 0.3), yellow)
    for k in range(15):
        a = k * 2.4
        o = turn(1, 0, a)
        flame(o * (0.03 + 0.05 * (k % 2)) + BACK * (0.03 + 0.02 * (k % 4)), BACK + o * (0.10 + 0.13 * (k % 3)), o * 0.3 + turn(0, 0.45, a), 0.50 + 0.17 * (k % 4), fires[k % 3], 0.35, 5)
    swirl(orange, 0.2, 1.3, 0.05, 0.10, 1.0, 3, 0.038)


def bolt_arcane_rifle():
    """Panah es: mata kristal bercabang, batang beku, dan bulu es."""
    ice, deep, frost = glow("9fe6ff"), Mat("3d8fe0", 0.15, PEARL), glow("f2fdff")
    crystal((0, 0, -0.26), (0, 0, -0.78), 0.056, deep, 4)
    crystal((0, 0, -0.30), (0, 0, -0.62), 0.030, frost, 4)
    for k in range(4):
        o = turn(1, 0, math.tau * k / 4 + 0.78)
        crystal(o * 0.02 - BACK * 0.30, o * 0.13 - BACK * 0.16, 0.022, ice, 4)
        crystal(o * 0.015 - BACK * 0.18, o * 0.075 - BACK * 0.07, 0.015, frost, 4)
    sweep([(0, 0, -0.30), (0.004, 0, 0.0), (0, 0.004, 0.42)], [0.020, 0.016, 0.018], deep, 6, 6)
    for k in range(3):
        o = turn(1, 0, math.tau * k / 3)
        for i in range(4):
            z = 0.18 + i * 0.075
            crystal(o * 0.01 + BACK * z, o * (0.13 - i * 0.012) + BACK * (z + 0.16), 0.017, ice if i % 2 else frost, 4)
    rng = random.Random(5)
    for i in range(8):
        o = turn(rng.uniform(0.05, 0.11), 0, rng.uniform(0, 6.3))
        at = o + BACK * (0.55 + i * 0.12)
        crystal(at, at + Vector((rng.uniform(-0.03, 0.03), rng.uniform(-0.03, 0.03), 0.09)), 0.013, frost, 4)
    swirl(ice, 0.25, 1.9, 0.03, 0.09, 1.8, 2, 0.016, 0, 20)


def skull(bone, black, ghost, detail=True):
    """Tengkorak anatomis: tempurung, alis, tulang pipi, rongga hidung, gigi, dan rahang."""
    start = len(kit.PARTS)
    ball((0, 0.045, 0.03), 0.165, bone, (0.86, 0.92, 1.08), sub=3)
    ball((0, 0.075, -0.075), 0.105, bone, (1.05, 0.72, 0.62), sub=2)
    box((0.135, 0.10, 0.09), (0, -0.055, -0.115), bone, 0.03)
    for s in (1, -1):
        ball((s * 0.060, 0.020, -0.128), 0.044, black, (1.0, 0.92, 0.62), sub=2)
        ball((s * 0.060, 0.018, -0.146), 0.022, ghost, sub=2)
        sweep([(s * 0.010, 0.050, -0.166), (s * 0.055, 0.074, -0.160), (s * 0.112, 0.040, -0.112)], [0.013, 0.018, 0.011], bone, 6, 6)
        sweep([(s * 0.035, -0.035, -0.158), (s * 0.090, -0.030, -0.130), (s * 0.132, -0.005, -0.050), (s * 0.135, 0.0, 0.02)], [0.014, 0.022, 0.015, 0.008], bone, 8, 6)
        sweep([(s * 0.122, -0.03, 0.01), (s * 0.108, -0.135, -0.015), (s * 0.060, -0.185, -0.110), (0, -0.196, -0.145)], [0.016, 0.022, 0.021, 0.022], bone, 9, 6)
        spike((s * 0.011, 0.002, -0.166), (s * 0.014, -0.040, -0.164), 0.013, black, 5)
    for i in range(8 if detail else 6):
        n = 8 if detail else 6
        x = (i - (n - 1) / 2) * 0.0185
        back = abs(x) * 0.35
        box((0.0155, 0.036, 0.015), (x, -0.112, -0.160 + back), bone, 0.004)
        box((0.0140, 0.032, 0.013), (x * 0.95, -0.166, -0.158 + back), bone, 0.004)
    if detail:
        sweep([(0.03, 0.180, -0.05), (0.055, 0.200, 0.0), (0.030, 0.206, 0.05), (0.065, 0.182, 0.12)], [0.002, 0.006, 0.005, 0.001], black, 0, 4)
        sweep([(0.055, 0.200, 0.0), (0.085, 0.178, 0.02)], [0.005, 0.001], black, 0, 4)
    return start


def _soul_tail(soul, ghost, count, size, z):
    veil = heat("f4e4ff", "9a3dff", "3a0fa0", z, z + size, True)
    mist = heat("eafff4", "3dffa6", "0a7a6a", z, z + size, True)
    for k in range(count * 2):
        a = k * 2.4
        o = turn(1, 0, a)
        flame(o * (0.05 + 0.05 * (k % 2)) * size + BACK * z, BACK + o * (0.05 + 0.09 * (k % 3)), o * 0.25 + turn(0, 0.4, a), size * (0.65 + 0.16 * (k % 4)), mist if k % 3 == 2 else veil, 0.32, 5)


def bolt_arcane_minigun():
    bone, black, ghost, soul = Mat("f0e6cc", 0.5), Mat("08060c", 0.9), glow("4dffb0"), glow("9a3dff")
    skull(bone, black, ghost, False)
    moved(0, rot=(0.55, 0, 0), size=0.72)
    _soul_tail(soul, ghost, 7, 0.75, 0.06)
    swirl(soul, 0.12, 1.4, 0.07, 0.13, 1.3, 3, 0.030)


# --- Semburan dan hantaman (terbuka ke +Z) ------------------------------------------

def burst_water():
    """Mahkota air: lidah melengkung keluar dengan butiran di ujungnya."""
    sea, foam = glow("1fb0ff"), glow("dcfaff")
    rng = random.Random(1)
    lathe([(0.02, 0.16), (-0.10, 0.26), (-0.26, 0.40), (-0.34, 0.50), (-0.30, 0.47), (-0.10, 0.22), (0.0, 0.0)], sea, sides=18, fn=lambda a, d: 1 + 0.10 * math.sin(a * 9))
    for k in range(13):
        a = math.tau * k / 13 + rng.uniform(-0.1, 0.1)
        o, h = turn(1, 0, a), rng.uniform(0.55, 1.0)
        tip = o * (0.62 + 0.38 * h) + BACK * (0.35 + 0.55 * h)
        sweep([o * 0.36 + BACK * 0.22, o * 0.60 + BACK * (0.30 + 0.35 * h), tip], [0.085, 0.045, 0.012], sea if k % 3 else foam, 6, 5)
        ball(tip + o * 0.05, 0.045 * h, foam, sub=1)
        ball(tip + o * 0.16 + BACK * 0.10, 0.022, foam, sub=1)
    for k in range(5):
        o = turn(rng.uniform(0.02, 0.14), 0, k * 1.26)
        sweep([o, o * 1.3 + BACK * 0.5, o * 0.9 + BACK * rng.uniform(0.8, 1.15)], [0.09, 0.05, 0.002], foam if k % 2 else sea, 5, 5)


def burst_fire():
    yellow, fire = glow("ffe880"), heat("fff2b0", "ff8a10", "d81804", 0.25, 1.0)
    rng = random.Random(3)
    ball((0, 0, 0.12), 0.20, yellow, (1, 1, 0.8), sub=2)
    for k in range(34):
        a, up = k * 2.4, rng.uniform(0.15, 1.3)
        o = turn(1, 0, a)
        flame(o * 0.14 + BACK * 0.08, o + BACK * up, turn(0, 0.4, a) + BACK * 0.35, rng.uniform(0.65, 1.05), fire, 0.4, 5)
    stone = Mat("2a1510", 0.9)
    for k in range(7):
        o = turn(rng.uniform(0.5, 0.9), 0, k * 0.9)
        crystal(o + BACK * rng.uniform(0.2, 0.8), o * 1.12 + BACK * rng.uniform(0.3, 0.9), 0.045, stone, 5)


def burst_lead():
    hot, core, steel = glow("ff8a1c"), glow("fff2b8"), Mat("8e8a86", 0.4, METAL)
    rng = random.Random(6)
    for k in range(16):
        o = turn(1, 0, k * 2.4)
        way = (o * rng.uniform(0.3, 1.0) + BACK * rng.uniform(0.25, 1.0)).normalized()
        spike(way * 0.05, way * rng.uniform(0.55, 1.05), 0.055, core if k % 3 == 0 else hot, 4)
    for k in range(6):
        way = (turn(1, 0, k * 1.05) * 0.8 + BACK * rng.uniform(0.2, 0.9)) * rng.uniform(0.6, 0.9)
        crystal(way, way * 1.10, 0.030, steel, 4)
    ring(0.42, 0.018, (0, 0, 0.10), hot, sides=20, tube=4)


def burst_spark():
    blue, white = glow("3a86ff"), glow("eaf5ff")
    rng = random.Random(9)
    ball((0, 0, 0.10), 0.14, white, sub=2)
    for k in range(11):
        way = (turn(1, 0, k * 2.4) * rng.uniform(0.5, 1.0) + BACK * rng.uniform(0.1, 0.9)).normalized()
        zigzag((0, 0, 0.05), way * rng.uniform(0.75, 1.1), 0.045, white if k % 3 == 0 else blue, rng, 6, 0.08, 1)


def burst_ice():
    ice, deep, frost = glow("8fdcff"), Mat("4aa0ea", 0.15, PEARL), glow("f4fdff")
    rng = random.Random(7)
    for k in range(17):
        way = (turn(1, 0, k * 2.4) * rng.uniform(0.25, 1.0) + BACK * rng.uniform(0.35, 1.0)).normalized()
        crystal(way * 0.03, way * rng.uniform(0.5, 1.08), rng.uniform(0.05, 0.09), (deep, ice, frost)[k % 3], 5)
    for k in range(8):
        way = (turn(1, 0, k * 0.8) + BACK * rng.uniform(0.2, 0.9)) * rng.uniform(0.7, 0.95)
        crystal(way, way * 1.13, 0.024, frost, 4)


def burst_soul():
    soul, ghost, white = glow("8f35ff"), glow("3dffa6"), glow("f0dcff")
    bone, black = Mat("efe4ff", 0.5), Mat("0a0610", 0.9)
    skull(bone, black, ghost, False)
    moved(0, (0, 0, 0.42), (0, math.pi, 0), 1.35)
    veil, mist = heat("f4e4ff", "9a3dff", "3a0fa0", 0.25, 1.0), heat("eafff4", "3dffa6", "0a7a6a", 0.25, 1.0)
    for k in range(24):
        a = math.tau * k / 24
        o = turn(1, 0, a)
        flame(o * 0.20 + BACK * 0.05, o + BACK * (0.15 + 0.4 * (k % 3)), turn(0, 0.5, a) + BACK * 0.3, 0.62 + 0.13 * (k % 4), mist if k % 3 == 2 else veil, 0.45, 5)
    ring(0.36, 0.030, (0, 0, 0.04), soul, sides=20, tube=5)


# --- Skill ----------------------------------------------------------------------------

def rocket():
    body, dark, steel = Mat("7d8a63", 0.45, CLEAN), Mat("2c3035", 0.5, CLEAN), Mat("c2c8ce", 0.22, CLEAN)
    band, red = Mat("f0b41e", 0.45), Mat("d22a18", 0.4)
    lathe([(0.52, 0), (0.50, 0.012), (0.46, 0.014), (0.44, 0.030), (0.38, 0.050), (0.30, 0.062)], red, sides=20)
    lathe([(0.30, 0.062), (0.29, 0.066), (0.02, 0.066), (0.0, 0.060)], body, sides=20)
    lathe([(0.0, 0.060), (-0.01, 0.070), (-0.12, 0.070), (-0.14, 0.060), (-0.24, 0.056), (-0.28, 0.040), (-0.34, 0.056), (-0.345, 0.046), (-0.29, 0.024), (-0.29, 0)], dark, sides=20)
    for z in (-0.27, -0.22, -0.03):
        ring(0.066, 0.006, (0, 0, z), band if z != -0.22 else dark, sides=20, tube=5)
    for k in range(8):
        o = turn(0.068, 0, math.tau * k / 8)
        ball(o + BACK * -0.045, 0.006, steel, sub=1)
    for k in range(4):
        a = math.tau * k / 4 + math.pi / 4
        start = len(kit.PARTS)
        kit.plate([(0.02, 0.055), (0.12, 0.175), (0.27, 0.185), (0.27, 0.150), (0.20, 0.055)], 0.012, steel, 0.003)
        kit.plate([(-0.24, 0.058), (-0.20, 0.110), (-0.14, 0.110), (-0.13, 0.058)], 0.009, steel, 0.002)
        cyl(0.008, 0.06, (0, 0.170, 0.24), red, sides=8)
        moved(start, rot=(0, 0, a))
    # Semburan pendorong berlapis dengan berlian kejut.
    lathe([(-0.31, 0), (-0.33, 0.050), (-0.48, 0.075), (-0.75, 0.045), (-1.25, 0)], glow("ff4a0a"), sides=12, fn=lambda a, d: 1 + 0.16 * math.sin(a * 5 + d * 14))
    lathe([(-0.30, 0), (-0.32, 0.052), (-0.42, 0.052), (-0.80, 0)], glow("ffd25a"), sides=10)
    for k in range(3):
        ball((0, 0, 0.46 + k * 0.17), 0.034 - k * 0.007, glow("fff8dc"), (1, 1, 1.6), sub=1)
    for k in range(6):
        o = turn(1, 0, math.tau * k / 6)
        flame(o * 0.03 + BACK * 0.34, BACK + o * 0.18, o * 0.3, 0.55, heat("fff0a0", "ff8a10", "e01a04", 0.34, 0.85, True), 0.3, 5)


def pod():
    shell, dark, steel = Mat("5f6b4d", 0.5, CLEAN), Mat("282b30", 0.5, CLEAN), Mat("a9b0b8", 0.28, CLEAN)
    yellow, light = Mat("e8ac1c", 0.45), glow("ff5a1a")
    box((0.50, 0.34, 0.56), (0, 0, 0), shell, 0.028)
    for z in (-0.24, 0.05, 0.25):
        box((0.53, 0.37, 0.045), (0, 0, z), dark, 0.012)
    for x in range(3):
        for y in range(2):
            at = ((x - 1) * 0.152, (y - 0.5) * 0.152)
            pipe(0.069, 0.058, -0.24, -0.335, steel, at[0], at[1], 18, 0.003, 0.07)
            lathe([(0.29, 0), (0.27, 0.016), (0.22, 0.040), (0.20, 0.044), (0.20, 0)], Mat("d22a18", 0.4), (at[0], at[1], 0), sides=12)
            ring(0.062, 0.006, (at[0], at[1], 0.285), light, sides=14, tube=5)
            cyl(0.056, 0.05, (at[0], at[1], 0.27), dark, sides=14)
    for s in (1, -1):
        box((0.05, 0.30, 0.10), (s * 0.16, -0.29, 0.12), dark, 0.012, (0.35, 0, 0))
        cyl(0.036, 0.07, (s * 0.16, -0.18, 0.09), steel, "x", 14)
        sweep([(s * 0.12, -0.16, 0.24), (s * 0.10, -0.27, 0.30), (s * 0.09, -0.40, 0.22)], [0.012, 0.012, 0.012], Mat("1a1b1e", 0.7), 6, 6)
        for k in range(4):
            box((0.006, 0.075, 0.026), (s * 0.253, 0.0, -0.11 + k * 0.055), yellow, 0.001, (0.6, 0, 0))
        for z in (-0.16, 0.17):
            for y in (-0.12, 0.12):
                cyl(0.010, 0.012, (s * 0.253, y, z), steel, "x", 8)
    # Kotak bidik dan antena.
    box((0.12, 0.08, 0.20), (0.12, 0.21, -0.06), dark, 0.012)
    ball((0.12, 0.215, -0.165), 0.028, light, (1, 1, 0.5), sub=2)
    sweep([(-0.18, 0.16, 0.18), (-0.18, 0.36, 0.20)], [0.006, 0.002], steel, 0, 5)


def ghost_skull():
    bone = Mat("efe4c8", 0.5, PLAIN, paint=lambda p, n, c: tuple(Vector(c) * (0.80 + 0.28 * noise.noise(p * 18))))
    black, ghost, soul, white = Mat("07050a", 0.95), glow("46ffb0"), glow("9434ff"), glow("e9ccff")
    skull(bone, black, ghost)
    # Mahkota tanduk arwah.
    for s in (1, -1):
        sweep([(s * 0.10, 0.13, 0.0), (s * 0.20, 0.20, 0.05), (s * 0.23, 0.31, 0.02), (s * 0.17, 0.40, -0.06)], [0.032, 0.028, 0.018, 0.001], Mat("3a2450", 0.4), 9, 6, fn=lambda a, t: 1 + 0.12 * math.sin(t * 55))
    moved(0, rot=(0.62, 0, 0))
    _soul_tail(soul, ghost, 9, 0.95, 0.05)
    for k in range(4):
        o = turn(1, 0, math.tau * k / 4 + 0.4)
        flame(o * 0.03 + BACK * 0.12, BACK + o * 0.05, o * 0.2, 1.15, white, 0.12, 5)
    # Dua tangan arwah menjulur ke depan.
    for s in (1, -1):
        wrist = Vector((s * 0.27, -0.12, -0.08))
        sweep([(s * 0.10, -0.06, 0.26), (s * 0.24, -0.12, 0.10), tuple(wrist)], [0.004, 0.030, 0.022], soul, 7, 6)
        for f in range(4):
            base = wrist + Vector((s * (f - 1.5) * 0.024, 0.006, -0.02))
            sweep([wrist, base + Vector((0, 0.030, -0.05)), base + Vector((s * (f - 1.5) * 0.010, 0.0, -0.12))], [0.013, 0.010, 0.001], ghost, 5, 5)


HEIGHT = 3.4


def tentacle():
    """Tentakel berotot: kulit berbintik, dua baris pengisap bercincin, ujung menggulung."""
    def skin(p, n, c):
        t = p.y / HEIGHT
        spots = noise.noise(Vector((p.x * 7, p.y * 4, p.z * 7)))
        a = Vector((0.36, 0.10, 0.52)).lerp(Vector((0.86, 0.20, 0.50)), min(1, max(0, t)))
        a = a.lerp(Vector((0.10, 0.36, 0.62)), min(1, max(0, spots * 1.8)))
        belly = min(1, max(0, -n.z * 1.6 - 0.35))
        return tuple(a.lerp(Vector((0.96, 0.66, 0.66)), belly))
    flesh, rim, cup = Mat("6a3a9a", 0.28, PLAIN, paint=skin), Mat("ffd9c8", 0.35), Mat("a0365e", 0.4)
    spot = glow("34e4ff")
    at = lambda t: Vector((math.sin(t * 5.0) * 0.05, t * HEIGHT, 0))
    wide = lambda t: 0.36 + (0.035 - 0.36) * t ** 0.8
    n = 30
    path = [at(i / n) for i in range(n + 1)]
    sweep(path, [wide(i / n) for i in range(n + 1)], flesh, 0, 16, fn=lambda a, t: 1.0 + 0.035 * math.sin(t * 120) + 0.05 * math.cos(a * 3 + t * 20))
    for i in range(17):
        t = 0.05 + i * 0.054
        r = wide(t)
        for s in (1, -1):
            p = at(t) + Vector((s * r * 0.44, 0, -r * 0.86))
            face = (-math.pi / 2 - 0.0, 0, 0)
            ring(r * 0.27, r * 0.095, tuple(p), rim, sides=12, tube=6, rot=(0, s * 0.35, 0))
            ball(p + Vector((0, 0, r * 0.05)), r * 0.24, cup, (1, 1, 0.45), sub=1)
    for i in range(11):
        t = 0.08 + i * 0.08
        o = turn(1, 0, 0.0)
        a = math.pi / 2 + 0.55 * math.sin(i * 2.1)
        p = at(t) + Vector((math.cos(a), 0, math.sin(a))) * wide(t) * 0.97
        ball(p, 0.050 * (1.15 - t), spot, sub=1)
    # Duri punggung.
    for i in range(9):
        t = 0.10 + i * 0.085
        p = at(t) + Vector((0, 0, wide(t) * 0.92))
        spike(p, p + Vector((0, 0.10, 0.16)) * (1.2 - t), 0.035 * (1.2 - t), rim, 5)


def maw():
    """Mulut Kraken di tengah pusaran: tiga lingkar gigi, paruh, dan empat mata."""
    flesh = Mat("8a1f5c", 0.3, PLAIN, paint=lambda p, n, c: tuple(Vector((0.30, 0.08, 0.42)).lerp(Vector((0.90, 0.16, 0.42)), min(1, max(0, 1.25 - Vector((p.x, 0, p.z)).length * 1.1)))))
    gum, tooth, beak = Mat("c02a55", 0.3), Mat("fff0cf", 0.3), Mat("2a1a22", 0.25)
    eye, dark, lure = glow("ffd23a"), Mat("0a0408", 0.3), glow("2fd8ff")
    up = (math.pi / 2, 0, 0)          # maju (-Z) menjadi +Y
    lathe([(-0.30, 1.25), (0.05, 1.12), (0.34, 0.92), (0.46, 0.74), (0.42, 0.60), (0.20, 0.50), (-0.05, 0.40), (-0.30, 0.20), (-0.34, 0)], flesh, rot=up, sides=30,
          fn=lambda a, d: 1.0 + 0.05 * math.cos(a * 9) + 0.02 * math.sin(a * 23 + d * 9))
    for r, y, count, size, lean in ((0.66, 0.44, 18, 0.30, 0.55), (0.53, 0.24, 14, 0.24, 0.75), (0.42, 0.04, 11, 0.19, 0.9)):
        ring(r, 0.055, (0, y, 0), gum, "y", 26, 6)
        for k in range(count):
            a = math.tau * k / count
            o = Vector((math.cos(a), 0, math.sin(a)))
            tall = size * (1.0 + 0.25 * (k % 2))
            spike(o * r + Vector((0, y, 0)), o * (r - tall * lean) + Vector((0, y + tall, 0)), size * 0.20, tooth, 5, tuple(o * 0.04))
    for s in (1, -1):
        sweep([(0, -0.25, s * 0.20), (0, 0.02, s * 0.17), (0, 0.20, s * 0.03)], [0.16, 0.13, 0.002], beak, 7, 8, (1.0, 0.6))
    for k in range(4):
        a = math.tau * k / 4 + 0.6
        o = Vector((math.cos(a), 0, math.sin(a)))
        p = o * 1.02 + Vector((0, 0.24, 0))
        ball(p, 0.150, flesh, sub=2)
        ball(p + o * 0.05 + Vector((0, 0.07, 0)), 0.118, eye, sub=2)
        d = (o * 0.5 + Vector((0, 0.86, 0))).normalized()
        ball(p + o * 0.05 + Vector((0, 0.07, 0)) + d * 0.085, 0.045, dark, sub=1)
    for k in range(12):
        a = math.tau * k / 12
        o = Vector((math.cos(a), 0, math.sin(a)))
        ball(o * 0.90 + Vector((0, 0.36, 0)), 0.030, lure, sub=1)


LIST = {
    "bolt_pistol": (bolt_pistol, 800), "bolt_shotgun": (bolt_shotgun, 750), "bolt_rifle": (bolt_rifle, 850), "bolt_minigun": (bolt_minigun, 850),
    "bolt_classic_pistol": (bolt_classic_pistol, 450), "bolt_classic_shotgun": (bolt_classic_shotgun, 400), "bolt_classic_rifle": (bolt_classic_rifle, 550), "bolt_classic_minigun": (bolt_classic_minigun, 500),
    "bolt_arcane_pistol": (bolt_arcane_pistol, 700), "bolt_arcane_shotgun": (bolt_arcane_shotgun, 1200), "bolt_arcane_rifle": (bolt_arcane_rifle, 800), "bolt_arcane_minigun": (bolt_arcane_minigun, 1200),
    "burst_water": (burst_water, 600), "burst_fire": (burst_fire, 900), "burst_lead": (burst_lead, 350), "burst_spark": (burst_spark, 450), "burst_ice": (burst_ice, 450), "burst_soul": (burst_soul, 1000),
    "rocket": (rocket, 1600), "pod": (pod, 3000), "skull": (ghost_skull, 1900), "tentacle": (tentacle, 3200), "maw": (maw, 3200),
}


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    os.makedirs(args[0], exist_ok=True)
    for name in args[1:] or LIST:
        make, budget = LIST[name]
        kit.reset(False)
        make()
        kit.export(args[0].replace("\\", "/") + "/%s.bin" % name, budget, 10)


main()
