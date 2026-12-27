"""Model zombie: warga, perawat, petani, koki, punk, atlet, ksatria, polisi, dan Raja Zombie.

    blender -b --factory-startup -P tools/blender/zombies.py -- <folder keluaran> [nama ...]
    godot --headless --path . -s tools/import_zombies.gd -- <folder keluaran>

Koordinat sama dengan game: Y atas, muka ke -Z. Tiap titik disimpan relatif ke sendinya;
nomor bagian: 0 badan, 1-2 kaki, 3-4 tangan, 5 kepala, 6 rahang; +10 = selubung garis tinta,
+20 = ruas bawah (di bawah lutut atau siku). shaders/crowd.gdshader yang menggerakkannya."""
import math
import os
import random
import struct
import sys

from mathutils import Euler, Vector
from mathutils.bvhtree import BVHTree

args = sys.argv[sys.argv.index("--") + 1:]
OUT = os.path.abspath(args[0])
WAIST = 0.8
FAR = False          # versi jauh: ruas lebih sedikit, detail kecil dibuang

V = Vector


def seg(n):
    return max(3, round(n * 0.3)) if FAR else max(4, round(n * 0.66))


class Body:
    def __init__(self):
        self.shapes = []

    def add(self, verts, normals, tris, color, part, low=False, ink=True, glow=False, tiny=False):
        if FAR and tiny:
            return
        # Garis tinta hanya untuk bentuk besar: yang kecil tidak terlihat bedanya.
        wide = max(max(v[i] for v in verts) - min(v[i] for v in verts) for i in range(3))
        ink = ink and wide > (0.3 if FAR else 0.13)
        self.shapes.append(dict(v=verts, n=normals, t=tris, c=color, part=part, low=low, ink=ink and not tiny, glow=glow))

    # --- bentuk dasar ---------------------------------------------------------
    def ball(self, c, r, color, part, scale=(1, 1, 1), sides=10, rings=6, **kw):
        sides, rings = seg(sides), max(3, seg(rings))
        c, s = V(c), V(scale)
        vs, ns, ts = [], [], []
        for j in range(rings + 1):
            a = math.pi * j / rings
            for i in range(sides):
                b = math.tau * i / sides
                d = V((math.sin(a) * math.cos(b), math.cos(a), math.sin(a) * math.sin(b)))
                vs.append(c + V((d.x * s.x, d.y * s.y, d.z * s.z)) * r)
                ns.append(V((d.x / s.x, d.y / s.y, d.z / s.z)).normalized())
        for j in range(rings):
            for i in range(sides):
                a, b = j * sides + i, j * sides + (i + 1) % sides
                if j > 0:
                    ts.append((a, b, a + sides))
                if j < rings - 1:
                    ts.append((b, b + sides, a + sides))
        self.add(vs, ns, ts, color, part, **kw)

    def rings(self, loops, color, part, caps=(True, True), **kw):
        """Sambung deretan cincin (daftar (pusat, titik-titik))."""
        n = len(loops[0][1])
        vs, ns, ts = [], [], []
        for c, pts in loops:
            for p in pts:
                vs.append(p)
                ns.append((p - c).normalized() if (p - c).length > 1e-6 else V((0, 1, 0)))
        for j in range(len(loops) - 1):
            for i in range(n):
                a, b = j * n + i, j * n + (i + 1) % n
                ts += [(a, b, a + n), (b, b + n, a + n)]
        for end, cap in ((0, caps[0]), (len(loops) - 1, caps[1])):
            if not cap:
                continue
            c, pts = loops[end]
            other = loops[1 if end == 0 else end - 1][0]
            out = (c - other).normalized()
            base = len(vs)
            vs += [c] + list(pts)
            ns += [out] * (n + 1)
            for i in range(n):
                ts.append((base, base + 1 + i, base + 1 + (i + 1) % n))
        # Arah segitiga mengikuti normal supaya selalu menghadap ke luar.
        fixed = []
        for a, b, c in ts:
            face = (vs[b] - vs[a]).cross(vs[c] - vs[a])
            fixed.append((a, b, c) if face.dot(ns[a] + ns[b] + ns[c]) >= 0 else (a, c, b))
        self.add(vs, ns, fixed, color, part, **kw)

    def tube(self, points, radii, color, part, sides=8, **kw):
        sides = seg(sides)
        pts = [V(p) for p in points]
        loops = []
        up = V((0, 0, 1))
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            side = d.cross(up if abs(d.dot(up)) < 0.95 else V((1, 0, 0))).normalized()
            other = d.cross(side)
            r = max(radii[i], 0.002)
            loops.append((p, [p + (side * math.cos(math.tau * k / sides) + other * math.sin(math.tau * k / sides)) * r for k in range(sides)]))
        self.rings(loops, color, part, **kw)

    def loft(self, sections, color, part, sides=14, caps=(True, True), **kw):
        """sections: [(y, rx, rz, geser_z)] di sekeliling sumbu Y."""
        sides = seg(sides)
        loops = []
        for y, rx, rz, z in sections:
            loops.append((V((0, y, z)), [V((rx * math.sin(math.tau * k / sides), y, z + rz * math.cos(math.tau * k / sides))) for k in range(sides)]))
        self.rings(loops, color, part, caps=caps, **kw)

    def box(self, c, size, color, part, rot=(0, 0, 0), **kw):
        c, h, m = V(c), V(size) * 0.5, Euler(rot).to_matrix()
        vs, ns, ts = [], [], []
        for axis in range(3):
            for sign in (-1, 1):
                nrm = V((0, 0, 0))
                nrm[axis] = sign
                u, w = (axis + 1) % 3, (axis + 2) % 3
                base = len(vs)
                for du, dw in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    p = V((0, 0, 0))
                    p[axis], p[u], p[w] = sign * h[axis], du * h[u], dw * h[w]
                    vs.append(c + m @ p)
                    ns.append(m @ nrm)
                order = ((0, 1, 2), (0, 2, 3)) if sign > 0 else ((0, 2, 1), (0, 3, 2))
                ts += [tuple(base + i for i in t) for t in order]
        self.add(vs, ns, ts, color, part, **kw)

    def spike(self, a, b, r, color, part, sides=5, **kw):
        self.tube([a, b], [r, 0.002], color, part, sides, caps=(True, False), **kw)


# --- Bagian bersama -----------------------------------------------------------

def rgb(hexa):
    return [int(hexa[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def shade(hexa, k):
    c = rgb(hexa) if isinstance(hexa, str) else hexa
    return [min(1.0, v * k) for v in c]


TOOTH, MOUTH, DARK = "fff3cf", "4a0f2c", "2a1433"


def head(B, o, at, r, skin, iris, hair=None):
    """Kepala (bagian 5) dan rahang (6). `at` relatif ke pinggang."""
    x, y, z = at
    P = lambda a, b, c: (x + a * r, y + b * r, z + c * r)
    skin_c, deep, dim = rgb(skin), shade(skin, 0.55), shade(skin, 0.8)
    B.ball(P(0, 0.08, 0), r, skin_c, 5, (1.0, 1.02, 0.98), 14, 10)
    B.ball(P(0, -0.34, -0.30), r * 0.66, skin_c, 5, (1.08, 0.62, 0.92), 12, 7)     # pipi dan rahang atas
    B.ball(P(0, -0.12, -0.98), r * 0.14, dim, 5, (0.9, 0.8, 1.0), 8, 5, tiny=True)  # hidung
    for s in (-1.0, 1.0):
        big = 1.18 if s < 0 else 0.92
        eye = V(P(s * 0.40, 0.16, -0.84))
        B.ball(eye, r * 0.27 * big, deep, 5, (1.12, 1.06, 0.5), 10, 6, ink=False)
        B.ball(eye + V((0, 0, -0.10 * r)), r * 0.205 * big, rgb(iris), 5, (1, 1, 0.55), 10, 6, glow=True, ink=False)
        B.ball(eye + V((-s * 0.03 * r, -0.01 * r, -0.215 * r)), r * 0.068, rgb("5a0f2e"), 5, (0.9, 1.4, 0.6), 7, 4, glow=True, ink=False)
        B.tube([P(s * 0.74, 0.46, -0.80), P(s * 0.44, 0.48, -0.95), P(s * 0.10, 0.32, -0.99)], [r * 0.07, r * 0.11, r * 0.085], shade(skin, 0.6), 5, 6, ink=False)
        # Telinga: yang kanan sompel.
        B.ball(P(s * 0.99, -0.02, 0.06), r * 0.21, dim, 5, (0.45, 1.25 if s < 0 else 0.85, 0.85), 9, 6)
        B.ball(P(s * 1.05, -0.02, 0.02), r * 0.09, deep, 5, (0.4, 1.3, 0.8), 6, 4, ink=False, tiny=True)
    # Mulut menganga: rongga, gigi atas, lalu rahang bawah yang bisa membuka.
    B.ball(P(0, -0.60, -0.62), r * 0.40, rgb(MOUTH), 5, (1.3, 0.62, 0.72), 10, 6, ink=False)
    for i, a in enumerate((-0.34, -0.13, 0.10, 0.31)):
        B.box(P(a, -0.49, -0.94 + abs(a) * 0.16), (r * 0.15, r * (0.2 - 0.05 * (i % 2)), r * 0.09), rgb(TOOTH), 5, (0, a * 0.5, a * 0.15), tiny=True)
    B.ball(P(0, -0.80, -0.42), r * 0.56, skin_c, 6, (1.02, 0.46, 0.98), 12, 6)
    B.ball(P(0, -0.66, -0.56), r * 0.36, rgb("8c1e48"), 6, (1.2, 0.3, 0.9), 8, 4, ink=False, tiny=True)  # lidah
    for i, a in enumerate((-0.27, -0.05, 0.22)):
        B.spike(P(a, -0.70, -0.92 + abs(a) * 0.14), P(a * 1.05, -0.52, -0.95 + abs(a) * 0.14), r * 0.08, rgb(TOOTH), 6, 5, tiny=True)
    # Jahitan di pipi dan dahi.
    for a, b in (((-0.82, -0.18, -0.62), (-0.50, -0.42, -0.86)), ((0.18, 0.80, -0.66), (0.62, 0.60, -0.70))):
        p, q = V(P(*a)), V(P(*b))
        B.tube([p, q], [r * 0.022] * 2, rgb(DARK), 5, 4, ink=False, tiny=True)
        side = (q - p).cross(V((0, 0, -1))).normalized() * r * 0.085
        for k in range(3):
            m = p.lerp(q, (k + 0.5) / 3)
            B.tube([m - side, m + side], [r * 0.018] * 2, rgb(DARK), 5, 4, ink=False, tiny=True)
    if hair:
        colour, style = hair
        c = rgb(colour)
        if style in ("messy", "bun", "short"):
            B.ball(P(0, 0.34, 0.16), r * 0.99, c, 5, (1.04, 0.86, 1.0), 12, 8)
        if style == "messy":
            for p in ((-0.7, 0.75, -0.45), (-0.25, 1.02, -0.5), (0.3, 1.0, -0.35), (0.75, 0.7, -0.1), (0.1, 1.05, 0.3), (-0.6, 0.85, 0.35)):
                B.spike(P(p[0] * 0.75, p[1] * 0.8, p[2] * 0.7), P(p[0] * 1.2, p[1] * 1.15, p[2] * 1.3), r * 0.2, c, 5, 5)
        if style == "bun":
            B.ball(P(0, 0.62, 0.98), r * 0.42, c, 5, (1, 1, 1), 9, 6)
            B.tube([P(0.5, 0.55, -0.78), P(0.86, 0.1, -0.5), P(0.9, -0.5, -0.2)], [r * 0.16, r * 0.11, 0.004], c, 5, 6)
        if style == "mohawk":
            for i in range(6):
                a = -0.85 + i * 0.42
                base = V(P(0, 0.08 + math.cos(a) * 0.96, math.sin(a) * 0.96))
                tip = V(P(0, 0.08 + math.cos(a) * 1.55, math.sin(a) * 1.55))
                B.spike(base, tip, r * 0.2, c, 5, 5)


def brain(B, at, r):
    x, y, z = at
    for p in ((-0.30, 0.88, -0.20), (0.22, 0.94, -0.14), (-0.22, 0.92, 0.24), (0.26, 0.86, 0.30), (0.0, 1.02, 0.06)):
        B.ball((x + p[0] * r, y + p[1] * r, z + p[2] * r), r * 0.36, rgb("ff7fb0"), 5, (1, 0.8, 1), 9, 6)
    for a, b in (((-0.5, 1.02, -0.2), (0.4, 1.14, 0.0)), ((-0.35, 1.12, 0.2), (0.35, 1.0, 0.45))):
        m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 0.1, (a[2] + b[2]) / 2 - 0.1)
        B.tube([(x + p[0] * r, y + p[1] * r, z + p[2] * r) for p in (a, m, b)], [r * 0.06] * 3, rgb("c9467a"), 5, 5, ink=False, tiny=True)


def leg(B, part, thick, pants, skin, shoe, torn=True, boot=False):
    s = -1.0 if part == 1 else 1.0
    cloth, hide = rgb(pants), rgb(skin)
    knee = (0, -0.36, -0.045)
    B.tube([(0, 0.05, 0), (s * 0.008, -0.18, -0.025), knee], [thick * 1.34, thick * 1.14, thick * 0.98], cloth, part, 9)
    B.ball(knee, thick * 1.0, shade(pants, 1.15), part, sides=8, rings=5, ink=False)
    B.tube([knee, (0, -0.50, -0.005), (0, -0.62, 0.012)], [thick * 0.98, thick * 1.08, thick * 0.9], cloth, part, 9, low=True)
    if boot:
        B.tube([(0, -0.52, 0.0), (0, -0.70, 0.02)], [thick * 1.2, thick * 1.14], rgb(shoe), part, 9, low=True)
    else:
        B.tube([(0, -0.60, 0.012), (0, -0.70, 0.02)], [thick * 0.66, thick * 0.6], hide, part, 7, low=True)
    if torn and s > 0:
        B.ball((0, -0.34, -0.10), thick * 0.68, hide, part, (1, 1.15, 0.6), 8, 5, ink=False)
        for i in range(5):
            a = math.tau * i / 5
            B.spike((math.sin(a) * thick * 0.85, -0.60, 0.012 + math.cos(a) * thick * 0.85), (math.sin(a) * thick, -0.70, 0.02 + math.cos(a) * thick), thick * 0.34, cloth, part, 4, low=True, tiny=True)
    B.ball((0, -0.735, -0.045), thick * 1.16, rgb(shoe), part, (1.0, 0.68, 1.62), 11, 7, low=True)
    B.box((0, -0.785, -0.045), (thick * 2.3, 0.03, thick * 3.7), shade(shoe, 0.55), part, low=True)
    B.tube([(-thick * 0.6, -0.69, -0.11), (thick * 0.6, -0.69, -0.11)], [0.01, 0.01], rgb("fff3dc"), part, 4, low=True, ink=False, tiny=True)


def arm(B, part, thick, sleeve, skin, nail, short=True, bone=False, cuff=None):
    s = -1.0 if part == 3 else 1.0
    cloth, hide = rgb(sleeve), rgb(skin)
    elbow, wrist = (s * 0.012, -0.29, 0.035), (0, -0.53, 0.0)
    B.ball((0, 0, 0), thick * 1.5, cloth, part, sides=10, rings=6)
    end = -0.20 if short else -0.29
    B.tube([(0, 0, 0), (s * 0.008, -0.12, 0.018), (s * 0.012, end, 0.03)], [thick * 1.35, thick * 1.2, thick * 1.36], cloth, part, 9)
    if short:
        B.tube([(s * 0.008, -0.16, 0.02), elbow], [thick * 0.95, thick * 0.86], hide, part, 8)
    B.ball(elbow, thick * 0.9, hide if short else cloth, part, sides=8, rings=5, ink=False)
    B.tube([elbow, (s * 0.006, -0.40, 0.02), wrist], [thick * 0.9, thick * 1.02, thick * 0.66], hide if short else cloth, part, 9, low=True)
    if cuff:
        B.tube([(0, -0.44, 0.012), (0, -0.53, 0.0)], [thick * 1.14, thick * 0.96], rgb(cuff), part, 9, low=True)
    if bone:
        B.ball((0, -0.40, -thick * 0.8), thick * 0.5, rgb("5b1536"), part, (0.9, 1.5, 0.45), 8, 4, low=True, ink=False)
        B.tube([(0, -0.33, -thick * 0.95), (0, -0.47, -thick * 0.95)], [thick * 0.17] * 2, rgb(TOOTH), part, 5, low=True, ink=False, tiny=True)
    hand = V((0, -0.60, -0.015))
    B.ball(hand, thick * 1.3, hide, part, (1.05, 1.0, 0.66), 10, 6, low=True)
    for i in range(4):
        x = (i - 1.5) * thick * 0.62
        long = 0.085 if i in (1, 2) else 0.07
        mid = hand + V((x * 1.2, -long, -0.028))
        tip = mid + V((x * 0.12, -long * 0.7, -0.05))
        B.tube([hand + V((x, -0.03, -0.008)), mid, tip], [thick * 0.34, thick * 0.3, thick * 0.22], hide, part, 5, low=True)
        B.spike(tip, tip + V((0, -0.045, -0.035)), thick * 0.2, rgb(nail), part, 4, low=True, tiny=True)
    B.tube([hand + V((-s * thick * 0.9, 0.02, -0.01)), hand + V((-s * thick * 1.5, -0.05, -0.06))], [thick * 0.42, thick * 0.24], hide, part, 5, low=True)


def neck(B, r, at_y, skin):
    B.tube([(0, 0.58, 0.0), (0, at_y, -0.025)], [r * 1.05, r * 0.92], rgb(skin), 0, 9)


def torn_hem(B, color, y, rx, rz, count, part=0, z=0.0):
    for i in range(count):
        a = math.tau * (i + 0.3) / count
        long = 0.07 + 0.055 * (i % 3) / 2
        B.spike((math.sin(a) * rx * 0.9, y + 0.04, z + math.cos(a) * rz * 0.9), (math.sin(a) * rx * 1.08, y - long, z + math.cos(a) * rz * 1.08), 0.052, rgb(color), part, 4, tiny=True)


def rip(B, at, size, skin, ribs=True):
    """Robekan di baju: kulit dan tiga rusuk."""
    x, y, z = at
    B.ball(at, size, rgb(skin), 0, (1.0, 1.2, 0.42), 10, 6, ink=False)
    B.ball((x, y, z - size * 0.16), size * 0.62, rgb("6b1636"), 0, (1.0, 1.15, 0.4), 8, 5, ink=False)
    if ribs:
        for i in range(3):
            h = y + (i - 1) * size * 0.45
            B.tube([(x - size * 0.6, h, z - size * 0.42), (x, h + size * 0.08, z - size * 0.52), (x + size * 0.6, h + size * 0.02, z - size * 0.4)], [0.011] * 3, rgb(TOOTH), 0, 5, ink=False, tiny=True)


def limbs(B, thick_leg, thick_arm, pants, skin, shoe, sleeve, nail, **kw):
    boot = kw.pop("boot", False)
    short = kw.pop("short", True)
    cuff = kw.pop("cuff", None)
    for part in (1, 2):
        leg(B, part, thick_leg, pants, skin, shoe, not boot, boot)
    arm(B, 3, thick_arm, sleeve, skin, nail, short, False, cuff)
    arm(B, 4, thick_arm, sleeve, skin, nail, short, short, cuff)


# --- Sembilan rupa ------------------------------------------------------------
# Badan selalu relatif ke pinggang (y = 0), kepala sekitar y = 0.9.

SHIRT = [(-0.09, 0.17, 0.13, 0.0), (0.08, 0.165, 0.125, 0.0), (0.24, 0.20, 0.145, -0.005), (0.40, 0.235, 0.165, -0.012), (0.54, 0.245, 0.16, 0.0), (0.62, 0.20, 0.135, 0.0), (0.66, 0.10, 0.09, 0.0)]
HIPS = [(-0.13, 0.17, 0.135, 0.0), (-0.06, 0.185, 0.145, 0.0), (0.02, 0.172, 0.132, 0.0)]


def citizen(B):
    skin, shirt = "b6e84a", "ff7a2f"
    B.loft(SHIRT, rgb(shirt), 0)
    B.loft(HIPS, rgb("3b57b8"), 0)
    B.loft([(-0.015, 0.18, 0.14, 0.0), (0.03, 0.178, 0.138, 0.0)], rgb("4a2a1c"), 0, ink=False)
    B.box((0, 0.008, -0.142), (0.06, 0.042, 0.02), rgb("ffc23d"), 0, tiny=True)
    torn_hem(B, "b8431f", -0.02, 0.18, 0.14, 9)
    for s in (-1, 1):
        B.spike((s * 0.04, 0.63, -0.09), (s * 0.13, 0.54, -0.17), 0.045, rgb("fff3dc"), 0, 4)
    B.tube([(-0.005, 0.60, -0.135), (-0.03, 0.42, -0.192), (-0.055, 0.22, -0.175)], [0.028, 0.045, 0.052], rgb("e62f5c"), 0, 6)
    B.spike((-0.055, 0.23, -0.175), (-0.065, 0.14, -0.165), 0.05, rgb("e62f5c"), 0, 4)
    for i in range(3):
        B.ball((0.012 - i * 0.012, 0.47 - i * 0.12, -0.17 + i * 0.008), 0.014, rgb("fff3dc"), 0, sides=6, rings=4, ink=False, tiny=True)
    rip(B, (0.11, 0.25, -0.135), 0.085, skin)
    neck(B, 0.082, 0.78, skin)
    head(B, None, (0, 0.90, -0.035), 0.222, skin, "fff36b")
    brain(B, (0, 0.90, -0.035), 0.222)
    limbs(B, 0.080, 0.064, "3b57b8", skin, "6b3a2a", shirt, "6a4fb0")


def nurse(B):
    skin, white, red = "8fdcb0", "eee6f4", "e8364f"
    B.loft(SHIRT, rgb(white), 0)
    B.loft([(-0.40, 0.275, 0.215, 0.0), (-0.2, 0.225, 0.175, 0.0), (0.02, 0.168, 0.13, 0.0)], rgb(white), 0, caps=(False, False))
    B.loft([(-0.012, 0.176, 0.136, 0.0), (0.04, 0.174, 0.133, 0.0)], rgb("3a9fc4"), 0, ink=False)
    torn_hem(B, white, -0.38, 0.27, 0.21, 11)
    for s in (-1, 1):
        B.spike((s * 0.03, 0.62, -0.10), (s * 0.14, 0.50, -0.18), 0.05, rgb("c9bedb"), 0, 4)
    B.box((0.11, 0.44, -0.178), (0.085, 0.028, 0.02), rgb(red), 0, tiny=True)
    B.box((0.11, 0.44, -0.180), (0.028, 0.085, 0.02), rgb(red), 0, tiny=True)
    # Stetoskop.
    B.tube([(-0.09, 0.64, -0.06), (-0.11, 0.45, -0.19), (-0.02, 0.30, -0.19), (0.07, 0.40, -0.20), (0.09, 0.62, -0.08)], [0.012] * 5, rgb("332a55"), 0, 5, ink=False)
    B.ball((-0.02, 0.29, -0.198), 0.034, rgb("c3cbdc"), 0, (1, 1, 0.45), 8, 5, tiny=True)
    B.ball((-0.10, 0.17, -0.14), 0.07, rgb("a5142f"), 0, (1.2, 1.6, 0.3), 8, 5, ink=False)
    neck(B, 0.07, 0.78, skin)
    head(B, None, (0, 0.89, -0.035), 0.214, skin, "ff8ad8", ("5a2b6e", "bun"))
    B.box((0, 1.11, -0.085), (0.19, 0.085, 0.12), rgb(white), 5, (-0.22, 0, 0.08))
    B.box((0, 1.112, -0.150), (0.075, 0.022, 0.01), rgb(red), 5, (-0.22, 0, 0.08), tiny=True)
    B.box((0, 1.112, -0.150), (0.022, 0.066, 0.01), rgb(red), 5, (-0.22, 0, 0.08), tiny=True)
    limbs(B, 0.068, 0.055, "b9aecb", skin, "eee6f4", white, "e8364f", cuff="3a9fc4")


def farmer(B):
    skin, plaid, denim = "c9d860", "c4353f", "3f6fc4"
    B.loft(SHIRT, rgb(plaid), 0)
    for y, rx, rz in ((0.17, 0.188, 0.14), (0.33, 0.22, 0.158), (0.49, 0.245, 0.166)):
        B.loft([(y, rx + 0.006, rz + 0.006, -0.006), (y + 0.028, rx + 0.011, rz + 0.01, -0.006)], rgb("5b1f5e"), 0, caps=(False, False), ink=False, tiny=True)
    B.loft([(-0.13, 0.18, 0.145, 0.0), (0.04, 0.182, 0.142, 0.0), (0.18, 0.19, 0.147, -0.003)], rgb(denim), 0)
    B.box((0, 0.27, -0.165), (0.23, 0.22, 0.045), rgb(denim), 0, (-0.10, 0, 0))
    B.box((0, 0.26, -0.192), (0.11, 0.085, 0.014), rgb("2f549c"), 0, (-0.10, 0, 0), tiny=True)
    for s in (-1, 1):
        B.tube([(s * 0.09, 0.36, -0.185), (s * 0.13, 0.62, -0.10), (s * 0.12, 0.64, 0.07), (-s * 0.07, 0.12, 0.155)], [0.027] * 4, rgb(denim), 0, 5)
        B.ball((s * 0.09, 0.365, -0.195), 0.026, rgb("ffc23d"), 0, (1, 1, 0.5), 7, 4, tiny=True)
    rip(B, (-0.15, 0.40, -0.14), 0.07, skin, False)
    neck(B, 0.092, 0.78, skin)
    head(B, None, (0, 0.90, -0.035), 0.228, skin, "ffd23f", ("8a5a2a", "short"))
    # Topi jerami bertepi lebar.
    B.loft([(1.055, 0.355, 0.345, -0.01), (1.08, 0.345, 0.335, -0.01), (1.095, 0.2, 0.2, -0.01)], rgb("e8c36a"), 5, 18)
    B.loft([(1.085, 0.198, 0.198, -0.01), (1.19, 0.17, 0.17, -0.01), (1.23, 0.07, 0.07, -0.01)], rgb("dbb45a"), 5, 14)
    B.loft([(1.095, 0.202, 0.202, -0.01), (1.13, 0.192, 0.192, -0.01)], rgb("8c2d52"), 5, 14, ink=False)
    limbs(B, 0.092, 0.074, denim, skin, "5a3a22", plaid, "4a3a6a", boot=True)
    # Sabit di tangan kiri.
    B.tube([(0, -0.54, -0.04), (0, -0.66, -0.10)], [0.028] * 2, rgb("7a4a2a"), 3, 6, low=True)
    B.tube([(0, -0.66, -0.10), (-0.02, -0.74, -0.24), (-0.09, -0.70, -0.37), (-0.16, -0.60, -0.40)], [0.026, 0.022, 0.015, 0.003], rgb("c3cbdc"), 3, 4, low=True)


def chef(B):
    skin, white = "d5a6f0", "f2ecf6"
    B.loft([(-0.10, 0.205, 0.175, -0.015), (0.08, 0.235, 0.215, -0.04), (0.26, 0.25, 0.215, -0.035), (0.44, 0.25, 0.18, -0.01), (0.56, 0.245, 0.16, 0.0), (0.65, 0.11, 0.095, 0.0)], rgb(white), 0)
    B.loft(HIPS, rgb("4a4458"), 0)
    for s in (-1, 1):
        for i in range(3):
            B.ball((s * 0.075, 0.46 - i * 0.12, -0.192 - (0.05 if i == 2 else 0.015 * i)), 0.02, rgb("332a55"), 0, sides=7, rings=4, ink=False, tiny=True)
    B.box((0, -0.10, -0.205), (0.29, 0.34, 0.025), rgb("d9d0e2"), 0, (0.04, 0, 0))
    for at, size in (((-0.06, -0.06, -0.222), 0.06), ((0.07, -0.17, -0.222), 0.04), ((0.02, 0.02, -0.232), 0.03)):
        B.ball(at, size, rgb("a5142f"), 0, (1, 1.3, 0.22), 9, 5, ink=False)
    B.spike((-0.05, 0.64, -0.10), (0.02, 0.50, -0.19), 0.06, rgb("e8364f"), 0, 4)
    neck(B, 0.098, 0.77, skin)
    head(B, None, (0, 0.89, -0.04), 0.226, skin, "7dff6a")
    B.loft([(1.06, 0.165, 0.165, -0.02), (1.15, 0.165, 0.165, -0.02)], rgb(white), 5, 14)
    for p in ((-0.09, 1.21, -0.02), (0.09, 1.21, -0.02), (0.0, 1.24, -0.08), (0.0, 1.23, 0.07)):
        B.ball(p, 0.115, rgb(white), 5, (1, 0.9, 1), 10, 6)
    limbs(B, 0.095, 0.082, "4a4458", skin, "2a2438", white, "6a4fb0")
    # Golok daging di tangan kiri.
    B.tube([(0, -0.55, -0.02), (0, -0.66, -0.10)], [0.03] * 2, rgb("5a3622"), 3, 6, low=True)
    B.box((0, -0.74, -0.23), (0.028, 0.18, 0.25), rgb("aab2c6"), 3, (0.55, 0, 0), low=True)
    B.box((0, -0.80, -0.27), (0.031, 0.04, 0.24), rgb("a5142f"), 3, (0.55, 0, 0), low=True, ink=False, tiny=True)


def punk(B):
    skin, jacket, pink = "5fe3c0", "2b2244", "ff4f8f"
    B.loft([(-0.09, 0.13, 0.10, 0.0), (0.10, 0.12, 0.092, 0.0), (0.38, 0.19, 0.135, -0.008), (0.55, 0.19, 0.128, 0.0), (0.64, 0.085, 0.078, 0.0)], rgb(jacket), 0)
    B.loft([(-0.14, 0.14, 0.112, 0.0), (0.01, 0.132, 0.104, 0.0)], rgb("5a2b8f"), 0)
    B.box((0, 0.29, -0.138), (0.11, 0.34, 0.025), rgb(pink), 0, (-0.14, 0, 0))
    for s in (-1, 1):
        B.tube([(s * 0.03, 0.62, -0.085), (s * 0.085, 0.45, -0.15), (s * 0.045, 0.14, -0.125)], [0.022, 0.035, 0.014], shade(jacket, 1.5), 0, 5)
        for i in range(3):
            B.spike((s * (0.17 + i * 0.035), 0.575 - i * 0.02, 0.0), (s * (0.20 + i * 0.05), 0.68 - i * 0.03, 0.0), 0.022, rgb("c3cbdc"), 0, 5, tiny=True)
        B.tube([(s * 0.135, 0.02, -0.07), (s * 0.09, -0.12, -0.13)], [0.008] * 2, rgb("c3cbdc"), 0, 4, ink=False, tiny=True)
    for i in range(7):
        B.ball((-0.11 + i * 0.037, -0.005, -0.112 + abs(i - 3) * 0.008), 0.013, rgb("c3cbdc"), 0, sides=5, rings=3, ink=False, tiny=True)
    rip(B, (0.09, 0.19, -0.11), 0.06, skin)
    neck(B, 0.066, 0.77, skin)
    head(B, None, (0, 0.88, -0.055), 0.204, skin, "ffe34a", ("ff3fa0", "mohawk"))
    B.ball((-0.205, 0.80, -0.06), 0.022, rgb("ffc23d"), 5, sides=6, rings=4, tiny=True)
    limbs(B, 0.062, 0.052, "5a2b8f", skin, "e8364f", jacket, "ff3fa0", boot=True, short=False, cuff="c3cbdc")


def athlete(B):
    skin, jersey, trim = "a5dc52", "1fc4c9", "fff3dc"
    B.loft([(-0.09, 0.14, 0.105, 0.0), (0.12, 0.135, 0.10, 0.0), (0.40, 0.205, 0.14, -0.008), (0.55, 0.205, 0.132, 0.0), (0.64, 0.085, 0.078, 0.0)], rgb(jersey), 0)
    B.loft([(-0.14, 0.15, 0.115, 0.0), (0.02, 0.145, 0.11, 0.0)], rgb("33286e"), 0)
    for y, rx, rz in ((0.30, 0.182, 0.128), (0.37, 0.201, 0.139)):
        B.loft([(y, rx, rz, -0.008), (y + 0.028, rx + 0.006, rz + 0.004, -0.008)], rgb(trim), 0, caps=(False, False), ink=False)
    for a, b in (((-0.045, 0.24, -0.142), (0.045, 0.24, -0.142)), ((0.045, 0.24, -0.142), (-0.02, 0.09, -0.13))):
        B.tube([a, b], [0.017] * 2, rgb("ffd93b"), 0, 4, ink=False, tiny=True)
    torn_hem(B, "1590a0", -0.01, 0.15, 0.115, 8)
    rip(B, (-0.10, 0.45, -0.125), 0.055, skin, False)
    neck(B, 0.072, 0.77, skin)
    head(B, None, (0, 0.88, -0.055), 0.207, skin, "ff9a3a", ("4a2a1c", "messy"))
    B.loft([(0.955, 0.213, 0.21, -0.052), (1.01, 0.207, 0.204, -0.052)], rgb("e8364f"), 5, 16)
    limbs(B, 0.068, 0.058, "33286e", skin, "ffd93b", jersey, "4a3a6a")


def knight(B):
    skin, iron, dim, gold, plume = "a5dc52", "4f8fe0", "2f5bb0", "ffc23d", "ff3f5c"
    B.loft([(-0.07, 0.20, 0.15, 0.0), (0.10, 0.20, 0.152, 0.0), (0.26, 0.26, 0.20, -0.02), (0.42, 0.32, 0.225, -0.015), (0.58, 0.315, 0.20, 0.0), (0.68, 0.15, 0.12, 0.0)], rgb(iron), 0)
    B.loft([(-0.24, 0.275, 0.215, 0.0), (-0.12, 0.245, 0.19, 0.0), (0.02, 0.205, 0.158, 0.0)], rgb(dim), 0, caps=(False, False))
    B.loft([(-0.005, 0.212, 0.163, 0.0), (0.07, 0.214, 0.164, 0.0)], rgb("5a3622"), 0)
    B.box((0, 0.033, -0.168), (0.10, 0.075, 0.03), rgb(gold), 0)
    B.box((0, 0.37, -0.232), (0.055, 0.36, 0.03), rgb(gold), 0, (-0.06, 0, 0))
    B.box((0, 0.45, -0.238), (0.24, 0.055, 0.03), rgb(gold), 0, (-0.06, 0, 0))
    for y, w in ((0.14, 0.2), (0.21, 0.23)):
        B.loft([(y, w + 0.015, w * 0.77, -0.01), (y + 0.022, w + 0.028, w * 0.79, -0.012)], rgb(dim), 0, caps=(False, False), ink=False, tiny=True)
    for s in (-1, 1):
        B.ball((s * 0.385, 0.62, 0), 0.19, rgb(iron), 0, (1.1, 0.84, 1.1), 14, 8)
        B.ball((s * 0.385, 0.545, 0), 0.19, rgb(gold), 0, (1.14, 0.34, 1.14), 14, 5)
        B.spike((s * 0.42, 0.73, 0), (s * 0.57, 0.96, 0), 0.06, rgb(gold), 0, 7)
        for i in (-1, 1):
            B.ball((s * 0.385, 0.62, i * 0.195), 0.024, rgb(gold), 0, sides=6, rings=4, ink=False, tiny=True)
    neck(B, 0.09, 0.77, skin)
    at = (0, 0.89, -0.035)
    head(B, None, at, 0.202, skin, "ff7a3a")
    B.ball((0, 0.975, 0.0), 0.228, rgb(iron), 5, (1.04, 0.88, 1.02), 16, 9)
    B.loft([(0.955, 0.240, 0.236, 0.0), (1.0, 0.236, 0.232, 0.0)], rgb(gold), 5, 18)
    B.box((0, 0.965, -0.232), (0.036, 0.15, 0.022), rgb(gold), 5)
    for s in (-1, 1):
        B.box((s * 0.215, 0.86, -0.04), (0.045, 0.22, 0.17), rgb(dim), 5, (0, 0, s * 0.06))
    for i in range(6):
        a = -0.6 + i * 0.42
        B.ball((0, 0.99 + math.cos(a) * 0.22, 0.02 + math.sin(a) * 0.27), 0.085, rgb(plume), 5, (0.55, 1.15, 1.1), 9, 6)
    for part in (1, 2):
        leg(B, part, 0.10, iron, skin, dim, False, True)
        B.ball((0, -0.36, -0.12), 0.085, rgb(gold), part, (1.1, 1.1, 0.65), 9, 6, low=True)
    for part in (3, 4):
        arm(B, part, 0.09, iron, skin, "6a4fb0", True)
        B.tube([(0, -0.33, 0.028), (0, -0.52, 0.0)], [0.122, 0.108], rgb(dim), part, 10, low=True)
        B.tube([(0, -0.33, 0.028), (0, -0.37, 0.022)], [0.132, 0.132], rgb(gold), part, 10, low=True, ink=False)
    # Gada berduri di kanan, perisai bundar di kiri.
    B.tube([(0, -0.58, 0.14), (0, -0.62, -0.20), (0, -0.65, -0.52)], [0.035, 0.038, 0.045], rgb("a35a34"), 4, 7, low=True)
    ball = V((0, -0.65, -0.62))
    B.ball(ball, 0.15, rgb("8d84c9"), 4, sides=12, rings=8, low=True)
    for d in ((0, 1, 0), (0, -1, 0), (-1, 0, 0), (1, 0, 0), (0, 0, -1), (0.7, 0.7, 0), (-0.7, -0.7, 0), (0.7, -0.7, 0), (-0.7, 0.7, 0)):
        B.spike(ball + V(d) * 0.12, ball + V(d) * 0.26, 0.045, rgb(TOOTH), 4, 5, low=True, tiny=len(set(d)) > 2)
    B.ball((-0.14, -0.47, 0.0), 0.23, rgb(dim), 3, (0.22, 1.0, 1.0), 16, 8, low=True)
    B.ball((-0.175, -0.47, 0.0), 0.175, rgb(iron), 3, (0.2, 1.0, 1.0), 16, 7, low=True, ink=False)
    B.ball((-0.205, -0.47, 0.0), 0.06, rgb(gold), 3, (0.7, 1, 1), 9, 6, low=True)


def police(B):
    skin, navy, vest = "9fc8ee", "31408c", "232a4a"
    B.loft(SHIRT, rgb(navy), 0)
    B.loft(HIPS, rgb("262f66"), 0)
    B.loft([(0.05, 0.19, 0.152, 0.0), (0.24, 0.232, 0.183, -0.012), (0.42, 0.268, 0.198, -0.016), (0.55, 0.262, 0.178, 0.0)], rgb(vest), 0)
    B.box((0, 0.42, -0.218), (0.23, 0.08, 0.02), rgb("e8e2f4"), 0, (-0.04, 0, 0))
    B.box((0, 0.42, -0.231), (0.18, 0.032, 0.008), rgb(vest), 0, (-0.04, 0, 0), ink=False, tiny=True)
    for x in (-0.11, 0.0, 0.11):
        B.box((x, 0.17, -0.205), (0.085, 0.115, 0.05), rgb("39436e"), 0, (-0.08, 0, 0))
    B.ball((-0.13, 0.52, -0.175), 0.04, rgb("ffc23d"), 0, (1, 1.1, 0.4), 7, 4, tiny=True)
    B.loft([(-0.005, 0.19, 0.147, 0.0), (0.05, 0.19, 0.148, 0.0)], rgb("15121f"), 0)
    for s in (-1, 1):
        B.ball((s * 0.30, 0.59, 0), 0.125, rgb(vest), 0, (1.15, 0.7, 1.15), 11, 6)
    neck(B, 0.085, 0.77, skin)
    head(B, None, (0, 0.89, -0.035), 0.21, skin, "ff4a5c")
    B.ball((0, 0.975, 0.005), 0.238, rgb(vest), 5, (1.04, 0.9, 1.04), 16, 9)
    B.loft([(0.95, 0.248, 0.246, 0.005), (0.99, 0.246, 0.244, 0.005)], rgb("e8e2f4"), 5, 18)
    B.tube([(-0.19, 1.04, -0.17), (0, 1.09, -0.25), (0.19, 1.04, -0.17)], [0.03] * 3, rgb("7fd0ee"), 5, 7)   # kaca pelindung terangkat
    limbs(B, 0.094, 0.078, "262f66", skin, "15121f", navy, "4a3a6a", boot=True, cuff="15121f")
    # Perisai huru-hara di lengan kiri dan pentungan di kanan.
    B.box((-0.02, -0.48, -0.14), (0.40, 0.56, 0.04), rgb("6fb6da"), 3, (0.25, 0, 0), low=True)
    B.box((-0.02, -0.40, -0.19), (0.34, 0.085, 0.02), rgb("e8e2f4"), 3, (0.25, 0, 0), low=True, ink=False)
    for s in (-1, 1):
        B.box((-0.02 + s * 0.195, -0.48, -0.15), (0.03, 0.57, 0.055), rgb(vest), 3, (0.25, 0, 0), low=True)
    B.tube([(0, -0.58, 0.10), (0, -0.62, -0.46)], [0.032, 0.04], rgb("15121f"), 4, 7, low=True)


def king(B):
    skin, pale, robe, gold, fur = "b45cf0", "d58cff", "e0264f", "ffc628", "fff3dc"
    B.loft([(-0.13, 0.27, 0.23, -0.01), (0.06, 0.39, 0.34, -0.03), (0.24, 0.425, 0.355, -0.032), (0.40, 0.41, 0.31, -0.012), (0.52, 0.42, 0.27, 0.0), (0.66, 0.34, 0.21, 0.02), (0.75, 0.16, 0.13, 0.0)], rgb(skin), 0, 20)
    B.ball((0, 0.17, -0.17), 0.285, rgb(pale), 0, (1.0, 1.0, 0.75), 16, 10, ink=False)
    for s in (-1, 1):
        B.ball((s * 0.16, 0.50, -0.20), 0.16, rgb(skin), 0, (1.15, 0.75, 0.6), 12, 7, ink=False)
    B.tube([(-0.09, 0.37, -0.355), (0.0, 0.22, -0.392), (0.1, 0.05, -0.378)], [0.012] * 3, rgb("4a1470"), 0, 5, ink=False)
    for i in range(5):
        t = (i + 0.5) / 5
        m = V((-0.09 + 0.19 * t, 0.37 - 0.32 * t, -0.385 - 0.012 * math.sin(t * math.pi)))
        B.tube([m - V((0.05, 0.03, -0.01)), m + V((0.05, 0.03, 0.01))], [0.012] * 2, rgb("4a1470"), 0, 4, ink=False, tiny=True)
    B.loft([(-0.22, 0.34, 0.30, -0.01), (-0.04, 0.348, 0.303, -0.01)], rgb("3a2f8f"), 0, 18)
    torn_hem(B, "3a2f8f", -0.19, 0.33, 0.29, 13)
    B.loft([(-0.065, 0.372, 0.325, -0.015), (0.025, 0.392, 0.342, -0.02)], rgb(gold), 0, 20)
    B.ball((0, -0.02, -0.355), 0.088, rgb("ffe85a"), 0, (1.1, 1.0, 0.5), 10, 6, glow=True, ink=False)
    # Rantai menyilang di dada.
    for i in range(9):
        t = i / 8
        B.ball((-0.30 + 0.60 * t, 0.58 - 0.16 * math.sin(t * math.pi), -0.22 - 0.14 * math.sin(t * math.pi)), 0.033, rgb(gold), 0, (1.2, 0.9, 0.8), 7, 4, ink=False, tiny=True)
    B.loft([(-0.66, 0.50, 0.11, 0.35), (-0.30, 0.47, 0.11, 0.35), (0.0, 0.46, 0.10, 0.34), (0.40, 0.44, 0.10, 0.28), (0.68, 0.36, 0.09, 0.20)], rgb(robe), 0, 18)
    torn_hem(B, robe, -0.62, 0.49, 0.11, 12, 0, 0.35)
    for i in range(11):
        a = math.pi * i / 10
        B.ball((math.cos(a) * 0.41, 0.70 - 0.05 * abs(math.cos(a)), 0.05 + math.sin(a) * 0.19), 0.092, rgb(fur), 0, sides=9, rings=6)
        if i % 2:
            B.ball((math.cos(a) * 0.43, 0.66, 0.05 + math.sin(a) * 0.26), 0.022, rgb(DARK), 0, sides=5, rings=3, ink=False, tiny=True)
    neck(B, 0.14, 0.82, skin)
    at = (0, 0.96, -0.085)
    head(B, None, at, 0.272, skin, "ff4a5c")
    for s in (-1, 1):
        B.spike((s * 0.12, 0.74, -0.31), (s * 0.17, 0.99, -0.385), 0.042, rgb(TOOTH), 6, 7)
        B.tube([(s * 0.23, 1.10, -0.08), (s * 0.40, 1.17, -0.06), (s * 0.47, 1.34, -0.10), (s * 0.43, 1.47, -0.17)], [0.085, 0.064, 0.038, 0.004], rgb("5a3a6e"), 5, 8)
    B.loft([(1.165, 0.228, 0.228, -0.065), (1.275, 0.25, 0.25, -0.065)], rgb(gold), 5, 18)
    for i in range(7):
        a = math.tau * i / 7
        d = V((math.sin(a), 0, -math.cos(a)))
        base = V((0, 1.245, -0.065))
        B.spike(base + d * 0.232, base + d * 0.29 + V((0, 0.19, 0)), 0.072, rgb(gold), 5, 6)
        B.ball(V((0, 1.218, -0.065)) + d * 0.244, 0.036, rgb("ff4a7d" if i % 2 else "5af0ff"), 5, sides=7, rings=4, glow=True, ink=False)
    limbs(B, 0.145, 0.135, "3a2f8f", skin, "7a3a24", robe, fur, boot=True, cuff=gold)


# Lebar badan menentukan letak bahu dan pinggul; sama dengan LOOK di scripts/enemy.gd.
MODELS = {
    "walker": (citizen, 0.5), "walker_nurse": (nurse, 0.5), "walker_farmer": (farmer, 0.5), "walker_chef": (chef, 0.5),
    "runner": (punk, 0.36), "runner_athlete": (athlete, 0.36),
    "armored": (knight, 0.62), "armored_police": (police, 0.62),
    "crusher": (king, 0.85),
}


# --- Ekspor -------------------------------------------------------------------

def pivots(w, B):
    hip, sh = (w * 0.28, 0.8, 0.0), (w * 0.5 + 0.09, 1.4, 0.0)
    neck_y = WAIST + 0.72
    return {0: (0, WAIST, 0), 1: (-hip[0], hip[1], 0), 2: hip, 3: (-sh[0], sh[1], 0), 4: sh,
            5: (0, neck_y, 0), 6: (0, neck_y + 0.04, -0.05)}


def export(name, B, w):
    piv = pivots(w, B)
    # Letak diam tiap bentuk (model) untuk menghitung bayangan celah.
    world = []
    for sh in B.shapes:
        p = sh["part"]
        base = V(piv[p]) if p in (1, 2, 3, 4) else V((0, WAIST, 0))
        world.append([v + base for v in sh["v"]])
    verts, tris = [], []
    for sh, pts in zip(B.shapes, world):
        off = len(verts)
        verts += pts
        tris += [tuple(off + i for i in t) for t in sh["t"]]
    tree = BVHTree.FromPolygons(verts, tris)
    rnd = random.Random(3)
    rays = []
    for _ in range(18):
        d = V((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1))).normalized()
        rays.append(d)

    def occlusion(p, n):
        hit = 0.0
        for d in rays:
            if d.dot(n) < 0:
                d = -d
            h = tree.ray_cast(p + n * 0.006, d, 0.16)
            if h[0] is not None:
                hit += 1.0 - h[3] / 0.16
        return 1.0 - 0.62 * hit / len(rays)

    pos, nor, col, cus, idx = [], [], [], [], []
    for sh, pts in zip(B.shapes, world):
        p = sh["part"]
        pivot = V(piv[p])
        local = [q - pivot for q in pts]
        light = [1.0 if sh["glow"] else occlusion(q, n) for q, n in zip(pts, sh["n"])]
        kind = p + (20 if sh["low"] else 0)
        copies = [(kind, False)] + ([(kind + 10, True)] if sh["ink"] and not sh["glow"] else [])
        for part, ink in copies:
            off = len(pos)
            for i, (q, n) in enumerate(zip(local, sh["n"])):
                pos.append(q)
                nor.append(n)
                a = 0.0 if sh["glow"] else 1.0
                col.append([1, 1, 1, 1] if ink else [c * light[i] for c in sh["c"]] + [a])
                cus.append((pivot.x, pivot.y, pivot.z, float(part)))
            for a, b, c in sh["t"]:
                # Godot: muka depan searah jarum jam. Selubung tinta dibalik.
                idx += [off + a, off + b, off + c] if ink else [off + a, off + c, off + b]
    with open(os.path.join(OUT, name + ".bin"), "wb") as f:
        f.write(struct.pack("<II", len(pos), len(idx)))
        for block in (pos, nor):
            f.write(struct.pack("<%df" % (len(block) * 3), *[x for v in block for x in v]))
        for block in (col, cus):
            f.write(struct.pack("<%df" % (len(block) * 4), *[x for v in block for x in v]))
        f.write(struct.pack("<%di" % len(idx), *idx))
    print("%s: %d segitiga" % (name, len(idx) // 3))


def build(models):
    global FAR
    os.makedirs(OUT, exist_ok=True)
    for name, (make, width) in models.items():
        if len(args) > 1 and name not in args[1:]:
            continue
        for level in ("", "_far"):
            FAR = level != ""
            B = Body()
            make(B)
            # Bentuk badan relatif pinggang; kepala dan rahang dipindah ke sendinya saat ekspor.
            export(name + level, B, width)
    print("SELESAI")


if __name__ == "__main__":
    build(MODELS)
