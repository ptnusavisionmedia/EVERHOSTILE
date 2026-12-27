"""Model peluru, ledakan, dan benda skill untuk Blender (tanpa jendela).

blender -b --factory-startup -P tools/blender/vfx.py -- <folder keluaran> [nama ...]

bolt_*  : peluru tiap senjata, hidung ke -Z, ekor ke +Z. Shader menekuk ekornya mengikuti jalur.
burst_* : semburan laras dan hantaman tiap unsur, terbuka ke +Z, jari-jari sekitar 1.
Lainnya : roket, peluncur, token (-Z), tentakel, mulut Kraken, tangan dan Raja Kubur (berdiri ke +Y).
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Euler, Matrix, Vector, noise

import kit
import undead as U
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


# --- Peluru undead ---------------------------------------------------------------

def _grave_tail(count, size, z, violet=3):
    """Ekor api kubur: hijau racun, tiap lidah ke-`violet` ungu kutukan."""
    green = heat("f4ffd0", "8cff3c", "0c7a3a", z, z + size, True)
    hexed = heat("f4e4ff", "b04cff", "4a10a8", z, z + size, True)
    for k in range(count * 2):
        a = k * 2.4
        o = turn(1, 0, a)
        flame(o * (0.05 + 0.05 * (k % 2)) * size + BACK * z, BACK + o * (0.05 + 0.09 * (k % 3)), o * 0.25 + turn(0, 0.4, a), size * (0.65 + 0.16 * (k % 4)), hexed if k % violet == violet - 1 else green, 0.32, 5)


def bolt_undead_pistol():
    """Jari Lich: telunjuk kerangka berkuku menyala, bercincin kutukan."""
    m = U.palette()
    U.finger([(0, 0, 0.16), (0.012, 0.012, 0.0), (-0.004, 0.018, -0.17), (0, 0.0, -0.31)], 0.050, m["bone"], glow("d8ff8a"), 0.24)
    for k, z in enumerate((0.09, -0.09)):
        ring(0.066 - k * 0.006, 0.014, (0.006, 0.010, z), m["gold"], sides=16, tube=5)
        ball((0.006, 0.088 - k * 0.008, z), 0.026, glow("c05cff"), sub=1)
    for k in range(5):
        o = turn(1, 0, math.tau * k / 5)
        spike(o * 0.030 + BACK * 0.15, o * 0.090 + BACK * 0.29, 0.016, m["old"], 5)
    _grave_tail(5, 0.95, 0.08)
    swirl(glow("8cff3c"), 0.10, 1.5, 0.06, 0.13, 1.6, 2, 0.024)


def bolt_undead_shotgun():
    """Rahang Kubur: rahang bertaring yang menggigit sambil terbang, dikawal serpihan tulang."""
    m = U.palette()
    gum, throat = Mat("c23a68", 0.35), glow("a8ff4a")
    for up in (1, -1):
        start = len(kit.PARTS)
        sweep([(-0.150, 0.02, 0.10), (-0.140, 0.0, -0.06), (-0.075, -0.01, -0.21), (0.0, -0.012, -0.25), (0.075, -0.01, -0.21), (0.140, 0.0, -0.06), (0.150, 0.02, 0.10)], [0.036, 0.040, 0.044, 0.048, 0.044, 0.040, 0.036], m["bone"], 14, 6, up=(0, 1, 0))
        sweep([(-0.120, -0.022, 0.0), (-0.066, -0.030, -0.17), (0, -0.032, -0.205), (0.066, -0.030, -0.17), (0.120, -0.022, 0.0)], [0.026, 0.028, 0.028, 0.028, 0.026], gum, 10, 5)
        for k in range(9):
            a = math.pi * (0.10 + 0.80 * k / 8)
            at = Vector((math.cos(a) * 0.138, -0.022, 0.03 - math.sin(a) * 0.255))
            spike(at, at + Vector((0, -0.125 if k in (2, 6) else -0.080, -0.022)), 0.023, m["bone"], 5)
        ball((0, 0.035, 0.03), 0.128, m["flesh"], (1.0, 0.55, 1.0), sub=2)
        moved(start, (0, 0.085 * up, 0), (0.42 if up > 0 else -0.42, 0, 0 if up > 0 else math.pi))
    ball((0, 0, 0.04), 0.082, throat, (1.1, 0.8, 1.2), sub=2)
    for k in range(8):
        o = turn(1, 0, k * 2.4)
        U.shard(o * (0.20 + 0.03 * (k % 3)) + BACK * (0.02 + 0.09 * k), BACK * -1 + o * 0.4, 0.15, 0.022, m["bone"], k)
    _grave_tail(4, 0.75, 0.10, 4)


def bolt_undead_rifle():
    """Gagak Penuai: gagak arwah menukik dengan sayap terlipat ke belakang."""
    m = U.palette()
    plume = Mat("3a2480", 0.4, PLAIN, paint=lambda p, n, c: Vector((0.16, 0.09, 0.40)).lerp(Vector((0.52, 0.30, 0.98)), min(1, max(0, p.z * 1.1 + 0.35 + 0.35 * noise.noise(p * 12)))))
    light, eye = glow("b264ff"), glow("b8ff4a")
    lathe([(0.24, 0), (0.18, 0.030), (0.05, 0.066), (-0.10, 0.074), (-0.22, 0.050), (-0.27, 0.044), (-0.33, 0.052), (-0.39, 0.036), (-0.42, 0)], plume, sides=12)
    for s in (1, -1):
        # Paruh tulang, mata menyala.
        sweep([(0, s * 0.010, -0.38), (0, 0.014 * s + 0.010, -0.50), (0, -0.004, -0.61)], [0.032, 0.022, 0.0008], m["bone"], 7, 6)
        ball((s * 0.036, 0.018, -0.352), 0.018, eye, sub=1)
        # Bulu primer menyapu ke belakang, makin luar makin pendek.
        root = Vector((s * 0.055, 0.02, -0.14))
        for k in range(7):
            t = k / 6
            way = Vector((s * (1.0 - 0.72 * t), 0.20 - 0.30 * t, 0.42 + 0.75 * t))
            U.feather(root + Vector((s * 0.018 * (6 - k), 0.006 * (6 - k), 0.055 * t)), way, 0.46 + 0.10 * math.sin(t * math.pi), 0.050, light if k == 1 else plume)
        sweep([root, root + Vector((s * 0.12, 0.045, -0.03)), root + Vector((s * 0.24, 0.055, 0.10))], [0.034, 0.030, 0.008], m["bone"], 8, 6)
    for k in range(5):
        x = (k - 2) * 0.032
        U.feather((x * 0.6, 0.0, 0.17), (x * 4.0, 0.0, 1.0), 0.40 - abs(x) * 1.6, 0.032, plume if k % 2 else light)
    swirl(light, 0.22, 2.0, 0.04, 0.11, 2.0, 2, 0.022, 0, 20)
    swirl(eye, 0.24, 1.5, 0.03, 0.07, 1.6, 1, 0.014)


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


def bolt_undead_minigun():
    """Raja Kubur: tengkorak bermahkota dengan surai api kubur."""
    m = U.palette()
    skull(m["bone"], m["black"], glow("a8ff3c"), False)
    U.crown((0, 0.165, 0.03), 0.118, m, points=7, tall=1.0)
    moved(0, rot=(0.42, 0, 0), size=0.78)
    _grave_tail(8, 0.85, 0.06)
    swirl(glow("8cff3c"), 0.12, 1.5, 0.08, 0.14, 1.3, 3, 0.030)


# --- Peluru iblis ----------------------------------------------------------------

def star(r, z, thick, mat, points=5, phase=-math.pi / 2):
    """Segel: lingkar dan bintang, tegak lurus arah terbang."""
    ring(r, thick, (0, 0, z), mat, sides=28, tube=5)
    step = 2 if points % 2 else 3
    tips = [turn(r, 0, phase + math.tau * i * step / points) + BACK * z for i in range(points + 1)]
    for a, b in zip(tips, tips[1:]):
        sweep([a, b], [thick * 0.75, thick * 0.75], mat, 0, 4)


def _hell_tail(count, size, z):
    """Ekor api neraka: jingga dengan lidah merah darah."""
    fire = heat("fff0b0", "ff6a0a", "b01004", z, z + size, True)
    blood = heat("ffd0c0", "ff1a30", "50040c", z, z + size, True)
    for k in range(count * 2):
        o = turn(1, 0, k * 2.4)
        flame(o * (0.04 + 0.04 * (k % 2)) * size + BACK * z, BACK + o * (0.04 + 0.08 * (k % 3)), o * 0.2 + turn(0, 0.3, k * 2.4), size * (0.6 + 0.18 * (k % 4)), blood if k % 3 == 2 else fire, 0.3, 5)


def _obsidian():
    return Mat("2a101c", 0.14, CLEAN)


def bolt_demon_pistol():
    """Pakta Darah: inti lahar di dalam segel, diapit dua pecahan obsidian."""
    dark, gold = _obsidian(), Mat("e6a02c", 0.2, CLEAN)
    ball((0, 0, -0.06), 0.075, glow("ffd864"), sub=2)
    crystal((0, 0, -0.04), (0, 0, -0.34), 0.052, glow("ff6a14"), 5)
    crystal((0, 0, -0.04), (0, 0, 0.20), 0.052, dark, 5)
    star(0.140, -0.04, 0.012, glow("ff5a0e"))
    ring(0.160, 0.007, (0, 0, -0.04), gold, sides=28, tube=4)
    for s in (1, -1):
        crystal((s * 0.12, 0, 0.08), (s * 0.10, 0, -0.20), 0.030, dark, 4)
        crystal((s * 0.12, 0, 0.08), (s * 0.15, 0, 0.30), 0.030, glow("ff2436"), 4)
    _hell_tail(4, 0.80, 0.10)


def bolt_demon_shotgun():
    """Gerbang Neraka: sobekan portal dengan taji emas, menyeret pecahan gerbang."""
    dark, gold = _obsidian(), Mat("e6a02c", 0.2, CLEAN)
    ball((0, 0, -0.02), 0.085, glow("ff1c34"), (1, 1, 0.7), sub=2)
    ball((0, 0, -0.08), 0.045, glow("ffd864"), sub=2)
    for k in range(3):
        path = [turn(0.20 * (1 - t) + 0.02, 0, math.tau * k / 3 + t * 3.6) + BACK * (0.02 - 0.12 * t) for t in (i / 12 for i in range(13))]
        sweep(path, [0.004, 0.030, 0.008], glow("ff6a14") if k % 2 else glow("ff1c34"), 0, 5)
    ring(0.215, 0.022, (0, 0, 0.02), dark, sides=24, tube=5)
    for k in range(6):
        o = turn(1, 0, math.tau * k / 6)
        crystal(o * 0.21 + BACK * 0.02, o * 0.33 + BACK * -0.06, 0.026, gold if k % 2 else dark, 4)
        crystal(o * 0.14 + BACK * (0.16 + 0.05 * (k % 3)), o * 0.17 + BACK * (0.36 + 0.07 * (k % 3)), 0.028, dark, 4)
    _hell_tail(4, 0.70, 0.10)


def bolt_demon_rifle():
    """Trisula Belial: mata tombak bercabang tiga dililit petir darah."""
    dark, gold, red = _obsidian(), Mat("e6a02c", 0.2, CLEAN), glow("ff1c34")
    crystal((0, 0, -0.10), (0, 0, -0.56), 0.055, glow("ffd864"), 4)
    crystal((0, 0, -0.10), (0, 0, 0.34), 0.040, red, 4)
    for s in (1, -1):
        sweep([(0, 0, -0.06), (s * 0.11, 0, -0.12), (s * 0.12, 0, -0.30), (s * 0.085, 0, -0.44)], [0.030, 0.034, 0.022, 0.0006], dark, 8, 5, (1.0, 0.6))
        sweep([(s * 0.11, 0, -0.10), (s * 0.20, 0, 0.14)], [0.022, 0.0006], dark, 0, 4)
    for z in (-0.08, 0.14):
        ring(0.070, 0.012, (0, 0, z), gold, sides=4, tube=5)
    rng = random.Random(5)
    for k in range(3):
        o = turn(1, 0, math.tau * k / 3)
        zigzag(o * 0.05 + BACK * -0.2, o * 0.09 + BACK * 0.9, 0.014, red, rng, 7, 0.05)
    swirl(glow("ff6a14"), 0.20, 1.6, 0.04, 0.09, 1.8, 2, 0.016, 0, 20)


def bolt_demon_minigun():
    """Gerhana Abaddon: matahari hitam berkorona di dalam segel."""
    ball((0, 0, -0.03), 0.100, Mat("0a0408", 0.9), sub=3)
    fire, pale = glow("ff6a14"), glow("ffd864")
    ring(0.112, 0.014, (0, 0, -0.03), pale, sides=28, tube=5)
    for k in range(12):
        o = turn(1, 0, math.tau * k / 12)
        flame(o * 0.11 + BACK * -0.03, o + BACK * 0.55, o * 0.1, 0.17 if k % 2 else 0.11, fire if k % 2 else pale, 0.35, 5)
    star(0.190, 0.10, 0.009, glow("ff1c34"), 7)
    _hell_tail(6, 0.80, 0.08)


def burst_hell():
    """Segel terbuka dengan lidah api dan pecahan obsidian terlempar."""
    fire, pale, dark = heat("fff2b0", "ff6a0a", "b01004", 0.2, 1.0), glow("ffd864"), _obsidian()
    star(0.56, 0.20, 0.022, glow("ff3010"))
    ring(0.68, 0.014, (0, 0, 0.20), pale, sides=32, tube=4)
    rng = random.Random(8)
    for k in range(10):
        o = turn(1, 0, math.tau * k / 10 + rng.uniform(-0.1, 0.1))
        flame(o * 0.22, o * 0.75 + BACK * rng.uniform(0.35, 0.8), turn(o.x, o.y, 1.2) * 0.3, rng.uniform(0.6, 1.0), fire, 0.45, 5)
    for k in range(7):
        o = turn(1, 0, k * 2.4)
        crystal(o * 0.55 + BACK * 0.3, o * (0.85 + 0.2 * (k % 2)) + BACK * (0.45 + 0.1 * (k % 3)), 0.050, dark, 4)
    crystal((0, 0, 0.05), (0, 0, 1.05), 0.14, pale, 5)
    ball((0, 0, 0.12), 0.22, glow("ff8a20"), (1, 1, 0.7), sub=2)


def black_sun():
    """Matahari hitam skill Tatapan Gerhana, jari-jari 1: korona, dua gelang giroskop, dan taji."""
    dark, gold = _obsidian(), Mat("e6a02c", 0.2, CLEAN)
    fire, pale, red = glow("ff6a14"), glow("ffd864"), glow("ff1c34")
    ball((0, 0, 0), 1.0, Mat("06020a", 0.95), sub=4)
    ring(1.08, 0.085, (0, 0, 0), pale, sides=56, tube=6)
    ring(1.20, 0.030, (0, 0, 0), red, sides=56, tube=5)
    for k in range(22):
        o = turn(1, 0, math.tau * k / 22)
        flame(o * 1.10, o, turn(o.x, o.y, math.pi / 2) * 0.35, 0.90 if k % 2 == 0 else 0.55, fire if k % 2 else pale, 0.55, 5)
    for tilt, r in ((0.55, 1.95), (-0.75, 2.30)):
        start = len(kit.PARTS)
        ring(r, 0.055, (0, 0, 0), gold, sides=64, tube=6)
        for k in range(10):
            o = turn(1, 0, math.tau * k / 10)
            crystal(o * r, o * (r + 0.42), 0.085, dark if k % 2 else red, 4)
        moved(start, rot=(math.pi / 2 - tilt, tilt * 0.6, 0))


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


def burst_ecto():
    """Api kubur: lidah hijau dengan tangan-tangan kecil yang mencakar keluar."""
    green, pale = heat("f6ffd8", "8cff3c", "0a7a3e", 0.2, 1.0), glow("e8ffb4")
    hexed = heat("f4e4ff", "b04cff", "4a10a8", 0.2, 1.0)
    m = U.palette()
    ball((0, 0, 0.12), 0.18, pale, (1, 1, 0.8), sub=2)
    rng = random.Random(11)
    for k in range(26):
        a = k * 2.4
        o = turn(1, 0, a)
        flame(o * 0.14 + BACK * 0.06, o + BACK * rng.uniform(0.1, 1.2), turn(0, 0.5, a) + BACK * 0.3, rng.uniform(0.6, 1.0), hexed if k % 4 == 3 else green, 0.45, 5)
    for k in range(5):
        o = turn(1, 0, math.tau * k / 5 + 0.3)
        U.finger([o * 0.20 + BACK * 0.16, o * 0.42 + BACK * 0.46, o * 0.66 + BACK * 0.58], 0.040, m["bone"], pale, 0.15)


def burst_bone():
    """Tulang pecah: serpihan, taring, dan debu kapur."""
    m = U.palette()
    dust, glare = Mat("e8dcc0", 0.9), glow("b4ff5a")
    rng = random.Random(12)
    ball((0, 0, 0.10), 0.16, glare, sub=2)
    for k in range(22):
        way = (turn(1, 0, k * 2.4) * rng.uniform(0.3, 1.0) + BACK * rng.uniform(0.2, 1.0)).normalized()
        U.shard(way * rng.uniform(0.38, 0.72), way, rng.uniform(0.35, 0.62), rng.uniform(0.045, 0.085), m["bone"] if k % 3 else m["old"], k)
    for k in range(7):
        way = (turn(1, 0, k * 0.9) + BACK * rng.uniform(0.2, 0.9)).normalized() * rng.uniform(0.75, 0.95)
        spike(way, way * 1.22, 0.050, m["bone"], 5)
    for k in range(9):
        o = turn(rng.uniform(0.25, 0.55), 0, k * 0.7)
        ball(o + BACK * rng.uniform(0.05, 0.35), rng.uniform(0.07, 0.13), dust, sub=1)


def burst_raven():
    """Bulu gagak berhamburan dengan cakar cahaya ungu."""
    dark, light, eye = Mat("3a2480", 0.4), glow("b264ff"), glow("c8ff6a")
    rng = random.Random(13)
    ball((0, 0, 0.10), 0.14, eye, sub=2)
    for k in range(20):
        way = (turn(1, 0, k * 2.4) * rng.uniform(0.35, 1.0) + BACK * rng.uniform(0.15, 1.0)).normalized()
        U.feather(way * 0.14, way + turn(0, 0.25, k), rng.uniform(0.60, 0.92), 0.075, light if k % 3 == 0 else dark, turn(0.3, 1, k * 1.7))
    for k in range(3):
        o = turn(1, 0, math.tau * k / 3)
        side = turn(0, 1, math.tau * k / 3)
        sweep([o * 0.75 - side * 0.35 + BACK * 0.1, o * 0.62 + BACK * 0.24, o * 0.75 + side * 0.40 + BACK * 0.1], [0.002, 0.055, 0.002], light, 9, 5)


def burst_soul():
    """Tengkorak raja meraung di tengah kobaran api kubur."""
    m = U.palette()
    skull(m["bone"], m["black"], glow("a8ff3c"), False)
    U.crown((0, 0.165, 0.03), 0.118, m, points=7)
    moved(0, (0, 0, 0.42), (0, math.pi, 0), 1.35)
    green, hexed = heat("f4ffd0", "8cff3c", "0c7a3a", 0.25, 1.0), heat("f4e4ff", "b04cff", "4a10a8", 0.25, 1.0)
    for k in range(24):
        a = math.tau * k / 24
        o = turn(1, 0, a)
        flame(o * 0.20 + BACK * 0.05, o + BACK * (0.15 + 0.4 * (k % 3)), turn(0, 0.5, a) + BACK * 0.3, 0.62 + 0.13 * (k % 4), hexed if k % 3 == 2 else green, 0.45, 5)
    ring(0.36, 0.030, (0, 0, 0.04), glow("c05cff"), sides=20, tube=5)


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


PALM = 1.05          # tinggi telapak tangan kubur; sama dengan shaders/grave.gdshader


def grave_hand():
    """Tangan raksasa dari kubur: lengan bawah, telapak, lima jari tegak yang ditekuk shader."""
    m = U.palette()
    claw = Mat("3a2458", 0.22)
    for s in (1, -1):
        U.bone((s * 0.075, -0.25, 0), (s * 0.095, PALM - 0.24, 0), 0.062, m["bone"], 1.5, 8)
    for k in range(6):
        a = math.tau * k / 6
        ball((math.cos(a) * 0.105, PALM - 0.17 + 0.03 * (k % 2), math.sin(a) * 0.105), 0.068, m["old"], sub=2)
    ball((0, PALM - 0.05, 0), 0.20, m["flesh"], (1.15, 0.45, 1.15), sub=2)
    # Belenggu patah dan perban di pergelangan.
    ring(0.185, 0.040, (0, PALM - 0.36, 0), m["iron"], "y", 18, 6)
    for k in range(5):
        a = math.tau * k / 5
        ball((math.cos(a) * 0.215, PALM - 0.36, math.sin(a) * 0.215), 0.026, m["gold"], sub=1)
    sweep([(0.16, PALM - 0.30, 0.08), (0.27, PALM - 0.44, 0.14), (0.30, PALM - 0.70, 0.18)], [0.055, 0.045, 0.004], m["wrap"], 8, 5, (1, 0.25))
    for k in range(5):
        a = math.tau * k / 5 + 0.3
        o = Vector((math.cos(a), 0, math.sin(a)))
        long = 0.78 if k == 0 else 1.0
        r = 0.062
        U.bone(o * 0.06 + Vector((0, PALM - 0.06, 0)), o * 0.30 + Vector((0, PALM + 0.02, 0)), 0.052, m["bone"], 1.4, 7)
        y = PALM
        for i, part in enumerate((0.40, 0.31, 0.24)):
            q = r * (1 - 0.15 * i)
            sweep([o * 0.32 + Vector((0, y, 0)), o * 0.32 + Vector((0, y + part * long * 0.5, 0)), o * 0.32 + Vector((0, y + part * long, 0))], [q * 1.05, q * 0.70, q * 0.95], m["bone"], 6, 8)
            ball(o * 0.32 + Vector((0, y, 0)), q * 1.32, m["bone"], sub=2)
            y += part * long
        sweep([o * 0.32 + Vector((0, y - 0.02, 0)), o * 0.31 + Vector((0, y + 0.13, 0)), o * 0.29 + Vector((0, y + 0.27, 0))], [0.050, 0.034, 0.001], claw, 7, 6)
    # Gumpalan tanah dan akar yang ikut terangkat.
    rng = random.Random(3)
    soil = Mat("4a2a4e", 0.95)
    for k in range(9):
        a = math.tau * k / 9 + rng.uniform(-0.2, 0.2)
        ball((math.cos(a) * 0.27, rng.uniform(-0.06, 0.05), math.sin(a) * 0.27), rng.uniform(0.09, 0.15), soil, (1.2, 0.7, 1.0), sub=1)


KING = 4.3           # tinggi Raja Kubur; sama dengan shaders/grave.gdshader


def grave_king():
    """Raja Kubur: badan kerangka bermahkota dan berjubah, dua tangan menggenggam sabit raksasa. Depan = -Z."""
    m = U.palette()
    fire, hexed = glow("9dff4f"), glow("c05cff")
    robe = Mat("5a2a9a", 0.8, PLAIN, paint=lambda p, n, c: Vector((0.16, 0.07, 0.36)).lerp(Vector((0.52, 0.24, 0.86)), min(1, max(0, p.y / 3.2 + 0.25 * noise.noise(Vector((p.x * 3, p.y * 0.8, p.z * 3)))))))
    # Jubah koyak dari pinggang ke tanah.
    lathe([(0.35, 0.98), (0.0, 0.86), (-0.55, 0.62), (-1.15, 0.42), (-1.50, 0.34), (-1.52, 0.0)], robe, (0, 0, 0.05), rot=(math.pi / 2, 0, 0), sides=26, fn=lambda a, d: 1.0 + 0.11 * math.cos(a * 9) + 0.05 * math.sin(a * 4 + d * 3))
    for k in range(11):
        a = math.tau * k / 11
        o = Vector((math.cos(a), 0, math.sin(a)))
        spike(o * 0.92 + Vector((0, 0.05, 0)), o * 1.30 + Vector((0, -0.25, 0)), 0.16, robe, 5)
    ring(0.40, 0.065, (0, 1.42, 0.05), m["gold"], "y", 22, 6)
    ball((0, 1.42, -0.37), 0.105, fire, (1, 1, 0.6), sub=2)
    # Tulang belakang, api di rongga dada, dan enam pasang rusuk.
    sweep([(0, 1.35, 0.10), (0, 2.0, 0.16), (0, 2.75, 0.10), (0, 3.15, 0.0)], [0.10, 0.085, 0.080, 0.070], m["bone"], 14, 8, fn=lambda a, t: 1 + 0.28 * math.sin(t * 62))
    ball((0, 2.18, -0.02), 0.225, fire, (1.0, 1.35, 0.85), sub=2)
    ball((0, 2.18, -0.04), 0.13, glow("f2ffd0"), (1.0, 1.3, 0.9), sub=1)
    for i in range(6):
        y = 2.72 - i * 0.20
        w = 0.52 - 0.045 * abs(i - 1.5)
        for s in (1, -1):
            sweep([(0, y + 0.05, 0.14), (s * w, y + 0.02, 0.04), (s * w * 0.86, y - 0.13, -0.26), (s * 0.07, y - 0.17, -0.36)], [0.045, 0.052, 0.046, 0.030], m["bone"], 10, 6)
    box((0.13, 0.95, 0.07), (0, 2.16, -0.37), m["old"], 0.03)
    # Bahu: tengkorak dan duri; kerah jubah menjulang.
    for s in (1, -1):
        U.bone((s * 0.08, 2.86, -0.10), (s * 0.66, 2.88, 0.0), 0.060, m["bone"], 1.4, 7)
        ball((s * 0.76, 2.90, 0.02), 0.27, m["gold"], (1.05, 0.72, 1.05), sub=2)
        for k in range(4):
            a = -0.7 + k * 0.48
            d = Vector((s * (0.55 + 0.25 * math.cos(a)), 0.80, math.sin(a) * 0.8)).normalized()
            spike(Vector((s * 0.80, 2.98, 0.02)) + d * 0.08, Vector((s * 0.80, 2.98, 0.02)) + d * (0.52 if k in (1, 2) else 0.36), 0.075, m["bone"], 6, tuple(Vector((s * 0.05, 0, 0.0))))
        for k in range(4):
            at = Vector((s * (0.20 + 0.13 * k), 2.88, 0.18))
            U.feather(at, (s * (0.12 + 0.20 * k), 1.0, 0.34), 1.02 - 0.12 * k, 0.17, robe, (0, 0, 1))
    # Kepala bermahkota yang menunduk ke depan.
    start = len(kit.PARTS)
    skull(m["bone"], m["black"], fire)
    U.crown((0, 0.165, 0.03), 0.128, m, points=9, tall=1.25)
    for k in range(5):
        a = math.pi * (0.15 + 0.7 * k / 4)
        flame((math.cos(a) * 0.09, 0.02, 0.16), (math.cos(a) * 0.5, 0.45, 1.0), (0, 0.4, 0), 0.52, heat("f4ffd0", "8cff3c", "0c7a3a", 0.1, 0.65), 0.3, 5)
    moved(start, (0, 3.50, -0.20), (-0.16, 0, 0), 2.15)
    # Lengan: kanan di ujung gagang, kiri di tengah.
    top, low = Vector((-0.98, 2.62, -1.05)), Vector((0.62, 1.72, -0.92))
    for shoulder, elbow, hand in ((Vector((0.80, 2.80, 0.0)), Vector((1.12, 2.08, -0.36)), low), (Vector((-0.80, 2.80, 0.0)), Vector((-1.26, 2.24, -0.46)), low.lerp(top, 0.74))):
        U.bone(shoulder, elbow, 0.066, m["bone"], 1.45, 8)
        U.bone(elbow, hand + Vector((0, 0.03, 0.10)), 0.054, m["bone"], 1.45, 8)
        ring(0.105, 0.035, tuple(elbow.lerp(hand, 0.68)), m["gold"], sides=14, tube=5, rot=tuple((hand - elbow).to_track_quat("Z", "Y").to_euler()))
        way = (top - low).normalized()
        for f in range(4):
            q = hand + way * (f - 1.5) * 0.075
            sweep([q + Vector((0, 0.05, 0.08)), q + Vector((0, 0.10, -0.05)), q + Vector((0, 0.0, -0.11)), q + Vector((0, -0.08, -0.02))], [0.034, 0.034, 0.030, 0.012], m["bone"], 7, 5)
    # Sabit raksasa: gagang tulang, bilah melengkung bermata api.
    way = (top - low).normalized()
    head = top + way * 0.95
    sweep([low - way * 0.80, low, top, head], [0.050, 0.048, 0.050, 0.062], m["wood"], 18, 7)
    for q in (0.10, 0.52, 0.94):
        ring(0.066, 0.022, tuple(low.lerp(head, q)), m["gold"], sides=12, tube=5, rot=tuple(way.to_track_quat("Z", "Y").to_euler()))
    spike(low - way * 0.78, low - way * 1.10, 0.060, m["steel"], 6)
    ball(head, 0.13, hexed, sub=2)
    out = Vector((-0.10, -0.30, -1.0)).normalized()     # arah bilah: ke depan
    side = way.cross(out).normalized()
    curve = [head + out * 2.15 * math.sin(t * 1.5) + way * 0.55 * math.sin(t * 2.6) - way * 1.05 * t * t for t in (i / 12 for i in range(13))]
    sweep(curve, [0.21, 0.27, 0.25, 0.19, 0.10, 0.002], m["steel"], 22, 8, (1.0, 0.16), up=tuple(side))
    edge = [p - way * (0.21 + 0.06 * math.sin(i / 12 * 3)) * (1 - i / 12) ** 0.7 for i, p in enumerate(curve)]
    sweep(edge, [0.030, 0.042, 0.036, 0.022, 0.001], fire, 22, 5)
    for k in range(4):
        q = curve[1 + k * 2]
        spike(q + way * 0.17, q + way * (0.42 - k * 0.05) - out * 0.10, 0.060, m["steel"], 5)


def zombie_head(m):
    """Wajah zombie timbul, muka ke -Z, lebar sekitar 0.25: otak terbuka, jahitan, mata tak sama besar, gigi ompong."""
    skin = Mat("6fbf3f", 0.55, paint=lambda p, n, c: c * (0.82 + 0.3 * (0.5 + 0.5 * noise.noise(p * 48))))
    dark = Mat("2f5a25", 0.7)
    brain = Mat("ff6f9c", 0.3)
    hair = Mat("33205c", 0.5)
    tooth = Mat("f1e4b0", 0.4)
    white = Mat("fbf7dc", 0.15)
    iris = glow("c8ff2e")
    R, D = 0.100, 0.56

    def front(x, y, lift=0.0):
        """Titik di permukaan wajah, `lift` di depannya."""
        q = max(0.04, 1 - (x / R) ** 2 - ((y - 0.012) / (R * 1.04)) ** 2)
        return (x, y, -R * D * math.sqrt(q) - lift)

    ball((0, 0.012, 0), R, skin, (1.0, 1.04, D))
    ball((0.004, -0.056, -0.006), 0.062, skin, (1.12, 0.82, 0.68))
    # Telinga: yang kanan sobek.
    ball((-0.100, 0.002, 0.004), 0.026, skin, (0.75, 1.15, 0.6), sub=2)
    ball((0.099, 0.004, 0.004), 0.024, skin, (0.75, 0.9, 0.6), sub=2)
    ball((-0.104, 0.002, -0.012), 0.011, dark, (0.7, 1.2, 0.6), sub=1)
    # Rongga mata, bola mata besar melotot di kiri, yang kanan menyipit.
    for x, y, r in ((-0.037, 0.016, 0.034), (0.040, 0.010, 0.026)):
        ball(front(x, y, -0.006), r, dark, (1, 0.95, 0.5), sub=2)
    ball(front(-0.037, 0.016, 0.004), 0.027, white, (1, 1, 0.75))
    ball(front(-0.035, 0.014, 0.022), 0.0125, iris, (1, 1, 0.6), sub=2)
    ball(front(-0.035, 0.014, 0.029), 0.0055, m["black"], sub=1)
    ball(front(-0.041, 0.022, 0.031), 0.0032, white, sub=1)
    ball(front(0.040, 0.010, 0.006), 0.017, white, (1, 0.85, 0.7), sub=2)
    ball(front(0.038, 0.008, 0.017), 0.0062, m["black"], sub=1)
    sweep([front(0.014, 0.022, 0.012), front(0.040, 0.028, 0.016), front(0.066, 0.016, 0.008)], [0.006, 0.009, 0.005], skin, 6, 8)
    # Alis menukik.
    sweep([front(-0.072, 0.050, 0.004), front(-0.040, 0.054, 0.014), front(-0.008, 0.040, 0.010)], [0.006, 0.010, 0.006], dark, 8, 8)
    sweep([front(0.010, 0.036, 0.010), front(0.040, 0.046, 0.014), front(0.068, 0.046, 0.004)], [0.006, 0.009, 0.005], dark, 8, 8)
    # Hidung: dua lubang.
    for x in (-0.007, 0.009):
        ball(front(x, -0.016, 0.001), 0.0058, m["black"], (0.8, 1.15, 0.5), sub=1)
    # Mulut menganga miring dengan gigi tak rata.
    ball((0.004, -0.053, -0.045), 0.040, m["black"], (1.18, 0.62, 0.34), sub=2)
    for x, y, w, h, tip in ((-0.026, -0.038, 0.013, 0.020, 0.1), (-0.007, -0.035, 0.011, 0.014, -0.06), (0.027, -0.036, 0.012, 0.018, -0.14),
                            (-0.016, -0.069, 0.011, 0.016, -0.1), (0.014, -0.070, 0.012, 0.019, 0.08), (0.033, -0.064, 0.009, 0.012, 0.2)):
        box((w, h, 0.010), (x, y, -0.060), tooth, 0.003, rot=(0, 0, tip))
    sweep([(-0.047, -0.046, -0.050), (-0.022, -0.029, -0.061), (0.008, -0.028, -0.063), (0.050, -0.041, -0.050)], [0.004, 0.0065, 0.0065, 0.004], dark, 10, 8)
    sweep([(-0.042, -0.064, -0.048), (-0.012, -0.079, -0.056), (0.022, -0.080, -0.056), (0.046, -0.062, -0.048)], [0.004, 0.008, 0.008, 0.004], skin, 10, 8)
    # Otak menyembul dari tempurung yang pecah di kanan atas.
    for x, y, r in ((0.030, 0.090, 0.030), (0.058, 0.074, 0.025), (0.004, 0.100, 0.022), (0.050, 0.096, 0.020)):
        ball((x, y, -0.018), r, brain, (1, 0.9, 0.95), sub=2)
    for path in ([(0.000, 0.102, -0.040), (0.020, 0.094, -0.047), (0.030, 0.108, -0.040), (0.046, 0.098, -0.043)],
                 [(0.030, 0.076, -0.046), (0.046, 0.086, -0.043), (0.058, 0.068, -0.043), (0.072, 0.078, -0.032)]):
        sweep(path, [0.003, 0.0045, 0.0045, 0.003], Mat("b8336a", 0.4), 12, 6)
    for k, x in enumerate((-0.008, 0.012, 0.032, 0.052, 0.072)):
        y = (0.076, 0.066, 0.068, 0.054, 0.052)[k]
        spike(front(x, y - 0.006, 0.004), (x + 0.004, y + 0.022, -0.050), 0.009, skin, 5)
    # Rambut jarang menjuntai di kiri.
    for x, y, dx, dy in ((-0.070, 0.076, -0.042, 0.028), (-0.052, 0.094, -0.022, 0.044), (-0.030, 0.104, -0.004, 0.048), (-0.082, 0.056, -0.038, 0.006)):
        spike((x, y, -0.018), (x + dx, y + dy, -0.022), 0.011, hair, 6, bend=(0, 0.012, 0))
    # Jahitan di dahi dan pipi.
    for a, b in (((-0.058, 0.076), (-0.012, 0.062)), ((0.054, -0.014), (0.078, -0.044))):
        pts = [front(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, 0.003) for t in (0, 0.5, 1)]
        sweep(pts, [0.0028] * 3, m["black"], 6, 5)
        way = Vector((b[0] - a[0], b[1] - a[1], 0)).normalized()
        across = Vector((-way.y, way.x, 0)) * 0.009
        for t in (0.15, 0.5, 0.85):
            at = Vector(front(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, 0.005))
            sweep([at - across, at + across], [0.0026, 0.0026], m["black"], 0, 5)
    # Lendir menetes dari sudut mulut.
    sweep([(0.040, -0.064, -0.054), (0.043, -0.084, -0.052), (0.043, -0.100, -0.048)], [0.004, 0.0035, 0.001], iris, 6, 6)
    ball((0.043, -0.100, -0.048), 0.0065, iris, sub=1)


def token():
    """Koin zombie: keping ungu bergelang emas, berpaku, dengan kepala zombie di kedua sisi. Tegak, muka ke -Z."""
    m = U.palette()
    fire = glow("9dff4f")
    lathe([(0.026, 0), (0.026, 0.158), (-0.026, 0.158), (-0.026, 0)], Mat("43246e", 0.4, CLEAN), sides=40)
    ring(0.170, 0.024, (0, 0, 0), m["gold"], sides=44, tube=8, wide=1.7)
    for s in (0, math.pi):
        start = len(kit.PARTS)
        ring(0.140, 0.006, (0, 0, -0.030), m["gold"], sides=40, tube=6)
        for k in range(16):
            o = turn(1, 0, math.tau * (k + 0.5) / 16)
            ball(o * 0.1705 + Vector((0, 0, -0.040)), 0.0085, m["gold"], (1, 1, 0.7), sub=1)
        for k in range(4):
            o = turn(1, 0, math.tau * k / 4 + math.pi / 4)
            ball(o * 0.153 + Vector((0, 0, -0.034)), 0.012, fire, (1, 1, 0.7), sub=1)
        head = len(kit.PARTS)
        zombie_head(m)
        moved(head, (0, -0.004, -0.034), size=1.08)
        moved(start, rot=(0, s, 0))


def demon_head(m):
    """Wajah iblis timbul, muka ke -Z: tanduk melengkung, mata bara, taring."""
    skin = Mat("d5202c", 0.45, paint=lambda p, n, c: c * (0.82 + 0.3 * (0.5 + 0.5 * noise.noise(p * 40))))
    dark = Mat("5a0a14", 0.6)
    horn = Mat("f0dcb0", 0.35)
    iris = glow("ffd21e")
    R, D = 0.092, 0.56

    def front(x, y, lift=0.0):
        q = max(0.04, 1 - (x / R) ** 2 - (y / (R * 1.04)) ** 2)
        return (x, y, -R * D * math.sqrt(q) - lift)

    ball((0, 0, 0), R, skin, (1.0, 1.04, D))
    spike((0, -0.055, -0.010), (0, -0.128, -0.030), 0.036, skin, 8)     # dagu lancip
    for s in (-1, 1):
        sweep([(s * 0.050, 0.060, -0.020), (s * 0.108, 0.088, -0.020), (s * 0.122, 0.140, -0.022), (s * 0.092, 0.172, -0.026)], [0.026, 0.019, 0.011, 0.002], horn, 12, 8)
        spike((s * 0.078, 0.000, -0.006), (s * 0.150, 0.042, 0.000), 0.024, skin, 6)
        ball(front(s * 0.034, 0.012, -0.004), 0.027, dark, (1.25, 0.8, 0.45), sub=2)
        ball(front(s * 0.033, 0.010, 0.008), 0.016, iris, (1.35, 0.62, 0.6), sub=2)
        ball(front(s * 0.033, 0.010, 0.017), 0.0048, m["black"], (0.55, 1.5, 0.6), sub=1)
        sweep([front(s * 0.074, 0.056, 0.004), front(s * 0.040, 0.040, 0.016), front(s * 0.005, 0.014, 0.014)], [0.005, 0.012, 0.006], dark, 8, 8)
    ball((0, -0.048, -0.044), 0.036, m["black"], (1.35, 0.55, 0.34), sub=2)
    for x, up in ((-0.034, 1), (0.034, 1), (-0.016, 0), (0.016, 0)):
        h = 0.030 if up else 0.017
        spike((x, -0.032, -0.056), (x * 1.05, -0.032 - h, -0.062), 0.0075 if up else 0.005, horn, 6)
    for x in (-0.028, 0.028):
        spike((x, -0.064, -0.052), (x, -0.038, -0.060), 0.0065, horn, 6)


def token_demon():
    """Koin iblis: keping hitam bergelang merah dan emas, berduri, wajah iblis di kedua sisi. Tegak, muka ke -Z."""
    m = U.palette()
    fire = glow("ff6a14")
    lathe([(0.026, 0), (0.026, 0.158), (-0.026, 0.158), (-0.026, 0)], Mat("2a0610", 0.35, CLEAN), sides=40)
    ring(0.170, 0.022, (0, 0, 0), Mat("b0101e", 0.3, CLEAN), sides=44, tube=8, wide=1.7)
    for k in range(8):
        o = turn(1, 0, math.tau * (k + 0.5) / 8)
        spike(o * 0.180, o * 0.232, 0.022, m["gold"], 5)
    for s in (0, math.pi):
        start = len(kit.PARTS)
        ring(0.140, 0.007, (0, 0, -0.030), m["gold"], sides=40, tube=6)
        for k in range(5):
            o = turn(1, 0, math.tau * k / 5 + math.pi)
            ball(o * 0.158 + Vector((0, 0, -0.034)), 0.012, fire, (1, 1, 0.7), sub=1)
        head = len(kit.PARTS)
        demon_head(m)
        moved(head, (0, -0.012, -0.034), size=0.82)
        moved(start, rot=(0, s, 0))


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
    "bolt_undead_pistol": (bolt_undead_pistol, 900), "bolt_undead_shotgun": (bolt_undead_shotgun, 1300), "bolt_undead_rifle": (bolt_undead_rifle, 1000), "bolt_undead_minigun": (bolt_undead_minigun, 1300),
    "bolt_demon_pistol": (bolt_demon_pistol, 900), "bolt_demon_shotgun": (bolt_demon_shotgun, 1100), "bolt_demon_rifle": (bolt_demon_rifle, 900), "bolt_demon_minigun": (bolt_demon_minigun, 1200),
    "burst_hell": (burst_hell, 800), "black_sun": (black_sun, 3600),
    "burst_water": (burst_water, 600), "burst_fire": (burst_fire, 900), "burst_lead": (burst_lead, 350), "burst_ecto": (burst_ecto, 900), "burst_bone": (burst_bone, 550), "burst_raven": (burst_raven, 650), "burst_soul": (burst_soul, 1100),
    "rocket": (rocket, 1600), "pod": (pod, 3000), "tentacle": (tentacle, 3200), "maw": (maw, 3200),
    "hand": (grave_hand, 2000), "king": (grave_king, 9000), "token": (token, 2400), "token_demon": (token_demon, 2400),
}


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    os.makedirs(args[0], exist_ok=True)
    for name in args[1:] or LIST:
        make, budget = LIST[name]
        kit.reset(False)
        make()
        kit.export(args[0].replace("\\", "/") + "/%s.bin" % name, budget, 10)


if __name__ == "__main__":
    main()
