"""Senjata Laut: makhluk dan harta karun samudra yang hidup menjadi senjata."""
from beasts import *


def palette():
    return dict(
        bronze=Mat("c79a52", 0.28, METAL, wear="f3d28e"),
        bronze2=Mat("8a6636", 0.42, METAL, wear="caa05c"),
        steel=Mat("bcd0da", 0.18, CLEAN, wear="eef7fb"),
        bone=Mat("ddd2b4", 0.48, wear="f3ecd8"),
        pearl=Mat("e9eef2", 0.12, PEARL),
        rose=Mat("f1b7a6", 0.2, PEARL),
        coral=Mat("d3402f", 0.5, paint=None),
        tip=Mat("ffb08c", 0.42),
        skin=Mat("5a7fd0", 0.26),
        skin2=Mat("22305c", 0.34),
        sucker=Mat("d6b4c4", 0.34),
        fin=Mat("1f98a4", 0.28),
        fin2=Mat("57d8cf", 0.3),
        hide=Mat("4a3426", 0.72),
        drift=Mat("8f7354", 0.6, wear="b59a78"),
        rope=Mat("b89d6c", 0.9),
        black=Mat("05080c", 0.9),
        water=Mat("49e6ff", 0.1, PLAIN, 1.0),
        ice=Mat("a8f6ff", 0.1, TINTED, 1.0),
    )


def coral_tree(at, way, length, r, depth, rng, m):
    """Karang bercabang; ujungnya terang dan berpori."""
    at, way = Vector(at), Vector(way).normalized()
    side = way.cross(Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))).normalized()
    tip = at + way * length + side * length * 0.12
    knob = lambda a, t: 1.0 + 0.10 * math.sin(a * 3 + t * 21) + 0.06 * math.sin(a * 5 - t * 40)
    sweep([at, at.lerp(tip, 0.5) + side * length * 0.1, tip], [r, r * 0.84, r * 0.72], m["coral"], 8, 9, fn=knob)
    if depth == 0:
        ball(tip, r * 0.92, m["tip"], sub=2)
        return
    ball(tip, r * 0.8, m["coral"], sub=2)
    for q in (1, -1, 0)[:3 if depth > 1 else 2]:
        turn = (way + side * q * rng.uniform(0.6, 0.95) + Vector((rng.uniform(-0.3, 0.3), 0.15, rng.uniform(-0.2, 0.2)))).normalized()
        coral_tree(tip - way * r * 0.3, turn, length * rng.uniform(0.6, 0.82), r * 0.74, depth - 1, rng, m)


def barnacles(spots, m, rng):
    for (x, y, z), n in spots:
        d = Vector(n).normalized()
        r = rng.uniform(0.0055, 0.009)
        lathe([(0, 0), (0, r), (r * 1.0, r * 0.62), (r * 1.05, r * 0.42), (r * 0.5, r * 0.3), (r * 0.5, 0)], m["bone"], (x, y, z), sides=9, rot=tuple((-d).to_track_quat("Z", "Y").to_euler()), fn=lambda a, t: 1 + 0.12 * math.cos(a * 4.5))


def starfish(at, r, side, mat, dot):
    pts = []
    for i in range(10):
        a = math.tau * i / 10
        q = r if i % 2 == 0 else r * 0.42
        pts.append((at[2] + math.sin(a) * q, at[1] + math.cos(a) * q))
    plate(soft(pts, 1, 0.16), 0.009, mat, 0.0035, at[0])
    for i in range(5):
        a = math.tau * i / 5
        for k in (0.0, 0.32, 0.6):
            ball((at[0] + side * 0.005, at[1] + math.cos(a) * r * k, at[2] + math.sin(a) * r * k), 0.0026, dot, sub=1, small=True)


def guard(z, y, length, drop, mat):
    sweep([(0, y, z), (0, y - drop * 0.75, z + length * 0.04), (0, y - drop, z + length * 0.4), (0, y - drop * 0.92, z + length * 0.85), (0, y - drop * 0.3, z + length)], [0.0066, 0.0056, 0.0056, 0.0058, 0.0066], mat, 20, 8, (1.4, 0.8))


def hook(z, y, mat):
    plate(soft([(z - 0.006, y + 0.004), (z - 0.011, y - 0.02), (z - 0.003, y - 0.045), (z + 0.007, y - 0.043), (z + 0.003, y - 0.02), (z + 0.011, y + 0.004)], 1), 0.011, mat, 0.0025)


# --- Duri Karang ------------------------------------------------------------------

def pistol():
    m = palette()
    rng = random.Random(12)
    m["coral"].paint = shade("9c1f22", "f2664a", "y", -0.02, 0.2, 0.25)
    # Badan perunggu berukir ombak.
    plate(soft([(-0.08, 0.094), (0.02, 0.112), (0.12, 0.106), (0.21, 0.082), (0.242, 0.03), (0.21, -0.014), (0.09, -0.036), (-0.08, 0.004)], 2), 0.05, m["bronze"], 0.011, seg=3)
    for s in (1, -1):
        for i in range(3):
            c = [(s * 0.0262, 0.004 + i * 0.012, -0.07 + i * 0.012), (s * 0.027, 0.012 + i * 0.016, 0.0), (s * 0.027, -0.002 + i * 0.014, 0.05), (s * 0.027, 0.018 + i * 0.012, 0.11), (s * 0.026, 0.012 + i * 0.014, 0.17 + i * 0.01)]
            sweep(c, [0.0012, 0.0036, 0.003, 0.0036, 0.0012], m["bronze2"] if i % 2 else m["fin2"], 20, 6)
    # Laras: tanduk siput berulir dengan mahkota duri.
    twist = lambda a, d: 1.0 + 0.10 * math.cos(a * 2 - d * 95)
    lathe([(0, 0), (0, 0.037), (0.01, 0.04), (0.02, 0.034)] + [(0.02 + i * 0.006, 0.0315 - 0.0062 * math.sin(i / 27 * math.pi)) for i in range(28)] + [(0.196, 0.036), (0.208, 0.043), (0.214, 0.041), (0.212, 0.032), (0.17, 0.02), (0.17, 0)], m["pearl"], (0, 0.062, -0.05), sides=36, fn=twist)
    for z in (-0.068, -0.236):
        ring(0.037, 0.0052, (0, 0.062, z), m["bronze"], sides=32)
        for i in range(8):
            a = math.tau * i / 8
            ball((math.cos(a) * 0.042, 0.062 + math.sin(a) * 0.042, z), 0.0042, m["pearl"], sub=2, small=True)
    cyl(0.026, 0.004, (0, 0.062, -0.236), m["water"], sides=24)
    for i in range(9):
        a = math.tau * i / 9
        d = Vector((math.cos(a), math.sin(a), 0))
        o = Vector((0, 0.062, -0.25))
        spike(o + d * 0.04, o + d * 0.056 + Vector((0, 0, -0.046 - 0.014 * (i % 2))), 0.0078, m["bone"], 8, bend=tuple(d * 0.008))
    # Jantung samudra: bola air dalam sangkar tentakel perunggu.
    ball((0, 0.056, 0.045), 0.044, m["water"])
    for s in (1, -1):
        ring(0.037, 0.0062, (s * 0.027, 0.056, 0.045), m["bronze"], "x", 30)
        for i in range(5):
            a = math.tau * i / 5 + 0.3
            u, v = math.cos(a), math.sin(a)
            sweep([(s * 0.029, 0.056 + u * 0.038, 0.045 + v * 0.038), (s * 0.041, 0.056 + u * 0.026, 0.045 + v * 0.026), (s * 0.044, 0.056 + (u - v * 0.7) * 0.012, 0.045 + (v + u * 0.7) * 0.012)], [0.005, 0.0038, 0.0008], m["bronze"], 9, 7)
            ball((s * 0.0325, 0.056 + u * 0.044, 0.045 + v * 0.044), 0.0048, m["pearl"], sub=2, small=True)
    # Gagang: kayu apung, pipi mutiara, dililit tentakel kecil.
    plate(soft([(0.075, -0.01), (0.112, -0.08), (0.114, -0.16), (0.134, -0.248), (0.224, -0.248), (0.214, -0.16), (0.188, -0.08), (0.222, 0.01)], 2), 0.044, m["drift"], 0.012, seg=3)
    plate(soft([(0.112, -0.03), (0.134, -0.11), (0.138, -0.205), (0.2, -0.21), (0.182, -0.1), (0.194, -0.03)], 2), 0.053, m["pearl"], 0.009, seg=3)
    turn = [(math.cos(k) * 0.034, -0.232 + k * 0.0125, 0.176 - k * 0.0028 + math.sin(k) * 0.05) for k in [i * 0.62 for i in range(21)]]
    tentacle(turn, 0.0098, 84, m["skin"], m["sucker"], (0, 1, 0), rows=1)
    box((0.056, 0.022, 0.1), (0, -0.247, 0.178), m["bronze"], 0.009, (0.05, 0, 0), 3)
    ball((0, -0.262, 0.178), 0.018, m["pearl"])
    guard(-0.028, -0.014, 0.13, 0.066, m["bronze"])
    hook(0.03, -0.02, m["steel"])
    # Sirip punggung sebagai pelatuk belakang.
    ribs = [[(0, 0.09, 0.15 + i * 0.016), (0, 0.115 + 0.012 * (3 - i), 0.185 + i * 0.018), (0, 0.13 + 0.02 * (3 - i), 0.225 + i * 0.017)] for i in range(4)]
    fan(ribs, m["fin"], 0.003, 0.3)
    for r in ribs:
        sweep(r, [0.0046, 0.0036, 0.0006], m["bone"], 9, 7)
    # Karang hidup, teritip, bintang laut.
    coral_tree((0.004, 0.1, 0.09), (0.15, 0.85, 0.3), 0.03, 0.0095, 2, rng, m)
    coral_tree((-0.012, 0.1, 0.03), (-0.4, 0.8, -0.1), 0.026, 0.008, 2, rng, m)
    for s in (1, -1):
        coral_tree((s * 0.026, 0.074, -0.05), (s * 0.7, 0.35, -0.6), 0.028, 0.0078, 1, rng, m)
        coral_tree((s * 0.022, -0.012, 0.0), (s * 0.5, -0.5, -0.6), 0.02, 0.0062, 1, rng, m)
        starfish((s * 0.028, 0.05, 0.155), 0.021, s, m["tip"], m["bone"])
    barnacles([((0.024, 0.09, 0.12), (0.7, 0.7, 0)), ((-0.024, 0.088, 0.13), (-0.7, 0.7, 0)), ((0.024, 0.0, 0.19), (1, -0.2, 0)), ((-0.025, 0.004, 0.2), (-1, 0, 0)), ((0.01, 0.1, -0.02), (0.2, 1, 0))], m, rng)


# --- Kerang Badai ------------------------------------------------------------------

def shotgun():
    m = palette()
    rng = random.Random(4)
    # Corong kerang raksasa: bibir bergelombang dan belang memutar.
    bell = [(0.0, 0.034), (0.1, 0.037), (0.22, 0.045), (0.32, 0.057), (0.4, 0.073), (0.46, 0.092), (0.5, 0.108), (0.516, 0.11)]
    def width(d):
        for (a, r), (b, q) in zip(bell, bell[1:]):
            if a <= d <= b:
                t = (d - a) / (b - a)
                return r + (q - r) * t
        return bell[-1][1]
    shell = Mat("e9c3a2", 0.3, paint=lambda p, n, c: c * (0.72 + 0.34 * (0.5 + 0.5 * math.sin(math.atan2(p.y - 0.03, p.x) * 1.0 + p.z * 62 + noise.noise(p * 20))) ) * np.array([1.0, 0.94, 0.9]))
    flute = lambda a, d: 1.0 + 0.055 * max(0, d - 0.25) / 0.27 * math.cos(a * 11) + 0.02 * math.cos(a * 11)
    n = 34
    prof = [(0.516 * i / n, width(0.516 * i / n)) for i in range(n + 1)]
    inner = [(0.512, 0.1), (0.48, 0.084), (0.42, 0.064), (0.36, 0.05), (0.36, 0)]
    lathe([(0, 0)] + prof + inner, shell, (0, 0.03, -0.29), sides=88, fn=flute)
    lathe([(0.0, 0.088), (0.0, 0.0885), (0.03, 0.1035), (0.0302, 0.103)], m["rose"], (0, 0.03, -0.772), sides=66, fn=lambda a, d: 1 + 0.05 * math.cos(a * 11))
    cyl(0.049, 0.004, (0, 0.03, -0.655), m["water"], sides=30)
    for i in range(3):
        ring(0.052 + i * 0.013, 0.0024, (0, 0.03, -0.668 - i * 0.034), m["ice"], sides=36, tube=5)
    # Ulir berduri yang membesar ke mulut corong.
    path, rad = [], []
    for i in range(121):
        t = i / 120
        d = 0.02 + t * 0.47
        a = t * math.tau * 3.2 + 0.4
        r = width(d) * 1.01
        path.append((math.cos(a) * r, 0.03 + math.sin(a) * r, -0.29 - d))
        rad.append(0.005 + 0.0125 * t)
        if i % 8 == 4 and i > 16:
            o = Vector((math.cos(a), math.sin(a), 0))
            p = Vector(path[-1])
            spike(p + o * rad[-1] * 0.3, p + o * (0.018 + 0.045 * t) + Vector((0, 0, -0.014 - 0.01 * t)), 0.006 + 0.0075 * t, m["bone"], 8, bend=(0, 0, 0.006))
    sweep(path[::3] if LOW else path, rad, Mat("b5604a", 0.34, wear="d98a70"), 0, 10)
    # Laras perunggu dan ruang tekanan nautilus.
    lathe([(0, 0), (0, 0.043), (0.05, 0.045), (0.056, 0.036), (0.19, 0.034), (0.2, 0.044), (0.222, 0.047), (0.236, 0.043), (0.25, 0.046), (0.262, 0.04), (0.28, 0.038), (0.28, 0)], m["bronze"], (0, 0.03, -0.02), sides=36)
    for i in range(12):
        a = math.tau * i / 12
        ball((math.cos(a) * 0.047, 0.03 + math.sin(a) * 0.047, -0.249), 0.0052, m["pearl"], sub=2, small=True)
    bands, turns, grow, size = 22, 2.2, 0.195, 0.165
    c0 = Vector((0, 0.052, 0.085))
    stripe = Mat("a94c33", 0.28, wear="d07a5a")
    for b in range(bands):
        pts, rr = [], []
        for i in range(5):
            t = (b + i / 4) / bands
            a = t * turns * math.tau + 2.4
            r = size * 0.66 * math.exp(-(1 - t) * turns * math.tau * grow)
            pts.append(c0 + Vector((0, math.sin(a), math.cos(a))) * r)
            rr.append(r * 0.5 + 0.003 - (0.0016 if i in (0, 4) else 0))
        sweep(pts, rr, m["pearl"] if b % 2 == 0 else stripe, 0, 22)
    ball(c0, 0.017, m["water"], (2.6, 1, 1))
    for s in (1, -1):
        ring(0.019, 0.004, (s * 0.03, c0.y, c0.z), m["bronze"], "x", 24)
        starfish((s * 0.036, -0.03, 0.2), 0.024, s, m["tip"], m["bone"])
    plate(soft([(-0.05, -0.062), (-0.055, 0.05), (0.03, 0.03), (0.15, 0.03), (0.25, 0.045), (0.25, -0.05), (0.17, -0.076)], 2), 0.056, m["bronze"], 0.011, seg=3)
    for s in (1, -1):
        sweep([(s * 0.0285, -0.044, -0.03), (s * 0.03, -0.024, 0.03), (s * 0.03, -0.05, 0.09), (s * 0.03, -0.03, 0.14)], [0.001, 0.0036, 0.0036, 0.001], m["fin2"], 18, 6)
    # Popor kayu apung berbentuk ombak pecah.
    plate(soft([(0.2, 0.05), (0.3, 0.012), (0.4, 0.024), (0.5, 0.034), (0.6, 0.026), (0.628, -0.02), (0.612, -0.09), (0.632, -0.15), (0.6, -0.178), (0.55, -0.172), (0.45, -0.115), (0.38, -0.085), (0.305, -0.078), (0.262, -0.175), (0.18, -0.155), (0.21, -0.055)], 2), 0.05, m["drift"], 0.017, seg=4)
    for s in (1, -1):
        for k, (r0, mat) in enumerate(((0.05, m["fin"]), (0.036, m["fin2"]), (0.022, m["pearl"]))):
            curl = [(s * 0.0262, -0.05 + math.cos(a) * r0 * (1 - a * 0.09), 0.51 + math.sin(a) * r0 * (1 - a * 0.09)) for a in [i * 0.42 for i in range(15)]]
            sweep(curl, [0.0012, 0.0048, 0.0052, 0.0046, 0.001], mat, 40, 8)
        sweep([(s * 0.025, 0.012, 0.34), (s * 0.0265, 0.008, 0.42), (s * 0.0265, 0.016, 0.52), (s * 0.025, 0.004, 0.6)], [0.001, 0.004, 0.004, 0.001], m["bronze"], 18, 7)
    for i in range(6):
        ring(0.0405, 0.0062, (0, -0.031 + i * 0.0012, 0.322 + i * 0.0125), m["rope"], sides=22, tube=7, wide=1.0)
    # Pompa: cangkang kima berusuk.
    ball((0, -0.034, -0.38), 0.04, m["drift"], (1.05, 0.8, 2.7))
    for i in range(11):
        z = -0.47 + i * 0.018
        ring(0.034 + 0.0065 * math.sin((i + 0.5) / 11 * math.pi), 0.0074, (0, -0.032, z), m["pearl"] if i % 2 else m["rose"], sides=26, tube=8)
    sweep([(0.0, -0.066, -0.05), (0.0, -0.1, -0.2), (0.012, -0.095, -0.26), (0, -0.075, -0.3)], [0.0042, 0.0042], m["rope"], 18, 7)
    guard(0.07, -0.062, 0.13, 0.055, m["bronze"])
    hook(0.12, -0.062, m["steel"])
    coral_tree((0.0, 0.16, 0.05), (0.1, 0.7, -0.6), 0.026, 0.008, 1, rng, m)
    barnacles([((0.028, 0.02, 0.22), (1, 0.3, 0)), ((-0.028, 0.024, 0.23), (-1, 0.3, 0)), ((0.03, 0.05, -0.05), (0.7, 0.7, 0)), ((-0.024, -0.13, 0.57), (-1, 0, 0)), ((0.025, -0.135, 0.575), (1, 0, 0)), ((-0.025, -0.115, 0.595), (-1, 0, 0))], m, rng)


# --- Tombak Leviathan ----------------------------------------------------------------

def rifle():
    m = palette()
    rng = random.Random(9)
    skin = Mat("2f6f9a", 0.26, paint=shade("e6dcb4", "2f86bd", "Y", 0, 1, 0.12, 60))
    cyl(0.017, 0.5, (0, 0.02, -0.38), m["water"], sides=18)
    plate(soft([(-0.16, -0.02), (-0.13, 0.066), (0.02, 0.062), (0.18, 0.07), (0.268, 0.045), (0.262, -0.01), (0.2, -0.054), (0.0, -0.053), (-0.11, -0.066)], 2), 0.056, m["bronze"], 0.012, seg=3)
    # Sisik berlapis di sisi badan.
    scale = Mat("1f98a4", 0.2, PEARL, paint=lambda p, n, c: c * (0.6 + 0.6 * (0.5 + 0.5 * math.sin(p.z * 60 + p.y * 40))))
    for row in range(4):
        for i in range(9):
            for s in (1, -1):
                y, z = 0.05 - row * 0.021, -0.105 + i * 0.03 + (row % 2) * 0.015
                if z > 0.17:
                    continue
                ball((s * (0.0275 + 0.0012 * row), y, z), 0.0165, scale, (0.34, 0.86, 1.1), (0, 0, s * 0.25), sub=2)
    # Kepala leviathan menganga, trisula keluar dari mulutnya.
    dragon_head((0, 0.012, -0.6), 0.66, skin, Mat("d9cfa8", 0.36, paint=shade("5f97a8", "eee4c0", "y", 0.02, -0.03, 0.1)), m["bone"], m["ice"], m["bone"], 8500)
    lathe([(0, 0), (0, 0.016), (0.1, 0.014), (0.11, 0.019), (0.125, 0.02), (0.135, 0.014), (0.18, 0.012), (0.18, 0)], m["bronze"], (0, 0.02, -0.66), sides=22)
    prong = [(-0.8, 0.030), (-0.875, 0.031), (-0.885, 0.046), (-0.925, 0.036), (-0.985, 0.02), (-0.925, 0.004), (-0.885, -0.006), (-0.875, 0.009), (-0.8, 0.010)]
    plate(prong, 0.0125, m["steel"], 0.0048, seg=2)
    ring(0.021, 0.004, (0, 0.02, -0.806), m["water"], sides=22)
    for s in (1, -1):
        sweep([(s * 0.01, 0.02, -0.795), (s * 0.05, 0.02, -0.806), (s * 0.068, 0.02, -0.85), (s * 0.06, 0.02, -0.955)], [0.0088, 0.0088, 0.0074, 0.0004], m["steel"], 18, 8, (1.0, 0.75))
        spike((s * 0.064, 0.02, -0.885), (s * 0.088, 0.02, -0.848), 0.0056, m["steel"], 6)
        spike((s * 0.03, 0.02, -0.8), (s * 0.036, 0.02, -0.772), 0.005, m["bronze"], 6)
    # Tulang punggung dan rusuk mencengkeram inti air.
    sweep([(0, 0.075, 0.16), (0, 0.082, -0.1), (0, 0.074, -0.36), (0, 0.066, -0.52)], [0.011, 0.0135, 0.012, 0.012], skin, 30, 10)
    for i in range(12):
        t = i / 11
        z, top, wide = -0.16 - t * 0.34, 0.08 - 0.012 * t, 0.049 - 0.004 * t
        ball((0, top + 0.002, z), 0.0145, m["bone"], (0.95, 0.8, 0.85), sub=2)
        for s in (1, -1):
            sweep([(0, top, z), (s * wide * 0.86, 0.056, z - 0.002), (s * wide, 0.014, z - 0.008), (s * wide * 0.42, -0.024, z - 0.02)], [0.0068, 0.006, 0.0048, 0.0012], m["bone"], 12, 7)
    # Sirip layar: tulang dan selaput.
    ribs = []
    for i in range(11):
        t = i / 10
        z = 0.15 - t * 0.68
        tall = 0.095 * math.sin(math.pi * (0.16 + 0.8 * t) ** 0.8) + 0.012
        ribs.append([(0, 0.07, z), (0, 0.078 + tall * 0.55, z + 0.014), (0, 0.078 + tall, z + 0.042)])
    fin = Mat("1f98a4", 0.22, paint=shade("12486e", "5cf0dc", "y", 0.07, 0.17, 0.1))
    fan(ribs, fin, 0.0028, 0.22, 5)
    for r in ribs:
        sweep(r, [0.0052, 0.0038, 0.0005], m["bone"], 10, 7)
    # Sirip dada kecil.
    for s in (1, -1):
        ribs = [[(s * 0.03, 0.0 - i * 0.004, -0.12 + i * 0.012), (s * (0.07 - i * 0.006), 0.012 - i * 0.014, -0.075 + i * 0.022), (s * (0.1 - i * 0.012), 0.03 - i * 0.026, 0.0 + i * 0.018)] for i in range(4)]
        fan(ribs, Mat("35c4c4", 0.24), 0.0024, 0.25, 4)
        for r in ribs:
            sweep(r, [0.0042, 0.0032, 0.0004], m["bone"], 9, 6)
    # Tabung air sebagai magasin, dijepit cakar.
    tilt = (0.28, 0, 0)
    e = Euler(tilt).to_matrix()
    V = lambda x, y, z: tuple(Vector((0, -0.06, -0.09)) + e @ Vector((x, y, z)))
    lathe([(0, 0), (0.004, 0.02), (0.02, 0.028), (0.17, 0.028), (0.188, 0.02), (0.195, 0)], m["water"], V(0, 0.0, 0), sides=22, squash=(0.92, 1.2), rot=(0.28 - math.pi / 2, 0, 0))
    for y in (-0.012, -0.1, -0.186):
        ring(0.0305, 0.0052, V(0, y, 0), m["bronze"], sides=24, rot=(math.pi / 2 + 0.28, 0, 0))
    for i in range(4):
        a = math.tau * i / 4 + 0.78
        x, z = math.cos(a) * 0.031, math.sin(a) * 0.034
        sweep([V(x, 0.0, z), V(x * 1.12, -0.1, z * 1.12), V(x, -0.19, z), V(x * 0.2, -0.214, z * 0.2)], [0.0052, 0.0048, 0.0048, 0.001], m["bronze2"], 14, 7)
    # Genggaman kulit berlilit dan gagang.
    lathe([(0, 0), (0, 0.022), (0.01, 0.027), (0.085, 0.0295), (0.16, 0.027), (0.17, 0.022), (0.17, 0)], m["hide"], (0, -0.04, -0.275), sides=20, squash=(0.95, 0.95))
    for i in range(9):
        ring(0.0285, 0.0032, (0, -0.04, -0.292 - i * 0.0172), m["rope"], sides=20, tube=6)
    for z in (-0.272, -0.448):
        ring(0.027, 0.0064, (0, -0.04, z), m["bronze"], sides=24)
    plate(soft([(0.1, -0.03), (0.142, -0.09), (0.152, -0.218), (0.238, -0.208), (0.2, -0.085), (0.22, -0.02)], 2), 0.044, m["hide"], 0.012, seg=3)
    for i in range(8):
        box((0.0465, 0.0052, 0.074), (0, -0.078 - i * 0.0165, 0.1725 + i * 0.0036), m["rope"], 0.0024, (-0.14, 0, 0))
    ball((0, -0.214, 0.197), 0.024, m["pearl"], (0.95, 0.72, 1.6))
    guard(0.005, -0.048, 0.125, 0.06, m["bronze"])
    hook(0.062, -0.046, m["steel"])
    # Mata naga raksasa sebagai teropong.
    lid = fuse([ball((0, 0.13, 0.125), 0.034, skin, (0.95, 0.95, 1.3)), sweep([(0, 0.07, 0.1), (0, 0.1, 0.11), (0, 0.12, 0.115)], [0.018, 0.015, 0.014], skin, 5, 8), sweep([(0, 0.166, 0.165), (0, 0.17, 0.125), (0, 0.155, 0.075)], [0.007, 0.011, 0.004], skin, 6, 8)], 0.0035, 3, skin, 1800, scales(0.012, 0.0016))
    ball((0, 0.13, 0.15), 0.0265, m["ice"])
    ball((0, 0.13, 0.1755), 0.011, m["black"], (0.32, 1.25, 0.3), sub=2)
    ring(0.0255, 0.0042, (0, 0.13, 0.158), m["bronze"], sides=26)
    # Popor: ekor bersirip.
    sweep([(0, 0.02, 0.24), (0, 0.016, 0.34), (0, -0.012, 0.44), (0, -0.03, 0.51)], [0.034, 0.029, 0.022, 0.016], skin, 20, 16, fn=lambda a, t: 1 + 0.035 * math.sin(t * 60))
    tail = [[(0, -0.02, 0.43), (0, 0.03 - i * 0.032 + (0.03 if i == 0 else 0), 0.51), (0, [0.1, 0.05, 0.0, -0.05, -0.1, -0.19][i], [0.625, 0.595, 0.575, 0.572, 0.588, 0.618][i])] for i in range(6)]
    fan(tail, Mat("1f98a4", 0.22, paint=shade("1d6f9a", "5cf0dc", "z", 0.43, 0.6, 0.12)), 0.0075, 0.16, 5)
    for r in tail:
        sweep(r, [0.009, 0.0074, 0.0034], m["bone"], 10, 8, (1.3, 1.0))
    for z, y in ((0.27, 0.052), (0.31, 0.046), (0.35, 0.038), (0.39, 0.026)):
        spike((0, y - 0.006, z), (0, y + 0.022, z + 0.028), 0.0078, m["bone"], 7)
    runes(6, -0.09, 0.1, -0.038, 0.0062, m["ice"], 0.0288, 5)


# --- Pusaran Kraken --------------------------------------------------------------------

def minigun():
    m = palette()
    rng = random.Random(2)
    skin = Mat("3a4f9a", 0.2, paint=shade("3a4596", "9c86ec", "Y", 0, 1, 0.55, 26))
    tent = Mat("4457a8", 0.22, paint=shade("c58fc8", "6f78dc", "Y", 0, 1, 0.3, 40))
    # Kepala kraken: mantel, kelopak, urat; dipahat menjadi satu.
    parts = [ball((0, 0.02, 0.2), 0.108, skin, (1.0, 0.98, 1.35)), ball((0, 0.045, 0.31), 0.078, skin, (1.0, 0.92, 1.1)), lathe([(0, 0), (0, 0.1), (0.12, 0.112), (0.15, 0.104), (0.15, 0)], skin, (0, 0, 0.13), sides=30)]
    for i in range(7):
        a = math.pi * (0.08 + i * 0.14)
        parts.append(sweep([(0, 0.05, 0.4), (math.cos(a) * 0.085, 0.03 + math.sin(a) * 0.08, 0.33), (math.cos(a) * 0.115, 0.02 + math.sin(a) * 0.112, 0.18), (math.cos(a) * 0.108, math.sin(a) * 0.106, 0.02)], [0.006, 0.012, 0.0125, 0.007], skin, 14, 8))
    for s in (1, -1):
        parts += [ball((s * 0.1, 0.045, 0.065), 0.041, skin, (0.75, 1.05, 1.2)), sweep([(s * 0.095, 0.085, 0.13), (s * 0.128, 0.094, 0.07), (s * 0.108, 0.075, 0.005)], [0.009, 0.0155, 0.006], skin, 10, 8)]
    fuse(parts, 0.0052, 4, skin, 9000, lambda p, n: noise.noise(p * 95) * 0.0016 + noise.noise(p * 34) * 0.0022)
    for s in (1, -1):
        ball((s * 0.12, 0.046, 0.062), 0.0275, m["ice"], (0.62, 0.95, 1.15))
        ball((s * 0.1365, 0.046, 0.062), 0.0165, m["black"], (0.22, 0.42, 1.25), sub=2)
        ring(0.029, 0.0042, (s * 0.1225, 0.046, 0.062), m["bronze"], "x", 26)
    crown = [(0, 0.15, 0.3), (0.055, 0.135, 0.29), (-0.055, 0.135, 0.29)]
    for i, (x, y, z) in enumerate(crown):
        coral_tree((x, y - 0.02, z), (x * 6, 1, 0.5), 0.024, 0.0076, 1, rng, m)
    # Enam laras memilin di sekeliling inti pusaran.
    lathe([(0.78 * i / 40, 0.03) for i in range(41)] + [(0.785, 0)], m["water"], (0, 0, -0.03), sides=24, fn=lambda a, d: 1 + 0.16 * math.sin(a * 3 + d * 26))
    for i in range(6):
        pts = []
        for k in range(25):
            t = k / 24
            a = math.tau * i / 6 + t * 2.3
            r = 0.076 - 0.012 * math.sin(t * math.pi)
            pts.append((math.cos(a) * r, math.sin(a) * r, -0.02 - t * 0.775))
        sweep(pts[::3] if LOW else pts, [0.0205, 0.0205], m["bronze"] if i % 2 == 0 else m["steel"], 0, 14)
        x, y, z = pts[-1]
        lathe([(0, 0), (0, 0.021), (0.006, 0.0265), (0.024, 0.0275), (0.034, 0.024), (0.034, 0.0165), (0.012, 0.015), (0.012, 0)], m["bronze2"], (x, y, z + 0.012), sides=18)
        cyl(0.0145, 0.003, (x, y, z - 0.004), m["water"], sides=14)
    for z in (-0.05, -0.4, -0.735):
        lathe([(0, 0.092), (0, 0.108), (0.004, 0.112), (0.02, 0.112), (0.024, 0.108), (0.024, 0.092)], m["bronze"], (0, 0, z + 0.012), sides=48)
        for i in range(12):
            a = math.tau * (i + 0.5) / 12
            ball((math.cos(a) * 0.112, math.sin(a) * 0.112, z), 0.0068, m["pearl"], sub=2, small=True)
    for i in range(10):
        a = math.tau * i / 10
        d = Vector((math.cos(a), math.sin(a), 0))
        spike(d * 0.104 + Vector((0, 0, -0.745)), d * 0.132 + Vector((0, 0, -0.83 + 0.012 * (i % 2))), 0.0115, m["bone"], 8, bend=tuple(d * 0.012))
    # Enam tentakel meliliti laras, ujungnya melingkar lepas.
    for i in range(6):
        a0 = math.tau * i / 6 + 0.3
        pts = []
        reach, turns = 0.34 + 0.07 * (i % 3), 1.7 + 0.32 * (i % 4)
        for k in range(12):
            t = k / 11
            a = a0 + t * turns
            r = 0.113 + 0.006 * math.sin(t * 9) + max(0, t - 0.74) * 0.24
            pts.append((math.cos(a) * r, math.sin(a) * r, 0.05 - t * reach + max(0, t - 0.82) * 0.22))
        tentacle(pts, 0.0205, 64, tent, m["sucker"], (0, 0, -1))
    # Pegangan atas.
    for z in (-0.1, 0.075):
        sweep([(0, 0.1, z * 1.25), (0, 0.15, z * 1.2), (0, 0.19, z * 0.75)], [0.014, 0.011, 0.012], m["bronze"], 12, 12)
    lathe([(0, 0), (0, 0.013), (0.01, 0.018), (0.1, 0.02), (0.19, 0.018), (0.2, 0.013), (0.2, 0)], m["hide"], (0, 0.19, 0.087), sides=20)
    for i in range(9):
        ring(0.0192, 0.0024, (0, 0.19, 0.067 - i * 0.02), m["rope"], sides=18, tube=6)
    for z in (-0.118, 0.092):
        ball((0, 0.19, z), 0.0215, m["pearl"])
        ring(0.0155, 0.0045, (0, 0.19, z * 0.88), m["bronze"], sides=20)
    # Gagang belakang.
    plate(soft([(0.23, -0.06), (0.262, -0.14), (0.278, -0.232), (0.372, -0.218), (0.342, -0.12), (0.34, -0.03)], 2), 0.046, m["hide"], 0.013, seg=3)
    for i in range(7):
        box((0.0485, 0.0054, 0.08), (0, -0.098 - i * 0.017, 0.298 + i * 0.0042), m["rope"], 0.0025, (-0.2, 0, 0))
    ball((0, -0.226, 0.325), 0.022, m["bronze"], (1.05, 0.7, 2.1))
    guard(0.165, -0.092, 0.12, 0.068, m["bronze"])
    hook(0.213, -0.09, m["steel"])
    # Mutiara raksasa berisi badai, dipeluk cakar perunggu.
    c = Vector((-0.172, -0.112, 0.12))
    ball(c, 0.071, m["water"])
    for i in range(7):
        a = math.tau * i / 7
        d = Vector((math.cos(a), 0, math.sin(a)))
        up = Vector((0, 1, 0))
        sweep([c + up * 0.082 + d * 0.012, c + up * 0.056 + d * 0.056, c + d * 0.079, c - up * 0.046 + d * 0.062], [0.0075, 0.0075, 0.0062, 0.0006], m["bronze"], 18, 8)
        sweep([c - up * 0.088 + d * 0.01, c - up * 0.066 + d * 0.046, c - up * 0.02 + d * 0.0765], [0.0072, 0.006, 0.0006], m["bronze2"], 14, 8)
    ring(0.0765, 0.0052, tuple(c), m["bronze"], "y", 40)
    lathe([(0, 0), (0, 0.02), (0.01, 0.026), (0.02, 0.02), (0.03, 0.014), (0.03, 0)], m["bronze"], tuple(c + Vector((0, 0.074, 0))), "y", 20)
    sweep([c + Vector((0, 0.1, 0)), c + Vector((0.004, 0.14, 0.02)), (-0.135, 0.056, 0.17), (-0.085, 0.05, 0.19)], [0.0125, 0.0125], tent, 20, 12, fn=lambda a, t: 1 + 0.1 * math.sin(t * 60))
    cyl(0.012, 0.1, (-0.098, -0.078, 0.12), m["bronze2"], "x", 16)
    barnacles([((0.07, 0.1, 0.24), (0.7, 0.8, 0)), ((0.09, 0.075, 0.26), (0.9, 0.5, 0.1)), ((-0.075, 0.1, 0.25), (-0.7, 0.8, 0)), ((0.055, 0.112, 0.2), (0.5, 0.9, 0))], m, rng)


# --- Belati Hiu ------------------------------------------------------------------------

def knife():
    m = palette()
    rng = random.Random(5)
    body = Mat("b8d2de", 0.2, CLEAN)
    st = [(0.0, 0.036, 0.002, -0.036, 0.015), (-0.06, 0.037, -0.004, -0.045, 0.015), (-0.13, 0.038, -0.008, -0.05, 0.0145), (-0.2, 0.0385, -0.007, -0.049, 0.0135), (-0.27, 0.041, -0.001, -0.041, 0.012),
          (-0.33, 0.046, 0.01, -0.027, 0.0105), (-0.38, 0.0525, 0.022, -0.009, 0.0085), (-0.42, 0.06, 0.035, 0.0115, 0.0065), (-0.455, 0.069, 0.052, 0.036, 0.004), (-0.488, 0.0805, 0.0785, 0.0765, 0.0008)]
    b = blade(st, body, Mat("eef9fd", 0.1, CLEAN))
    # Mata pisau bergerigi seperti gigi hiu.
    bite = []
    for i in range(15):
        t = i / 14
        z = -0.075 - t * 0.29
        y = -0.047 - 0.004 * math.sin(t * math.pi) + max(0, t - 0.45) ** 2 * 0.155
        bite.append(cyl(0.0098, 0.05, (0, y - 0.0052, z), None, "x", 14, 0))
    cut(b, *bite)
    for s in (1, -1):
        sweep([(s * 0.0072, 0.012, -0.04), (s * 0.0074, 0.012, -0.16), (s * 0.0068, 0.016, -0.27), (s * 0.005, 0.032, -0.36), (s * 0.003, 0.05, -0.42)], [0.0005, 0.0036, 0.0034, 0.0026, 0.0003], m["water"], 30, 7)
    runes(9, -0.06, -0.3, 0.0265, 0.0044, m["ice"], 0.0072, 3)
    # Duri punggung.
    for i in range(9):
        t = i / 8
        z = -0.05 - t * 0.3
        y = 0.036 + t * t * 0.012
        plate(soft([(z + 0.017, y - 0.002), (z + 0.006, y + 0.011), (z + 0.004, y + 0.026 - t * 0.008), (z - 0.008, y + 0.01), (z - 0.016, y - 0.002)], 1, 0.12), 0.0085, m["bone"], 0.0025)
    # Pelindung: kepala hiu menggigit pangkal bilah.
    shark = Mat("5e7c93", 0.24, paint=lambda p, n, c: np.array([0.93, 0.95, 0.96]) if p.y < -0.006 + noise.noise(p * 60) * 0.004 else c)
    top = [ball((0, 0.018, 0.0), 0.031, shark, (0.86, 0.85, 1.5)), sweep([(0, 0.026, 0.01), (0, 0.032, -0.045), (0, 0.03, -0.092)], [0.029, 0.024, 0.0095], shark, 10, 12, (0.95, 0.72)), sweep([(0, 0.0, 0.05), (0, 0.004, 0.02), (0, 0.012, 0.0)], [0.026, 0.03, 0.028], shark, 6, 12)]
    low = [sweep([(0, -0.016, 0.03), (0, -0.034, 0.0), (0, -0.043, -0.045)], [0.024, 0.02, 0.008], shark, 8, 12, (1.0, 0.6))]
    fuse(top + low, 0.0032, 3, shark, 5200, lambda p, n: noise.noise(p * 260) * 0.0004)
    for s in (1, -1):
        ball((s * 0.0245, 0.034, -0.022), 0.0058, m["ice"], (0.6, 1, 1), sub=2)
        for i in range(3):
            sweep([(s * 0.0255, 0.018, 0.022 + i * 0.009), (s * 0.0285, 0.002, 0.026 + i * 0.009), (s * 0.0245, -0.014, 0.024 + i * 0.009)], [0.0006, 0.0021, 0.0006], m["black"], 8, 5, small=True)
        for i in range(6):
            t = i / 5
            spike((s * (0.021 - t * 0.012), 0.013 + t * 0.006, -0.018 - t * 0.058), (s * (0.019 - t * 0.011), -0.003 + t * 0.007, -0.02 - t * 0.058), 0.0044, m["bone"], 5)
            spike((s * (0.018 - t * 0.011), -0.026 - t * 0.008, -0.008 - t * 0.032), (s * (0.017 - t * 0.011), -0.013 - t * 0.008, -0.01 - t * 0.032), 0.0036, m["bone"], 5)
        ribs = [[(s * 0.024, -0.008, 0.012 + i * 0.012), (s * (0.05 - i * 0.004), -0.022 - i * 0.003, 0.034 + i * 0.012), (s * (0.07 - i * 0.012), -0.042 + i * 0.002, 0.062 + i * 0.008)] for i in range(3)]
        fan(ribs, shark, 0.005, 0.12, 4)
    ribs = [[(0, 0.036, -0.008 + i * 0.014), (0, 0.062 - i * 0.004, 0.012 + i * 0.012), (0, 0.092 - i * 0.022, 0.044 + i * 0.006)] for i in range(4)]
    fan(ribs, shark, 0.007, 0.1, 4)
    # Gagang kulit pari dengan lilitan tali dan mutiara.
    lathe([(0, 0), (0, 0.024), (0.03, 0.0265), (0.09, 0.0295), (0.15, 0.0265), (0.2, 0.0255), (0.2, 0)], Mat("26364f", 0.42), (0, 0, 0.243), sides=26, fn=lambda a, d: 1 + 0.02 * math.sin(a * 14) * math.sin(d * 420))
    for q in (0, math.pi):
        helix = [(math.cos(k + q) * 0.0292, math.sin(k + q) * 0.0292, 0.06 + k * 0.0092) for k in [i * 0.42 for i in range(45)]]
        sweep(helix, [0.0032, 0.0032], m["rope"] if q == 0 else m["bronze"], 0, 7)
    ring(0.0265, 0.0072, (0, 0, 0.244), m["bronze"], sides=28)
    ring(0.0265, 0.0058, (0, 0, 0.056), m["bronze"], sides=28)
    ball((0, 0, 0.274), 0.0275, m["pearl"])
    for i in range(5):
        a = math.tau * i / 5 + 0.4
        d = Vector((math.cos(a), math.sin(a), 0))
        sweep([d * 0.026 + Vector((0, 0, 0.246)), d * 0.035 + Vector((0, 0, 0.27)), d * 0.022 + Vector((0, 0, 0.3)), d * 0.012 + Vector((0, 0, 0.305))], [0.0066, 0.0056, 0.0036, 0.0005], m["bronze"], 12, 7)


BUILD = {"pistol": pistol, "shotgun": shotgun, "rifle": rifle, "minigun": minigun, "knife": knife}
