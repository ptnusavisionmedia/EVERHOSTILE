"""Prajurit TNI AD: PDL digital hijau sage, baret hijau, headset, rompi plat. Berangka 51 tulang.

Rujukan: foto prajurit Kostrad pada HUT ke-80 TNI, 5 Oktober 2025.
Jalankan: blender -b --factory-startup -P tools/blender/soldier.py -- <folder keluaran>
Menghadap -Z, tinggi 1,86 m, pose dasar lengan turun 40 derajat dari tegak.
Hasil .bin diubah menjadi assets/soldier/*.res oleh tools/import_soldier.gd.
"""
import math
import os
import struct
import sys

import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import CLEAN, METAL, PLAIN, TINTED, Mat

CAMO, DYED, SOFT = 2.0, 3.0, 4.0  # loreng, pita warna pemain, kulit dan kain halus (lihat shaders/soldier.gdshaderinc)
SPREAD = math.radians(40)        # lengan pada pose dasar
SHOULDER = Vector((0.188, 1.455, 0.008))
UPPER, FORE = 0.280, 0.255
WRIST = UPPER + FORE
HIP, KNEE, ANKLE, TOE = Vector((0.098, 0.93, 0.0)), Vector((0.108, 0.51, -0.012)), Vector((0.114, 0.095, 0.022)), Vector((0.120, 0.032, -0.115))
FINGERS = {                      # (z di buku jari, panjang ruas, jari-jari)
    "index": (-0.031, (0.041, 0.027, 0.023), 0.0112),
    "middle": (-0.0105, (0.045, 0.030, 0.024), 0.0115),
    "ring": (0.0105, (0.042, 0.028, 0.023), 0.0110),
    "little": (0.0305, (0.033, 0.022, 0.020), 0.0098),
}
KNUCKLE = 0.086
THUMB_AT, THUMB_WAY, THUMB = Vector((-0.014, -WRIST - 0.026, -0.030)), Vector((-0.30, -0.74, -0.60)).normalized(), (0.043, 0.033, 0.027)

HANDS = False                    # hanya lengan (first person): tidak terikat ke dada
BONES = []                       # (nama, induk, letak)
INDEX = {}


def bone(name, parent, at):
    INDEX[name] = len(BONES)
    BONES.append((name, INDEX[parent] if parent else -1, Vector(at)))


def arm_point(p, s):
    """Ruang lengan kanan (lurus ke bawah dari bahu) ke dunia; s = sisi."""
    p = Vector(p)
    c, q = math.cos(SPREAD), math.sin(SPREAD)
    out = Vector((p.x * c - p.y * q, p.x * q + p.y * c, p.z)) + SHOULDER
    return Vector((out.x * s, out.y, out.z))


def arm_local(p, s):
    p = Vector((p.x * s, p.y, p.z)) - SHOULDER
    c, q = math.cos(SPREAD), math.sin(SPREAD)
    return Vector((p.x * c + p.y * q, -p.x * q + p.y * c, p.z))


def side_of(name):
    return 1 if name == "r" else -1


def build_bones():
    bone("hips", None, (0, 0.96, 0))
    bone("spine", "hips", (0, 1.06, 0.005))
    bone("chest", "spine", (0, 1.24, 0.008))
    bone("neck", "chest", (0, 1.515, 0.018))
    bone("head", "neck", (0, 1.60, 0.006))
    for n in "rl":
        s = side_of(n)
        bone("clav_" + n, "chest", (0.035 * s, 1.445, 0.0))
        bone("arm_" + n, "clav_" + n, arm_point((0, 0, 0), s))
        bone("fore_" + n, "arm_" + n, arm_point((0, -UPPER, 0), s))
        bone("hand_" + n, "fore_" + n, arm_point((0, -WRIST, 0), s))
        at = THUMB_AT.copy()
        last = "hand_" + n
        for i, size in enumerate(THUMB):
            bone("thumb%d_%s" % (i, n), last, arm_point(at, s))
            last = "thumb%d_%s" % (i, n)
            at += THUMB_WAY * size
        for f, (z, sizes, _) in FINGERS.items():
            last = "hand_" + n
            y = -WRIST - KNUCKLE + (0.006 if f == "little" else (0.003 if f == "index" else 0.0))
            for i, size in enumerate(sizes):
                bone("%s%d_%s" % (f, i, n), last, arm_point((0, y, z), s))
                last = "%s%d_%s" % (f, i, n)
                y -= size
    for n in "rl":
        s = side_of(n)
        last = "hips"
        for part, at in (("thigh_", HIP), ("shin_", KNEE), ("foot_", ANKLE), ("toe_", TOE)):
            bone(part + n, last, (at.x * s, at.y, at.z))
            last = part + n


# --- Bobot tulang ---------------------------------------------------------------

def step(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def chain(pairs):
    """[(tulang, bagian dari sisa bobot)] -> daftar bobot."""
    out, left = [], 1.0
    for name, w in pairs:
        out.append((name, left * w))
        left *= 1 - w
    return out


def on(name):
    return lambda p: [(name, 1.0)]


def on_arm(n):
    s = side_of(n)

    def f(p):
        l = arm_local(p, s)
        d = -l.y
        return chain([("hand_" + n, step(WRIST - 0.022, WRIST + 0.012, d)), ("fore_" + n, step(UPPER - 0.045, UPPER + 0.045, d)),
                      ("arm_" + n, 1.0 if HANDS else step(-0.05, 0.055, d + l.x * 0.35)), ("clav_" + n, 0.75), ("chest", 1.0)])
    return f


def on_leg(n):
    def f(p):
        ankle = step(ANKLE.y + 0.045, ANKLE.y - 0.005, p.y)
        toe = step(TOE.z + 0.03, TOE.z - 0.02, p.z) * step(0.12, 0.09, p.y)
        return chain([("toe_" + n, toe), ("foot_" + n, ankle), ("shin_" + n, step(KNEE.y + 0.05, KNEE.y - 0.05, p.y)),
                      ("thigh_" + n, step(0.99, 0.86, p.y)), ("hips", 1.0)])
    return f


def on_torso(p):
    n = "r" if p.x > 0 else "l"
    c = step(0.09, 0.175, abs(p.x)) * step(1.33, 1.43, p.y) * 0.65
    return chain([("clav_" + n, c), ("neck", step(1.485, 1.545, p.y)), ("chest", step(1.14, 1.27, p.y)), ("spine", step(0.98, 1.09, p.y)), ("hips", 1.0)])


SKIN = {}


class skin:
    """Semua bagian yang dibuat di dalam blok ini memakai bobot yang sama."""

    def __init__(self, f):
        self.f = f

    def __enter__(self):
        self.start = len(kit.PARTS)

    def __exit__(self, *_):
        for ob in kit.PARTS[self.start:]:
            if ob.name not in SKIN:
                SKIN[ob.name] = self.f


# --- Alat bentuk ----------------------------------------------------------------

def table(rows, y):
    """Interpolasi halus baris [(y, a, b, ...)] menurut y naik."""
    if y <= rows[0][0]:
        return rows[0][1:]
    if y >= rows[-1][0]:
        return rows[-1][1:]
    k = max(i for i in range(len(rows) - 1) if rows[i][0] <= y)
    t = (y - rows[k][0]) / (rows[k + 1][0] - rows[k][0])
    a, b, c, d = rows[max(0, k - 1)], rows[k], rows[k + 1], rows[min(len(rows) - 1, k + 2)]
    out = []
    for i in range(1, len(b)):
        out.append(0.5 * (2 * b[i] + (c[i] - a[i]) * t + (2 * a[i] - 5 * b[i] + 4 * c[i] - d[i]) * t * t + (3 * b[i] - a[i] - 3 * c[i] + d[i]) * t ** 3))
    return out


TORSO = [(0.86, 0.150, 0.095, 0.112), (0.93, 0.168, 0.104, 0.116), (1.00, 0.158, 0.100, 0.103), (1.07, 0.143, 0.097, 0.090), (1.15, 0.150, 0.107, 0.094), (1.25, 0.173, 0.123, 0.108),
         (1.34, 0.190, 0.131, 0.118), (1.42, 0.188, 0.117, 0.114), (1.475, 0.150, 0.092, 0.098), (1.52, 0.082, 0.070, 0.074), (1.57, 0.060, 0.058, 0.060), (1.64, 0.056, 0.055, 0.058)]


def torso(y, a, off=0.0, sharp=2.35):
    w, f, b = table(TORSO, y)
    s, c = math.sin(a), math.cos(a)
    r = (abs(s) ** sharp + abs(c) ** sharp) ** (-1 / sharp)
    return Vector((s * r * (w + off), y, -c * r * ((f if c > 0 else b) + off)))


def wrap(point, a0, a1, y0, y1, na, ny, mat, thick=0.006, bulge=None, flip=False):
    """Pelat melengkung dari permukaan point(y, a, off)."""
    rows = []
    for j in range(ny + 1):
        v = j / ny
        row = []
        for i in range(na + 1):
            u = i / na
            y = (y0(u) if callable(y0) else y0) * (1 - v) + (y1(u) if callable(y1) else y1) * v
            row.append(point(y, a0 + (a1 - a0) * u, bulge(u, v) if bulge else 0.0))
        rows.append(row)
    return kit.sheet(rows, mat, thick), rows


def trim(points, r, mat, closed=False):
    pts = list(points) + ([points[0]] if closed else [])
    if kit.LOW:
        pts = pts[::3] + ([pts[-1]] if (len(pts) - 1) % 3 else [])
    ob = kit.sweep(pts, [r, r], mat, 0, 6)
    ob["keep"] = True
    return ob


def border(rows, r, mat):
    trim(rows[0], r, mat)
    trim(rows[-1], r, mat)
    trim([q[0] for q in rows], r, mat)
    trim([q[-1] for q in rows], r, mat)


def tube(path, radii, mat, steps, sides, wrinkle=0.0, freq=90.0, seed=0.0, flat=(1, 1), at=None):
    """Tabung kain dengan kerutan melintang; at(t) = kuat kerutan sepanjang tabung."""
    def f(a, t):
        k = (at(t) if at else 1.0) * wrinkle
        if k <= 0:
            return 1.0
        n = noise.noise(Vector((math.cos(a) * 1.3 + seed, math.sin(a) * 1.3, t * freq * 0.12)))
        w = math.sin(t * freq + n * 5.0 + math.sin(a + seed) * 1.8)
        return 1.0 + k * (0.65 * w * (0.55 + 0.45 * n) + 0.55 * n)
    ob = kit.sweep(path, radii, mat, steps, sides, flat, fn=f)
    ob["smooth"] = True
    return ob


def band(point, y, width, mat, off, metal=None, gap=None, thick=0.005, tilt=lambda a: 0.0, n=40):
    """Sabuk mengelilingi tubuh."""
    a0, a1 = gap if gap else (0, math.tau)
    rows = []
    for j in range(4):
        v = j / 3 - 0.5
        swell = 0.0018 * (1 - (2 * v) ** 2)
        rows.append([point(y + v * width + tilt(a), a, off + swell) for a in (a0 + (a1 - a0) * i / n for i in range(n + 1))])
    kit.sheet(rows, mat, thick)
    if metal:
        for r in (rows[0], rows[-1]):
            trim(r, 0.0022, metal)


# --- Bahan ----------------------------------------------------------------------

def materials():
    def cloth(p, n, c):
        k = noise.noise(p * 9.0) * 0.10 + noise.noise(p * 31.0) * 0.06
        dust = step(0.42, 0.18, p.y) * 0.25
        return c * (1 + k) * (1 - dust) + np.array([0.42, 0.36, 0.27]) * dust

    def web(p, n, c):
        return c * (1 + noise.noise(p * 14.0) * 0.18 + noise.noise(p * 47.0) * 0.10)

    def skin_paint(p, n, c):
        x, y, z = abs(p.x), p.y, p.z
        g = lambda v, s: math.exp(-(v / s) ** 2)
        out = c * (1 + noise.noise(p * 60.0) * 0.05)
        out = out * (1 - 0.10 * g(x - 0.034, 0.020) * g(y - 1.722, 0.013))
        front = z < -0.05
        if front:
            lip = max(g(y - 1.6520, 0.0042), g(y - 1.6435, 0.0048)) * step(0.027, 0.020, x)
            out = out * (1 - lip * 0.5) + np.array([0.50, 0.25, 0.21]) * lip * 0.5
            out = out * (1 - 0.65 * g(y - 1.6480, 0.0014) * step(0.026, 0.020, x))
            out = out + np.array([0.05, 0.0, -0.01]) * g(x - 0.040, 0.016) * g(y - 1.690, 0.014)
            brow = g(y - 1.7405 - 0.05 * min(x, 0.034) + 0.16 * max(0, x - 0.036), 0.0036) * step(0.010, 0.016, x) * step(0.056, 0.046, x)
            out = out * (1 - brow * 0.92) + np.array([0.05, 0.04, 0.035]) * brow * 0.92
            beard = step(1.672, 1.655, y) * (0.5 + 0.5 * noise.noise(p * 300.0)) * 0.10
            out = out * (1 - beard)
        hair = max(step(1.770, 1.780, y), step(-0.032, -0.022, z) * step(1.704, 1.716, y))
        out = out * (1 - hair) + np.array([0.055, 0.045, 0.040]) * (1 + noise.noise(p * 220.0) * 0.5) * hair
        return out

    def eye_paint(p, n, c):
        # Hanya celah berbentuk almond yang tampak putih; sisanya kelopak.
        x = abs(p.x) - 0.0312
        y = p.y - 1.7220 - 0.05 * x
        limit = 0.0072 if y > 0 else 0.0062
        shut = step(0.75, 1.05, abs(y) / (limit * max(0.05, 1 - (x / 0.0125) ** 2)))
        return c * (1 - shut) + np.array([0.74, 0.55, 0.43]) * shut

    return {
        "camo": Mat("ffffff", 0.90, CAMO, paint=cloth),
        "tie": Mat("e8e8e8", 0.88, DYED, paint=cloth),
        "vest": Mat("565d44", 0.88, PLAIN, paint=web),
        "strap": Mat("464c37", 0.86, PLAIN, paint=web),
        "glove": Mat("4b5f49", 0.90, SOFT, paint=web),
        "grip": Mat("363f36", 0.72, PLAIN, paint=web),
        "black": Mat("202225", 0.62, PLAIN, wear="3b3e42"),
        "belt": Mat("1b1c1e", 0.78, PLAIN, paint=web),
        "boot": Mat("1f1d1b", 0.50, PLAIN, wear="4a443c", paint=web),
        "sole": Mat("121212", 0.95, PLAIN),
        "steel": Mat("80868c", 0.34, CLEAN, wear="c5ccd2"),
        "gold": Mat("c79a3f", 0.30, CLEAN, wear="f3d489"),
        "beret": Mat("1f5b3b", 0.95, SOFT, paint=web),
        "patch": Mat("9a977f", 0.90, PLAIN),
        "ink": Mat("17181a", 0.85, PLAIN),
        "red": Mat("c3141c", 0.80, PLAIN),
        "white": Mat("efeeea", 0.80, PLAIN),
        "skin": Mat("d9a57e", 0.62, SOFT, paint=skin_paint),
        "eye": Mat("fbf8f0", 0.35, SOFT, paint=eye_paint),
        "iris": Mat("4a2a14", 0.10, SOFT),
        "pupil": Mat("0d0806", 0.10, SOFT),
        "shine": Mat("ffffff", 0.10, SOFT),
        "hair": Mat("1d1511", 0.60, SOFT, paint=web),
        "lip": Mat("b5645a", 0.55, SOFT),
        "glass": Mat("4dff9a", 0.2, TINTED, 1.0),
    }


# --- Bagian tubuh ---------------------------------------------------------------

def pad_at(p, a, size, mat, bevel=0.008, seg=3, small=False):
    """Kotak lunak menempel di badan, menghadap keluar pada sudut a (0 = depan)."""
    return kit.box(size, tuple(p), mat, bevel, (0, -a, 0), seg, small)


def pouch(M, y, a, size, off, mat="vest", flap=True, base=None):
    p = (base or torso)(y, a, off)
    turn = Matrix.Rotation(-a, 3, "Y")
    pad_at(p, a, size, M[mat])
    if flap:
        pad_at(p + Vector((0, size[1] * 0.33, 0)) + turn @ Vector((0, 0, -0.002)), a, (size[0] * 1.05, size[1] * 0.40, size[2] * 1.10), M["strap"], 0.006)
        pad_at(p + turn @ Vector((0, size[1] * 0.08, -size[2] * 0.58)), a, (size[0] * 0.30, size[1] * 0.34, 0.004), M["black"], 0.0015, 1, True)
    return p, turn


def write(word, at, size, mat, right, up, raise_=0.0010):
    """Tulisan timbul di bidang mana pun."""
    if kit.LOW:
        return
    c = bpy.data.curves.new("t", "FONT")
    c.body, c.size, c.extrude, c.align_x, c.align_y, c.offset = word, size, raise_, "CENTER", "CENTER", size * 0.022
    c.resolution_u = 2
    ob = bpy.data.objects.new("t", c)
    bpy.context.scene.collection.objects.link(ob)
    mesh = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(ob)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    right, up = Vector(right).normalized(), Vector(up).normalized()
    m = Matrix((right, up, right.cross(up))).transposed().to_4x4()
    m.translation = Vector(at)
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
    ob = kit._add(bm, mat, small=True)
    ob["flat"] = True
    ob["keep"] = True


def legs(M):
    for n in "rl":
        s = side_of(n)
        side = lambda p: (p[0] * s, p[1], p[2])
        with skin(on_leg(n)):
            # Celana PDL: longgar, berkerut di lutut, digembungkan di atas sepatu.
            tube([side(p) for p in ((0.082, 0.985, 0.004), (0.096, 0.90, 0.002), (0.103, 0.77, -0.004), (0.107, 0.63, -0.010), (0.108, 0.52, -0.012), (0.110, 0.42, 0.004), (0.112, 0.32, 0.012), (0.113, 0.262, 0.014), (0.113, 0.240, 0.014))],
                 [0.094, 0.106, 0.101, 0.089, 0.082, 0.083, 0.085, 0.084, 0.060], M["camo"], 58, 34, 0.050, 60.0, s * 3.0,
                 at=lambda t: 0.30 + 0.9 * math.exp(-((t - 0.60) / 0.13) ** 2) + 0.55 * math.exp(-((t - 0.05) / 0.10) ** 2) + 0.9 * math.exp(-((t - 0.93) / 0.12) ** 2))
            # Sepatu PDL: laras tinggi hitam.
            tube([side(p) for p in ((0.113, 0.300, 0.016), (0.113, 0.24, 0.018), (0.114, 0.17, 0.020), (0.114, 0.12, 0.018), (0.115, 0.075, 0.012))],
                 [0.066, 0.065, 0.059, 0.056, 0.060], M["boot"], 26, 26, 0.022, 34.0, s, at=lambda t: 0.2 + math.exp(-((t - 0.8) / 0.18) ** 2))
            _boot(M, s)
            # Kantong samping paha.
            q = Vector((0.205 * s, 0.70, 0.004))
            kit.box((0.026, 0.165, 0.140), tuple(q), M["camo"], 0.010, (0, 0, 0.04 * s), 3)
            kit.box((0.030, 0.052, 0.146), tuple(q + Vector((0.002 * s, 0.066, 0))), M["camo"], 0.007, (0, 0, 0.04 * s), 3)
            for z in (-0.045, 0.045):
                kit.ball(tuple(q + Vector((0.0175 * s, 0.056, z))), 0.0052, M["strap"], (0.5, 1, 1), sub=2, small=True)
            # Pelindung lutut: cangkang dan tali.
            def knee(y, a, off):
                r = 0.086 + off
                return Vector((0.108 * s + math.sin(a) * r, y, -0.010 - math.cos(a) * r))
            wrap(knee, -1.12, 1.12, 0.430, 0.605, 18, 12, M["strap"], 0.008, lambda u, v: 0.004 + 0.007 * math.sin(math.pi * v) * math.sin(math.pi * u))
            wrap(knee, -0.78, 0.78, 0.452, 0.580, 18, 12, M["black"], 0.006, lambda u, v: 0.008 + 0.022 * (math.sin(math.pi * (0.08 + 0.84 * v)) * math.sin(math.pi * (0.08 + 0.84 * u))) ** 0.6)
            for y in (0.462, 0.572):
                rows = [[Vector((0.108 * s, 0, -0.006)) + Vector((math.sin(a) * 0.0885, y + h - 0.006 * (1 + math.cos(a)), -math.cos(a) * 0.0885)) for a in (1.0 + (math.tau - 2.0) * i / 22 for i in range(23))] for h in (-0.011, 0.011)]
                kit.sheet(rows, M["black"], 0.003)
        if s > 0:
            # Sarung pistol di paha kanan.
            with skin(on("thigh_r")):
                kit.box((0.034, 0.175, 0.080), (0.232, 0.765, -0.040), M["black"], 0.012, (-0.10, 0, 0.05), 3)
                kit.box((0.026, 0.080, 0.042), (0.238, 0.868, -0.020), M["black"], 0.008, (-0.38, 0, 0.05), 3)
                kit.box((0.010, 0.170, 0.046), (0.214, 0.900, -0.012), M["belt"], 0.003)
                for y in (0.735, 0.790):
                    rows = [[Vector((0.103 + math.sin(a) * 0.110, y + h, -0.003 - math.cos(a) * 0.110)) for a in (math.tau * i / 30 for i in range(31))] for h in (-0.012, 0.012)]
                    kit.sheet(rows, M["belt"], 0.003)


def _boot(M, s):
    x = 0.117 * s
    # Penampang kaki dari tumit ke ujung: (z, setengah lebar, tinggi).
    cuts = [(0.080, 0.026, 0.058), (0.070, 0.036, 0.085), (0.040, 0.041, 0.112), (0.000, 0.042, 0.118), (-0.035, 0.044, 0.104), (-0.070, 0.048, 0.086), (-0.110, 0.050, 0.068), (-0.145, 0.045, 0.054), (-0.168, 0.031, 0.042), (-0.178, 0.014, 0.032)]

    def hull(grow, z0, z1, mat, floor=0.014, n=20):
        bm = bmesh.new()
        rings = []
        count = 9 if kit.LOW else 22
        n = 10 if kit.LOW else n
        for i in range(count):
            z = z0 + (z1 - z0) * i / (count - 1)
            w, h = table([(-c[0], c[1], c[2]) for c in cuts], -z)
            turn = -0.10 * s * (0.05 - z)
            ring = []
            for k in range(n):
                a = math.tau * k / n
                px = math.copysign(abs(math.sin(a)) ** 0.75, math.sin(a)) * (w + grow)
                q = (1 + math.cos(a)) / 2
                ring.append(bm.verts.new((x + px - turn, floor + (h + grow - floor) * q ** 0.8, z)))
            rings.append(ring)
        for one, two in zip(rings, rings[1:]):
            for k in range(n):
                bm.faces.new((one[k], two[k], two[(k + 1) % n], one[(k + 1) % n]))
        bm.faces.new(rings[0])
        bm.faces.new(reversed(rings[-1]))
        ob = kit._add(bm, mat)
        ob["smooth"] = True

    hull(0.0, 0.080, -0.176, M["boot"])
    hull(0.0028, -0.118, -0.180, M["boot"])
    hull(0.004, 0.084, 0.030, M["boot"])
    # Sol tebal, hak, dan gerigi.
    line = []
    for z, w, _ in cuts:
        line.append((z, w + 0.006))
    outline = [(x + w - (-0.10 * s * (0.05 - z)), z) for z, w in line] + [(x - w - (-0.10 * s * (0.05 - z)), z) for z, w in reversed(line)]
    for lo, hi, pick in ((0.006, 0.019, None), (0.0, 0.008, lambda z: z > 0.018), (0.0, 0.008, lambda z: z < -0.045)):
        pts = [q for q in outline if pick is None or pick(q[1])]
        bm = kit._prism(kit.soft(pts, 1, 0.2), lambda p, y: (p[0], y, p[1]), lo, hi)
        kit._add(bm, M["sole"], 0.002, 1)
    # Tali silang di punggung kaki.
    if not kit.LOW:
        for i in range(5):
            z = -0.004 - i * 0.019
            h = table([(-c[0], c[1], c[2]) for c in cuts], -z)[1] + 0.003
            kit.sweep([(x - 0.024, h - 0.012, z + 0.006), (x, h, z), (x + 0.026, h - 0.012, z - 0.006)], [0.0028] * 2, M["black"], 6, 6, small=True)



def body(M):
    with skin(on_torso):
        # Kemeja PDL dimasukkan ke celana.
        bm = bmesh.new()
        count = 15 if kit.LOW else 60
        ys = [0.87 + i * (1.505 - 0.87) / (count - 1) for i in range(count)]
        n = 16 if kit.LOW else 52
        def fold(y, a):
            w = math.sin(y * 120 + noise.noise(Vector((math.sin(a) * 2, math.cos(a) * 2, y * 7))) * 5)
            return 0.006 + 0.0045 * w * step(1.16, 1.06, y) * step(0.97, 1.01, y) + 0.004 * noise.noise(Vector((math.sin(a) * 3, y * 12, math.cos(a) * 3)))
        rings = [[bm.verts.new(torso(y, math.tau * k / n, fold(y, math.tau * k / n))) for k in range(n)] for y in ys]
        for one, two in zip(rings, rings[1:]):
            for k in range(n):
                bm.faces.new((one[k], one[(k + 1) % n], two[(k + 1) % n], two[k]))
        bm.faces.new(rings[0])
        bm.faces.new(reversed(rings[-1]))
        kit._add(bm, M["camo"])["smooth"] = True

        # Rompi plat: pelat depan dan belakang bersudut, jalur MOLLE.
        top = lambda u: 1.425 - 0.055 * step(0.30, 0.48, abs(u - 0.5)) - 0.012 * math.exp(-((u - 0.5) / 0.12) ** 2)
        for a0, back in ((0.0, False), (math.pi, True)):
            _, rows = wrap(torso, a0 - 0.98, a0 + 0.98, 1.125, top, 26, 16, M["vest"], 0.022, lambda u, v: 0.024 + 0.006 * math.sin(math.pi * u) * math.sin(math.pi * v))
            edge = [[p + Vector((math.sin(a0) * 0, 0, 0.011 * (1 if back else -1))) for p in r] for r in rows]
            border(edge, 0.0036, M["strap"])
            for k in range(6 if back else 3):
                y = 1.365 - k * 0.040
                line = lambda h, y=y: [torso(y + h, a0 + a, 0.0415 + 0.004 * math.cos(a)) for a in (-0.80 + 1.60 * i / 24 for i in range(25))]
                if back or k < 1:
                    kit.sheet([line(-0.011), line(0.011)], M["strap"], 0.0024)
                    if not kit.LOW:
                        for i in range(9):
                            p = torso(y, a0 - 0.72 + 0.18 * i, 0.0432)
                            kit.box((0.0025, 0.022, 0.0025), tuple(p), M["vest"], 0, (0, -(a0 - 0.72 + 0.18 * i), 0), small=True)
        # Sabuk samping rompi.
        for a in (math.pi / 2, -math.pi / 2):
            for y in (1.158, 1.205, 1.252):
                rows = [[torso(y + h, a + q, 0.021) for q in (-0.80 + 1.60 * i / 16 for i in range(17))] for h in (-0.020, 0.020)]
                kit.sheet(rows, M["vest"], 0.007)
            pouch(M, 1.200, a, (0.070, 0.105, 0.040), 0.046)
        # Tali bahu.
        for s in (1, -1):
            pts = [Vector((0.098 * s, 1.385, -0.158)), Vector((0.104 * s, 1.440, -0.136)), Vector((0.110 * s, 1.500, -0.070)), Vector((0.112 * s, 1.520, 0.000)), Vector((0.110 * s, 1.495, 0.072)), Vector((0.102 * s, 1.435, 0.128)), Vector((0.098 * s, 1.385, 0.150))]
            kit.sweep([tuple(p) for p in pts], [0.028, 0.030, 0.030, 0.030, 0.028], M["vest"], 26, 12, (1.0, 0.36), up=(0, 0, 1))["smooth"] = True
            kit.box((0.046, 0.026, 0.012), (0.099 * s, 1.392, -0.168), M["black"], 0.004)
        # Tiga kantong magasin rangkap dengan ujung magasin terlihat.
        for i, a in enumerate((-0.52, 0.0, 0.52)):
            for k, up in ((0, 0.030), (1, 0.0)):
                p = torso(1.170, a, 0.056 + k * 0.026)
                turn = Matrix.Rotation(-a, 3, "Y")
                if k == 0:
                    pad_at(p + Vector((0, 0.068, 0)), a, (0.060, 0.050, 0.020), M["black"], 0.004)
                pad_at(p, a, (0.076, 0.118 - k * 0.022, 0.026), M["vest"], 0.007)
                pad_at(p + turn @ Vector((0, 0.020, -0.0145)), a, (0.079, 0.020, 0.004), M["strap"], 0.001, 1)
            pad_at(p + turn @ Vector((0, 0.054, -0.012)), a, (0.012, 0.050, 0.004), M["black"], 0.001, 1, True)
        # Papan satuan di dada.
        at = torso(1.318, 0, 0.0455)
        kit.box((0.150, 0.036, 0.006), tuple(at), M["patch"], 0.002)
        trim(kit.soft([tuple(at + Vector((x, y, -0.0035))) for x, y in ((-0.074, -0.017), (0.074, -0.017), (0.074, 0.017), (-0.074, 0.017))], 1, 0.06), 0.0012, M["ink"], True)
        write("TNI AD", at + Vector((0, 0, -0.0035)), 0.0300, M["ink"], (-1, 0, 0), (0, 1, 0))
        # Radio, antena, tombol bicara, dan granat asap.
        p = torso(1.300, -0.98, 0.050)
        kit.box((0.056, 0.120, 0.036), tuple(p), M["black"], 0.007, (0, 0.98, 0))
        kit.cyl(0.0085, 0.030, tuple(p + Vector((0.012, 0.072, 0))), M["black"], "y", 14)
        kit.sweep([tuple(p + Vector((-0.012, 0.060, 0))), tuple(p + Vector((-0.016, 0.150, 0.004))), tuple(p + Vector((-0.026, 0.250, 0.012)))], [0.0042, 0.0030, 0.0022], M["black"], 8, 8)
        kit.ball(tuple(p + Vector((0.006, 0.0615, -0.010))), 0.0035, M["glass"], sub=1, small=True)
        q = Vector((-0.100, 1.445, -0.152))
        kit.box((0.030, 0.050, 0.020), tuple(q), M["black"], 0.006)
        kit.sweep([tuple(q + Vector((0, -0.020, -0.004))), tuple(q + Vector((-0.030, -0.070, -0.030))), tuple(p + Vector((0.004, 0.058, -0.010)))], [0.0030, 0.0030], M["black"], 12, 6)
        p = torso(1.300, 0.98, 0.050)
        kit.box((0.050, 0.092, 0.040), tuple(p), M["vest"], 0.010, (0, -0.98, 0))
        kit.lathe([(-0.036, 0), (-0.036, 0.0175), (0.024, 0.0175), (0.030, 0.012), (0.044, 0.010), (0.044, 0)], M["strap"], tuple(p + Vector((0, 0.026, 0))), "y", 16)
        # Ransel serbu tipis di punggung.
        kit.box((0.235, 0.300, 0.085), (0, 1.285, 0.205), M["vest"], 0.032, (0.03, 0, 0), 4)
        kit.box((0.185, 0.130, 0.040), (0, 1.215, 0.258), M["vest"], 0.016, (0.03, 0, 0), 3)
        kit.box((0.195, 0.040, 0.046), (0, 1.272, 0.259), M["strap"], 0.010, (0.03, 0, 0), 3)
        for x in (-0.085, 0.085):
            kit.box((0.018, 0.280, 0.004), (x, 1.290, 0.2505), M["strap"], 0.001)
        kit.sweep([(-0.035, 1.435, 0.200), (-0.022, 1.462, 0.200), (0.022, 1.462, 0.200), (0.035, 1.435, 0.200)], [0.006, 0.006], M["strap"], 12, 8)

    with skin(on("hips")):
        # Kopelrim hitam dan isinya.
        band(torso, 0.985, 0.052, M["belt"], 0.020, None, n=52, thick=0.007)
        at = torso(0.985, 0, 0.029)
        kit.box((0.062, 0.046, 0.012), tuple(at), M["black"], 0.004)
        kit.box((0.016, 0.030, 0.016), tuple(at), M["steel"], 0.003)
        for a, size in ((0.92, (0.060, 0.080, 0.036)), (-0.80, (0.086, 0.082, 0.040)), (2.55, (0.096, 0.090, 0.046)), (-2.55, (0.096, 0.090, 0.046))):
            pouch(M, 0.955, a, size, 0.046)
        # Tempat minum di pinggul kiri.
        p = torso(0.945, -1.62, 0.052)
        kit.lathe([(-0.070, 0), (-0.070, 0.034), (-0.060, 0.042), (0.040, 0.042), (0.058, 0.026), (0.064, 0.015), (0.064, 0)], M["vest"], tuple(p), "y", 24, (0.72, 1.0))
        kit.cyl(0.0165, 0.018, tuple(p + Vector((0, 0.072, 0))), M["black"], "y", 18)


def arms(M, only=False):
    for n in "rl":
        s = side_of(n)
        at = lambda p: tuple(arm_point(p, s))
        with skin(on_arm(n)):
            tube([at(p) for p in ((-0.050, 0.034, 0.0), (0.0, -0.01, 0.0), (0.004, -0.08, 0.0), (0.0, -0.18, 0.003), (0.0, -0.265, 0.006), (0.0, -0.31, 0.004))],
                 [0.070, 0.078, 0.073, 0.066, 0.061, 0.060], M["camo"], 40, 30, 0.055, 58.0, s * 5.0, at=lambda t: 0.30 + 0.9 * math.exp(-((t - 0.88) / 0.14) ** 2))
            tube([at(p) for p in ((0.0, -0.245, 0.006), (0.0, -0.30, 0.004), (0.0, -0.37, 0.0), (0.0, -0.45, 0.0), (0.0, -0.505, 0.0))],
                 [0.056, 0.061, 0.058, 0.050, 0.043], M["camo"], 38 if not only else 60, 34 if not only else 48, 0.045, 46.0, s * 2.0, at=lambda t: 0.35 + 0.9 * math.exp(-((t - 0.12) / 0.16) ** 2) + 0.5 * math.exp(-((t - 0.9) / 0.10) ** 2))
            # Manset berkancing.
            tube([at((0, y, 0)) for y in (-0.488, -0.494, -0.520, -0.530)], [0.0420, 0.0448, 0.0425, 0.0385], M["camo"], 10, 34, 0.010, 18.0)
            for y in (-0.497, -0.519):
                trim([arm_point((math.sin(a) * 0.0446, y, -math.cos(a) * 0.0446), s) for a in (math.tau * i / 30 for i in range(31))], 0.0008, M["strap"])
            kit.ball(at((0.020, -0.508, 0.0405)), 0.0055, M["strap"], (1, 1, 1), sub=2, small=True)

            def sleeve(r):
                return lambda y, a, off: arm_point((math.sin(a) * (r + off), y, 0.003 - math.cos(a) * (r + off)), s)
            # Pelindung siku.
            wrap(lambda y, a, off: arm_point((math.sin(a) * (0.064 + off), y, math.cos(a) * (0.064 + off)), s), -1.15, 1.15, -0.350, -0.215, 14, 10, M["strap"], 0.006, lambda u, v: 0.003 + 0.004 * math.sin(math.pi * v))
            wrap(lambda y, a, off: arm_point((math.sin(a) * (0.064 + off), y, math.cos(a) * (0.064 + off)), s), -0.75, 0.75, -0.328, -0.238, 14, 10, M["black"], 0.005, lambda u, v: 0.006 + 0.015 * (math.sin(math.pi * (0.08 + 0.84 * v)) * math.sin(math.pi * (0.08 + 0.84 * u))) ** 0.6)
            if not only:
                # Pita tanda regu: warna pemain, di kedua lengan.
                rows = [[sleeve(0.0725)(y, a, 0.0015 * math.sin(a * 7)) for a in (math.tau * i / 32 for i in range(33))] for y in (-0.182, -0.170, -0.158, -0.146)]
                kit.sheet(rows, M["tie"], 0.004)
                if s > 0:
                    # Bendera merah putih di lengan kanan.
                    f = sleeve(0.0805)
                    wrap(f, math.pi / 2 - 0.46, math.pi / 2 + 0.46, -0.122, -0.066, 10, 4, M["ink"], 0.002)
                    wrap(f, math.pi / 2 - 0.42, math.pi / 2 + 0.42, -0.094, -0.069, 10, 2, M["red"], 0.003, lambda u, v: 0.0012)
                    wrap(f, math.pi / 2 - 0.42, math.pi / 2 + 0.42, -0.119, -0.094, 10, 2, M["white"], 0.003, lambda u, v: 0.0012)
                else:
                    # Lencana satuan berbentuk perisai di lengan kiri.
                    f = sleeve(0.0800)
                    low = lambda u: -0.092 - 0.034 * (1 - (2 * u - 1) ** 2) ** 0.6
                    _, rows = wrap(f, math.pi / 2 - 0.36, math.pi / 2 + 0.36, low, -0.062, 12, 6, M["beret"], 0.003)
                    border(rows, 0.0014, M["gold"])
                    c = [f(-0.086 + math.cos(q) * r, math.pi / 2 + math.sin(q) * r / 0.080, 0.0028) for q, r in ((math.pi * k / 5, 0.0135 if k % 2 == 0 else 0.0056) for k in range(10))]
                    bm = bmesh.new()
                    mid = bm.verts.new(f(-0.086, math.pi / 2, 0.0048))
                    vs = [bm.verts.new(p) for p in c]
                    for k in range(10):
                        bm.faces.new((mid, vs[k], vs[(k + 1) % 10]))
                    star = kit._add(bm, M["gold"], small=True)
                    kit._apply(star, "SOLIDIFY", thickness=0.001, offset=0.0)
                    star["bevel"], star["seg"], star["small"], star["flat"] = 0.0, 1, True, True
            if s < 0:
                # Jam tangan taktis di luar manset kiri.
                band_rows = [[arm_point((math.sin(a) * 0.0405, y, -math.cos(a) * 0.0385), s) for a in (math.tau * i / 30 for i in range(31))] for y in (-0.545, -0.527)]
                kit.sheet(band_rows, M["black"], 0.003)
                kit.cyl(0.0185, 0.011, at((0.0440, -0.536, 0)), M["black"], sides=26, rot=(Vector(at((1, 0, 0))) - Vector(at((0, 0, 0)))).to_track_quat("Z", "Y").to_euler())
                kit.cyl(0.0140, 0.0125, at((0.0440, -0.536, 0)), M["glass"], sides=22, rot=(Vector(at((1, 0, 0))) - Vector(at((0, 0, 0)))).to_track_quat("Z", "Y").to_euler())
        hand(M, n, s)


def hand(M, n, s):
    """Sarung tangan taktis hijau tua. Tiap ruas jari punya tulangnya sendiri."""
    at = lambda p: arm_point(p, s)
    palm_y = -WRIST - KNUCKLE

    def on_hand(p):
        l = arm_local(p, s)
        w = step(WRIST - 0.03, WRIST + 0.008, -l.y)
        # Selaput antara telapak dan ruas pertama ikut menekuk sebagian.
        out = [("fore_" + n, 1 - w)]
        near = min(FINGERS, key=lambda f: abs(FINGERS[f][0] - l.z))
        k = step(KNUCKLE + WRIST - 0.014, KNUCKLE + WRIST + 0.012, -l.y) * 0.6
        th = step(0.034, 0.012, (l - THUMB_AT - THUMB_WAY * 0.012).length) * 0.6
        out += [("thumb0_" + n, w * th), (near + "0_" + n, w * (1 - th) * k), ("hand_" + n, w * (1 - th) * (1 - k))]
        return out

    with skin(on_hand):
        # Telapak: tulang-tulang tangan dilebur jadi satu bentuk.
        lumps = []
        for f, (z, _, r) in FINGERS.items():
            lumps.append(kit.sweep([tuple(at((0.002, -WRIST + 0.012, z * 0.62))), tuple(at((0.003, -WRIST - 0.045, z * 0.88))), tuple(at((0.0, palm_y - 0.004, z)))], [0.0165, 0.0150, r * 1.16], M["glove"], 8, 14))
        lumps.append(kit.sweep([tuple(at((-0.004, -WRIST - 0.004, -0.014))), tuple(at((-0.014, -WRIST - 0.034, -0.026))), tuple(at(THUMB_AT + THUMB_WAY * 0.022))], [0.0150, 0.0185, 0.0140], M["glove"], 8, 14))
        lumps.append(kit.sweep([tuple(at((-0.006, -WRIST - 0.012, 0.018))), tuple(at((-0.009, -WRIST - 0.045, 0.024))), tuple(at((-0.003, palm_y + 0.006, 0.026)))], [0.0140, 0.0160, 0.0115], M["glove"], 8, 14))
        lumps.append(kit.sweep([tuple(at((0, -WRIST + 0.045, 0))), tuple(at((0, -WRIST - 0.012, 0)))], [0.0315, 0.0275], M["glove"], 6, 18, (1.0, 0.82)))
        kit.fuse(lumps, 0.0034, 10, M["glove"], 4200)
        # Manset sarung tangan.
        tube([tuple(at((0, y, 0))) for y in (-0.505, -0.522, -0.545, -0.556)], [0.0345, 0.0372, 0.0362, 0.0325], M["glove"], 10, 26, 0.02, 24.0, flat=(1.0, 0.92))

    with skin(on("hand_" + n)):
        def back(y, a, off):
            z = a * 0.040
            t = (-WRIST - y) / KNUCKLE
            x = 0.0165 - 0.0050 * (z / 0.036) ** 2 - 0.0035 * t + off
            return at((x, y, z * (0.80 + 0.22 * t)))
        # Bantalan buku jari dan tali pergelangan.
        wrap(back, -0.84, 0.84, palm_y + 0.004, palm_y + 0.034, 18, 8, M["grip"], 0.003, lambda u, v: 0.0022 + 0.0060 * math.sin(math.pi * (0.06 + 0.88 * v)) ** 0.6 * (0.72 + 0.28 * math.cos((u - 0.5) * math.tau * 4)))
        _, rows = wrap(back, -0.70, 0.70, -WRIST - 0.044, -WRIST - 0.008, 14, 6, M["grip"], 0.0022, lambda u, v: 0.0020)
        trim(rows[0], 0.0008, M["strap"])

    def finger(names, start, way, sizes, r, dorsal):
        p = Vector(start)
        # Kulit jari: satu tabung menerus; lututnya dihaluskan antar tulang.
        pts, rad, total = [p - way * 0.010], [r * 0.98], 0.0
        joints = []
        for i, size in enumerate(sizes):
            joints.append(total)
            for t in (0.0, 0.28, 0.55, 0.82):
                pts.append(p + way * (total + size * t))
                rad.append(r * (1 - 0.075 * i) * (1.05 if t == 0.0 else (0.93 if t == 0.55 else 0.97)))
            total += size
        for t, k in ((-0.010, 0.88), (-0.004, 0.66), (-0.0008, 0.30)):
            pts.append(p + way * (total + t))
            rad.append(r * k)

        def bend(q):
            d = (arm_local(q, s) - p).dot(way)
            a = step(joints[2] - 0.006, joints[2] + 0.006, d)
            b = step(joints[1] - 0.007, joints[1] + 0.007, d)
            return chain([(names[2], a), (names[1], b), (names[0], 1.0)])
        with skin(bend):
            ob = kit.sweep([tuple(at(q)) for q in pts], rad, M["glove"], 0, 14, (1.0, 0.94))
            ob["smooth"] = True
        for i, size in enumerate(sizes):
            with skin(on(names[i])):
                # Lapisan tahan gores di punggung jari dan jahitan ujung.
                a, b = p + way * (joints[i] + size * 0.20), p + way * (joints[i] + size * (0.80 if i < 2 else 0.70))
                across = way.cross(dorsal).normalized()
                rr = r * (1 - 0.075 * i)
                rows = []
                for t in (0.0, 0.25, 0.5, 0.75, 1.0):
                    c = a.lerp(b, t)
                    rows.append([at(c + (dorsal * math.cos(q) + across * math.sin(q)) * (rr + 0.0008 + 0.0012 * math.sin(math.pi * t))) for q in (-0.85 + 1.7 * k / 6 for k in range(7))])
                kit.sheet(rows, M["grip"], 0.0014)

    for f, (z, sizes, r) in FINGERS.items():
        y = palm_y + (0.006 if f == "little" else (0.003 if f == "index" else 0.0))
        finger(["%s%d_%s" % (f, i, n) for i in range(3)], (0, y, z), Vector((0, -1, 0)), sizes, r, Vector((1, 0, 0)))
    out = (Vector((0.55, 0.0, -0.835)) - THUMB_WAY * Vector((0.55, 0.0, -0.835)).dot(THUMB_WAY)).normalized()
    finger(["thumb%d_%s" % (i, n) for i in range(3)], THUMB_AT, THUMB_WAY, THUMB, 0.0128, out)


def head(M):
    rows = [(1.585, 0.052, 0.030, 0.052), (1.600, 0.050, 0.068, 0.050), (1.610, 0.050, 0.084, 0.050), (1.625, 0.055, 0.091, 0.056), (1.645, 0.062, 0.093, 0.066), (1.670, 0.068, 0.093, 0.078), (1.695, 0.0715, 0.0925, 0.088), (1.722, 0.0735, 0.0915, 0.095), (1.750, 0.0755, 0.0955, 0.099), (1.780, 0.0745, 0.0930, 0.098), (1.810, 0.0655, 0.0800, 0.088), (1.835, 0.0450, 0.0560, 0.062), (1.848, 0.0100, 0.0130, 0.015)]
    g = lambda v, s: math.exp(-(v / s) ** 2)

    def skull(y, a, off=0.0):
        w, f, b = table(rows, y)
        s, c = math.sin(a), math.cos(a)
        k = 2.15
        r = (abs(s) ** k + abs(c) ** k) ** (-1 / k)
        x = s * r * w
        d = 0.0
        if c > 0:
            ax = abs(x)
            slope = min(1.0, max(0.0, (1.738 - y) / 0.054))
            d += (0.003 + 0.0205 * slope ** 1.25) * g(x, 0.0085 + 0.0050 * slope) * step(1.742, 1.730, y) * step(1.669, 1.677, y)
            d += 0.0075 * g(ax - 0.0125, 0.0062) * g(y - 1.6795, 0.0060)
            d -= 0.0105 * g(ax - 0.0315, 0.0150) * g(y - 1.7225, 0.0095)
            d += 0.0042 * g(y - 1.7425, 0.0065) * step(0.060, 0.040, ax)
            d += 0.0048 * g(ax - 0.047, 0.015) * g(y - 1.697, 0.013)
            d -= 0.0030 * g(ax - 0.044, 0.012) * g(y - 1.658, 0.014)
            wide = step(0.029, 0.014, ax)
            d += 0.0062 * g(y - 1.6525, 0.0038) * wide + 0.0070 * g(y - 1.6430, 0.0044) * wide
            d -= 0.0050 * g(y - 1.6480, 0.0013) * wide
            d -= 0.0018 * g(x, 0.0035) * g(y - 1.6620, 0.0060)
            d -= 0.0030 * g(y - 1.6320, 0.0050) * step(0.030, 0.015, ax)
            d += 0.0060 * g(x, 0.017) * g(y - 1.6160, 0.0090)
        z = -c * r * (f if c > 0 else b)
        way = Vector((s * 0.55, 0, -c)).normalized() if c > 0 else Vector((s, 0, -c))
        return Vector((x, y, 0.004 + z)) + way * (d + off)

    with skin(on("head")):
        # Titik lebih rapat di wajah.
        nx, ny = (18, 16) if kit.LOW else (96, 88)
        bm = bmesh.new()
        grid = []
        for j in range(ny + 1):
            y = 1.585 + (1.848 - 1.585) * j / ny
            ring = []
            for i in range(nx):
                t = -math.pi + math.tau * (i + 0.5) / nx
                ring.append(bm.verts.new(skull(y, t - 0.62 * math.sin(t))))
            grid.append(ring)
        for one, two in zip(grid, grid[1:]):
            for i in range(nx):
                bm.faces.new((one[i], one[(i + 1) % nx], two[(i + 1) % nx], two[i]))
        bm.faces.new(grid[0])
        bm.faces.new(reversed(grid[-1]))
        ob = kit._add(bm, M["skin"])
        ob["smooth"], ob["keep"] = True, True
        for s in (1, -1):
            # Mata, iris, dan kelopak.
            c = Vector((0.0312 * s, 1.7220, -0.0705))
            kit.ball(tuple(c), 0.0118, M["eye"], sub=5)["keep"] = True
            kit.ball(tuple(c + Vector((0, 0.0002, -0.0074))), 0.0068, M["iris"], (1, 1, 0.8), sub=3)
            kit.ball(tuple(c + Vector((0, 0.0002, -0.0126))), 0.0034, M["pupil"], (1, 1, 0.5), sub=2, small=True)
            kit.ball(tuple(c + Vector((-0.0022, 0.0022, -0.0140))), 0.0015, M["shine"], sub=1, small=True)
            # Alis tebal yang berbentuk.
            brow = kit.sweep([(0.011 * s, 1.7385, -0.0925), (0.030 * s, 1.7455, -0.0915), (0.052 * s, 1.7395, -0.0805)], [0.0026, 0.0038, 0.0012], M["hair"], 8, 6, (1, 0.8))
            brow["smooth"], brow["keep"] = True, True
            for up, open_, r in ((1, 0.0064, 0.0024), (-1, 0.0060, 0.0016)):
                pts = []
                for i in range(9):
                    q = -1.0 + 2.0 * i / 8
                    x = q * 0.0135
                    y = up * open_ * (1 - q * q) + 0.0012 * q * s * 1.0
                    pts.append(c + Vector((x, y, -math.sqrt(max(1e-6, 0.0130 ** 2 - x * x * 0.62 - y * y)))))
                ob = kit.sweep([tuple(p) for p in pts], [r * 0.5, r, r * 0.5], M["skin"], 0, 8)
                ob["smooth"], ob["keep"] = True, True
                if up > 0:
                    lash = kit.sweep([tuple(p + Vector((0, -0.0014, -0.0017))) for p in pts], [0.0004, 0.0008, 0.0004], M["iris"], 0, 5, small=True)
                    lash["keep"] = True

        # Baret hijau: pita kulit, tajuk rebah ke kanan, emblem emas di kiri.
        def beret(t, a):
            s, c = math.sin(a), math.cos(a)
            base = skull(1.7730, a, 0.0045)
            base.y += 0.006 * c - 0.004 * s
            r = kit._lerp_list([1.00, 1.05, 1.17, 1.22, 1.17, 1.00, 0.72, 0.38, 0.0], t)
            h = kit._lerp_list([0.0, 0.016, 0.034, 0.052, 0.066, 0.076, 0.080, 0.081, 0.081], t)
            lay = math.sin(math.pi * min(1, t * 1.1))
            flop = max(0.0, s * 0.9 + 0.2 * -c)
            wrinkle = 0.0035 * lay * noise.noise(Vector((s * 2.6, c * 2.6, t * 3.0)))
            out = Vector((base.x * r, base.y + h, 0.004 + (base.z - 0.004) * r))
            out += Vector((0.030 * flop * lay + 0.014 * t, -0.040 * flop * lay ** 1.3 + 0.010 * max(0, -s) * lay, 0.006 * lay))
            return out + Vector((s, 0.4, -c)) * wrinkle
        na, nt = (16, 7) if kit.LOW else (56, 24)
        bm = bmesh.new()
        grid = [[bm.verts.new(beret(j / nt, math.tau * i / na)) for i in range(na)] for j in range(nt)]
        crown = bm.verts.new(beret(1.0, 0.0))
        for one, two in zip(grid, grid[1:]):
            for i in range(na):
                bm.faces.new((one[i], one[(i + 1) % na], two[(i + 1) % na], two[i]))
        for i in range(na):
            bm.faces.new((grid[-1][i], grid[-1][(i + 1) % na], crown))
        bm.faces.new(grid[0])
        ob = kit._add(bm, M["beret"])
        ob["smooth"], ob["keep"] = True, True
        lines = [[beret(0.0, a) + Vector((math.sin(a), 0, -math.cos(a))) * 0.0050 + Vector((0, h - 0.004, 0)) for a in (math.tau * i / 48 for i in range(49))] for h in (-0.0060, 0.0, 0.0060)]
        kit.sheet(lines, M["black"], 0.0024)
        # Emblem: bintang di atas untaian padi dan kapas.
        a = -0.42
        at = beret(0.24, a)
        out = Vector((math.sin(a), 0.10, -math.cos(a))).normalized()
        right = Vector((0, 1, 0)).cross(out).normalized()
        up = out.cross(right)
        spot = lambda x, y, z: at + right * x + up * y + out * (0.004 + z)
        bm = bmesh.new()
        shield = [spot(x, y, 0.0) for x, y in ((-0.013, 0.014), (0.013, 0.014), (0.014, -0.002), (0.0, -0.018), (-0.014, -0.002))]
        vs, vt = [bm.verts.new(p) for p in shield], [bm.verts.new(p + out * 0.003) for p in shield]
        bm.faces.new(vs)
        bm.faces.new(vt)
        for k in range(5):
            bm.faces.new((vs[k], vs[(k + 1) % 5], vt[(k + 1) % 5], vt[k]))
        kit._add(bm, M["gold"], 0.0008, 1)
        bm = bmesh.new()
        mid = bm.verts.new(spot(0, 0.002, 0.0062))
        vs = [bm.verts.new(spot(math.sin(math.pi * k / 5) * r, 0.002 + math.cos(math.pi * k / 5) * r, 0.0036)) for k, r in ((k, 0.0092 if k % 2 == 0 else 0.0038) for k in range(10))]
        for k in range(10):
            bm.faces.new((mid, vs[k], vs[(k + 1) % 10]))
        bm.faces.new(vs)
        star = kit._add(bm, M["red"], small=True)
        star["flat"] = True
        for s in (1, -1):
            pts = [spot(s * 0.017 * math.sin(q), -0.004 - 0.018 * math.cos(q) + 0.004, 0.002) for q in (0.15 + 2.1 * i / 8 for i in range(9))]
            kit.sweep([tuple(p) for p in pts], [0.0022, 0.0034, 0.0016], M["gold"], 0, 6)

        # Bibir.
        for y, z, r in ((1.6530, -0.0935, 0.0034), (1.6432, -0.0915, 0.0041)):
            pts = [(-0.024, 1.6482, -0.0850), (-0.012, y, z), (0.0, y - (0.0012 if y > 1.648 else 0.0), z - 0.001), (0.012, y, z), (0.024, 1.6482, -0.0850)]
            kit.sweep(pts, [0.0008, r, r * 0.9, r, 0.0008], M["lip"], 10, 7, (1, 0.75))["smooth"] = True

        # Rambut: tengkuk, pelipis, dan jambang di bawah baret.
        def lock(y, a, r, long_):
            top, low = skull(y, a, 0.004), skull(y - long_, a, 0.0025)
            kit.sweep([tuple(top), tuple(top.lerp(low, 0.55) + Vector((math.sin(a), 0, -math.cos(a))) * 0.003), tuple(low)],
                      [r, r * 0.85, r * 0.2], M["hair"], 0 if kit.LOW else 5, 6, (1.5, 0.6))["smooth"] = True
        for i in range(19):
            a = math.pi + (i - 9) * 0.125
            lock(1.782, a, 0.0125, 0.082 + 0.012 * math.cos((i - 9) * 0.45) + 0.005 * (i % 2))
        for s in (1, -1):
            for k, long_ in enumerate((0.075, 0.062, 0.034)):
                lock(1.778, s * (1.62 - k * 0.2), 0.0095, long_)

        # Headset: bando, dua cangkang telinga, dan mikrofon.
        pts = [Vector((math.sin(q) * 0.0865, 1.712 + max(0, math.cos(q)) * 0.105, 0.022 + 0.014 * abs(math.sin(q)))) for q in (-1.65 + 3.30 * i / 20 for i in range(21))]
        pts = [p + Vector((0.012 * step(1.76, 1.80, p.y), 0.030 * step(1.76, 1.80, p.y), 0.028 * step(1.74, 1.80, p.y))) for p in pts]
        kit.sweep([tuple(p) for p in pts], [0.0052, 0.0052], M["black"], 0, 8, (1.8, 0.7), up=(0, 0, 1))
        for s in (1, -1):
            c = Vector((0.0860 * s, 1.706, 0.012))
            kit.ball(tuple(c), 0.034, M["strap"], (0.50, 1.18, 0.92), sub=3)
            kit.ball(tuple(c + Vector((0.009 * s, 0, 0))), 0.026, M["black"], (0.55, 1.18, 0.92), sub=3)
            kit.ring(0.0300, 0.0065, tuple(c - Vector((0.008 * s, 0, 0))), M["black"], "x", 26, 8)
        pts = [(-0.094, 1.688, -0.006), (-0.090, 1.664, -0.040), (-0.066, 1.648, -0.082), (-0.034, 1.643, -0.108)]
        kit.sweep(pts, [0.0026, 0.0022], M["black"], 16, 7)
        kit.ball((-0.030, 1.643, -0.110), 0.0085, M["ink"], (1.3, 0.8, 0.8), sub=2)
    with skin(lambda p: chain([("head", step(1.575, 1.615, p.y)), ("neck", step(1.47, 1.55, p.y)), ("chest", 1.0)])):
        # Leher dan kain leher loreng.
        tube([(0, 1.500, 0.016), (0, 1.545, 0.016), (0, 1.590, 0.010), (0, 1.622, 0.006)], [0.066, 0.061, 0.057, 0.055], M["skin"], 16, 26)
        tube([(0, 1.490, 0.014), (0, 1.527, 0.013), (0, 1.560, 0.010), (0, 1.588, 0.006), (0, 1.598, 0.005)], [0.088, 0.083, 0.0745, 0.0705, 0.063], M["camo"], 34, 34, 0.085, 60.0, 4.0)


# --- Ekspor ---------------------------------------------------------------------

def export(path, budget):
    for ob in list(kit.PARTS):
        if kit.LOW and (ob["small"] or max(ob.dimensions) < 0.026):
            kit.PARTS.remove(ob)
            continue
        kit._finish(ob)
    tris = lambda o: sum(len(p.vertices) - 2 for p in o.data.polygons)
    for _ in range(5):
        total = sum(map(tris, kit.PARTS))
        if total <= budget:
            break
        least = 20 if kit.LOW else 120
        heavy = [o for o in kit.PARTS if tris(o) > least and (kit.LOW or not o.get("keep"))]
        spare = sum(map(tris, heavy))
        ratio = max(0.35, (budget * 0.98 - (total - spare)) / spare)
        for ob in heavy:
            kit._apply(ob, "DECIMATE", ratio=max(ratio, least * 0.8 / tris(ob)))
            ob.data.shade_smooth()
            if not ob.get("smooth"):
                ob.data.set_sharp_from_angle(angle=math.radians(50))
    P, N, C, U, B, W = [], [], [], [], [], []
    for ob in kit.PARTS:
        me = ob.data
        me.calc_loop_triangles()
        count = len(me.loop_triangles)
        if not count:
            continue
        loops = np.zeros(count * 3, dtype=np.int64)
        me.loop_triangles.foreach_get("loops", loops)
        slots = np.zeros(count, dtype=np.int64)
        me.loop_triangles.foreach_get("material_index", slots)
        verts = np.zeros(len(me.loops), dtype=np.int64)
        me.loops.foreach_get("vertex_index", verts)
        co = np.zeros(len(me.vertices) * 3)
        me.vertices.foreach_get("co", co)
        co = co.reshape(-1, 3)
        cn = np.zeros(len(me.loops) * 3)
        me.corner_normals.foreach_get("vector", cn)
        f = SKIN[ob.name]
        vb, vw = np.zeros((len(co), 4), dtype=np.int32), np.zeros((len(co), 4))
        for i, p in enumerate(co):
            sums = {}
            for name, w in f(Vector(p)):
                if w > 0.003:
                    sums[INDEX[name]] = sums.get(INDEX[name], 0.0) + w
            top = sorted(sums.items(), key=lambda q: -q[1])[:4]
            all_w = sum(w for _, w in top)
            for k, (b, w) in enumerate(top):
                vb[i, k], vw[i, k] = b, w / all_w
        pick_v = verts[loops]
        p, q = co[pick_v], cn.reshape(-1, 3)[loops]
        c, u = np.zeros((count * 3, 4)), np.zeros((count * 3, 2))
        names = [m.name for m in me.materials]
        for k in np.unique(slots):
            m = kit.MATS[names[min(k, len(names) - 1)]]
            pick = np.repeat(slots == k, 3)
            c[pick, :3], c[pick, 3], u[pick] = m.rgb, m.glow, (m.rough, m.kind)
            if m.paint:
                c[np.ix_(pick, range(3))] = np.array([np.clip(m.paint(Vector(a), Vector(b), m.rgb), 0, 1) for a, b in zip(p[pick], q[pick])])
        P.append(p); N.append(q); C.append(c); U.append(u); B.append(vb[pick_v]); W.append(vw[pick_v])
    P, N, C, U, B, W = map(np.concatenate, (P, N, C, U, B, W))
    good = np.repeat(np.linalg.norm(np.cross(P[1::3] - P[0::3], P[2::3] - P[0::3]), axis=1) > 1e-10, 3)
    P, N, C, U, B, W = P[good], N[good], C[good], U[good], B[good], W[good]
    key = np.concatenate([np.round(P, 5), np.round(N, 2), np.round(C, 3), np.round(U, 2), B, np.round(W, 2)], axis=1)
    _, first, index = np.unique(key, axis=0, return_index=True, return_inverse=True)
    index = index.reshape(-1, 3)[:, ::-1]
    v, n, c, u, b, w = P[first], N[first], C[first], U[first], B[first], W[first]
    ao = kit._occlusion(P.reshape(-1, 3, 3), v, n, 0.09, 20 if kit.LOW else 40)
    lit = c[:, 3] < 0.5
    c[lit, :3] *= (0.28 + 0.72 * np.clip(ao[lit], 0, 1) ** 1.2)[:, None]
    with open(path, "wb") as f:
        f.write(struct.pack("<iii", len(v), index.size, len(BONES)))
        for name, parent, at in BONES:
            f.write(name.encode().ljust(16, b"\0"))
            f.write(struct.pack("<i3f", parent, *at))
        for data, kind in ((v, "<f4"), (n, "<f4"), (np.clip(c, 0, 1), "<f4"), (u, "<f4"), (b, "<i4"), (w, "<f4"), (index, "<i4")):
            f.write(data.astype(kind).tobytes())
    print("%s: %d segitiga, %d titik, tinggi %.3f..%.3f" % (os.path.basename(path), len(index), len(v), v[:, 1].min(), v[:, 1].max()))


def main():
    global HANDS
    out = sys.argv[sys.argv.index("--") + 1]
    only = sys.argv[sys.argv.index("--") + 2:]
    os.makedirs(out, exist_ok=True)
    build_bones()
    for name, low, budget in (("soldier", False, 60000), ("soldier_arena", True, 6500), ("soldier_hands", False, 13000), ("soldier_hands_arena", True, 3000)):
        if only and name not in only:
            continue
        kit.reset(low)
        HANDS = name.startswith("soldier_hands")
        SKIN.clear()
        M = materials()
        if not name.startswith("soldier_hands"):
            legs(M)
            body(M)
            head(M)
        arms(M, name.startswith("soldier_hands"))
        export(os.path.join(out, name + ".bin"), budget)


main()
