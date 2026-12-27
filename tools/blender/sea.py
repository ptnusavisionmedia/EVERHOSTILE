"""Senjata Laut: makhluk palung yang menjadi senjata. Tiap tahap satu makhluk dan satu warna sendiri."""
import kit
from beasts import *
from kit import _lerp_list, core


def _rgb(c):
    return np.array([int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def bands(one, two, where, freq, sharp=5.0, wobble=1.2, size=26):
    """Belang bertepi tegas. `where(p)` memberi letak di sepanjang belang."""
    a, b = _rgb(one), _rgb(two)

    def paint(p, n, rgb):
        t = 0.5 + 0.5 * math.tanh(sharp * math.sin(where(p) * freq + noise.noise(p * size) * wobble))
        return a + (b - a) * t
    return paint


def palette():
    return dict(
        gold=Mat("f0b63e", 0.22, CLEAN, wear="fff0a8"),
        bronze=Mat("c8823e", 0.3, METAL, wear="f6c27a"),
        steel=Mat("bfe0ee", 0.16, CLEAN, wear="ffffff"),
        bone=Mat("fff0cf", 0.4, wear="fffaf0"),
        pearl=Mat("f4eefc", 0.1, PEARL),
        coral=Mat("ff5a4a", 0.45, paint=shade("d62a55", "ff9a5c", "Y", 0.1, 0.9, 0.3, 40)),
        tip=Mat("ffd3a0", 0.4),
        wood=Mat("8a5a3c", 0.6, wear="c99464", paint=lambda p, n, c: c * (0.74 + 0.36 * (0.5 + 0.5 * math.sin(p.x * 60 + p.y * 320 + 5 * noise.noise(p * 24))))),
        rope=Mat("d9b878", 0.85, wear="f2dcae"),
        hide=Mat("5a3a2c", 0.7, wear="8a604a"),
        black=Mat("0a0a18", 0.9),
        water=Mat("35d8ff", 0.1, TINTED, 1.0),
        ice=Mat("c8fbff", 0.1, TINTED, 1.0),
        sun=Mat("ffd23c", 0.1, TINTED, 1.0),
        ruby=Mat("ff4a6a", 0.1, TINTED, 1.0),
    )


FRONT = lambda d: tuple((-Vector(d)).to_track_quat("Z", "Y").to_euler())      # bubut yang maju ke arah d


def coral_tree(at, way, length, r, depth, rng, m):
    """Karang bercabang dengan ujung terang."""
    at, way = Vector(at), Vector(way).normalized()
    side = way.cross(Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))).normalized()
    tip = at + way * length + side * length * 0.12
    sweep([at, at.lerp(tip, 0.5) + side * length * 0.1, tip], [r, r * 0.84, r * 0.72], m["coral"], 8, 9, fn=lambda a, t: 1.0 + 0.10 * math.sin(a * 3 + t * 21))
    if depth == 0:
        ball(tip, r * 1.0, m["tip"], sub=2)
        return
    ball(tip, r * 0.8, m["coral"], sub=2)
    for q in (1, -1, 0)[:3 if depth > 1 else 2]:
        turn = (way + side * q * rng.uniform(0.6, 0.95) + Vector((rng.uniform(-0.3, 0.3), 0.15, rng.uniform(-0.2, 0.2)))).normalized()
        coral_tree(tip - way * r * 0.3, turn, length * rng.uniform(0.6, 0.82), r * 0.74, depth - 1, rng, m)


def barnacles(spots, m, rng):
    for at, n in spots:
        r = rng.uniform(0.0065, 0.010)
        lathe([(0, 0), (0, r), (r, r * 0.62), (r * 1.05, r * 0.42), (r * 0.5, r * 0.3), (r * 0.5, 0)], m["bone"], at, sides=9, rot=FRONT(n), fn=lambda a, t: 1 + 0.12 * math.cos(a * 4.5))


def big_eye(at, look, r, iris, lid, m, slit=0.32):
    """Mata makhluk: bola menyala, celah pupil, kilau, dan kelopak tebal."""
    at, look = Vector(at), Vector(look).normalized()
    q = look.to_track_quat("Z", "Y")
    e = tuple(q.to_euler())
    ball(at, r, iris)
    ball(at + look * r * 0.72, r * 0.52, m["black"], (1.38, slit, 0.62), e, sub=2)
    ball(at + look * r * 0.93 + q @ Vector((r * 0.36, r * 0.30, 0)), r * 0.15, m["ice"], sub=2, small=True)
    ring(r * 1.02, r * 0.24, tuple(at + look * r * 0.1), lid, sides=30, tube=9, rot=e)


def web(ribs, skin, rib, thick=0.003, r=0.005, dip=0.26):
    """Sirip: selaput bergelombang di antara duri panjang yang runcing."""
    fan(ribs, skin, thick, dip, 5)
    for q in ribs:
        end = Vector(q[-1]) + (Vector(q[-1]) - Vector(q[-2])).normalized() * r * 3.2
        sweep([*q[:-1], q[-1], end], [r, r * 0.85, r * 0.6, 0.0004], rib, 9, 6)


def valve(at, tilt, radius, up, mat, ribs=9, spread=1.25, dome=0.42):
    """Satu belahan kima: berusuk, bertepi gelombang, membuka ke depan."""
    turn = Euler((tilt, 0, 0)).to_matrix()
    rows = []
    for i in range(9):
        v = 0.06 + 0.94 * i / 8
        row = []
        for k in range(ribs * 4 + 1):
            u = k / (ribs * 4) * 2 - 1
            wave = math.cos(u * ribs * math.pi)
            q = radius * v * (1 + 0.07 * wave * v ** 3) * (1 - 0.10 * u * u)
            h = radius * dome * math.sin(min(1.0, v * 1.05) * math.pi * 0.72) * (1 - 0.55 * u * u) + radius * 0.035 * wave * v
            row.append(tuple(Vector(at) + turn @ Vector((math.sin(u * spread) * q, up * h, -math.cos(u * spread) * q))))
        rows.append(row)
    return sheet(rows, mat, radius * 0.06)


def claw_foot(at, way, r, skin, nail, side):
    """Cakar bersirip yang mencengkeram: tiga jari dan satu ibu jari."""
    at, way = Vector(at), Vector(way).normalized()
    ball(at, r * 1.5, skin, (1, 0.9, 1.2))
    for i in range(3):
        o = at + Vector((0, 0, (i - 1) * r * 1.5))
        mid = o + way * r * 2.4 + Vector((side * r * 0.7, 0, (i - 1) * r * 0.8))
        end = o + way * r * 4.2 + Vector((-side * r * 1.6, 0, (i - 1) * r * 0.8))
        sweep([o, mid, end], [r * 0.85, r * 0.75, r * 0.6], skin, 10, 9)
        spike(end, end + way * r * 1.2 + Vector((-side * r * 2.2, 0, 0)), r * 0.6, nail, 7)


# --- Duri Karang: ikan pemancing palung berduri ikan singa -----------------------------------

def pistol():
    m = palette()
    rng = random.Random(12)
    # Tubuh nila berbintik cahaya, sirip belang jingga: kontras tinggi dari jauh.
    skin = Mat("3a45b8", 0.24, TINTED, paint=biolume("2a1f7c", "4f8cf0", "y", -0.03, 0.15, "6dfff0", 0.026, 0.17, 0.14))
    jaw = Mat("5a3fc0", 0.24, TINTED, paint=biolume("ff8a78", "3a2f9c", "y", -0.05, 0.05, "6dfff0", 0.026, 0.14, 0.12))
    gum = Mat("ff4a78", 0.24, wear="ff9ab0")
    fin = Mat("ff8a3c", 0.24, paint=bands("ff6a34", "fff0c8", lambda p: (p - Vector((0, 0.05, 0.02))).length, 175, 4))
    thorn = Mat("ff5a4a", 0.3, paint=bands("e8304c", "fff0c8", lambda p: (p - Vector((0, 0.05, 0.02))).length, 230, 5))
    # Kepala bulat raksasa; rahang bawah lepas dan menggigit.
    fuse([ball((0, 0.066, 0.036), 0.072, skin, (0.78, 0.94, 1.12)),
          sweep([(0, 0.100, 0.02), (0, 0.128, -0.06), (0, 0.128, -0.13), (0, 0.112, -0.172)], [0.052, 0.043, 0.031, 0.015], skin, 20, 18, (1.22, 0.72)),
          sweep([(0, 0.07, 0.08), (0, 0.075, 0.13), (0, 0.092, 0.175)], [0.052, 0.031, 0.014], skin, 14, 14, (0.7, 1.0)),
          *[sweep([(s * 0.034, 0.118, 0.03), (s * 0.052, 0.137, -0.03), (s * 0.040, 0.138, -0.085)], [0.012, 0.018, 0.007], skin, 10, 9) for s in (1, -1)],
          *[ball((s * 0.045, 0.040, 0.022), 0.030, skin, (0.7, 1.0, 1.2)) for s in (1, -1)]],
         0.0036, 3, skin, 11000, lambda p, n: noise.noise(p * 80) * 0.0014)
    bite = alive.hinge((0, 0.035, 0.025), (1, 0, 0), 0.10, 0.4)
    was = mark()
    rim = [(0.050, 0.022, 0.015), (0.056, 0.006, -0.05), (0.046, 0.000, -0.115), (0.022, 0.006, -0.165)]
    fuse([sweep([(0, 0.020, 0.03), (0, -0.018, -0.03), (0, -0.030, -0.10), (0, -0.010, -0.172)], [0.044, 0.040, 0.032, 0.014], jaw, 20, 16, (1.25, 0.62)),
          *[sweep([(s * x, y, z) for x, y, z in rim], [0.014, 0.013, 0.012, 0.010], jaw, 14, 9) for s in (1, -1)]], 0.0036, 3, jaw, 5000)
    sweep([(0, 0.014, 0.01), (0, 0.002, -0.06), (0, 0.004, -0.12)], [0.034, 0.030, 0.012], gum, 12, 12, (1.2, 0.4))
    # Taring jarum melengkung, panjang di depan.
    for s in (1, -1):
        for i, (at, _, _, _, t) in enumerate(along(rim, 9)):
            at = Vector((s * at.x, at.y + 0.006, at.z))
            long = 0.030 + 0.034 * t * (1.15 if i % 2 else 0.7)
            spike(at, at + Vector((s * 0.006, long, -0.012)), 0.0062, m["bone"], 6, bend=(s * 0.006, 0, -0.007))
    tag(was, bite)
    top = [(0.054, 0.098, 0.0), (0.056, 0.104, -0.06), (0.043, 0.104, -0.12), (0.018, 0.100, -0.168)]
    for s in (1, -1):
        sweep([(s * x, y, z) for x, y, z in top], [0.007, 0.008, 0.008, 0.007], gum, 14, 8)
        for i, (at, _, _, _, t) in enumerate(along(top, 9)):
            at = Vector((s * at.x, at.y - 0.002, at.z))
            long = 0.026 + 0.036 * t * (0.7 if i % 2 else 1.15)
            spike(at, at + Vector((s * 0.005, -long, -0.014)), 0.0062, m["bone"], 6, bend=(s * 0.006, 0, -0.007))
        big_eye((s * 0.056, 0.108, 0.000), (s, 0.18, -0.42), 0.0255, m["sun"], skin, m)
    ball((0, 0.056, -0.005), 0.038, m["ruby"], (1.0, 0.8, 1.0))
    # Laras: pilin karang keluar dari tenggorokan dan mekar menjadi bunga karang.
    cyl(0.0135, 0.29, (0, 0.062, -0.165), m["water"], sides=16)
    for q in range(3):
        sweep([(math.cos(k * 0.42 + q * 2.094) * 0.0185, 0.062 + math.sin(k * 0.42 + q * 2.094) * 0.0185, -0.03 - k * 0.0082) for k in range(33)], [0.0075, 0.0066, 0.0066, 0.0075], m["coral"], 0, 8)
    ring(0.026, 0.0065, (0, 0.062, -0.215), m["gold"], sides=30)
    ring(0.027, 0.0075, (0, 0.062, -0.292), m["gold"], sides=30)
    for i in range(9):
        a = math.tau * i / 9
        d = Vector((math.cos(a), math.sin(a), 0))
        was = mark()
        end = Vector((0, 0.062, -0.348 + 0.012 * (i % 2))) + d * 0.052
        sweep([Vector((0, 0.062, -0.285)) + d * 0.024, Vector((0, 0.062, -0.318)) + d * 0.032, end], [0.0088, 0.0078, 0.0052], m["coral"], 9, 8)
        ball(end, 0.0074, m["tip"] if i % 2 else m["ice"], sub=2)
        tag(was, alive.fringe([(0, 0.062, -0.26), (0, 0.062, -0.285)], 0.07, tuple(d * 0.008), 0.03, 0, a))
    # Pancing bercahaya menjulur di atas moncong.
    rod = [(0, 0.150, -0.045), (0, 0.222, -0.055), (0, 0.262, -0.130), (0, 0.236, -0.205), (0, 0.202, -0.222)]
    was = mark()
    sweep(rod, [0.0085, 0.0058, 0.0046, 0.0040, 0.0036], skin, 0 if kit.LOW else 34, 5 if kit.LOW else 9, fn=lambda a, t: 1 + 0.18 * abs(math.sin(t * 34)))
    lamp = Vector((0, 0.178, -0.226))
    core(ball(lamp, 0.0235, m["ice"]))
    ring(0.0240, 0.0040, tuple(lamp + Vector((0, 0.010, 0))), m["gold"], "y", 24)
    lathe([(0, 0), (0, 0.008), (0.012, 0.017), (0.018, 0.014), (0.018, 0)], m["gold"], tuple(lamp + Vector((0, 0.032, 0))), sides=18, rot=FRONT((0, -1, 0)))
    for i in range(5):
        a = math.tau * i / 5
        o = lamp + Vector((math.cos(a) * 0.012, -0.016, math.sin(a) * 0.012))
        sweep([o, o + Vector((math.cos(a) * 0.010, -0.020, math.sin(a) * 0.010)), o + Vector((math.cos(a) * 0.004, -0.040, math.sin(a) * 0.004))], [0.0034, 0.0028, 0.0006], m["water"], 9, 6)
    tag(was, alive.bend(rod + [(0, 0.150, -0.226)], (0.016, 0.006, 0.010), 0.05, 1.4, 1.2, 0, 3))
    # Layar ikan singa: duri belang panjang di punggung dan sirip dada selebar kipas.
    was = mark()
    ribs = []
    for i in range(9):
        t = i / 8
        root = Vector((0, 0.150 - 0.030 * t ** 2, 0.004 + 0.125 * t))
        d = Vector((0, math.cos(0.05 + t * 1.15), math.sin(0.05 + t * 1.15)))
        long = 0.125 * (0.72 + 0.42 * math.sin(math.pi * (0.15 + t * 0.8))) * (1.0 if i % 2 == 0 else 0.84)
        ribs.append([root - d * 0.012, root + d * long * 0.5, root + d * long])
    web(ribs, fin, thorn, 0.003, 0.0056, 0.42)
    tag(was, alive.fringe([(0, 0.150, 0.0), (0, 0.120, 0.13)], 0.13, (0.020, 0, 0.004), 0.01, 4))
    for s in (1, -1):
        was = mark()
        ribs = []
        for i in range(7):
            a = 1.15 - i * 0.42
            d = Vector((s * 0.62, math.sin(a) * 0.80, math.cos(a) * 0.62 + 0.18)).normalized()
            root = Vector((s * 0.050, 0.048 + math.sin(a) * 0.016, 0.045 + math.cos(a) * 0.012))
            long = 0.118 * (1.0 if i % 2 == 0 else 0.86) * (1 - 0.05 * i)
            ribs.append([root, root + d * long * 0.5 + Vector((s * 0.006, 0, 0)), root + d * long])
        web(ribs, fin, thorn, 0.0028, 0.0050, 0.40)
        tag(was, alive.hinge((s * 0.05, 0.048, 0.045), (0, s, 0.3), 0.17, s * 0.4, 0.09))
    was = mark()
    ribs = [[(0, 0.090, 0.165), (0, 0.095 + q * 0.022, 0.196), (0, 0.100 + q * 0.052, 0.222 - abs(q) * 0.006)] for q in (-1.2, -0.6, 0, 0.6, 1.2)]
    web(ribs, fin, thorn, 0.003, 0.0046, 0.3)
    tag(was, alive.hinge((0, 0.092, 0.165), (0, 1, 0), 0.24))
    # Karang bercabang tumbuh di pipi dan tengkuk.
    for at, way, h in (((0.040, 0.066, 0.088), (0.9, 0.5, 0.5), 0.026), ((-0.040, 0.066, 0.088), (-0.9, 0.5, 0.5), 0.026), ((0.030, 0.138, -0.080), (0.7, 1, -0.2), 0.022), ((-0.030, 0.138, -0.080), (-0.7, 1, -0.2), 0.022)):
        coral_tree(at, way, h, 0.0076, 1, rng, m)
    # Gagang: batang karang berbalut tali, ujungnya cangkang berisi mutiara.
    arm = [(0, 0.020, 0.105), (0, -0.060, 0.130), (0, -0.140, 0.152), (0, -0.205, 0.170)]
    sweep(arm, [0.030, 0.0255, 0.0245, 0.028], m["coral"], 26, 16, (0.86, 1.12), fn=lambda a, t: 1 + 0.05 * math.sin(a * 5 + t * 14))
    for at, way, _, _, t in along(arm, 13):
        if 0.24 < t < 0.88 and not kit.LOW:
            ring(0.0265, 0.0050, tuple(at), m["rope"], sides=22, tube=6, rot=FRONT(way))
    ring(0.030, 0.0060, (0, -0.036, 0.122), m["gold"], sides=26, rot=FRONT((0, -0.95, 0.30)))
    for i in range(6):
        a = math.tau * i / 6
        o = Vector((0, -0.200, 0.168))
        d = Vector((math.cos(a) * 0.026, -0.006, math.sin(a) * 0.026))
        sweep([o + d * 0.7, o + d * 1.15 + Vector((0, -0.018, 0.005)), o + d * 0.55 + Vector((0, -0.044, 0.012))], [0.0085, 0.0072, 0.0006], m["gold"], 10, 8)
    ball((0, -0.222, 0.175), 0.020, m["pearl"])
    guard(-0.004, 0.018, 0.112, 0.082, m["gold"])
    spike((0, 0.004, 0.060), (0, -0.050, 0.046), 0.0088, m["bone"], 8, bend=(0, 0, -0.010))
    for i in range(7):
        a = i * 2.4
        was = mark()
        ball((math.cos(a) * 0.060, 0.062 + math.sin(a) * 0.056, -0.20 - i * 0.020), 0.0050 + 0.0022 * (i % 3), m["water"], sub=2, small=True)
        tag(was, alive.drift((0.005 * math.cos(a), 0.012, 0.006), a, 3))


# --- Kerang Badai: nautilus, kima, dan ekor lobster --------------------------------------------

def shotgun():
    m = palette()
    rng = random.Random(4)
    hub = Vector((0, 0.136, 0.074))
    # Cangkang nautilus: spiral logaritma, belang api yang memudar ke mulutnya.
    around = lambda p: math.atan2(p.y - hub.y, p.z - hub.z)
    flame = bands("f2552c", "fff1d6", around, 13, 3.4, 1.6, 22)
    shell = Mat("fff1d6", 0.2, PEARL, paint=lambda p, n, c: (lambda k: flame(p, n, c) * k + _rgb("fff1d6") * (1 - k))(min(1.0, max(0.0, (p.z + 0.02) / 0.05 + max(0.0, p.y - 0.11) * 20))))
    crab = Mat("ff6a34", 0.24, wear="ffc08a", paint=shade("c4243c", "ff9a4a", "Y", 0.0, 0.85, 0.22, 34))
    pale = Mat("ffd9a0", 0.3, wear="fff2d8")
    skin = Mat("ff9a8a", 0.24, TINTED, paint=biolume("ffc4a8", "e8487a", "Y", 0.0, 0.8, "7df6ff", 0.030, 0.15, 0.2, 40))
    turns, grow = 2.35 * math.tau, math.log(3.0) / math.tau
    path, rad = [], []
    for i in range(121):
        a = turns * i / 120
        r = 0.106 * math.exp(-grow * a)
        path.append((0.0, hub.y - math.cos(a) * r, hub.z + math.sin(a) * r))
        rad.append(r * 0.64)
    sweep(path[::4] if kit.LOW else path, rad, shell, 0, 28, (1.0, 1.0), up=(1, 0, 0), fn=lambda a, t: 1 + 0.022 * math.sin(t * 190))
    sweep([(0, 0.028, 0.070), (0, 0.028, 0.02), (0, 0.030, -0.03)], [0.0660, 0.0670, 0.0710], shell, 12, 30, fn=lambda a, t: 1 + 0.018 * math.sin(t * 40))
    ring(0.070, 0.0105, (0, 0.030, -0.032), m["gold"], sides=44, tube=9)
    for s in (1, -1):
        # Mata pusaran di tengah spiral.
        lathe([(0, 0), (0, 0.027), (0.007, 0.029), (0.014, 0.019), (0.014, 0)], m["gold"], (s * 0.014, hub.y, hub.z), sides=26, rot=FRONT((s, 0, 0)))
        ball((s * 0.028, hub.y, hub.z), 0.0155, m["water"], (0.7, 1, 1), sub=2)
    # Mahkota duri di punggung cangkang.
    for i in range(11, 62, 5):
        p, c = Vector(path[i]), hub
        d = (p - c).normalized()
        r = rad[i]
        if d.z > -0.75:
            way = d.cross(Vector((1, 0, 0)))
            spike(p + d * r * 0.86, p + d * (r + 0.016 + r * 0.72) - way * r * 0.35, 0.0045 + r * 0.17, pale, 9, bend=tuple(d * 0.004))
    # Tudung, mata, dan sungut nautilus yang mencengkeram kedua laras.
    fuse([ball((0, 0.036, -0.045), 0.056, skin, (1.0, 0.92, 1.1)), ball((0, 0.066, -0.060), 0.040, skin, (1.15, 0.6, 1.25)), ball((0, 0.006, -0.070), 0.034, skin, (1.2, 0.8, 1.2))], 0.004, 3, skin, 3600, lambda p, n: noise.noise(p * 80) * 0.0018)
    for s in (1, -1):
        big_eye((s * 0.056, 0.052, -0.060), (s, 0.16, -0.40), 0.0225, m["sun"], crab, m)
        for i in range(0, 6, 2 if kit.LOW else 1):
            a = 1.25 - i * 0.50
            c, d = math.cos(a), math.sin(a)
            far = -0.16 - 0.045 * ((i * 2) % 5) - 0.012 * i
            pts = [(s * c * 0.036, 0.030 + d * 0.034, -0.075), (s * (0.062 + 0.012 * c), 0.030 + d * 0.056, -0.120), (s * (0.052 + 0.010 * c), 0.030 + d * 0.044, far * 0.6 - 0.06), (s * (0.094 + 0.020 * c), 0.034 + d * 0.098, far - 0.050), (s * (0.108 + 0.02 * c), 0.034 + d * 0.106, far - 0.018), (s * (0.094 + 0.02 * c), 0.034 + d * 0.092, far - 0.008)]
            rr = [0.0125, 0.0110, 0.0092, 0.0074, 0.0050, 0.0022]
            was = mark()
            sweep(pts, rr, skin, 26, 9, fn=lambda a, t: 1 + 0.07 * math.sin(t * 60))
            ball(pts[-1], 0.0048, m["ice"], sub=2, small=True)
            tag(was, alive.bend(pts, (s * 0.016, 0.014, 0.010), 0.2, 1.4, 2.6, i * 1.3 + s))
    # Dua laras: tanduk narwhal berpilin dengan inti badai di dalamnya.
    horn = Mat("eafcff", 0.16, PEARL, paint=shade("22b6c8", "fff6e8", "z", -0.66, -0.16, 0.1))
    for s in (1, -1):
        x = s * 0.0295
        sweep([(x, 0.030, -0.07), (x, 0.030, -0.38), (x, 0.030, -0.675)], [0.0255, 0.0245, 0.0225], horn, 110, 16, fn=lambda a, t, s=s: 1 + 0.21 * math.sin(a * 2 - s * t * 62))
        for z in (-0.235, -0.655):
            lathe([(0, 0.022), (0, 0.030), (0.007, 0.033), (0.018, 0.033), (0.025, 0.030), (0.025, 0.022)], m["gold"], (x, 0.030, z), sides=26)
        ring(0.0215, 0.0040, (x, 0.030, -0.686), m["water"], sides=22)
        cyl(0.0205, 0.004, (x, 0.030, -0.678), m["ice"], sides=20)
    # Kima raksasa di moncong; mutiara badai berputar di antara kedua cangkangnya.
    clam = Mat("ff9ab8", 0.24, PLAIN, paint=lambda p, n, c: (lambda far, out: _rgb("ff4f86") if math.sin(far * 24) > 0 else _rgb("ffb45e") if out > -0.05 else _rgb("4fd8ff") * (1 - far) + _rgb("c8b0ff") * far)(min(1.0, Vector((p.x, p.y - 0.03, p.z + 0.64)).length / 0.19), n.y * (1 if p.y > 0.03 else -1)))
    for u in (1, -1):
        was = mark()
        valve((0, 0.030 + u * 0.024, -0.630), u * 0.40, 0.196, u, clam, 7, 1.18, 0.52)
        for i in range(5):
            a = (i - 2) * 0.42
            at = Vector((0, 0.030 + u * 0.024, -0.630)) + Euler((u * 0.40, 0, 0)).to_matrix() @ Vector((math.sin(a) * 0.105, u * 0.092, -math.cos(a) * 0.105))
            spike(at, at + Vector((math.sin(a) * 0.020, u * 0.046, 0.014)), 0.0095, pale, 8, bend=(0, u * 0.004, -0.006))
        tag(was, alive.hinge((0, 0.030 + u * 0.024, -0.640), (u, 0, 0), 0.10, 0.5))
    ring(0.058, 0.0105, (0, 0.030, -0.638), m["gold"], sides=40, tube=9)
    orb = (0, 0.030, -0.752)
    was = mark()
    core(ball(orb, 0.036, m["ice"]))
    tag(was, alive.swell(orb, 0.0035, 0, 7))
    for k, (r, e, v) in enumerate(((0.049, (0.5, 0.4, 0), 2.6), (0.056, (-0.9, 0.3, 0), 2.0))):
        was = mark()
        ring(r, 0.0030, orb, m["water"], sides=36, tube=6, rot=e)
        tag(was, alive.spin(orb, alive.facing((e[1], e[0] + 0.9, 0)), v))
    for i in range(6):
        a = math.tau * i / 6 + 0.3
        d = Vector((math.cos(a), math.sin(a) * 0.8, 0.25)).normalized()
        was = mark()
        pts = [Vector(orb) + d * 0.036]
        for k in range(1, 5):
            pts.append(Vector(orb) + d * (0.036 + k * 0.014) + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * 0.011)
        sweep(pts, [0.0040, 0.0034, 0.0026, 0.0004], m["ice"], 0, 5)
        tag(was, alive.crackle((0.004, 0.004, 0.003)))
    # Pompa: kayu kapal karam berikat tali.
    lathe([(0, 0), (0, 0.027), (0.008, 0.034), (0.028, 0.035), (0.09, 0.031), (0.15, 0.035), (0.172, 0.034), (0.18, 0.027), (0.18, 0)], m["wood"], (0, -0.040, -0.290), sides=26, fn=lambda a, d: 1 + 0.045 * math.cos(a * 8))
    for z in (-0.303, -0.457):
        ring(0.0355, 0.0052, (0, -0.040, z), m["gold"], sides=30)
    for i in range(6):
        ring(0.0325, 0.0044, (0, -0.040, -0.345 - i * 0.0135), m["rope"], sides=22, tube=6)
    # Popor: ekor lobster beruas dengan kipas di ujungnya.
    spine_ = [(0, 0.040, 0.130), (0, 0.040, 0.24), (0, 0.022, 0.36), (0, -0.012, 0.455), (0, -0.040, 0.515)]
    was = mark()
    if kit.LOW:
        core(sweep(spine_, [0.058, 0.052, 0.046, 0.038, 0.031], crab, 11, 18, fn=lambda a, t: 1 + 0.10 * (1 if round(t * 11) % 2 else -1)))
    else:
        sweep(spine_, [0.040, 0.040, 0.034, 0.025, 0.018], pale, 24, 14)
    for i, (at, way, side, over, t) in enumerate([] if kit.LOW else along(spine_, 8)):
        r = 0.058 - 0.027 * t
        lathe([(-0.034, r * 0.80), (-0.030, r * 0.96), (0.002, r * 1.08), (0.026, r * 1.0), (0.030, r * 0.86), (0.020, r * 0.72)], crab, tuple(at), sides=30, rot=FRONT(-way), squash=(0.92, 1.0), fn=lambda a, d: 1 + 0.02 * math.cos(a * 10))
        up = over if over.y > 0 else -over
        spike(at + up * r * 0.95, at + up * (r + 0.024 - 0.010 * t) + way * 0.018, 0.0088 - 0.003 * t, pale, 8)
        for s in (1, -1):
            o = at + side * s * r * 0.86 - up * r * 0.30
            spike(o, o + side * s * 0.018 - up * 0.026 + way * 0.016, 0.0070 - 0.002 * t, pale, 7)
    end = Vector(spine_[-1])
    for q in (-2, -1, 0, 1, 2):
        d = Vector((0, -0.10 + q * 0.62, 1 - abs(q) * 0.22)).normalized()
        long = 0.105 - 0.010 * abs(q)
        core(sweep([end - d * 0.006, end + d * long * 0.45, end + d * long * 0.86, end + d * long], [0.013, 0.027, 0.031, 0.016], crab, 0 if kit.LOW else 16, 12, (1.0, 0.24), up=(1, 0, 0)))
        if not kit.LOW:
            sweep([end, end + d * long * 0.9], [0.0066, 0.0030], pale, 0, 8)
    tag(was, alive.bend([(0, 0.04, 0.27)] + spine_[2:] + [(0, -0.05, 0.62)], (0.010, 0.014, 0.004), 0.1, 1.6, 1.0, 0, 3))
    # Gagang gading berbalut kulit.
    plate(soft([(0.128, -0.020), (0.168, -0.070), (0.176, -0.175), (0.252, -0.182), (0.244, -0.080), (0.256, -0.010)], 2), 0.043, m["bone"], 0.013, seg=3)
    for i in range(6):
        box((0.0470, 0.0065, 0.074), (0, -0.076 - i * 0.0155, 0.2065 + i * 0.0020), m["hide"], 0.0028, (-0.08, 0, 0))
    ball((0, -0.186, 0.214), 0.022, m["gold"], (1.05, 0.55, 1.8))
    guard(0.050, -0.028, 0.125, 0.074, m["gold"])
    spike((0, -0.034, 0.118), (0, -0.086, 0.104), 0.0090, m["bone"], 8, bend=(0, 0, -0.009))
    for at, way, h in (((0.030, -0.018, 0.070), (0.8, -0.7, 0.2), 0.022), ((-0.030, -0.018, 0.070), (-0.8, -0.7, 0.2), 0.022)):
        coral_tree(at, way, h, 0.0072, 1, rng, m)
    barnacles([((0.050, 0.150, 0.062), (0.9, 0.5, 0)), ((-0.052, 0.040, 0.040), (-1, 0.1, 0)), ((0.054, 0.018, 0.052), (1, -0.1, 0)), ((-0.046, 0.150, 0.075), (-0.9, 0.5, 0))], m, rng)


# --- Tombak Leviathan: naga laut melilit trisula -------------------------------------------------

def rifle():
    m = palette()
    skin = Mat("12a08c", 0.2, TINTED, paint=biolume("ffe9a8", "0c7a86", "Y", 0.0, 0.62, "7dffe6", 0.028, 0.14, 0.10, 44))
    scale = Mat("1fc4a0", 0.16, PEARL, paint=lambda p, n, c: (lambda t: _rgb("0a7f9c") * (1 - t) + _rgb("5cf0a8") * t)(0.5 + 0.5 * noise.noise(p * 26)))
    fin = Mat("ff6a5a", 0.22, paint=shade("e8305c", "ffb04a", "Y", 0.2, 0.9, 0.2, 30))
    maw = Mat("ff5a7a", 0.3)
    # Trisula: poros kristal air dalam sangkar emas, tiga mata tombak dengan tepi menyala.
    axis = 0.020
    cyl(0.0150, 0.86, (0, axis, -0.33), m["water"], sides=16)
    for q in range(2):
        sweep([(math.cos(k * 0.36 + q * math.pi) * 0.0190, axis + math.sin(k * 0.36 + q * math.pi) * 0.0190, 0.02 - k * 0.0142) for k in range(51)], [0.0052, 0.0052], m["gold"], 0, 7)
    lathe([(0, 0), (0, 0.024), (0.012, 0.031), (0.022, 0.024), (0.034, 0.036), (0.050, 0.040), (0.066, 0.030), (0.078, 0.022), (0.078, 0)], m["gold"], (0, axis, -0.655), sides=32, fn=lambda a, d: 1 + 0.05 * math.cos(a * 8))
    blade_ = lambda pts: plate(pts, 0.021, m["steel"], 0.0085, seg=2)
    blade_([(-0.715, axis + 0.014), (-0.790, axis + 0.017), (-0.838, axis + 0.044), (-0.900, axis + 0.024), (-0.985, axis), (-0.900, axis - 0.024), (-0.838, axis - 0.044), (-0.790, axis - 0.017), (-0.715, axis - 0.014)])
    for u in (1, -1):
        Y = lambda y: axis + u * y
        horn = [(0, Y(0.018), -0.700), (0, Y(0.078), -0.700), (0, Y(0.104), -0.752), (0, Y(0.090), -0.815)]
        sweep(horn, [0.017, 0.0165, 0.0145, 0.0125], m["gold"], 26, 12, (0.9, 1.1))
        ring(0.0165, 0.0050, (0, Y(0.092), -0.806), m["gold"], sides=22, rot=FRONT((0, -u * 0.2, -1)))
        blade_([(-0.805, Y(0.076)), (-0.838, Y(0.062)), (-0.880, Y(0.070)), (-0.950, Y(0.092)), (-0.884, Y(0.108)), (-0.868, Y(0.140)), (-0.836, Y(0.112)), (-0.805, Y(0.106))])
        for s in (1, -1):
            sweep([(s * 0.0110, Y(0.091), -0.818), (s * 0.0112, Y(0.092), -0.920)], [0.0060, 0.0004], m["ice"], 0, 7)
        ball((0, Y(0.078), -0.700), 0.0205, m["ruby"], (0.95, 1, 1))
        ring(0.0200, 0.0046, (0, Y(0.078), -0.700), m["gold"], "x", 26)
    for s in (1, -1):
        sweep([(s * 0.0112, axis, -0.740), (s * 0.0114, axis, -0.850), (s * 0.0108, axis, -0.945)], [0.0066, 0.0060, 0.0004], m["ice"], 10, 7)
    # Leviathan: leher di atas, satu setengah lilitan, dada lebar menjadi badan senjata, ekor menjadi popor.
    neck = [(0, 0.112, -0.470), (0, 0.100, -0.410)]
    for i in range(10):
        t = i / 9
        a = math.pi / 2 + t * math.tau * 1.5
        r = 0.062 - 0.006 * math.sin(t * math.pi)
        neck.append((math.cos(a) * r, axis + math.sin(a) * r, -0.350 + t * 0.340))
    body = neck + [(0, 0.006, 0.060), (0, 0.022, 0.150), (0, 0.026, 0.250), (0, -0.004, 0.350), (0, -0.030, 0.440), (0, 0.004, 0.520), (0, 0.040, 0.575)]
    n = len(body) - 1
    fat = [0.036, 0.035] + [0.033] * 8 + [0.037, 0.046, 0.052, 0.050, 0.042, 0.034, 0.026, 0.018, 0.009]
    fat = fat[:n + 1]
    swim = alive.slither(neck, lambda p: np.stack([p[:, 0], p[:, 1] - axis, p[:, 2] * 0], 1) / np.maximum(np.hypot(p[:, 0], p[:, 1] - axis), 0.02)[:, None] * 0.0060, 14, 1)
    lash = alive.bend(body[-5:] + [(0, 0.05, 0.66)], (0.030, 0.010, 0), 0.1, 1.5, 2.2, 1)
    was = mark()
    sweep(body, fat, skin, 170, 18)
    scales_on(body, fat, scale, 0.0185, 9, 0.0036, steps=180)
    # Layar punggung berduri di leher dan badan.
    back = along(body, 13 if kit.LOW else 30)
    ribs = []
    for i, (at, way, side, over, t) in enumerate(back):
        out = Vector((at.x, at.y - axis, 0)).normalized() if at.z < -0.02 else Vector((0, 1, 0))
        r = _lerp_list(fat, t)
        long = (0.034 + 0.016 * (i % 2)) * (1.45 if at.z > 0.04 else 1.0) * (1 - 0.35 * max(0, t - 0.7) / 0.3)
        ribs.append((at, [at + out * r * 0.7, at + out * (r + long * 0.5) + way * long * 0.35, at + out * (r + long) + way * long * 1.05]))
    for (a, one), (b, two) in zip(ribs, ribs[1:]):
        fan([one, two], fin, 0.0030, 0.24, 4)
    for _, q in [] if kit.LOW else ribs:
        sweep(q, [0.0066, 0.0050, 0.0004], m["gold"], 9, 7)
    end = Vector(body[-1])
    tail = []
    for q in (-1.5, -0.9, -0.3, 0.3, 0.9, 1.5):
        d = Vector((0, 0.30 + q * 0.62, 1 - abs(q) * 0.26)).normalized()
        tail.append([end - d * 0.012, end + d * 0.045, end + d * (0.086 + 0.016 * abs(q))])
    web(tail, fin, m["gold"], 0.0036, 0.0060, 0.30)
    tag(was, swim, lash)
    # Kepala naga menganga di atas mata tombak.
    was = mark()
    dragon_head((0, 0.112, -0.485), 0.60, skin, skin, m["bone"], m["sun"], m["gold"], 8200, 0.0020, 1.0, 0.0)
    for s in (1, -1):
        ribs = []
        for i in range(5):
            a = 1.10 - i * 0.50
            d = Vector((s * 0.80, math.sin(a) * 0.80, 0.55)).normalized()
            root = Vector((s * 0.030, 0.140 + math.sin(a) * 0.014, -0.470))
            ribs.append([root, root + d * 0.040 + Vector((s * 0.006, 0, 0)), root + d * (0.082 - 0.005 * i)])
        k = mark()
        web(ribs, fin, m["gold"], 0.0028, 0.0050, 0.34)
        tag(k, alive.hinge((s * 0.03, 0.14, -0.47), (0, s, 0.2), 0.16, s))
        k = mark()
        feeler = [(s * 0.012, 0.150, -0.645), (s * 0.052, 0.176, -0.655), (s * 0.078, 0.150, -0.590), (s * 0.098, 0.176, -0.510)]
        sweep(feeler, [0.0052, 0.0042, 0.0030, 0.0004], m["gold"], 20, 7)
        tag(k, alive.bend(feeler, (s * 0.018, 0.024, 0.010), 0, 1.3, 2.2, s))
    ball((0, 0.124, -0.535), 0.020, m["water"], (1.0, 0.8, 1.6))
    tag(was, alive.drift((0.005, 0.002, 0), 0.6, 4))
    # Dua cakar mencengkeram poros; mutiara samudra digenggam di bawah dada sebagai magasin.
    for s in (1, -1):
        sweep([(s * 0.030, 0.000, 0.030), (s * 0.080, -0.022, 0.000), (s * 0.066, 0.010, -0.075), (s * 0.034, 0.032, -0.105)], [0.026, 0.021, 0.017, 0.015], skin, 20, 12)
        spike((s * 0.082, -0.022, 0.004), (s * 0.108, -0.020, 0.050), 0.0090, m["gold"], 8)
        claw_foot((s * 0.034, 0.034, -0.112), (-s * 0.30, -0.75, 0), 0.0105, skin, m["bone"], s)
    orb = Vector((0, -0.092, -0.040))
    was = mark()
    ball(orb, 0.036, m["water"])
    tag(was, alive.swell(orb, 0.0030, 0, 5))
    ring(0.0385, 0.0046, tuple(orb), m["gold"], "x", 34)
    for i in range(4):
        a = math.tau * i / 4 + 0.78
        d = Vector((math.cos(a), 0, math.sin(a)))
        sweep([orb + d * 0.018 + Vector((0, 0.058, 0)), orb + d * 0.046 + Vector((0, 0.022, 0)), orb + d * 0.040 + Vector((0, -0.024, 0)), orb + d * 0.010 + Vector((0, -0.050, 0))], [0.0100, 0.0088, 0.0070, 0.0004], m["gold"], 16, 8)
    # Pelana emas di badan, gagang gading, dan pegangan depan.
    plate(soft([(-0.030, -0.030), (0.000, 0.010), (0.130, 0.006), (0.225, -0.010), (0.232, -0.038), (0.100, -0.052)], 2), 0.066, m["gold"], 0.011, seg=3)
    for s in (1, -1):
        for i in range(4):
            ball((s * 0.0335, -0.022, 0.030 + i * 0.044), 0.0085, m["ruby"] if i % 2 else m["ice"], (0.6, 1, 1), sub=2)
    plate(soft([(0.108, -0.030), (0.144, -0.085), (0.150, -0.205), (0.238, -0.212), (0.212, -0.090), (0.226, -0.020)], 2), 0.043, m["bone"], 0.013, seg=3)
    for i in range(7):
        box((0.0470, 0.0062, 0.074), (0, -0.078 - i * 0.0162, 0.1735 + i * 0.0036), m["hide"], 0.0026, (-0.14, 0, 0))
    ball((0, -0.216, 0.198), 0.023, m["gold"], (1.0, 0.6, 1.75))
    guard(0.005, -0.040, 0.125, 0.062, m["gold"])
    spike((0, -0.036, 0.072), (0, -0.090, 0.056), 0.0090, m["bone"], 8, bend=(0, 0, -0.009))
    lathe([(0, 0), (0, 0.021), (0.010, 0.027), (0.070, 0.0285), (0.130, 0.027), (0.140, 0.021), (0.140, 0)], m["hide"], (0, -0.055, -0.290), sides=22)
    for i in range(6):
        ring(0.0278, 0.0040, (0, -0.055, -0.308 - i * 0.021), m["rope"], sides=22, tube=6)
    for z in (-0.292, -0.428):
        sweep([(0, axis - 0.010, z), (0, -0.055, z)], [0.0125, 0.0125], m["gold"], 0, 10)


# --- Pusaran Kraken: kraken palung berparuh raksasa yang memuntahkan enam laras -----------------
# Semua hiasannya dari laut: karang, sirip, pengisap, kerang, mutiara, bulu babi, jangkar.

def maw_barrel(at, m, long=0.80):
    """Laras palung: baja laut bercincin karang, moncongnya mulut bertaring kaca."""
    x, y, z = at
    k = long / 0.80
    lathe([(0, 0), (0, 0.022), (0.03 * k, 0.029), (0.06 * k, 0.022), (0.66 * k, 0.019), (0.70 * k, 0.026), (0.775 * k, 0.033), (0.80 * k, 0.027), (0.80 * k, 0.018), (0.74 * k, 0.012), (0.74 * k, 0)], m["iron"], at, sides=16)
    for d in (() if kit.LOW else (0.17, 0.36, 0.55)):
        ring(0.0225, 0.0046, (x, y, z - d * k), m["coral"], sides=16, tube=5)
    cyl(0.0135, 0.004, (x, y, z - 0.748 * k), m["glow"], sides=10)
    tip = z - 0.79 * k
    for i in range(0, 6, 2 if kit.LOW else 1):
        a = math.tau * i / 6
        o = Vector((math.cos(a), math.sin(a), 0))
        root = Vector((x, y, tip)) + o * 0.027
        crystal(root, root + o * 0.004 - Vector((0, 0, 0.052)) - o * 0.016, 0.0072, m["ice"], 4)


def urchin(at, r, m, rng, spines=11):
    """Bulu babi: bola gelap berduri dengan ujung menyala."""
    at = Vector(at)
    ball(at, r, m["shell"], sub=2)
    spines = 6 if kit.LOW else spines
    for i in range(spines):
        y = 1 - 2 * (i + 0.5) / spines
        q = math.sqrt(1 - y * y)
        o = Vector((math.cos(i * 2.4) * q, y, math.sin(i * 2.4) * q))
        spike(at + o * r * 0.7, at + o * r * rng.uniform(2.0, 2.6), r * 0.26, m["coral"], 4)


def clam(at, r, m, side):
    """Kerang raksasa terbuka ke samping, memeluk mutiara bercahaya."""
    at = Vector(at)
    for up, lift in ((1, 0.95), (-1, -0.55)):
        ribs = []
        for i in range(0, 9, 2 if kit.LOW else 1):
            a = -1.25 + 2.5 * i / 8
            d = Vector((side * math.cos(a) * math.cos(lift), math.sin(lift), math.sin(a) * math.cos(lift))).normalized()
            root = at + Vector((-side * r * 0.35, up * r * 0.08, 0))
            ribs.append([root, root + d * r * 0.85 + Vector((side * r * 0.12, up * r * 0.16, 0)), root + d * r * 1.55])
        web(ribs, m["shellskin"], m["coral"], 0.006, 0.008, 0.16)
    core(ball(at + Vector((side * r * 0.25, 0, 0)), r * 0.62, m["glow"], sub=1 if kit.LOW else 3))
    ball(at + Vector((side * r * 0.72, r * 0.16, -r * 0.2)), r * 0.2, m["pearl"], sub=2)


def nautilus(at, r, m):
    """Cangkang nautilus berpilin."""
    at = Vector(at)
    pts, rad = [], []
    for i in range(30):
        t = i / 29
        a = t * 11.0
        q = r * (1 - t * 0.9)
        pts.append(at + Vector((0, math.sin(a) * q, math.cos(a) * q)))
        rad.append(r * 0.55 * (1 - t * 0.85))
    sweep(pts, rad, m["shellskin"], 0, 10, fn=lambda a, t: 1.0 + 0.10 * math.sin(t * 120))


def minigun():
    m = palette()
    rng = random.Random(13)
    m["iron"] = Mat("1f5070", 0.22, METAL, wear="8fd8ee")
    m["glow"] = Mat("3dffd0", 0.1, TINTED, 1.0)
    m["eye"] = Mat("ffd21f", 0.1, TINTED, 1.0)
    m["shell"] = Mat("241040", 0.25, CLEAN, wear="7a4ab0")
    m["shellskin"] = Mat("2a7a8a", 0.25, paint=shade("12405a", "7ae0d0", "Y", -0.20, 0.05, 0.3, 34))
    m["beak"] = Mat("2a0a24", 0.14, CLEAN, wear="c04a80", paint=shade("0c0414", "8a1a4a", "Z", -0.34, -0.02, 0.12, 46))
    hide = Mat("2a3a9a", 0.24, TINTED, paint=biolume("5a3ac0", "14225a", "Y", -0.05, 0.22, "3dffd0", 0.028, 0.19, 0.30, 30))
    limb = Mat("5a2a9a", 0.22, paint=shade("e0508a", "3a1a8a", "Y", -0.12, 0.10, 0.3, 30))
    pad = Mat("ffc0d8", 0.3)
    gum = Mat("e0305a", 0.3, paint=shade("6a0a3a", "ff5a7a", "Y", -0.08, 0.08, 0.2, 50))
    fin = Mat("1aa8c0", 0.2, paint=shade("14306a", "46e8d8", "y", 0.08, 0.28, 0.2))

    # Enam laras dan dua cincin bulu babi yang berputar.
    was = mark()
    for i in range(6):
        a = math.tau * i / 6 + math.pi / 6
        maw_barrel((math.cos(a) * 0.060, math.sin(a) * 0.060, -0.020), m)
    for z, r in ((-0.420, 0.084), (-0.650, 0.082)):
        lathe([(0, 0.030), (0, r), (0.010, r + 0.006), (0.024, r), (0.024, 0.030)], m["iron"], (0, 0, z), sides=30)
        for i in range(0, 12, 2 if kit.LOW else 1):
            a = math.tau * i / 12
            o = Vector((math.cos(a), math.sin(a), 0))
            root = o * r + Vector((0, 0, z - 0.012))
            spike(root, root + o * (0.040 if i % 2 else 0.024) - Vector((0, 0, 0.014)), 0.0095, m["coral"], 5)
            ball(root + o * 0.002 + Vector((0, 0, -0.015)), 0.0060, m["glow"], sub=1, small=True)
    tag(was, alive.spin((0, 0, 0), (0, 0, 1), 2.6))
    was = mark()
    cyl(0.0280, 0.78, (0, 0, -0.41), m["water"], sides=14)
    for q in range(2):
        pts = [(math.cos(q * math.pi + t * 16) * 0.035, math.sin(q * math.pi + t * 16) * 0.035, -0.04 - t * 0.76) for t in [k / 40 for k in range(41)]]
        sweep(pts, [0.004, 0.006, 0.006, 0.001], m["ice"], 0, 5)
    tag(was, alive.spin((0, 0, 0), (0, 0, 1), 7.0))

    # Kepala kraken: rendah, lebar, mantel terbelah dua ekor.
    was = mark()
    breath = alive.swell((0, 0.07, 0.2), 0.007, 0, 3, lambda p: alive.smooth(p[:, 2], 0.12, 0.26) * alive.smooth(p[:, 1], -0.03, 0.08))
    parts = [ball((0, 0.008, 0.085), 0.108, hide, (1.12, 0.98, 1.0)), ball((0, 0.040, 0.180), 0.100, hide, (1.02, 0.92, 1.15))]
    for s in (1, -1):
        parts += [sweep([(s * 0.040, 0.075, 0.210), (s * 0.085, 0.130, 0.320), (s * 0.135, 0.165, 0.430)], [0.062, 0.036, 0.003], hide, 18, 12),
                  sweep([(s * 0.020, 0.112, 0.060), (s * 0.085, 0.108, 0.020), (s * 0.130, 0.066, -0.028)], [0.020, 0.030, 0.006], hide, 14, 10),
                  ball((s * 0.090, -0.020, 0.075), 0.055, hide, (0.8, 0.9, 1.2))]
    fuse(parts, 0.0052, 2, hide, 5000 if kit.LOW else 12000, lambda p, n: noise.noise(p * 60) * 0.0022 + max(0, noise.noise(p * 30) - 0.2) * 0.012)
    for s in (1, -1):
        for at, r in (((s * 0.118, 0.030, 0.040), 0.037), ((s * 0.122, 0.054, 0.114), 0.024), ((s * 0.108, 0.066, 0.172), 0.016)):
            ball(at, r, m["eye"], (0.62, 1, 1), sub=3)
            ball((at[0] + s * r * 0.56, at[1], at[2]), r * 0.62, m["black"], (0.3, 1.45, 0.3), sub=2)
            sweep([(at[0], at[1] + r * 1.15, at[2] - r * 1.3), (at[0] + s * 0.008, at[1] + r * 1.12, at[2]), (at[0] - s * 0.006, at[1] + r * 0.75, at[2] + r * 1.4)], [0.004, 0.011, 0.004], limb, 8, 7)
    # Sirip layar di punggung: jari-jari karang berselaput.
    was2 = mark()
    ribs = []
    for i in range(0, 7, 2 if kit.LOW else 1):
        t = i / 6
        root = Vector((0, 0.100 + min(t, 0.7) * 0.050, 0.045 + 0.290 * t))
        tall = (0.070, 0.105, 0.130, 0.122, 0.100, 0.078, 0.055)[i]
        ribs.append([root, root + Vector((0, tall * 0.62, tall * 0.25)), root + Vector((0, tall, tall * 0.80))])
    web(ribs, fin, m["coral"], 0.0040, 0.0076, 0.36)
    tag(was2, alive.fringe([(0, 0.10, 0.04), (0, 0.14, 0.33)], 0.14, (0.030, 0.0, 0.006), 0.004, 3.0, 0.0))
    tag(was, breath)
    # Dua tanduk karang merah menyapu ke belakang dan sirip pipi.
    for s in (1, -1):
        was = mark()
        coral_tree((s * 0.080, 0.085, 0.070), (s * 0.85, 0.55, 0.45), 0.085, 0.022, 1 if kit.LOW else 2, rng, m)
        coral_tree((s * 0.090, 0.040, 0.150), (s * 0.80, 0.10, 0.75), 0.070, 0.015, 1 if kit.LOW else 2, rng, m)
        tag(was, breath)
        was = mark()
        ribs = []
        for i in range(0, 5, 2 if kit.LOW else 1):
            t = i / 4
            root = Vector((s * (0.102 - 0.020 * t), -0.030 + 0.085 * t, 0.165 + 0.110 * t))
            d = Vector((s * 0.80, -0.30 + 0.55 * t, 0.55 + 0.15 * t)).normalized()
            long = 0.130 + 0.030 * math.sin(t * math.pi)
            ribs.append([root, root + d * long * 0.55, root + d * long])
        web(ribs, fin, m["coral"], 0.0034, 0.0064, 0.42)
        tag(was, alive.fringe([(s * 0.10, -0.03, 0.165), (s * 0.08, 0.055, 0.275)], 0.13, (s * 0.030, -0.022, 0.012), 0.004, 3.2, s * 0.3))

    # Paruh cumi raksasa menganga; keenam laras keluar dari dalamnya.
    ring(0.100, 0.0200, (0, 0, -0.012), gum, sides=34, tube=9)
    for s, amount in ((1, 0.10), (-1, -0.16)):
        was = mark()
        deep = 1.0 if s > 0 else 0.84
        path = [(0, s * 0.108, 0.030), (0, s * 0.166, -0.095), (0, s * 0.172, -0.245 * deep), (0, s * 0.128, -0.350 * deep), (0, s * 0.050, -0.362 * deep)]
        sweep(path, [0.050, 0.043, 0.029, 0.015, 0.0006], m["beak"], 24, 14, (1.35, 0.55), up=(0, 1, 0))
        sweep([(0, p[1] + s * 0.022, p[2]) for p in path[:4]], [0.008, 0.010, 0.007, 0.001], gum, 14, 7)
        for side in (1, -1):
            sweep([(side * 0.092, s * 0.040, 0.000), (side * 0.072, s * 0.116, -0.085), (side * 0.030, s * 0.150, -0.230 * deep)], [0.016, 0.012, 0.003], m["beak"], 12, 8)
            for i in range(0, 4, 2 if kit.LOW else 1):
                t = i / 3
                root = Vector((side * (0.080 - 0.052 * t), s * (0.122 + 0.028 * math.sin(t * 2.4)), -0.072 - 0.180 * t * deep))
                crystal(root, root + Vector((side * 0.008, -s * (0.066 - 0.020 * t), -0.016)), 0.0120, m["ice"], 4)
        tag(was, alive.hinge((0, s * 0.095, 0.035), (1, 0, 0), amount, 0.0 if s > 0 else 1.2))

    # Enam tentakel berpengisap, ujungnya menggulung.
    spec = ((0.55, 0.46, 0.168), (2.60, 0.46, 0.168), (3.45, 0.62, 0.158), (-0.30, 0.62, 0.158), (4.30, 0.40, 0.175), (5.12, 0.40, 0.175))
    for i, (a0, far, wide) in enumerate(spec):
        turn = 0.55 if math.cos(a0) > 0 else -0.55
        pts = []
        for k in range(9):
            t = k / 8
            a = a0 + turn * t
            r = 0.092 + (wide - 0.092) * math.sin(t * math.pi * 0.62)
            pts.append(Vector((math.cos(a) * r, math.sin(a) * r, 0.085 - t * far)))
        a = a0 + turn
        d, w = Vector((math.cos(a), math.sin(a), 0)), Vector((0, 0, -1))
        c = pts[-1] + d * 0.040
        for k in range(1, 8):
            bend_ = k * 0.72
            q = 0.040 * (1 - k * 0.095)
            pts.append(c - d * math.cos(bend_) * q + w * math.sin(bend_) * q)
        rr = [0.033, 0.029, 0.024, 0.019, 0.015, 0.011, 0.007, 0.0025]
        was = mark()
        sweep(pts, rr, limb, 70, 11, fn=lambda a, t: 1 + 0.05 * math.sin(t * 80))
        if not kit.LOW:
            for at, way, side, over, t in along(pts, 15):
                if 0.10 < t < 0.93:
                    r = _lerp_list(rr, t)
                    out = Vector((at.x, at.y, 0)).normalized()
                    if t > 0.62:
                        out = (c - at).normalized()
                    ring(r * 0.48, r * 0.20, tuple(at + out * r * 0.94), pad, sides=8, tube=4, rot=tuple(out.to_track_quat("Z", "Y").to_euler()))
                    ball(at + out * r * 0.90, r * 0.28, m["glow"], sub=1, small=True)
        tag(was, alive.bend(pts, (0.020 * math.cos(a0 + 1.6), 0.020 * math.sin(a0 + 1.6), 0.008), 0.25, 1.7, 3.6, i * 1.9))

    # Jangkar karam di bawah laras: batang, palang, dua lengan berujung mata tombak.
    sweep([(0, -0.140, -0.060), (0, -0.140, -0.520)], [0.017, 0.017], m["iron"], 0, 10)
    ring(0.034, 0.0095, (0, -0.138, -0.030), m["iron"], axis="x", sides=20)
    sweep([(-0.085, -0.140, -0.110), (0.085, -0.140, -0.110)], [0.012, 0.012], m["gold"], 0, 9)
    for side in (1, -1):
        ball((side * 0.090, -0.140, -0.110), 0.016, m["gold"], sub=2)
    for drop in (-1, 1):
        arm = [(0, -0.140, -0.540), (0, -0.140 + drop * 0.062, -0.515), (0, -0.140 + drop * (0.098 if drop < 0 else 0.070), -0.440)]
        sweep(arm, [0.022, 0.016, 0.009], m["iron"], 14, 9)
        end = Vector(arm[-1])
        crystal(end + Vector((0, drop * -0.012, -0.012)), end + Vector((0, drop * 0.016, 0.075)), 0.026, m["iron"], 4)
    cyl(0.020, 0.012, (0, -0.140, -0.540), m["gold"], sides=14)
    for z in (() if kit.LOW else (-0.180, -0.380)):
        chain((0, -0.146, z), (0.0, -0.096, z - 0.050), 4, m["gold"], 0.0095)
    was = mark()
    for z, y in ((-0.230, -0.205), (-0.340, -0.190)):
        if not kit.LOW:
            chain((0, -0.155, z + 0.020), (0.0, y + 0.020, z), 3, m["iron"], 0.0090)
        urchin((0, y, z), 0.021, m, rng)
    tag(was, alive.hinge((0, -0.145, -0.280), (1, 0, 0), 0.07, 0.0, 0.2))

    # Kerang raksasa berisi mutiara bercahaya, menggantung di rumput laut bermutiara.
    was = mark()
    clam((-0.190, -0.082, 0.095), 0.072, m, -1)
    tag(was, alive.swell((-0.190, -0.082, 0.095), 0.006, 0, 7))
    was = mark()
    for at, way, side, over, t in along([(-0.180, -0.110, 0.070), (-0.160, -0.140, -0.030), (-0.105, -0.085, -0.075), (-0.085, -0.010, -0.040)], 6 if kit.LOW else 11):
        ball(at, 0.0150, m["pearl"], sub=2)
    sweep([(-0.182, -0.108, 0.072), (-0.160, -0.138, -0.030), (-0.105, -0.083, -0.075), (-0.085, -0.010, -0.040)], [0.006, 0.006, 0.006, 0.006], fin, 24, 6)
    tag(was, alive.drift((0.004, 0.006, 0), 0.0, 9))
    barnacles([((0.070, 0.110, 0.130), (0.7, 0.8, 0)), ((0.048, 0.128, 0.240), (0.4, 1, 0)), ((-0.064, 0.116, 0.160), (-0.6, 0.8, 0)), ((0.084, -0.060, 0.120), (0.8, -0.8, 0))], m, rng)

    # Pegangan atas: dua lengan karang dan susur yang dililit rumput laut.
    for z, lean in ((-0.120, -0.022), (0.082, 0.022)):
        sweep([(0, 0.098, z + lean), (0, 0.150, z + lean * 0.7), (0, 0.186, z)], [0.0180, 0.0135, 0.0150], m["coral"], 14, 10, fn=lambda a, t: 1.0 + 0.12 * math.sin(a * 3 + t * 20))
        ball((0, 0.188, z), 0.0195, m["pearl"], sub=2)
    cyl(0.0125, 0.200, (0, 0.188, -0.019), m["iron"], sides=14)
    sweep([(math.cos(t * 40) * 0.015, 0.188 + math.sin(t * 40) * 0.015, 0.065 - t * 0.17) for t in [k / 60 for k in range(61)]], [0.0052, 0.0052], fin, 0, 6)
    # Gagang belakang: cangkang berbalut kulit hiu, berujung nautilus.
    plate(soft([(0.230, -0.050), (0.262, -0.140), (0.278, -0.232), (0.372, -0.218), (0.342, -0.120), (0.340, -0.020)], 2), 0.046, m["shellskin"], 0.014, seg=3)
    for i in range(7):
        box((0.0505, 0.0068, 0.080), (0, -0.098 - i * 0.017, 0.298 + i * 0.0042), limb, 0.0030, (-0.2, 0, 0))
    nautilus((0, -0.232, 0.345), 0.042, m)
    guard(0.165, -0.080, 0.120, 0.078, m["gold"])
    spike((0, -0.080, 0.225), (0, -0.142, 0.206), 0.0098, m["coral"], 8, bend=(0, 0, -0.009))


BUILD = {"pistol": pistol, "shotgun": shotgun, "rifle": rifle, "minigun": minigun}
