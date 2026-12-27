"""Model iblis untuk peta Neraka: imp, pemuja, pengintai, penjaga neraka, dan Raja Iblis.

    blender -b --factory-startup -P tools/blender/demons.py -- <folder keluaran> [nama ...]
    godot --headless --path . -s tools/import_zombies.gd -- <folder keluaran>

Rangka, bagian tubuh, dan format sama dengan zombies.py, jadi crowd.gdshader menggerakkannya."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import zombies as Z
from zombies import HIPS, SHIRT, V, arm, leg, neck, rgb, shade

HORN, CLAW, VOID = "2a1420", "ffd9a0", "16060c"


def membrane(B, pts, color):
    """Selaput dua muka dari satu pangkal (kipas segitiga)."""
    vs = [V(p) for p in pts]
    for side in (1, -1):
        normal = V((0, 0, side))
        ts = []
        for i in range(1, len(vs) - 1):
            face = (vs[i] - vs[0]).cross(vs[i + 1] - vs[0])
            ts.append((0, i, i + 1) if face.dot(normal) >= 0 else (0, i + 1, i))
        offset = [v + normal * 0.004 for v in vs]
        B.add(offset, [normal] * len(vs), ts, color, 0, ink=False)


def wings(B, span, tall, bone, skin, y=0.50, z=0.15):
    """Sayap kelelawar terbuka ke belakang: lengan sayap, tiga jari, selaput berlekuk."""
    for s in (-1, 1):
        root = V((s * 0.08, y, z))
        elbow = V((s * span * 0.45, y + tall * 0.75, z + 0.16))
        tip = V((s * span, y + tall * 0.55, z + 0.24))
        mids = [V((s * span * 0.90, y - tall * 0.02, z + 0.22)), V((s * span * 0.62, y - tall * 0.34, z + 0.18)), V((s * span * 0.30, y - tall * 0.44, z + 0.12))]
        B.tube([root, elbow, tip], [0.05, 0.036, 0.008], rgb(bone), 0, 7)
        for m in mids:
            B.tube([elbow, elbow.lerp(m, 0.55) + V((0, 0.03, 0.03)), m], [0.028, 0.018, 0.003], rgb(bone), 0, 5)
        B.spike(elbow, elbow + V((s * 0.03, 0.14, 0)), 0.035, rgb(CLAW), 0, 5)
        fan = [elbow, tip]
        prev = tip
        for m in mids + [root + V((0, -0.14, 0))]:
            sag = prev.lerp(m, 0.5).lerp(elbow, 0.22)
            fan += [sag, m]
            prev = m
        membrane(B, fan + [root], rgb(skin))


def tail(B, length, thick, skin, blade):
    pts = [(0, -0.02, 0.12), (0, -0.24, 0.30), (0.05, -0.46, 0.30 + length * 0.30), (0.14, -0.44, 0.34 + length * 0.55), (0.18, -0.28, 0.36 + length * 0.68)]
    B.tube(pts, [thick, thick * 0.85, thick * 0.65, thick * 0.45, thick * 0.3], rgb(skin), 0, 7)
    end = V(pts[-1])
    for d in ((0, 0.17, 0.02), (0.08, 0.02, 0.01), (-0.08, 0.02, 0.01)):
        B.spike(end, end + V(d), thick * 0.9, rgb(blade), 0, 4)


def crack(B, path, width, part=0, hot="ff7a14"):
    """Retakan lahar menyala di badan."""
    B.tube(path, [width * 0.4] + [width] * (len(path) - 2) + [width * 0.3], rgb(hot), part, 5, glow=True, ink=False)


def face(B, at, r, skin, eye, jaw=None, fangs=True):
    """Kepala iblis: dahi turun, mata menyala sipit, moncong, dan taring."""
    x, y, z = at
    P = lambda a, b, c: (x + a * r, y + b * r, z + c * r)
    hide, deep = rgb(skin), shade(skin, 0.5)
    B.ball(P(0, 0.06, 0.02), r, hide, 5, (0.96, 1.0, 1.0), 14, 10)
    B.ball(P(0, -0.34, -0.40), r * 0.58, hide, 5, (1.02, 0.66, 1.0), 12, 7)
    for s in (-1.0, 1.0):
        B.ball(P(s * 0.40, 0.14, -0.86), r * 0.25, rgb(VOID), 5, (1.25, 0.75, 0.45), 10, 6, ink=False)
        B.ball(P(s * 0.40, 0.13, -0.97), r * 0.15, rgb(eye), 5, (1.5, 0.6, 0.5), 9, 5, glow=True, ink=False)
        # Alis tajam miring ke tengah.
        B.tube([P(s * 0.82, 0.55, -0.72), P(s * 0.46, 0.40, -0.98), P(s * 0.08, 0.20, -1.02)], [r * 0.05, r * 0.13, r * 0.07], shade(skin, 0.6), 5, 6, ink=False)
        B.spike(P(s * 0.90, 0.02, 0.02), P(s * 1.55, 0.36, 0.22), r * 0.22, hide, 5, 5)
    B.ball(P(0, -0.60, -0.66), r * 0.36, rgb("5a0612"), 5, (1.35, 0.55, 0.7), 10, 6, ink=False)
    B.ball(P(0, -0.82, -0.44), r * 0.52, rgb(jaw or skin), 6, (1.0, 0.44, 1.02), 12, 6)
    if fangs:
        for s in (-1.0, 1.0):
            B.spike(P(s * 0.30, -0.48, -0.96), P(s * 0.33, -0.86, -1.02), r * 0.085, rgb(CLAW), 5, 5)
            B.spike(P(s * 0.46, -0.74, -0.82), P(s * 0.52, -0.42, -0.92), r * 0.085, rgb(CLAW), 6, 5)
        for a in (-0.11, 0.11):
            B.spike(P(a, -0.50, -1.0), P(a, -0.66, -1.01), r * 0.05, rgb(CLAW), 5, 4, tiny=True)


def horn(B, base, mid, tip, r, color=HORN, ring="ffb43a"):
    B.tube([base, mid, tip], [r, r * 0.66, r * 0.05], rgb(color), 5, 8)
    a, b = V(base), V(mid)
    for t in (0.35, 0.7):
        p = a.lerp(b, t)
        d = (b - a).normalized() * r * 0.22
        B.tube([p - d, p + d], [r * (1.04 - 0.28 * t)] * 2, rgb(ring), 5, 8, ink=False, tiny=True)


def hoof_leg(B, part, thick, fur, hide, hoof):
    """Kaki iblis: paha berbulu, lutut, betis ramping, dan kuku belah."""
    s = -1.0 if part == 1 else 1.0
    knee = (0, -0.36, -0.08)
    B.tube([(0, 0.05, 0), (s * 0.01, -0.18, -0.06), knee], [thick * 1.5, thick * 1.3, thick * 0.9], rgb(fur), part, 9)
    for i in range(5):
        a = math.tau * i / 5
        B.spike((math.sin(a) * thick, -0.24, -0.06 + math.cos(a) * thick), (math.sin(a) * thick * 1.35, -0.44, -0.06 + math.cos(a) * thick * 1.35), thick * 0.4, rgb(fur), part, 4, tiny=True)
    B.tube([knee, (0, -0.56, 0.08), (0, -0.70, -0.03)], [thick * 0.85, thick * 0.55, thick * 0.6], rgb(hide), part, 8, low=True)
    for x in (-0.5, 0.5):
        B.tube([(x * thick, -0.68, -0.04), (x * thick * 1.25, -0.79, -0.09)], [thick * 0.55, thick * 0.75], rgb(hoof), part, 7, low=True)


def claws(B, part, thick, skin, nail, forearm=None):
    """Lengan telanjang berotot dengan cakar panjang."""
    s = -1.0 if part == 3 else 1.0
    arm(B, part, thick, skin, skin, nail, True, False, forearm)
    hand = V((0, -0.60, -0.015))
    for i in range(3):
        x = (i - 1) * thick * 0.9
        B.spike(hand + V((x, -0.12, -0.08)), hand + V((x * 1.5, -0.27, -0.16)), thick * 0.3, rgb(nail), part, 4, low=True)
    B.spike((s * 0.04, -0.27, 0.05), (s * 0.14, -0.20, 0.16), thick * 0.5, rgb(HORN), part, 5, low=True)


def loin(B, color, trim):
    B.loft(HIPS, rgb(color), 0)
    B.box((0, -0.16, -0.135), (0.15, 0.27, 0.025), rgb(trim), 0, (0.06, 0, 0))
    B.box((0, -0.16, 0.135), (0.17, 0.27, 0.025), rgb(trim), 0, (-0.06, 0, 0))
    B.loft([(-0.01, 0.19, 0.147, 0.0), (0.045, 0.188, 0.145, 0.0)], rgb("ffb43a"), 0, ink=False)


def imp(B):
    skin, belly, fur = "e8362c", "ff8a4a", "4a0e14"
    B.loft([(-0.09, 0.14, 0.11, 0.0), (0.08, 0.135, 0.105, 0.0), (0.26, 0.19, 0.14, -0.01), (0.44, 0.245, 0.165, -0.012), (0.56, 0.235, 0.15, 0.0), (0.66, 0.10, 0.09, 0.0)], rgb(skin), 0)
    for y, w in ((0.06, 0.07), (0.16, 0.085), (0.26, 0.10)):
        B.ball((0, y, -0.115 - (y - 0.06) * 0.14), w, rgb(belly), 0, (1.0, 0.55, 0.4), 9, 5, ink=False)
    for s in (-1, 1):
        B.ball((s * 0.10, 0.43, -0.125), 0.11, rgb(skin), 0, (1.15, 0.8, 0.55), 10, 6, ink=False)
        for i in range(3):
            B.spike((s * 0.04, 0.28 + i * 0.10, 0.13), (s * 0.05, 0.34 + i * 0.11, 0.25), 0.03, rgb(HORN), 0, 4, tiny=True)
    loin(B, fur, "8a1420")
    neck(B, 0.078, 0.78, skin)
    at = (0, 0.89, -0.04)
    face(B, at, 0.215, skin, "ffe34a")
    for s in (-1, 1):
        horn(B, (s * 0.11, 1.05, -0.08), (s * 0.20, 1.21, -0.04), (s * 0.15, 1.34, -0.12), 0.062)
    wings(B, 0.62, 0.30, "7a1420", "b01830", 0.48)
    tail(B, 0.55, 0.038, skin, HORN)
    for part in (1, 2):
        hoof_leg(B, part, 0.078, fur, skin, HORN)
    for part in (3, 4):
        claws(B, part, 0.062, skin, CLAW, "4a0e14")


def cultist(B):
    skin, robe, gold = "a24fd8", "2a0f34", "ffc23d"
    B.loft(SHIRT, rgb(skin), 0)
    B.loft([(-0.46, 0.30, 0.24, 0.0), (-0.24, 0.25, 0.19, 0.0), (0.02, 0.18, 0.14, 0.0)], rgb(robe), 0, caps=(False, False))
    B.loft(HIPS, rgb(robe), 0)
    Z.torn_hem(B, robe, -0.44, 0.29, 0.23, 12)
    B.loft([(-0.005, 0.19, 0.147, 0.0), (0.055, 0.186, 0.143, 0.0)], rgb("c9142f"), 0, ink=False)
    # Kerah tinggi dan selempang bertengkorak api.
    for s in (-1, 1):
        B.spike((s * 0.12, 0.60, 0.06), (s * 0.30, 0.90, 0.14), 0.11, rgb(robe), 0, 4)
        B.ball((s * 0.27, 0.57, 0), 0.115, rgb(robe), 0, (1.2, 0.75, 1.15), 10, 6)
        B.spike((s * 0.30, 0.63, 0), (s * 0.44, 0.80, 0), 0.045, rgb(gold), 0, 6)
        crack(B, [(s * 0.02, 0.30, -0.165), (s * 0.09, 0.40, -0.17), (s * 0.07, 0.52, -0.165), (s * 0.15, 0.56, -0.13)], 0.012, 0, "ff4a2a")
    B.ball((0, 0.31, -0.165), 0.055, rgb("ff5a14"), 0, (1, 1, 0.6), 10, 6, glow=True, ink=False)
    neck(B, 0.082, 0.78, skin)
    at = (0, 0.90, -0.035)
    face(B, at, 0.218, skin, "ff3a2a")
    for s in (-1, 1):
        # Tanduk domba melingkar.
        pts = [(s * 0.13, 1.06, -0.05), (s * 0.28, 1.14, 0.02), (s * 0.34, 1.00, 0.10), (s * 0.27, 0.86, 0.04), (s * 0.33, 0.83, -0.10)]
        B.tube(pts, [0.075, 0.064, 0.048, 0.032, 0.005], rgb("e8d3b0"), 5, 8)
    B.spike((0, 1.08, -0.18), (0, 1.22, -0.24), 0.035, rgb(gold), 5, 5)
    B.ball((0, 1.04, -0.245), 0.035, rgb("ff3a2a"), 5, (0.8, 1.3, 0.6), 7, 4, glow=True, ink=False)
    for part in (1, 2):
        leg(B, part, 0.078, robe, skin, "3a1620", False, True)
    for part in (3, 4):
        claws(B, part, 0.062, skin, "ff5a5a", gold)


def stalker(B):
    skin, plate = "2a1622", "ff7a14"
    B.loft([(-0.09, 0.115, 0.09, 0.0), (0.10, 0.105, 0.082, 0.0), (0.38, 0.19, 0.135, -0.008), (0.55, 0.19, 0.125, 0.0), (0.64, 0.08, 0.075, 0.0)], rgb(skin), 0)
    for i in range(3):
        y = 0.34 - i * 0.10
        for s in (-1, 1):
            crack(B, [(s * 0.012, y + 0.05, -0.145 + i * 0.012), (s * 0.08, y + 0.02, -0.14 + i * 0.012), (s * 0.13, y + 0.06, -0.09)], 0.011)
    B.tube([(0, 0.06, -0.10), (0, 0.30, -0.15), (0, 0.52, -0.135)], [0.012] * 3, rgb("ffd23f"), 0, 5, glow=True, ink=False)
    # Duri punggung.
    for i in range(6):
        y = 0.05 + i * 0.11
        B.spike((0, y, 0.09 + 0.008 * i), (0, y + 0.08, 0.24 + 0.015 * i), 0.038, rgb(plate), 0, 4)
    loin(B, "4a1224", "7a1a2a")
    neck(B, 0.062, 0.77, skin)
    at = (0, 0.86, -0.085)
    face(B, at, 0.19, skin, "ffd23f", "5a1a1a")
    for s in (-1, 1):
        horn(B, (s * 0.09, 1.00, -0.10), (s * 0.20, 1.08, 0.12), (s * 0.26, 1.02, 0.38), 0.052, HORN, plate)
        horn(B, (s * 0.04, 1.03, -0.15), (s * 0.07, 1.16, -0.10), (s * 0.08, 1.22, -0.02), 0.028, HORN, plate)
    tail(B, 0.85, 0.034, skin, plate)
    for part in (1, 2):
        hoof_leg(B, part, 0.062, "4a1224", skin, "ff7a14")
    for part in (3, 4):
        claws(B, part, 0.050, skin, "ffb43a")
        s = -1.0 if part == 3 else 1.0
        # Bilah tulang lengan bawah.
        B.spike((s * 0.05, -0.34, 0.03), (s * 0.20, -0.74, 0.20), 0.055, rgb(plate), part, 4, low=True)


def hellguard(B):
    skin, iron, dim, gold = "c8332a", "33202c", "1c0f18", "ffb43a"
    B.loft([(-0.07, 0.20, 0.15, 0.0), (0.10, 0.20, 0.152, 0.0), (0.26, 0.27, 0.205, -0.02), (0.42, 0.335, 0.235, -0.015), (0.58, 0.325, 0.205, 0.0), (0.68, 0.15, 0.12, 0.0)], rgb(iron), 0)
    B.loft([(-0.26, 0.29, 0.225, 0.0), (-0.12, 0.25, 0.195, 0.0), (0.02, 0.208, 0.16, 0.0)], rgb(dim), 0, caps=(False, False))
    B.loft([(-0.005, 0.215, 0.166, 0.0), (0.07, 0.217, 0.167, 0.0)], rgb("8a1420"), 0)
    B.ball((0, 0.40, -0.215), 0.09, rgb("ff6a14"), 0, (1, 1.15, 0.45), 12, 7, glow=True, ink=False)
    B.ball((0, 0.40, -0.25), 0.028, rgb(VOID), 0, (0.6, 2.0, 0.5), 8, 5, glow=True, ink=False)
    for s in (-1, 1):
        crack(B, [(s * 0.07, 0.42, -0.245), (s * 0.19, 0.52, -0.215), (s * 0.27, 0.44, -0.17)], 0.015)
        crack(B, [(s * 0.05, 0.31, -0.23), (s * 0.14, 0.20, -0.185), (s * 0.12, 0.08, -0.17)], 0.013)
        B.ball((s * 0.40, 0.62, 0), 0.20, rgb(iron), 0, (1.15, 0.85, 1.15), 14, 8)
        B.ball((s * 0.40, 0.54, 0), 0.20, rgb(gold), 0, (1.18, 0.30, 1.18), 14, 5)
        for dx, dy, long in ((0.02, 0.16, 0.20), (0.14, 0.10, 0.17), (-0.05, 0.17, 0.12)):
            B.spike((s * (0.40 + dx), 0.62 + dy * 0.6, 0), (s * (0.40 + dx * 2.0), 0.62 + dy + long, 0.02), 0.055, rgb("e8d3b0"), 0, 6)
    neck(B, 0.092, 0.77, skin)
    at = (0, 0.89, -0.035)
    face(B, at, 0.205, skin, "ffd23f")
    B.ball((0, 0.98, 0.01), 0.232, rgb(iron), 5, (1.04, 0.86, 1.02), 16, 9)
    B.loft([(0.955, 0.244, 0.240, 0.01), (1.0, 0.240, 0.236, 0.01)], rgb(gold), 5, 18)
    B.spike((0, 1.08, -0.21), (0, 1.36, -0.30), 0.045, rgb(gold), 5, 5)
    for s in (-1, 1):
        horn(B, (s * 0.18, 1.02, -0.02), (s * 0.42, 1.10, -0.04), (s * 0.44, 1.40, -0.16), 0.088, "e8d3b0", "8a1420")
    for part in (1, 2):
        leg(B, part, 0.10, iron, skin, dim, False, True)
        B.ball((0, -0.36, -0.12), 0.09, rgb(gold), part, (1.1, 1.1, 0.65), 9, 6, low=True)
        B.spike((0, -0.34, -0.15), (0, -0.20, -0.30), 0.045, rgb("e8d3b0"), part, 5, low=True)
    for part in (3, 4):
        arm(B, part, 0.092, iron, skin, "ff6a14", True)
        B.tube([(0, -0.33, 0.028), (0, -0.52, 0.0)], [0.125, 0.11], rgb(dim), part, 10, low=True)
        B.tube([(0, -0.33, 0.028), (0, -0.37, 0.022)], [0.135, 0.135], rgb(gold), part, 10, low=True, ink=False)
    # Kapak neraka di tangan kanan: tangkai besi, dua mata bilah berurat lahar.
    B.tube([(0, -0.60, 0.20), (0, -0.62, -0.20), (0, -0.64, -0.62)], [0.032, 0.034, 0.036], rgb("8a1420"), 4, 7, low=True)
    for s in (-1, 1):
        B.spike((0, -0.64, -0.56), (s * 0.06, -0.64 + s * 0.30, -0.50), 0.14, rgb("8f86a8"), 4, 4, low=True)
        B.spike((0, -0.64, -0.62), (s * 0.05, -0.64 + s * 0.26, -0.72), 0.085, rgb("8f86a8"), 4, 4, low=True)
        B.tube([(0.035, -0.64, -0.57), (0.035 + s * 0.02, -0.64 + s * 0.17, -0.55)], [0.016, 0.005], rgb("ff6a14"), 4, 5, low=True, glow=True, ink=False)
    B.spike((0, -0.64, -0.62), (0, -0.66, -0.86), 0.05, rgb(gold), 4, 5, low=True)


def archdemon(B):
    skin, pale, robe, gold = "b81c28", "ff5a34", "22081a", "ffc628"
    B.loft([(-0.13, 0.26, 0.22, -0.01), (0.06, 0.35, 0.30, -0.02), (0.24, 0.39, 0.32, -0.03), (0.42, 0.47, 0.33, -0.012), (0.56, 0.47, 0.28, 0.0), (0.68, 0.34, 0.21, 0.02), (0.77, 0.16, 0.13, 0.0)], rgb(skin), 0, 20)
    for s in (-1, 1):
        B.ball((s * 0.18, 0.48, -0.23), 0.19, rgb(pale), 0, (1.15, 0.72, 0.5), 12, 7, ink=False)
        for i in range(2):
            B.ball((s * 0.09, 0.26 - i * 0.13, -0.315 + i * 0.004), 0.09, rgb(pale), 0, (1.0, 0.65, 0.4), 9, 5, ink=False)
        crack(B, [(s * 0.04, 0.34, -0.37), (s * 0.16, 0.40, -0.36), (s * 0.24, 0.30, -0.31), (s * 0.34, 0.36, -0.22)], 0.020)
        crack(B, [(s * 0.03, 0.20, -0.37), (s * 0.14, 0.10, -0.33), (s * 0.12, -0.02, -0.33)], 0.016)
        # Bahu berduri emas.
        B.ball((s * 0.47, 0.66, 0.0), 0.19, rgb(robe), 0, (1.2, 0.85, 1.2), 12, 7)
        for dx, dy in ((0.02, 0.30), (0.20, 0.20), (-0.10, 0.26)):
            B.spike((s * (0.47 + dx * 0.5), 0.72, 0), (s * (0.47 + dx * 1.6), 0.72 + dy, 0.03), 0.065, rgb(gold), 0, 6)
    B.ball((0, 0.41, -0.33), 0.11, rgb("ffd23f"), 0, (1, 1.2, 0.5), 12, 8, glow=True, ink=False)
    B.ball((0, 0.41, -0.38), 0.035, rgb(VOID), 0, (0.55, 2.2, 0.5), 8, 5, glow=True, ink=False)
    B.loft([(-0.44, 0.44, 0.34, -0.01), (-0.22, 0.37, 0.31, -0.01), (-0.04, 0.355, 0.305, -0.01)], rgb(robe), 0, 18, caps=(False, False))
    Z.torn_hem(B, robe, -0.42, 0.43, 0.33, 15)
    B.loft([(-0.065, 0.375, 0.328, -0.015), (0.025, 0.37, 0.32, -0.02)], rgb(gold), 0, 20)
    B.ball((0, -0.02, -0.355), 0.095, rgb("ff3a1a"), 0, (1.1, 1.0, 0.5), 10, 6, glow=True, ink=False)
    wings(B, 1.45, 0.75, "4a0a14", "8a1026", 0.60, 0.22)
    tail(B, 0.95, 0.07, skin, gold)
    neck(B, 0.14, 0.82, skin)
    at = (0, 0.96, -0.085)
    face(B, at, 0.262, skin, "ffe85a", pale)
    for s in (-1, 1):
        horn(B, (s * 0.19, 1.12, -0.08), (s * 0.52, 1.20, -0.02), (s * 0.60, 1.66, -0.20), 0.125)
        horn(B, (s * 0.10, 1.18, -0.14), (s * 0.18, 1.40, -0.10), (s * 0.12, 1.58, -0.02), 0.055)
    # Mahkota api.
    B.loft([(1.165, 0.22, 0.22, -0.065), (1.235, 0.235, 0.235, -0.065)], rgb(gold), 5, 18)
    for i in range(5):
        a = math.tau * i / 5
        d = V((math.sin(a), 0, -math.cos(a)))
        base = V((0, 1.22, -0.065))
        B.spike(base + d * 0.19, base + d * 0.20 + V((0, 0.24 + 0.08 * (i == 0), 0)), 0.06, rgb("ff7a14"), 5, 5, glow=True, ink=False)
    for part in (1, 2):
        hoof_leg(B, part, 0.14, "3a0c1c", skin, HORN)
    for part in (3, 4):
        claws(B, part, 0.135, skin, CLAW, gold)
    # Trisula di tangan kanan.
    B.tube([(0, -0.62, 0.45), (0, -0.62, -0.30), (0, -0.62, -0.95)], [0.038, 0.042, 0.038], rgb(robe), 4, 8, low=True)
    for x in (-0.17, 0.0, 0.17):
        B.tube([(0, -0.62, -0.92), (x, -0.62, -1.02), (x, -0.62, -1.20)], [0.035, 0.032, 0.028], rgb(gold), 4, 7, low=True)
        B.spike((x, -0.62, -1.18), (x, -0.62, -1.42 - 0.08 * (x == 0)), 0.055, rgb("ff5a14"), 4, 4, low=True)
    B.ball((0, -0.62, -0.92), 0.075, rgb("ff3a1a"), 4, sides=10, rings=6, low=True, glow=True, ink=False)


# Lebar badan sama dengan LOOK di scripts/enemy.gd menurut jenisnya.
MODELS = {
    "imp": (imp, 0.5), "cultist": (cultist, 0.5),
    "stalker": (stalker, 0.36),
    "hellguard": (hellguard, 0.62),
    "archdemon": (archdemon, 0.85),
}

if __name__ == "__main__":
    Z.build(MODELS)
