"""Senjata Laut: makhluk palung yang hidup, melilit, dan menggigit. Bukan senjata yang dihias."""
import kit
from beasts import *
from kit import _lerp_list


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


def guard(z, y, length, drop, mat):
    sweep([(0, y, z), (0, y - drop * 0.75, z + length * 0.04), (0, y - drop, z + length * 0.4), (0, y - drop * 0.92, z + length * 0.85), (0, y - drop * 0.3, z + length)], [0.0066, 0.0056, 0.0056, 0.0058, 0.0066], mat, 20, 8, (1.4, 0.8))


def hook(z, y, mat):
    plate(soft([(z - 0.006, y + 0.004), (z - 0.011, y - 0.02), (z - 0.003, y - 0.045), (z + 0.007, y - 0.043), (z + 0.003, y - 0.02), (z + 0.011, y + 0.004)], 1), 0.011, mat, 0.0025)


# --- Duri Karang: kuda laut naga --------------------------------------------------

def pistol():
    m = palette()
    rng = random.Random(12)
    m["coral"].paint = shade("a01c3a", "ff7a58", "y", 0.1, 0.24, 0.2)
    skin = Mat("e0594a", 0.28, TINTED, paint=biolume("6a1f6e", "ff8a55", "y", -0.2, 0.13, "7dfff0", 0.022, 0.2, 0.25))
    fin = Mat("ff9a5c", 0.24, paint=shade("ffcf7a", "c9286e", "z", 0.08, 0.27, 0.12))
    # Tubuh: kepala, leher melengkung, perut, ekor menggulung ke depan.
    body = [(0, 0.082, -0.075), (0, 0.108, -0.01), (0, 0.112, 0.07), (0, 0.072, 0.135), (0, 0.0, 0.142), (0, -0.09, 0.142), (0, -0.175, 0.168), (0, -0.236, 0.158), (0, -0.252, 0.105), (0, -0.222, 0.072), (0, -0.195, 0.093), (0, -0.206, 0.116)]
    fat = [0.03, 0.041, 0.043, 0.05, 0.043, 0.03, 0.026, 0.02, 0.014, 0.0095, 0.006, 0.002]
    ridge = lambda a, t: 1.0 + 0.13 * max(0, math.sin(t * 150)) ** 2 * (1 if t > 0.12 else 0) + 0.05 * math.cos(a * 4)
    was = mark()
    # Gulungan ekor mengencang dan mengendur di bawah genggaman.
    tail = alive.hinge((0, -0.18, 0.165), (1, 0, 0.35), lambda p: 0.2 * alive.smooth(-p[:, 1], 0.172, 0.225))
    fuse([sweep(body, fat, skin, 150, 22, (0.82, 1.0), fn=ridge),
          ball((0, 0.09, -0.055), 0.041, skin, (0.86, 0.95, 1.2)), ball((0.022, 0.083, -0.03), 0.024, skin), ball((-0.022, 0.083, -0.03), 0.024, skin),
          sweep([(0, 0.082, -0.08), (0, 0.066, -0.14), (0, 0.062, -0.25)], [0.03, 0.0185, 0.0175], skin, 12, 14)], 0.0036, 2, skin, 13000)
    tag(was, tail)
    # Lempeng zirah mutiara di dada dan duri di tiap ruas.
    was = mark()
    for at, way, side, over, t in along(body, 27):
        if not 0.16 < t < 0.8:
            continue
        r = _lerp_list(fat, t)
        for q in (1, -1):
            if not 0.42 < t < 0.62:
                spike(at + side * q * r * 0.7, at + side * q * (r * 0.82 + 0.014) + way * 0.004, 0.0052, m["bronze"], 6)
        out = over if over.z > 0 or t < 0.3 else over
        spike(at + out * r * 0.85, at + out * (r + 0.02) + way * 0.012, 0.0062, m["bronze"], 6)
    tag(was, tail)
    # Moncong: laras berulir cahaya yang mekar menjadi terompet berduri.
    for i in range(8):
        ring(0.0205 + 0.001 * (i % 2), 0.0034, (0, 0.063, -0.135 - i * 0.0155), m["water"] if i % 2 else m["bronze"], sides=26)
    was = mark()
    lathe([(0, 0), (0, 0.018), (0.03, 0.022), (0.055, 0.034), (0.066, 0.041), (0.064, 0.036), (0.045, 0.02), (0.02, 0.013), (0.02, 0)], m["pearl"], (0, 0.062, -0.24), sides=44, fn=lambda a, d: 1 + 0.12 * max(0, d - 0.03) / 0.036 * math.cos(a * 8))
    tag(was, alive.swell((0, 0.062, -0.24), 0.004, 0, 5, lambda p: alive.smooth(-p[:, 2], 0.26, 0.31)))
    cyl(0.0165, 0.004, (0, 0.062, -0.272), m["water"], sides=20)
    for i in range(8):
        a = math.tau * i / 8
        d = Vector((math.cos(a), math.sin(a), 0))
        was = mark()
        spike(Vector((0, 0.062, -0.29)) + d * 0.036, Vector((0, 0.062, -0.345 - 0.014 * (i % 2))) + d * 0.052, 0.0066, m["coral"], 7, bend=tuple(d * 0.011))
        tag(was, alive.fringe([(0, 0.062, -0.27), (0, 0.062, -0.29)], 0.07, tuple(d * 0.012), 0.03, 0, a))
    # Mata besar, alis bertanduk, kumis bercahaya.
    for s in (1, -1):
        ball((s * 0.0305, 0.1, -0.058), 0.0185, m["ice"], (0.62, 1, 1))
        ball((s * 0.0415, 0.1, -0.061), 0.0095, m["black"], (0.3, 1.25, 0.55), sub=2)
        ring(0.0185, 0.0042, (s * 0.032, 0.1, -0.058), m["bronze"], "x", 26)
        for i, (y, z) in enumerate(((-0.02, -0.2), (-0.045, -0.15), (-0.03, -0.1))):
            tip = (s * (0.05 + 0.012 * i), y, z)
            was = mark()
            sweep([(s * 0.012, 0.055, -0.19 + i * 0.035), (s * 0.034, 0.028, z - 0.016), tip], [0.0042, 0.003, 0.0014], m["coral"], 14, 6)
            ball(tip, 0.0062, m["ice"], sub=2)
            tag(was, alive.bend([(s * 0.012, 0.055, -0.19 + i * 0.035), (s * 0.034, 0.028, z - 0.016), tip], (s * 0.012, 0.012, 0.02), phase=i * 1.1 + s))
        # Sirip pipi yang mengembang.
        was = mark()
        ribs = [[(s * 0.034, 0.092 - i * 0.006, -0.018), (s * (0.075 - i * 0.003), 0.12 - i * 0.03, 0.018 + i * 0.004), (s * (0.105 - i * 0.008), 0.15 - i * 0.05, 0.07 - i * 0.002)] for i in range(5)]
        fan(ribs, fin, 0.0024, 0.28, 5)
        for r in ribs:
            sweep(r, [0.004, 0.0032, 0.0004], m["bone"], 10, 6)
        tag(was, alive.hinge((s * 0.034, 0.08, -0.018), (0, s, 0.3), 0.2, s * 0.4, 0.09))
    # Mahkota karang bercabang liar.
    for x, z, h, lean in ((0, -0.045, 0.046, -0.3), (0.014, -0.02, 0.04, 0.35), (-0.014, -0.02, 0.043, 0.2), (0, 0.01, 0.034, 0.8)):
        was = mark()
        coral_tree((x, 0.12, z), (x * 26, 1, lean), h, 0.0092, 2, rng, m)
        tag(was, alive.fringe([(x, 0.12, z), (x, 0.125, z)], 0.06, (0.004, 0, 0.007), 0.01, 0, x * 60))
    # Layar punggung raksasa.
    was = mark()
    ribs = []
    for i in range(9):
        t = i / 8
        root = Vector((0, 0.152 - 0.13 * t ** 1.5, 0.062 + 0.108 * math.sin(t * 1.65)))
        d = Vector((0, math.cos(0.45 + t * 1.45), math.sin(0.45 + t * 1.45)))
        long = 0.13 * (0.7 + 0.5 * math.sin(t * math.pi)) * (1.0 if i % 2 == 0 else 0.86)
        ribs.append([root - d * 0.012, root + d * long * 0.55 + Vector((0, 0.012, 0)), root + d * long])
    fan(ribs, fin, 0.003, 0.3, 6)
    for r in ribs:
        sweep(r, [0.0062, 0.0044, 0.0004], m["bone"], 12, 7)
    tag(was, alive.fringe(body[1:6], 0.12, (0.024, 0, 0.004), 0.03, 5))
    # Gagang: sabuk perunggu dan mutiara yang digenggam ekor; pelatuk taring.
    for y in (-0.048, -0.165):
        ring(0.034, 0.0052, (0, y, 0.142 + (0.022 if y < -0.1 else 0)), m["bronze"], "y", 28)
    was = mark()
    ball((0, -0.222, 0.098), 0.022, m["water"])
    tag(was, tail)
    guard(-0.012, 0.062, 0.128, 0.105, m["coral"])
    spike((0, 0.066, 0.045), (0, -0.012, 0.03), 0.0095, m["bone"], 8, bend=(0, 0, -0.012))
    # Gelembung melayang di sekitar moncong.
    for i in range(9):
        a = i * 2.4
        was = mark()
        ball((math.cos(a) * (0.045 + 0.006 * (i % 3)), 0.062 + math.sin(a) * 0.05, -0.14 - i * 0.022), 0.0042 + 0.0022 * (i % 3), m["water"], sub=2, small=True)
        tag(was, alive.drift((0.005 * math.cos(a), 0.013, 0.006), a, 3))


# --- Kerang Badai: kepiting pertapa raksasa ----------------------------------------

def pincer(s, size, m, skin, tip):
    """Capit raksasa: lengan beruas, telapak, dan dua jari bergerigi."""
    k = size
    arm = [(s * 0.05, 0.02, -0.1), (s * 0.125 * k, 0.06 * k, -0.2), (s * 0.15 * k, 0.03, -0.32), (s * 0.115 * k, 0.03, -0.43)]
    # Dua jari menggigit pada sendi telapak; seluruh lengan ikut mengayun.
    snap = lambda p: 0.16 * np.tanh((p[:, 1] - 0.03) / 0.01) * alive.smooth(-p[:, 2], 0.555, 0.63)
    bite = alive.hinge((s * 0.1 * k, 0.03, -0.53), (1, 0, 0), snap, 0 if s > 0 else 2.2)
    whole = mark()
    fuse([sweep(arm, [0.026, 0.034 * k, 0.024 * k, 0.034 * k], skin, 30, 16, fn=lambda a, t: 1 - 0.22 * abs(math.sin(t * math.pi * 2.5)) ** 10),
          ball((s * 0.105 * k, 0.034, -0.5), 0.062 * k, skin, (0.66, 1.12, 1.5)),
          sweep([(s * 0.1 * k, 0.07, -0.54), (s * 0.088 * k, 0.03 + 0.112 * k, -0.64), (s * 0.06 * k, 0.03 + 0.108 * k, -0.75), (s * 0.034, 0.03 + 0.05 * k, -0.83)], [0.036 * k, 0.031 * k, 0.021 * k, 0.004], skin, 24, 14, (0.8, 1.1)),
          sweep([(s * 0.1 * k, 0.0, -0.54), (s * 0.085 * k, 0.03 - 0.078 * k, -0.63), (s * 0.058 * k, 0.03 - 0.084 * k, -0.73), (s * 0.034, 0.03 - 0.038 * k, -0.8)], [0.031 * k, 0.026 * k, 0.017 * k, 0.004], skin, 24, 14, (0.8, 1.1))],
         0.0052, 3, skin, 6500, lambda p, n: noise.noise(p * 90) * 0.0016 + max(0, noise.noise(p * 55) - 0.25) * 0.009)
    for i in range(7):
        t = i / 6
        spike((s * (0.09 - 0.045 * t) * k, 0.03 + (0.09 - 0.018 * t) * k, -0.6 - t * 0.19), (s * (0.082 - 0.045 * t) * k, 0.03 + (0.054 - 0.018 * t) * k, -0.606 - t * 0.19), 0.0088 * k, m["bone"], 7)
        spike((s * (0.088 - 0.045 * t) * k, 0.03 - (0.06 - 0.018 * t) * k, -0.594 - t * 0.18), (s * (0.08 - 0.045 * t) * k, 0.03 - (0.028 - 0.012 * t) * k, -0.6 - t * 0.18), 0.008 * k, m["bone"], 7)
    ridge = [(s * 0.1 * k, 0.03 + 0.07 * k, -0.45), (s * 0.095 * k, 0.03 + 0.105 * k, -0.55), (s * 0.085 * k, 0.03 + 0.135 * k, -0.65), (s * 0.055 * k, 0.03 + 0.118 * k, -0.76)]
    thorns(ridge, 7, 0.03 * k, tip, turn=math.pi / 2, lean=-0.5)
    for i in range(3):
        at = Vector(arm[1]).lerp(Vector(arm[2]), i / 2)
        spike(at + Vector((s * 0.018, 0.018, 0)), at + Vector((s * 0.05 * k, 0.045 * k, 0.012)), 0.009, tip, 7)
    tag(whole, bite, alive.bend(arm + [(s * 0.034, 0.03, -0.8)], (s * 0.012, 0.014, 0.006), 0.05, 1.2, 0.6, s * 1.3, 3))


def shotgun():
    m = palette()
    rng = random.Random(4)
    skin = Mat("d8452c", 0.26, TINTED, paint=biolume("ffb46a", "a81f2c", "Y", 0.05, 0.8, "7df6ff", 0.034, 0.14, 0.3, 30))
    tip = Mat("ffd9a0", 0.3, wear="fff2d8")
    shell = Mat("e8c9ae", 0.24, PEARL, paint=lambda p, n, c: np.array([0.36, 0.12, 0.42]) + (np.array([1.0, 0.84, 0.7]) - np.array([0.36, 0.12, 0.42])) * (0.5 + 0.5 * math.sin(p.z * 95 + math.atan2(p.y, p.x) * 3 + noise.noise(p * 24) * 2.2)))
    # Cangkang menara berulir yang memanjang ke belakang menjadi popor.
    path, rad = [], []
    for i in range(151):
        t = i / 150
        big = (1 - t) ** 0.85
        a = t * math.tau * 6.4
        path.append((math.cos(a) * 0.036 * big, 0.044 - 0.02 * t + math.sin(a) * 0.05 * big, 0.005 + 0.62 * (1 - (1 - t) ** 1.25)))
        rad.append(0.006 + 0.062 * big)
    sweep(path[::4] if kit.LOW else path, rad, shell, 0, 24, fn=lambda a, t: 1 + 0.035 * math.sin(t * 260))
    for i in range(6, 140, 7):
        t = i / 150
        c = Vector((0, 0.044 - 0.02 * t, path[i][2]))
        p = Vector(path[i])
        d = Vector((p.x - c.x, p.y - c.y, 0)).normalized()
        big = (1 - t) ** 0.85
        if d.y > -0.35:
            spike(p + d * rad[i] * 0.86, p + d * (rad[i] + 0.012 + 0.058 * big) + Vector((0, 0, 0.03 * big)), 0.006 + 0.0125 * big, tip, 8, bend=tuple(d * 0.008))
    # Anemon bercahaya tumbuh di cangkang.
    for at, d in (((0.03, 0.14, 0.1), (0.35, 1, 0.2)), ((-0.035, 0.13, 0.17), (-0.5, 1, 0.1)), ((0.02, 0.1, 0.33), (0.4, 1, 0.3))):
        d = Vector(d).normalized()
        u = d.orthogonal().normalized()
        v = d.cross(u)
        lathe([(0, 0), (0, 0.012), (0.014, 0.0155), (0.02, 0.011), (0.02, 0)], m["fin"], at, sides=14, rot=tuple((-d).to_track_quat("Z", "Y").to_euler()))
        for i in range(11):
            a = math.tau * i / 11
            o = Vector(at) + d * 0.018
            e = u * math.cos(a) + v * math.sin(a)
            was = mark()
            sweep([o + e * 0.007, o + e * 0.018 + d * 0.022, o + e * (0.026 + 0.006 * (i % 2)) + d * 0.04], [0.0032, 0.0026, 0.0018], m["fin2"], 8, 6)
            ball(o + e * (0.026 + 0.006 * (i % 2)) + d * 0.041, 0.0036, m["ice"], sub=1, small=True)
            tag(was, alive.bend([o, o + d * 0.05], tuple(u * 0.012 + v * 0.007), 0.05, 1.3, 1.0, a + at[2] * 20))
    # Tubuh kepiting keluar dari mulut cangkang.
    fuse([ball((0, 0.02, -0.05), 0.075, skin, (0.9, 0.92, 1.25)), ball((0, 0.045, -0.12), 0.05, skin, (1.05, 0.75, 1.1)), sweep([(-0.055, 0.05, -0.12), (0, 0.082, -0.15), (0.055, 0.05, -0.12)], [0.012, 0.016, 0.012], skin, 12, 8)], 0.005, 3, skin, 5000, lambda p, n: noise.noise(p * 80) * 0.0022)
    ring(0.085, 0.0125, (0, 0.03, 0.012), m["pearl"], sides=44, tube=10)
    for s in (1, -1):
        stalk = [(s * 0.022, 0.075, -0.13), (s * 0.034, 0.125, -0.145), (s * 0.05, 0.158, -0.18)]
        was = mark()
        sweep(stalk, [0.0095, 0.007, 0.0095], skin, 12, 9)
        ball(stalk[-1], 0.0215, m["ice"], (1, 1, 1))
        ball(Vector(stalk[-1]) + Vector((s * 0.008, 0.002, -0.0155)), 0.0095, m["black"], (0.45, 1.3, 0.6), sub=2)
        ring(0.0195, 0.0036, tuple(Vector(stalk[-1]) + Vector((0, 0, 0.006))), m["bronze"], sides=22)
        tag(was, alive.bend(stalk, (s * 0.014, 0.003, 0.014), 0, 1.4, 0.8, s * 1.2, 4))
        for i in range(2):
            was = mark()
            sweep([(s * 0.012, 0.07, -0.155), (s * (0.06 + i * 0.03), 0.17 + i * 0.03, -0.23), (s * (0.11 + i * 0.03), 0.2 + i * 0.012, -0.1 + i * 0.05), (s * (0.13 + i * 0.03), 0.165, 0.02 + i * 0.05)], [0.0046, 0.0034, 0.0022, 0.0004], tip, 26, 6)
            tag(was, alive.bend([(s * 0.012, 0.07, -0.155), (s * (0.06 + i * 0.03), 0.17 + i * 0.03, -0.23), (s * (0.11 + i * 0.03), 0.2 + i * 0.012, -0.1 + i * 0.05), (s * (0.13 + i * 0.03), 0.165, 0.02 + i * 0.05)], (s * 0.02, 0.035, 0.012), 0, 1.3, 2.6, i + s))
        for i in range(4):
            was = mark()
            sweep([(s * 0.018, 0.012 - i * 0.012, -0.165), (s * 0.034, -0.004 - i * 0.013, -0.2), (s * 0.012, -0.022 - i * 0.008, -0.222)], [0.0066, 0.005, 0.0008], tip, 9, 7)
            tag(was, alive.bend([(s * 0.018, 0.012 - i * 0.012, -0.165), (s * 0.034, -0.004 - i * 0.013, -0.2), (s * 0.012, -0.022 - i * 0.008, -0.222)], (s * 0.008, 0.004, 0.006), 0, 1.2, 0.5, i * 1.5 + s, 9))
        # Kaki mencengkeram pompa.
        for i in range(3):
            z = -0.1 - i * 0.062
            was = mark()
            knee = (s * (0.115 - i * 0.012), 0.0 + 0.012 * i, z - 0.07)
            sweep([(s * 0.05, 0.0, z + 0.03), knee, (s * 0.082, -0.07, z - 0.12), (s * 0.03, -0.09 - 0.008 * i, z - 0.155)], [0.016, 0.0145, 0.01, 0.0012], skin, 22, 10, fn=lambda a, t: 1 - 0.25 * abs(math.sin(t * math.pi * 3)) ** 12)
            spike(knee, (s * 0.142, 0.026 + 0.012 * i, z - 0.06), 0.0075, tip, 6)
            tag(was, alive.fringe([(s * 0.03, -0.09, z - 0.155), (s * 0.05, 0.0, z + 0.03)], 0.1, (0, 0.013, 0.006), 0.012, 0, i * 1.6 + s))
    # Tabung badai: kaca air dengan cincin karang.
    cyl(0.0265, 0.44, (0, 0.03, -0.38), m["water"], sides=24)
    for i in range(6):
        z = -0.2 - i * 0.072
        lathe([(0, 0.026), (0, 0.034), (0.006, 0.04), (0.018, 0.04), (0.024, 0.034), (0.024, 0.026)], m["bronze"], (0, 0.03, z), sides=30, fn=lambda a, d: 1 + 0.06 * math.cos(a * 8))
    was = mark()
    for q in range(3):
        sweep([(math.cos(k * 0.5 + q * 2.1) * 0.0315, 0.03 + math.sin(k * 0.5 + q * 2.1) * 0.0315, -0.19 - k * 0.0135) for k in range(31)], [0.005, 0.005], m["coral"], 0, 7)
    tag(was, alive.spin((0, 0.03, 0), (0, 0, 1), 1.3))
    lathe([(0, 0), (0, 0.025), (0.01, 0.031), (0.09, 0.034), (0.17, 0.031), (0.18, 0.025), (0.18, 0)], m["drift"], (0, -0.045, -0.29), sides=22, fn=lambda a, d: 1 + 0.05 * math.cos(a * 9))
    # Bola badai di antara dua capit yang tidak sama besar.
    was = mark()
    ball((0, 0.03, -0.69), 0.043, m["water"])
    tag(was, alive.swell((0, 0.03, -0.69), 0.004, 0, 7))
    was = mark()
    ring(0.054, 0.0032, (0, 0.03, -0.69), m["ice"], sides=36, rot=(0.5, 0.4, 0))
    tag(was, alive.spin((0, 0.03, -0.69), (0.2, 1, 0.1), 2.6))
    was = mark()
    ring(0.062, 0.0026, (0, 0.03, -0.69), m["ice"], sides=36, rot=(-0.9, 0.3, 0))
    tag(was, alive.spin((0, 0.03, -0.69), (1, -0.3, 0.2), 2.0))
    pincer(1, 1.12, m, skin, tip)
    pincer(-1, 0.82, m, skin, tip)
    # Gagang tulang dengan lilitan tali.
    plate(soft([(0.12, -0.03), (0.168, -0.07), (0.176, -0.172), (0.258, -0.18), (0.246, -0.08), (0.262, -0.02)], 2), 0.043, m["bone"], 0.013, seg=3)
    for i in range(6):
        box((0.0465, 0.006, 0.076), (0, -0.075 - i * 0.0155, 0.206 + i * 0.0022), m["rope"], 0.0026, (-0.08, 0, 0))
    guard(0.055, -0.03, 0.125, 0.075, tip)
    spike((0, -0.035, 0.12), (0, -0.088, 0.106), 0.0088, m["steel"], 8, bend=(0, 0, -0.008))
    barnacles([((0.055, 0.09, 0.05), (0.8, 0.7, 0)), ((-0.06, 0.08, 0.07), (-0.9, 0.5, 0)), ((0.045, 0.02, 0.2), (1, 0, 0)), ((-0.045, 0.03, 0.24), (-1, 0.1, 0)), ((0.04, 0.05, 0.27), (0.9, 0.4, 0))], m, rng)


# --- Tombak Leviathan: dua ular laut melilit harpun ----------------------------------

def rifle():
    m = palette()
    one = Mat("1c8f9c", 0.22, TINTED, paint=biolume("e8f0c0", "0e5f86", "Y", 0.0, 0.7, "6dffe6", 0.03, 0.17, 0.15, 50))
    two = Mat("7a3fb0", 0.22, TINTED, paint=biolume("f3c9e0", "4a2390", "Y", 0.0, 0.7, "ff8af0", 0.03, 0.17, 0.15, 50))
    sc1 = Mat("23b3b8", 0.16, PEARL, paint=lambda p, n, c: c * (0.62 + 0.55 * (0.5 + 0.5 * noise.noise(p * 34))))
    sc2 = Mat("9a52d8", 0.16, PEARL, paint=lambda p, n, c: c * (0.62 + 0.55 * (0.5 + 0.5 * noise.noise(p * 34))))
    f1 = Mat("49e0d0", 0.22, paint=shade("0f5c86", "7dffe4", "Y", 0.2, 0.9, 0.2, 30))
    f2 = Mat("e06ad8", 0.22, paint=shade("4b1f8c", "ff9ee6", "Y", 0.2, 0.9, 0.2, 30))

    def body(phase, flip):
        pts = [(0, 0.02 + flip * 0.085, -0.61), (0, 0.02 + flip * 0.062, -0.55)]
        for i in range(11):
            t = i / 10
            a = math.pi / 2 * flip + t * math.tau * 1.5
            r = 0.05 - 0.004 * math.sin(t * math.pi)
            pts.append((math.cos(a) * r, 0.02 + math.sin(a) * r, -0.49 + t * 0.56))
        return pts
    # Lilitan depan, lalu simpul terbuka di belakang sebagai popor.
    a = body(0, 1) + [(0.012, -0.042, 0.16), (0.016, -0.02, 0.255), (0.017, 0.045, 0.36), (0.014, 0.062, 0.47), (0.012, 0.03, 0.56), (0.01, -0.05, 0.602), (0.008, -0.12, 0.585), (0.004, -0.15, 0.53)]
    b = body(0, -1) + [(-0.012, 0.078, 0.15), (-0.016, 0.062, 0.25), (-0.017, 0.0, 0.35), (-0.014, -0.066, 0.44), (-0.012, -0.095, 0.53), (-0.01, -0.06, 0.6), (-0.006, 0.01, 0.618), (0, 0.06, 0.6)]
    fat = [0.03, 0.031, 0.031, 0.031, 0.031, 0.031, 0.031, 0.03, 0.028, 0.025, 0.02, 0.013, 0.004]
    def swim(pts, side):
        """Badan bergelombang di lilitan, ekornya mengibas lebar."""
        wave = alive.slither(pts, lambda p: np.stack([p[:, 0], p[:, 1] - 0.02, p[:, 2] * 0], 1) / np.maximum(np.hypot(p[:, 0], p[:, 1] - 0.02), 0.02)[:, None] * 0.0075, 16, side)
        return wave, alive.bend(pts, (0.034 * side, 0.012, 0), 0.6, 1.5, 2.5, side)
    for pts, skin, sc, mat, turn in ((a, one, sc1, f1, 0.0), (b, two, sc2, f2, 0.0)):
        was = mark()
        sweep(pts, fat, skin, 150, 16)
        scales_on(pts, fat, sc, 0.0165, 8, 0.0032, steps=170)
        # Sirip punggung dan ekor bercabang.
        for at, way, side, over, t in along(pts, 44):
            if 0.07 < t < 0.95:
                out = Vector((at.x, at.y - 0.02, 0)).normalized() if at.z < 0.08 else (over if over.y > 0 else -over)
                r = _lerp_list(fat, t)
                long = 0.026 + 0.012 * math.sin(t * 40)
                spike(at + out * r * 0.8, at + out * (r + long) + way * long * 1.1, 0.0072, mat, 6, bend=tuple(out * 0.004))
        end, way = Vector(pts[-1]), (Vector(pts[-1]) - Vector(pts[-2])).normalized()
        up = Vector((1, 0, 0)).cross(way).normalized()
        ribs = [[end - way * 0.008, end + way * 0.03 + up * q * 0.026, end + way * (0.06 + 0.02 * abs(q)) + up * q * 0.05] for q in (-1.3, -0.65, 0, 0.65, 1.3)]
        fan(ribs, mat, 0.004, 0.3, 4)
        for r in ribs:
            sweep(r, [0.0052, 0.004, 0.0005], m["bone"], 8, 6)
        tag(was, *swim(pts, 1 if pts is a else -1))
    was = mark()
    serpent_head((0, 0.108, -0.655), 0.56, one, Mat("ff5a7a", 0.3), m["bone"], Mat("ffe14a", 0.1, TINTED, 1.0), f1, m["bone"], (0.16, 0, 0), 5200, m["ice"])
    tag(was, alive.drift((0.008, 0.003, 0), 0.6, 4))
    was = mark()
    serpent_head((0, -0.066, -0.645), 0.52, two, Mat("ff5a7a", 0.3), m["bone"], Mat("ffe14a", 0.1, TINTED, 1.0), f2, m["bone"], (-0.12, 0, math.pi), 4800, Mat("ff8af0", 0.1, TINTED, 1.0))
    tag(was, alive.drift((0.008, -0.003, 0), 2.7, 4))
    # Harpun raksasa dari kristal laut dalam.
    cyl(0.0165, 0.86, (0, 0.02, -0.33), m["water"], sides=16)
    edge = Mat("f2fdff", 0.08, CLEAN)
    st = [(-0.66, 0.036, 0.024, 0.02, 0.022), (-0.72, 0.05, 0.03, 0.02, 0.022), (-0.77, 0.072, 0.036, 0.02, 0.02), (-0.8, 0.05, 0.034, 0.02, 0.018), (-0.88, 0.041, 0.031, 0.02, 0.013), (-0.95, 0.028, 0.025, 0.02, 0.006), (-0.985, 0.0208, 0.0204, 0.02, 0.0008)]
    plate([(-0.66, 0.036), (-0.725, 0.046), (-0.735, 0.09), (-0.79, 0.058), (-0.83, 0.066), (-0.86, 0.046), (-0.985, 0.02), (-0.86, -0.006), (-0.83, -0.026), (-0.79, -0.018), (-0.735, -0.05), (-0.725, -0.006), (-0.66, 0.004)], 0.02, Mat("9fd8e8", 0.12, CLEAN, wear="ffffff"), 0.0085, seg=2)
    for s in (1, -1):
        sweep([(s * 0.0102, 0.02, -0.69), (s * 0.0108, 0.02, -0.8), (s * 0.0105, 0.02, -0.92)], [0.0062, 0.0056, 0.0004], m["ice"], 12, 7)
    ring(0.03, 0.0075, (0, 0.02, -0.665), m["bronze"], sides=30)
    # Mata ketiga di atas, dijepit rahang tulang.
    was = mark()
    ball((0, 0.14, 0.09), 0.031, m["ice"])
    ball((0, 0.14, 0.117), 0.013, m["black"], (0.34, 1.35, 0.35), sub=2)
    tag(was, alive.hinge((0, 0.14, 0.09), (0.35, 1, 0), 0.4))
    for q in (1, -1):
        for k in (1, -1):
            sweep([(q * 0.014, 0.075, 0.09), (q * 0.036, 0.11, 0.09 + k * 0.012), (q * 0.034, 0.15, 0.09 + k * 0.022), (q * 0.012, 0.178, 0.09 + k * 0.012)], [0.0075, 0.0068, 0.0052, 0.0004], m["bone"], 14, 7)
    ring(0.0325, 0.0045, (0, 0.14, 0.09), m["bronze"], sides=32)
    # Badan tersembunyi, gagang tulang berukir, tiga tetes laut sebagai magasin.
    plate(soft([(-0.09, -0.02), (-0.07, 0.056), (0.09, 0.062), (0.2, 0.05), (0.236, 0.0), (0.19, -0.05), (0.0, -0.045)], 2), 0.036, m["bronze2"], 0.011, seg=3)
    plate(soft([(0.108, -0.03), (0.144, -0.085), (0.15, -0.205), (0.238, -0.212), (0.212, -0.09), (0.226, -0.02)], 2), 0.043, m["bone"], 0.013, seg=3)
    for i in range(7):
        box((0.0465, 0.0055, 0.074), (0, -0.078 - i * 0.0162, 0.1735 + i * 0.0036), m["hide"], 0.0025, (-0.14, 0, 0))
    ball((0, -0.218, 0.198), 0.023, m["pearl"], (0.95, 0.7, 1.7))
    for i in range(3):
        c = Vector((0, -0.09 - i * 0.052, -0.045 - i * 0.02))
        was = mark()
        ball(c, 0.0265 - i * 0.004, m["water"], (0.9, 1.05, 1))
        tag(was, alive.swell(c, 0.003, -i * 1.2, 5))
        for q in (1, -1):
            sweep([c + Vector((q * 0.01, 0.034, 0.004)), c + Vector((q * 0.029, 0.01, 0.006)), c + Vector((q * 0.024, -0.022, 0.0))], [0.0062, 0.0055, 0.0005], m["bone"], 11, 7)
    guard(0.005, -0.04, 0.125, 0.062, m["bronze"])
    spike((0, -0.036, 0.072), (0, -0.09, 0.056), 0.0088, m["steel"], 8, bend=(0, 0, -0.008))
    lathe([(0, 0), (0, 0.02), (0.01, 0.025), (0.07, 0.027), (0.13, 0.025), (0.14, 0.02), (0.14, 0)], m["hide"], (0, -0.055, -0.29), sides=20)
    for i in range(6):
        ring(0.0268, 0.0034, (0, -0.055, -0.308 - i * 0.021), m["bronze"], sides=20, tube=6)


# --- Pusaran Kraken: tentakel jadi laras, pusaran air di tengahnya -----------------------

def minigun():
    m = palette()
    rng = random.Random(2)
    skin = Mat("7c2f8f", 0.18, TINTED, paint=biolume("ffab86", "7a3fe0", "Y", 0.1, 0.8, "5dfff0", 0.024, 0.27, 0.25, 26))
    tent = Mat("8f3a9c", 0.2, paint=shade("ffb094", "8a46e6", "Y", 0.1, 0.8, 0.25, 36))
    # Mantel raksasa yang menengadah, dengan alis, urat, dan sirip samping.
    was = mark()
    # Mantel bernapas di belakang mata; kepala depan dan pegangan tetap diam.
    breath = alive.swell((0, 0.09, 0.2), 0.009, 0, 3, lambda p: alive.smooth(p[:, 2], 0.14, 0.28) * alive.smooth(p[:, 1], -0.03, 0.08))
    parts = [ball((0, 0.0, 0.1), 0.11, skin, (1.0, 0.95, 1.1)), ball((0, 0.05, 0.235), 0.108, skin, (0.95, 0.98, 1.05)), ball((0, 0.115, 0.325), 0.09, skin, (0.9, 1.0, 1.0)), sweep([(0, 0.13, 0.34), (0, 0.205, 0.39), (0, 0.262, 0.4), (0, 0.3, 0.37)], [0.075, 0.048, 0.024, 0.003], skin, 16, 14)]
    for i in range(7):
        a = math.pi * (0.04 + 0.92 * i / 6)
        c, s = math.cos(a), math.sin(a)
        parts.append(sweep([(c * 0.104, s * 0.1, 0.02), (c * 0.106, 0.03 + s * 0.112, 0.17), (c * 0.086, 0.1 + s * 0.09, 0.3), (c * 0.03, 0.2 + s * 0.03, 0.385)], [0.004, 0.0085, 0.0075, 0.003], skin, 18, 8))
    for s in (1, -1):
        parts += [ball((s * 0.09, 0.02, 0.085), 0.062, skin, (0.75, 1, 1)), sweep([(s * 0.075, 0.075, 0.165), (s * 0.135, 0.097, 0.09), (s * 0.115, 0.07, 0.0)], [0.012, 0.0225, 0.009], skin, 12, 9), sweep([(s * 0.08, -0.05, 0.15), (s * 0.132, -0.052, 0.085), (s * 0.108, -0.035, 0.012)], [0.009, 0.0145, 0.006], skin, 12, 9)]
    fuse(parts, 0.0054, 3, skin, 13000, lambda p, n: noise.noise(p * 85) * 0.0018 + max(0, noise.noise(p * 40) - 0.2) * 0.008)
    tag(was, breath)
    # Mata raksasa dengan pupil celah dan bulu mata taring.
    iris = Mat("ffd23c", 0.1, TINTED, 1.0)
    for s in (1, -1):
        ball((s * 0.128, 0.018, 0.084), 0.052, iris, (0.56, 1, 1))
        was = mark()
        ball((s * 0.1535, 0.018, 0.08), 0.034, m["black"], (0.24, 1.2, 0.3))
        tag(was, alive.drift((0, 0.004, 0.012), 0, 2))
        ring(0.0475, 0.0062, (s * 0.137, 0.018, 0.084), Mat("ff5a22", 0.1, TINTED, 1.0), "x", 36)
        ring(0.0545, 0.0088, (s * 0.128, 0.018, 0.084), tent, "x", 36)
        for i in range(11):
            a = math.tau * i / 11
            u, v = math.cos(a), math.sin(a)
            spike((s * 0.132, 0.018 + u * 0.057, 0.084 + v * 0.057), (s * 0.158, 0.018 + u * 0.086, 0.084 + v * 0.086), 0.0072, m["bone"], 7)
        # Sirip mantel lebar.
        was = mark()
        ribs = []
        for i in range(7):
            t = i / 6
            root = Vector((s * 0.078, 0.075 + 0.09 * t, 0.205 + 0.13 * t))
            d = Vector((s * 0.55, math.cos(0.1 + t * 1.2), math.sin(0.1 + t * 1.2) - 0.3)).normalized()
            long = 0.13 * (0.62 + 0.5 * math.sin(t * math.pi))
            ribs.append([root, root + d * long * 0.55 + Vector((s * 0.014, 0, 0)), root + d * long])
        fan(ribs, Mat("ff8a8a", 0.24, paint=shade("8a46e6", "ff9fb0", "y", 0.08, 0.26, 0.15)), 0.0036, 0.24, 6)
        for q in ribs:
            sweep(q, [0.0068, 0.0046, 0.0005], tent, 11, 7)
        tag(was, alive.fringe([(s * 0.078, 0.075, 0.205), (s * 0.078, 0.165, 0.335)], 0.13, (s * 0.03, -0.022, 0.012), 0.004, 2.6, s * 0.3), breath)
    # Enam tentakel laras memilin rapat lalu mekar di mulutnya.
    for i in range(6):
        pts = []
        for k in range(15):
            t = k / 14
            a = math.tau * i / 6 + t * 2.7
            r = 0.078 + 0.012 * math.sin(t * 5) + 0.16 * max(0, t - 0.76) ** 1.15 * 2.1
            pts.append((math.cos(a) * r, math.sin(a) * r, 0.02 - t * 0.86 + 0.34 * max(0, t - 0.84)))
        rr = [0.031, 0.03, 0.028, 0.025, 0.021, 0.015, 0.004]
        was = mark()
        sweep(pts, rr, tent, 72, 14, fn=lambda a, t: 1 + 0.045 * math.sin(t * 110))
        inward = [(p[0] * 0.6, p[1] * 0.6) for p in pts]
        if not kit.LOW:
            for at, way, side, over, t in along(pts, 24):
                if t < 0.3:
                    continue
                r = _lerp_list(rr, t)
                d = -Vector((at.x, at.y, 0)).normalized()
                w = way.cross(d).normalized()
                for q in (1, -1):
                    e = (d * 0.75 * (1 if t > 0.7 else -0.2) + w * q * 0.8).normalized()
                    ring(r * 0.3, r * 0.12, tuple(at + e * r * 0.95), m["sucker"], sides=8, tube=4, rot=tuple(e.to_track_quat("Z", "Y").to_euler()))
                    ball(at + e * r * 0.92, r * 0.2, m["ice"], sub=1, small=True)
        tag(was, alive.bend(pts, (0.026 * math.cos(math.tau * i / 6 + 3.6), 0.026 * math.sin(math.tau * i / 6 + 3.6), 0.012), 0.25, 1.7, 4.0, i * 2.1))
    # Pusaran air: corong dan pita spiral yang makin lebar.
    was = mark()
    lathe([(0.75 * i / 40, 0.022 + 0.05 * (i / 40) ** 3) for i in range(41)] + [(0.72, 0.045), (0.6, 0.015), (0.6, 0)], m["water"], (0, 0, -0.04), sides=26, fn=lambda a, d: 1 + 0.16 * math.sin(a * 3 + d * 30))
    for q in range(4):
        pts = [(math.cos(q * math.tau / 4 + t * 9.5) * (0.036 + 0.085 * t ** 2.4), math.sin(q * math.tau / 4 + t * 9.5) * (0.036 + 0.085 * t ** 2.4), -0.1 - t * 0.74) for t in [k / 30 for k in range(31)]]
        sweep(pts, [0.0006, 0.0062, 0.0072, 0.0072, 0.0008], m["ice"] if q % 2 else m["water"], 0, 6)
    tag(was, alive.spin((0, 0, 0), (0, 0, 1), 5.0))
    # Roda kemudi kapal karam yang tersangkut di laras.
    was = mark()
    ring(0.121, 0.0095, (0, 0, -0.37), m["drift"], sides=48, tube=8)
    ring(0.121, 0.004, (0, 0, -0.357), m["bronze"], sides=48, tube=6)
    for i in range(8):
        a = math.tau * i / 8 + 0.2
        d = Vector((math.cos(a), math.sin(a), 0))
        c = Vector((0, 0, -0.37))
        lathe([(0, 0), (0, 0.0062), (0.012, 0.0092), (0.026, 0.006), (0.04, 0.0095), (0.052, 0.0075), (0.056, 0)], m["drift"], tuple(c + d * 0.122), sides=12, rot=tuple((-d).to_track_quat("Z", "Y").to_euler()))
        cyl(0.0125, 0.008, tuple(c + d * 0.121 + Vector((0, 0, 0.007))), m["bronze"], sides=14)
    tag(was, alive.spin((0, 0, -0.37), (0, 0, 1), -0.7))
    # Pegangan: tentakel melengkung di atas tulang.
    for s in (1, -1):
        sweep([(s * 0.03, 0.085, -0.13), (s * 0.03, 0.15, -0.15), (0, 0.19, -0.11), (0, 0.194, -0.01), (0, 0.19, 0.08), (-s * 0.03, 0.15, 0.125), (-s * 0.03, 0.09, 0.12)], [0.014, 0.0125, 0.0105, 0.0105, 0.0105, 0.0125, 0.015], tent, 46, 11)
    for i in range(8):
        ring(0.0185, 0.0032, (0, 0.192, 0.055 - i * 0.02), m["rope"], sides=18, tube=6)
    # Gagang belakang.
    plate(soft([(0.23, -0.06), (0.262, -0.14), (0.278, -0.232), (0.372, -0.218), (0.342, -0.12), (0.34, -0.03)], 2), 0.046, m["bone"], 0.014, seg=3)
    for i in range(7):
        box((0.0495, 0.006, 0.08), (0, -0.098 - i * 0.017, 0.298 + i * 0.0042), m["rope"], 0.0028, (-0.2, 0, 0))
    ball((0, -0.228, 0.325), 0.022, m["bronze"], (1.05, 0.7, 2.1))
    guard(0.165, -0.08, 0.12, 0.078, m["bronze"])
    spike((0, -0.08, 0.225), (0, -0.142, 0.206), 0.0095, m["steel"], 8, bend=(0, 0, -0.008))
    # Jangkar karam bergantung pada rantai, dililit tentakel kecil.
    rust = Mat("a8743c", 0.4, METAL, wear="d8a868")
    x = -0.165
    was = mark()
    with moved((0, -0.035, -0.17), (0, 0, 0), 1.0):
        sweep([(x, -0.02, 0.1), (x, -0.12, 0.1), (x, -0.215, 0.1)], [0.0105, 0.0115, 0.0145], rust, 8, 10)
        ring(0.0165, 0.005, (x, -0.006, 0.1), rust, "x", 20)
        cyl(0.0085, 0.1, (x, -0.045, 0.1), rust, "z", 12)
        sweep([(x, -0.135, 0.0), (x, -0.19, 0.03), (x, -0.215, 0.1), (x, -0.19, 0.17), (x, -0.135, 0.2)], [0.005, 0.0115, 0.0145, 0.0115, 0.005], rust, 22, 10)
        for k in (1, -1):
            plate([(0.1 + k * 0.1, -0.106), (0.1 + k * 0.116, -0.158), (0.1 + k * 0.07, -0.142)], 0.03, rust, 0.004, x)
        chain((x, 0.012, 0.1), (-0.085, 0.09, 0.1), 5, rust)
        coil = [(x + math.cos(k * 0.75) * 0.02, -0.19 + k * 0.0075, 0.1 + math.sin(k * 0.75) * 0.02) for k in range(20)]
        sweep(coil + [(x + 0.03, -0.02, 0.09), (-0.1, -0.03, 0.09)], [0.0015, 0.0065, 0.0085, 0.0105, 0.014], tent, 80, 9)
    tag(was, alive.hinge((-0.1, 0.055, -0.07), (0.25, 0, 1), 0.13))
    # Tentakel lepas menjuntai di bawah.
    for i, (z, sx) in enumerate(((0.07, 1), (0.0, -1), (-0.06, 1), (0.13, 1))):
        pts = [(sx * 0.05, -0.07, z), (sx * 0.085, -0.135, z - 0.04), (sx * 0.06, -0.19, z - 0.1), (sx * 0.085, -0.2, z - 0.17), (sx * 0.105, -0.165, z - 0.19), (sx * 0.09, -0.15, z - 0.165)]
        rr = [0.021, 0.018, 0.0135, 0.009, 0.005, 0.0015]
        was = mark()
        sweep(pts, rr, tent, 34, 11)
        suckers(pts, rr, 13, m["sucker"], m["ice"], turn=-math.pi / 2)
        tag(was, alive.bend(pts, (sx * 0.026, 0.022, 0.018), 0.05, 1.4, 3.2, i * 1.7))
    was = mark()
    barnacles([((0.05, 0.13, 0.2), (0.4, 1, 0)), ((0.07, 0.12, 0.22), (0.7, 0.8, 0)), ((-0.06, 0.125, 0.21), (-0.6, 0.8, 0)), ((-0.04, 0.14, 0.24), (-0.4, 1, 0))], m, rng)
    tag(was, breath)


# --- Belati Hiu: tulang punggung hiu purba -------------------------------------------------

def tooth(z, y, w, h, side, mat, thick, x=0.0, rake=0.35):
    """Gigi megalodon segitiga; akarnya di (z, y), ujungnya ke arah `side`."""
    plate([(z + w * 0.5, y), (z + w * 0.2 - rake * h * 0.5, y + side * h * 0.52), (z - rake * h, y + side * h), (z - w * 0.3 - rake * h * 0.42, y + side * h * 0.46), (z - w * 0.5, y)], thick, mat, thick * 0.42, x, 2)


def knife():
    m = palette()
    bone = Mat("e9e0c8", 0.34, wear="fffaf0", paint=shade("b9a98a", "f4ecd8", "Y", 0.1, 0.8, 0.25, 50))
    fang = Mat("eef6f8", 0.1, PEARL, wear="ffffff")
    curve = lambda t: (0, 0.01 - 0.022 * math.sin(t * math.pi) + 0.075 * t ** 2.2, -0.03 - t * 0.4)
    spine = [curve(i / 12) for i in range(13)]
    # Inti air menembus ruas-ruas tulang.
    was = mark()
    swim = alive.bend(spine + [(0, 0.09, -0.44), (0, 0.13, -0.51)], (0.02, 0, 0), 0.05, 1.5, 3.4, 0, 6)
    sweep(spine, [0.0105, 0.0095, 0.006], m["water"], 40, 9)
    for at, way, side, over, t in along(spine, 13):
        k = 1 - 0.5 * t
        e = tuple((-way).to_track_quat("Z", "Y").to_euler())
        lathe([(-0.0115 * k, 0), (-0.0115 * k, 0.019 * k), (-0.0085 * k, 0.0205 * k), (0, 0.0145 * k), (0.0085 * k, 0.0205 * k), (0.0115 * k, 0.019 * k), (0.0115 * k, 0)], bone, tuple(at), sides=18, rot=e)
        for q in (1, -1):
            spike(at + side * q * 0.012 * k, at + side * q * 0.034 * k + way * -0.012, 0.0055 * k, bone, 6)
    # Dua baris gigi raksasa di bawah, sebaris di atas.
    for row, x in ((0, 0.0), (1, 0.0085), (2, -0.0085)):
        for i in range(8 if row == 0 else 7):
            t = (i + 0.6 + 0.5 * (row > 0)) / 8.2
            p = curve(t)
            grow = 0.65 + 0.5 * math.sin(min(1, t * 1.25) * math.pi)
            tooth(p[2], p[1] - 0.01, 0.054 * grow, (0.084 if row == 0 else 0.046) * grow, -1, fang if row == 0 else bone, 0.0088 if row == 0 else 0.0062, x)
    for i in range(9):
        t = (i + 0.4) / 9.4
        p = curve(t)
        tooth(p[2], p[1] + 0.01, 0.038 - 0.01 * t, 0.054 - 0.018 * t, 1, fang, 0.0082, 0, -0.55)
    # Ujung: sirip ekor hiu yang tajam.
    st = [(-0.405, 0.088, 0.06, 0.03, 0.013), (-0.43, 0.1, 0.066, 0.02, 0.012), (-0.455, 0.114, 0.08, 0.03, 0.009), (-0.48, 0.128, 0.104, 0.066, 0.006), (-0.51, 0.145, 0.138, 0.125, 0.0008)]
    blade(st, Mat("9fd0dc", 0.12, CLEAN), Mat("f4ffff", 0.08, CLEAN))
    for s in (1, -1):
        sweep([(s * 0.0066, 0.066, -0.41), (s * 0.0058, 0.082, -0.45), (s * 0.003, 0.118, -0.487)], [0.003, 0.0034, 0.0004], m["ice"], 12, 6)
    tag(was, swim)
    # Pelindung: rahang hiu menganga dengan dua lapis gigi.
    jaw = Mat("d9c9a8", 0.4, wear="f6ecd4")
    n = 34
    oval = lambda a, k=1.0: Vector((math.cos(a) * 0.052 * k, 0.002 + math.sin(a) * 0.088 * k, -0.016 - 0.03 * abs(math.sin(a)) ** 1.5))
    was = mark()
    sweep([oval(math.tau * i / n) for i in range(n + 1)], [0.0125, 0.0125], jaw, 0, 9, (0.85, 1.25), fn=lambda a, t: 1 + 0.07 * math.sin(t * 160))
    for i in range(26):
        a = math.tau * (i + 0.5) / 26
        d = Vector((math.cos(a), math.sin(a), 0))
        p = oval(a)
        spike(p + Vector((0, 0, -0.006)), p - d * 0.017 + Vector((0, 0, -0.034)), 0.0068, fang, 5)
        if i % 2 == 0:
            spike(p + d * 0.006, p + d * 0.028 + Vector((0, 0, 0.012)), 0.0068, jaw, 6)
    tag(was, alive.hinge((0, 0.002, -0.004), (1, 0, 0), lambda p: 0.11 * np.tanh((p[:, 1] - 0.002) / 0.03)))
    # Gagang kulit hiu dililit tentakel, pangkalnya sirip ekor.
    lathe([(0, 0), (0, 0.021), (0.02, 0.0245), (0.09, 0.0275), (0.16, 0.024), (0.21, 0.0235), (0.21, 0)], Mat("2c4a63", 0.36), (0, 0, 0.232), sides=26, fn=lambda a, d: 1 + 0.025 * math.sin(a * 13) * math.sin(d * 420))
    for q in (0, math.pi):
        sweep([(math.cos(k * 0.42 + q) * 0.0275, math.sin(k * 0.42 + q) * 0.0275, 0.035 + k * 0.0043) for k in range(44)], [0.0036, 0.0036], m["bronze"] if q else m["rope"], 0, 7)
    ring(0.0255, 0.0068, (0, 0, 0.232), m["bronze"], sides=28)
    was = mark()
    plate(soft([(0.232, 0.014), (0.262, 0.03), (0.3, 0.088), (0.334, 0.112), (0.308, 0.04), (0.296, 0.0), (0.306, -0.03), (0.318, -0.074), (0.286, -0.055), (0.258, -0.022), (0.232, -0.014)], 1, 0.15), 0.014, Mat("4d7d99", 0.24, paint=shade("dff1f4", "35627f", "y", -0.08, 0.05, 0.12)), 0.0058, seg=3)
    tag(was, alive.hinge((0, 0, 0.24), (0, 1, 0), 0.24, 0, 0.12))
    ball((0, 0.002, 0.262), 0.0145, m["ice"], (1.05, 1, 1))


BUILD = {"pistol": pistol, "shotgun": shotgun, "rifle": rifle, "minigun": minigun, "knife": knife}
