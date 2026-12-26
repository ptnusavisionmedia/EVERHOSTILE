"""Senjata Undead: tulang, daging busuk, dan api kubur yang hidup."""
import kit
from beasts import *
from kit import _add, _lerp_list
from sea import guard


def palette():
    return dict(
        bone=Mat("f3e6c2", 0.42, wear="fffbe8", paint=lambda p, n, c: c * (0.80 + 0.26 * (0.5 + 0.5 * noise.noise(p * 55))) * np.array([1.0, 1.0 - 0.10 * max(0, -n.y), 1.0 - 0.22 * max(0, -n.y)])),
        old=Mat("c2a878", 0.6, wear="ead9b0"),
        flesh=Mat("b23a78", 0.34, TINTED, paint=biolume("5a1c58", "e0568e", "Y", 0.1, 0.9, "a8ff4a", 0.026, 0.17, 0.35, 45)),
        sinew=Mat("d8486c", 0.3, wear="ff8fa0"),
        wood=Mat("6e3a66", 0.6, wear="a8649a", paint=lambda p, n, c: c * (0.74 + 0.34 * (0.5 + 0.5 * math.sin(p.y * 330 + 5 * noise.noise(Vector((p.x * 9, p.y * 40, p.z * 9))))))),
        iron=Mat("4b4668", 0.34, CLEAN, wear="9d97c8"),
        rust=Mat("a8543a", 0.6, wear="e08a5a"),
        gold=Mat("f0b63e", 0.22, CLEAN, wear="fff0a8"),
        steel=Mat("9a94d8", 0.18, CLEAN, wear="eeeaff"),
        stone=Mat("7f7aa6", 0.7, wear="b8b4dc", paint=lambda p, n, c: c * (0.75 + 0.45 * (0.5 + 0.5 * noise.noise(p * 60)))),
        wrap=Mat("d9c79c", 0.85, wear="f2e6c4"),
        cloth=Mat("5a2a9a", 0.8, wear="8a56d0", paint=shade("2a1258", "7a3cc8", "Y", 0.1, 0.9, 0.35, 30)),
        plume=Mat("33226a", 0.4, wear="7a5ce0", paint=shade("1c1244", "5a3cc0", "Y", 0.1, 0.9, 0.3, 30)),
        wax=Mat("ffe9b8", 0.5, wear="fff8e0"),
        black=Mat("0b0712", 0.95),
        eye=Mat("fff6e0", 0.12),
        ecto=Mat("8cff3c", 0.1, TINTED, 1.0),
        pale=Mat("e4ffb0", 0.1, TINTED, 1.0),
        hex=Mat("c05cff", 0.1, TINTED, 1.0),
    )


FRONT = (0, math.pi, 0)      # wajah tengkorak menghadap ke arah tembak


def bone(a, b, r, mat, knob=1.55, sides=12):
    """Tulang panjang: batang ramping dengan dua bonggol di tiap ujung."""
    a, b = Vector(a), Vector(b)
    way = (b - a).normalized()
    side = way.orthogonal().normalized()
    sweep([a, a.lerp(b, 0.14), a.lerp(b, 0.5) + side * r * 0.25, a.lerp(b, 0.86), b], [r * 1.35, r * 0.95, r * 0.72, r * 0.95, r * 1.35], mat, 12, sides)
    for p in (a, b):
        for q in (1, -1):
            ball(p + side * q * r * 0.75, r * knob * 0.72, mat, sub=2)


def finger(points, r, mat, nail, claw=0.05):
    """Jari tengkorak: ruas-ruas dengan buku jari dan kuku panjang."""
    pts = [Vector(p) for p in points]
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        k = r * (1 - 0.13 * i)
        sweep([a, a.lerp(b, 0.25), a.lerp(b, 0.7), b], [k * 1.1, k * 0.72, k * 0.66, k], mat, 9, 10)
        ball(a, k * 1.28, mat, (1, 0.92, 1), sub=2)
    way = (pts[-1] - pts[-2]).normalized()
    ball(pts[-1], r * 0.95, mat, sub=2)
    if claw:
        sweep([pts[-1], pts[-1] + way * claw * 0.5 + Vector((0, 0.004, 0)), pts[-1] + way * claw], [r * 0.95, r * 0.62, 0.0003], nail, 9, 8, (0.8, 1.1))


def flame(at, way, long, r, mat, seed, twist=1.0):
    """Lidah api kubur yang meliuk."""
    rng = random.Random(seed)
    at, way = Vector(at), Vector(way).normalized()
    u = way.orthogonal().normalized()
    v = way.cross(u)
    ph = rng.random() * 6
    pts = [at + way * long * t + (u * math.cos(ph + t * 5) + v * math.sin(ph + t * 5)) * long * 0.11 * t * twist for t in (0, 0.25, 0.5, 0.75, 1)]
    was = mark()
    sweep(pts, [r * 0.55, r, r * 0.72, r * 0.36, 0.0003], mat, 16, 7)
    tag(was, alive.bend(pts, tuple((u * 0.8 + v * 0.6) * long * 0.17), 0.08, 1.2, 4.0, ph, 11))


def shard(at, way, long, wide, mat, seed=0):
    """Serpihan tulang, tajam di kedua ujung."""
    rng = random.Random(seed)
    at, way = Vector(at), Vector(way).normalized()
    u = way.orthogonal().normalized()
    v = way.cross(u)
    bm = bmesh.new()
    k, a0 = 5, rng.random() * 6
    mid = [bm.verts.new(at + way * long * rng.uniform(-0.18, 0.12) + (u * math.cos(a0 + math.tau * i / k) + v * math.sin(a0 + math.tau * i / k)) * wide * rng.uniform(0.65, 1.15)) for i in range(k)]
    a, b = bm.verts.new(at - way * long * 0.5), bm.verts.new(at + way * long * 0.5)
    for i in range(k):
        bm.faces.new((a, mid[i], mid[(i + 1) % k]))
        bm.faces.new((b, mid[(i + 1) % k], mid[i]))
    ob = _add(bm, mat, wide * 0.05, 1)
    ob["flat"] = True
    return ob


def eyeball(at, r, look, m, iris, lid=None):
    """Mata melotot: bola putih, iris menyala, celah pupil, kelopak daging."""
    at, look = Vector(at), Vector(look).normalized()
    ball(at, r, m["eye"], sub=3)
    ball(at + look * r * 0.52, r * 0.62, iris, sub=2)
    e = tuple(look.to_track_quat("Z", "Y").to_euler())
    ball(at + look * r * 1.06, r * 0.30, m["black"], (0.45, 1.3, 0.55), e, sub=2)
    if lid:
        for q in (1, -1):
            ring(r * 1.02, r * 0.24, tuple(at + look * r * 0.12), lid, sides=26, tube=8, rot=tuple((look.to_track_quat("Z", "Y") @ Euler((q * 0.5, 0, 0)).to_quaternion()).to_euler()))


def spine(points, count, k0, k1, m, thorn=0.05, up=(0, 1, 0), wings=True):
    """Ruas tulang belakang dengan taju runcing dan sumsum menyala di dalamnya."""
    up = Vector(up)
    sweep(points, [0.011 * k0, 0.011 * k1], m["ecto"], 30, 8)
    for i, (at, way, side, over, t) in enumerate(along(points, count)):
        k = k0 + (k1 - k0) * t
        e = tuple((-way).to_track_quat("Z", "Y").to_euler())
        lathe([(-0.0145 * k, 0), (-0.0145 * k, 0.024 * k), (-0.010 * k, 0.027 * k), (0, 0.019 * k), (0.010 * k, 0.027 * k), (0.0145 * k, 0.024 * k), (0.0145 * k, 0)], m["bone"], tuple(at), sides=16, rot=e)
        spike(at + up * 0.017 * k, at + up * (0.017 + thorn * (1.15 if i % 2 else 0.85)) * k + way * 0.022 * k, 0.0095 * k, m["bone"], 7)
        if wings:
            cross = way.cross(up).normalized()
            for s in (1, -1):
                spike(at + cross * s * 0.018 * k, at + cross * s * 0.046 * k + up * 0.010 * k + way * 0.012 * k, 0.0072 * k, m["old"], 6)


def bandage(points, r, m, turns, wide=0.010):
    """Perban lusuh melilit sebuah batang."""
    path = along(points, 12 if kit.LOW else turns * 12, 60)
    sweep([at + (side * math.cos(t * turns * math.tau) + over * math.sin(t * turns * math.tau)) * (r(t) if callable(r) else r) for at, way, side, over, t in path], [wide, wide], m["wrap"], 0, 6, (1.0, 0.22), small=True)


def crown(at, r, m, rot=(0, 0, 0), points=8, tall=1.0, gem=None):
    """Mahkota raja: pita emas, ujung tajam, permata menyala. Terbuka ke +Y lokal."""
    e = Euler(rot).to_matrix()
    P = lambda x, y, z: Vector(at) + e @ Vector((x, y, z))
    lathe([(-r * 0.16, r * 0.98), (-r * 0.16, r * 1.08), (-r * 0.05, r * 1.10), (r * 0.10, r * 1.03), (r * 0.17, r * 1.10), (r * 0.22, r * 1.06), (r * 0.22, r * 0.96)], m["gold"], tuple(at), sides=30, rot=tuple((Euler(rot).to_matrix() @ Euler((math.pi / 2, 0, 0)).to_matrix()).to_euler()))
    for i in range(points):
        a = math.tau * i / points + math.pi / 2
        c, s = math.cos(a), math.sin(a)
        h = r * tall * (1.25 if i % 2 == 0 else 0.72)
        sweep([P(c * r * 1.04, r * 0.15, s * r * 1.04), P(c * r * 1.16, r * 0.15 + h * 0.5, s * r * 1.16), P(c * r * 1.10, r * 0.15 + h, s * r * 1.10)], [r * 0.20, r * 0.12, 0.0004], m["gold"], 9, 6, (1.15, 0.55))
        ball(P(c * r * 1.10, 0, s * r * 1.10), r * 0.11, gem or (m["ecto"] if i % 2 == 0 else m["hex"]), sub=2)


def crescent(center, big, wide, a0, a1, thick, mat, edge, x=0.0, power=0.8):
    """Bilah sabit dari busur (z, y): lebar di pangkal, lancip di ujung, mata pisau menyala."""
    n = 9 if kit.LOW else 26
    c = Vector(center)
    out, cut_ = [], []
    for i in range(n + 1):
        t = i / n
        a = a0 + (a1 - a0) * t
        d = Vector((math.cos(a), math.sin(a)))
        w = wide * (1 - t) ** power + 0.0008
        out.append(c + d * big)
        cut_.append(c + d * (big - w))
    plate([tuple(p) for p in out + cut_[::-1]], thick, mat, thick * 0.42, x)
    sweep([(x, p.y, p.x) for p in cut_], [thick * 0.42, thick * 0.36, 0.0006], edge, 0, 6, (1.0, 1.0))


def feather(at, way, long, wide, mat, up=(0, 1, 0)):
    """Bulu gagak compang-camping."""
    at, way = Vector(at), Vector(way).normalized()
    ob = sweep([at, at + way * long * 0.4 + Vector((0, 0.006, 0)), at + way * long * 0.8, at + way * long], [wide * 0.30, wide, wide * 0.72, 0.0004], mat, 14, 8, (1.0, 0.13), up=up, fn=lambda a, t: 1.0 - 0.20 * max(0, math.sin(t * 40)) * t)
    return ob


# --- Jari Lich: tangan tengkorak yang menunjuk dan menembak ---------------------------------

def pistol():
    m = palette()
    b, claw = m["bone"], Mat("3a2458", 0.22, wear="a47be0")
    # Telunjuk dan jari tengah = dua laras; ujungnya mengapit bola api kubur.
    for s, long in ((1, 0.0), (-1, 0.016)):
        was = mark()
        finger([(s * 0.021, 0.056, -0.012), (s * 0.025, 0.070, -0.115 - long * 0.4), (s * 0.023, 0.067, -0.200 - long * 0.7), (s * 0.019, 0.063, -0.268 - long)], 0.0165, b, claw, 0.075)
        for i, z in enumerate((-0.062, -0.158)):
            ring(0.0175 - 0.002 * i, 0.0046, (s * 0.024, 0.064 + 0.003 * i, z - long * 0.4), m["gold"], sides=24, tube=7)
            ball((s * 0.024, 0.084 + 0.001 * i, z - long * 0.4), 0.0072, m["ecto"] if (i + s) % 2 else m["hex"], sub=2)
        tag(was, alive.hinge((s * 0.021, 0.056, 0.0), (1, 0, 0), 0.02, s * 1.2, 0.2))
    was = mark()
    ball((0, 0.063, -0.300), 0.0155, m["pale"], sub=2)
    for i in range(3):
        ring(0.0225 + 0.003 * i, 0.0022, (0, 0.063, -0.300), m["ecto"] if i % 2 == 0 else m["hex"], sides=26, tube=5, rot=(0.6 * i, 0.9 * i + 0.4, 0))
    tag(was, alive.spin((0, 0.063, -0.300), (0.3, 0.4, 1), 2.4))
    for i in range(5):
        a = math.tau * i / 5
        flame((math.cos(a) * 0.009, 0.063 + math.sin(a) * 0.009, -0.306), (math.cos(a) * 0.32, 0.20 + math.sin(a) * 0.3, -1), 0.075 + 0.02 * (i % 3), 0.0085, m["ecto"] if i % 2 else m["pale"], i)
    # Jari manis dan kelingking melipat menjadi pelindung pelatuk; pelatuknya taring.
    finger([(0.022, 0.026, -0.006), (0.026, 0.006, -0.074), (0.024, -0.048, -0.070), (0.018, -0.056, -0.012)], 0.0135, b, claw, 0.034)
    finger([(-0.022, 0.026, 0.0), (-0.026, 0.004, -0.050), (-0.024, -0.044, -0.046), (-0.018, -0.054, 0.010)], 0.0125, b, claw, 0.030)
    spike((0, 0.0, 0.066), (0, -0.054, 0.050), 0.0085, m["gold"], 7, bend=(0, 0, -0.008))
    # Ibu jari terangkat seperti pelatuk belakang.
    was = mark()
    finger([(0.012, 0.070, 0.082), (0.016, 0.122, 0.074), (0.012, 0.166, 0.046)], 0.0155, b, claw, 0.042)
    tag(was, alive.hinge((0.012, 0.070, 0.082), (1, 0, 0), 0.10, 0.6))
    # Punggung tangan: daging busuk berurat menyala di antara tulang telapak.
    fuse([ball((0, 0.045, 0.040), 0.040, m["flesh"], (1.02, 0.86, 1.45)), ball((0, 0.030, 0.095), 0.034, m["flesh"], (0.92, 0.95, 1.2)), ball((0, 0.066, 0.030), 0.024, m["flesh"], (1.3, 0.7, 1.6))], 0.004, 3, m["flesh"], 5200, lambda p, n: noise.noise(p * 70) * 0.0035)
    for i, x in enumerate((-0.027, -0.010, 0.010, 0.027)):
        bone((x * 0.5, 0.050, 0.108), (x, 0.074 - abs(x) * 0.35, -0.006), 0.0076, b, 1.5, 9)
    # Mata raksasa di kedua sisi telapak: selalu mengawasi.
    for s in (1, -1):
        was = mark()
        eyeball((s * 0.040, 0.044, 0.046), 0.0275, (s * 0.92, 0.10, -0.42), m, m["ecto"] if s > 0 else m["hex"], m["sinew"])
        tag(was, alive.drift((s * 0.0016, 0.0022, 0.003), s, 3))
        for i in range(6):
            a = math.tau * i / 6 + 0.3
            o = Vector((s * 0.034, 0.044 + math.sin(a) * 0.031, 0.046 + math.cos(a) * 0.031))
            sweep([o, o + Vector((-s * 0.008, math.sin(a) * 0.014, math.cos(a) * 0.018)), o + Vector((-s * 0.022, math.sin(a) * 0.022, math.cos(a) * 0.032))], [0.0036, 0.0030, 0.0008], m["sinew"], 8, 6, small=True)
    # Mahkota duri di belakang pergelangan.
    for i in range(7):
        a = -1.25 + i * 0.42
        d = Vector((math.sin(a) * 0.75, math.cos(a), 0.62)).normalized()
        o = Vector((math.sin(a) * 0.024, 0.040 + math.cos(a) * 0.022, 0.108))
        was = mark()
        sweep([o, o + d * 0.052 + Vector((0, 0.004, 0.010)), o + d * (0.118 if i % 2 else 0.086) + Vector((0, 0.022, -0.004))], [0.0105, 0.0078, 0.0003], b if i % 2 else claw, 12, 8)
        tag(was, alive.hinge(o, (1, 0, 0), 0.06, i * 0.9))
    # Belenggu patah dengan tengkorak kecil bergantung.
    ring(0.037, 0.0092, (0, 0.012, 0.118), m["iron"], sides=34, tube=8, rot=(0.9, 0, 0), wide=1.5)
    for i in range(6):
        a = math.tau * i / 6
        p = Vector((0, 0.012, 0.118)) + Euler((0.9, 0, 0)).to_matrix() @ Vector((math.cos(a) * 0.044, math.sin(a) * 0.044, 0))
        ball(p, 0.0056, m["gold"], sub=1, small=True)
    was = mark()
    chain((-0.046, 0.0, 0.122), (-0.062, -0.082, 0.128), 5, m["iron"], 0.0085)
    skull((-0.063, -0.106, 0.128), 0.0175, b, m["black"], m["ecto"], tris=1500, rot=(0, -1.9, 0))
    tag(was, alive.hinge((-0.046, 0.0, 0.122), (0.4, 0, 1), 0.22, 0.4))
    # Gagang: dua tulang lengan dibalut perban.
    arm = [(0, 0.006, 0.112), (0, -0.075, 0.134), (0, -0.155, 0.156), (0, -0.222, 0.172)]
    for s in (1, -1):
        bone((s * 0.0135, 0.004, 0.112), (s * 0.0150, -0.214, 0.170), 0.0118, b)
    sweep(arm, [0.0175, 0.0165, 0.0185, 0.0165], m["flesh"], 18, 12, (0.9, 1.15))
    bandage([(0, -0.030, 0.121), (0, -0.090, 0.137), (0, -0.176, 0.160)], 0.0268, m, 7)
    was = mark()
    for i in range(3):
        o = Vector((0.012 - 0.012 * i, -0.170 - 0.008 * i, 0.176))
        tail = [o, o + Vector((0.004, -0.028, 0.030)), o + Vector((-0.006 + i * 0.006, -0.052, 0.068 + 0.012 * i))]
        sweep(tail, [0.0085, 0.0075, 0.0012], m["wrap"], 10, 6, (1.0, 0.16))
        tag(was, alive.bend(tail, (0.016, 0.004, 0.012), 0, 1.2, 2.4, i, 6))
        was = mark()
    # Pangkal: rahang kecil menggigit permata kutukan.
    was = mark()
    crystal((0, -0.222, 0.172), (0, -0.282, 0.188), 0.0165, m["ecto"], 6)
    tag(was, alive.spin((0, -0.25, 0.180), (0, 1, -0.27), 1.4))
    for i in range(6):
        a = math.tau * i / 6
        o = Vector((math.cos(a) * 0.021, -0.222, 0.172 + math.sin(a) * 0.021))
        sweep([o, o + Vector((math.cos(a) * 0.010, -0.022, math.sin(a) * 0.010)), o + Vector((-math.cos(a) * 0.006, -0.046, 0.010 - math.sin(a) * 0.006))], [0.0078, 0.0060, 0.0003], b, 9, 7)


# --- Rahang Kubur: mulut empat kelopak, tulang rusuk, dan peti mati --------------------------

def candle(at, tall, m, seed):
    x, y, z = at
    lathe([(0, 0), (0, 0.0135), (0.006, 0.0125), (tall - 0.004, 0.0105), (tall, 0.0085), (tall - 0.004, 0)], m["wax"], at, "y", 14)
    for i in range(4):
        a = i * 1.7 + seed
        sweep([(x + math.cos(a) * 0.0098, y + tall, z + math.sin(a) * 0.0098), (x + math.cos(a) * 0.0135, y + tall * 0.6, z + math.sin(a) * 0.0135), (x + math.cos(a) * 0.0145, y + tall * (0.12 + 0.2 * (i % 2)), z + math.sin(a) * 0.0145)], [0.0022, 0.0034, 0.0046], m["wax"], 7, 6, small=True)
    flame((x, y + tall, z), (0, 1, 0.25), 0.044, 0.0085, m["ecto"], seed, 0.6)


def shotgun():
    m = palette()
    b = m["bone"]
    horn = Mat("3a2458", 0.24, wear="9a6ee0")
    c = Vector((0, 0.030, 0))
    # Kerongkongan: daging bergelang tulang rawan.
    tube = [(0, 0.030, 0.02), (0, 0.032, -0.14), (0, 0.028, -0.30), (0, 0.030, -0.46), (0, 0.030, -0.53)]
    sweep(tube, [0.044, 0.046, 0.050, 0.056, 0.062], m["flesh"], 44, 18, fn=lambda a, t: 1 + 0.045 * math.sin(t * 95))
    for i, (at, way, side, over, t) in enumerate(along(tube, 11)):
        if i in (0, 10):
            continue
        r = 0.050 + 0.014 * t
        for s in (1, -1):
            arc = [at + Vector((math.sin(a) * r * s, math.cos(a) * r, 0)) for a in (0.35, 0.9, 1.5, 2.1, 2.6)]
            sweep(arc, [0.0052, 0.0082, 0.0088, 0.0074, 0.0012], b, 14, 8)
    # Empat kelopak rahang yang membuka seperti bunga pemakan bangkai.
    for k in range(4):
        a = math.pi / 4 + math.pi / 2 * k
        o = Vector((math.cos(a), math.sin(a), 0))
        q = Vector((-math.sin(a), math.cos(a), 0))
        P = lambda out, z, w=0.0: c + o * out + q * w + Vector((0, 0, z))
        bite = alive.hinge(P(0.050, -0.50), tuple(q), 0.20, 0.0 if k % 2 else 0.5)
        was = mark()
        petal = [P(0.050, -0.485), P(0.092, -0.560), P(0.128, -0.640), P(0.128, -0.715), P(0.092, -0.785)]
        fuse([sweep(petal, [0.030, 0.034, 0.031, 0.022, 0.008], b, 18, 12, (1.25, 0.52), up=tuple(o))]
             + [sweep([P(0.050, -0.50, w * 0.016), P(0.100, -0.575, w * 0.036), P(0.130, -0.655, w * 0.034), P(0.112, -0.750, w * 0.013)], [0.010, 0.012, 0.010, 0.005], b, 14, 8) for w in (1, -1)],
             0.0045, 3, b, 2300, lambda p, n: noise.noise(p * 65) * 0.0016)
        sweep([P(0.044, -0.50), P(0.076, -0.566), P(0.106, -0.640), P(0.104, -0.712)], [0.020, 0.022, 0.018, 0.004], m["flesh"], 14, 10, (1.25, 0.42), up=tuple(o))
        for i in range(7):
            t = i / 6
            for w in (1, -1):
                root = P(0.082 + 0.040 * math.sin(t * 2.5), -0.548 - t * 0.205, w * (0.034 - 0.024 * t ** 2))
                spike(root, root - o * (0.036 + 0.014 * (i % 2)) + Vector((0, 0, -0.012)), 0.0068, m["eye"], 6, bend=tuple(q * w * 0.004))
        spike(P(0.094, -0.775), P(0.034, -0.842), 0.0105, horn, 8, bend=tuple(o * 0.018))
        for i in range(3):
            spike(P(0.082 + 0.026 * i, -0.548 - 0.052 * i), P(0.132 + 0.026 * i, -0.520 - 0.052 * i), 0.0092, horn, 7)
        tag(was, bite)
    # Tenggorokan menyala dan tiga lidah berujung mata.
    ball((0, 0.030, -0.520), 0.045, m["ecto"], (1, 1, 1.3))
    for i in range(3):
        a = math.tau * i / 3 + 0.5
        d = Vector((math.cos(a), math.sin(a), 0))
        path = [c + d * 0.014 + Vector((0, 0, -0.53)), c + d * 0.034 + Vector((0, 0.008, -0.61)), c + d * 0.024 + Vector((0, -0.006, -0.69)), c + d * 0.052 + Vector((0, 0.010, -0.765))]
        was = mark()
        sweep(path, [0.0135, 0.0115, 0.0085, 0.0062], m["sinew"], 22, 9)
        ball(path[-1], 0.0125, m["eye"], sub=2)
        ball(path[-1] + Vector((0, 0, -0.0085)), 0.0072, m["hex"], sub=2)
        tag(was, alive.bend(path, tuple(d * 0.026 + Vector((0, 0.010, 0))), 0.05, 1.3, 3.0, i * 2.1, 6))
    for i in range(6):
        a = math.tau * i / 6
        flame((math.cos(a) * 0.022, 0.030 + math.sin(a) * 0.022, -0.55), (math.cos(a) * 0.20, 0.10 + math.sin(a) * 0.2, -1), 0.13 + 0.03 * (i % 3), 0.0105, m["ecto"] if i % 2 else m["pale"], i + 20)
    # Tengkorak hantu bertanduk menunggang di atas mulutnya.
    skull((0, 0.142, -0.395), 0.070, b, m["black"], m["ecto"], tris=6000, rot=(0.10, math.pi, 0))
    for s in (1, -1):
        ram = [(s * 0.045, 0.185, -0.375), (s * 0.098, 0.222, -0.330), (s * 0.140, 0.196, -0.270), (s * 0.146, 0.138, -0.270), (s * 0.122, 0.110, -0.325), (s * 0.108, 0.128, -0.372)]
        sweep(ram, [0.0225, 0.0215, 0.0185, 0.0145, 0.0090, 0.0004], horn, 46, 11, fn=lambda a, t: 1 + 0.12 * math.sin(t * 82))
        flame((s * 0.021, 0.160, -0.452), (s * 0.55, 0.85, 0.75), 0.085, 0.0082, m["ecto"], 9 + s)
    # Badan: sangkar rusuk memeluk jantung yang masih berdetak.
    back = [(0, 0.092, -0.300), (0, 0.098, -0.150), (0, 0.090, 0.0), (0, 0.066, 0.150), (0, 0.040, 0.235)]
    spine(back, 12, 0.92, 1.05, m, 0.044)
    was = mark()
    fuse([ball((0, 0.010, 0.055), 0.036, m["sinew"], (0.95, 1.15, 1.3)), ball((0.012, 0.030, 0.025), 0.022, m["sinew"]), ball((-0.012, 0.028, 0.080), 0.020, m["sinew"]), sweep([(0, 0.035, 0.05), (0.010, 0.058, 0.04), (0.0, 0.082, 0.06)], [0.012, 0.010, 0.009], m["sinew"], 8, 8)], 0.004, 3, m["flesh"], 3000, lambda p, n: noise.noise(p * 80) * 0.003)
    tag(was, alive.swell((0, 0.010, 0.055), 0.0075, 0, 7))
    for i in range(6):
        z = -0.060 + i * 0.042
        k = 1.0 - 0.05 * abs(i - 2)
        for s in (1, -1):
            rib = [(s * 0.012, 0.086 - 0.006 * i, z), (s * 0.066 * k, 0.060, z + 0.008), (s * 0.074 * k, 0.004, z), (s * 0.048 * k, -0.046, z - 0.010), (s * 0.010, -0.056, z - 0.016)]
            was = mark()
            sweep(rib, [0.0088, 0.0088, 0.0080, 0.0066, 0.0046], b, 18, 8, (1.25, 0.85))
            tag(was, alive.bend(rib, (s * 0.006, 0.001, 0), 0, 1.0, 0.0, -i * 0.3, 7))
    # Popor: peti mati kecil yang penghuninya hendak keluar.
    box_ = [(0.185, 0.044), (0.300, 0.084), (0.620, 0.046), (0.620, -0.078), (0.300, -0.116), (0.185, -0.062)]
    inner = [(z + (0.012 if z < 0.4 else -0.012), y * 0.84 - 0.003) for z, y in box_]
    plate(box_, 0.062, m["wood"], 0.0065, 0.0, 3)
    for s in (1, -1):
        plate(inner, 0.010, m["ecto"], 0.001, s * 0.034)
        was = mark()
        lid = [(z + 0.004, y * 0.98 + 0.002) for z, y in box_]
        plate(lid, 0.016, m["wood"], 0.0055, s * 0.050, 3)
        for z, h0, h1 in ((0.262, 0.066, -0.094), (0.405, 0.068, -0.100), (0.560, 0.050, -0.082)):
            box((0.0065, h0 - h1, 0.020), (s * 0.0595, (h0 + h1) / 2, z), m["iron"], 0.002)
            for y in (h0 - 0.012, h1 + 0.012):
                ball((s * 0.0635, y, z), 0.0056, m["gold"], sub=1, small=True)
        skull((s * 0.056, -0.008, 0.335), 0.027, m["gold"], m["black"], m["ecto"], side=s, tris=1700)
        for k in range(2):
            bone((s * 0.0605, -0.046 + 0.0 * k, 0.300 if k else 0.370), (s * 0.0605, -0.070, 0.370 if k else 0.300), 0.0050, m["gold"], 1.5, 8)
        tag(was, alive.hinge((s * 0.050, 0, 0.620), (0, s, 0), 0.055, 0.8 * s))
        # Jari-jari yang mencengkeram tepi peti dari dalam.
        for i in range(4):
            z = 0.440 + i * 0.024
            y = 0.074 - i * 0.003
            finger([(s * 0.036, y - 0.020, z), (s * 0.044, y + 0.010, z), (s * 0.063, y + 0.006, z), (s * 0.068, y - 0.014, z)], 0.0058, b, horn, 0.012)
    candle((0, 0.078, 0.300), 0.046, m, 1)
    candle((0.004, 0.068, 0.355), 0.030, m, 2)
    candle((-0.002, 0.050, 0.580), 0.038, m, 3)
    # Pompa: nisan bulat yang dicakar.
    lathe([(0, 0), (0, 0.025), (0.012, 0.031), (0.160, 0.031), (0.172, 0.025), (0.172, 0)], m["wood"], (0, -0.050, -0.292), sides=10)
    for z in (-0.306, -0.448):
        ring(0.0315, 0.0052, (0, -0.050, z), m["iron"], sides=24)
    for s in (1, -1):
        for i in range(3):
            z = -0.335 - i * 0.038
            finger([(s * 0.034, 0.004, z), (s * 0.052, -0.030, z), (s * 0.040, -0.074, z - 0.006), (s * 0.014, -0.088, z - 0.010)], 0.0082, b, horn, 0.022)
    # Gagang tulang paha berbalut perban.
    for s in (1, -1):
        bone((s * 0.010, -0.026, 0.170), (s * 0.011, -0.200, 0.232), 0.0145, b)
    bandage([(0, -0.055, 0.180), (0, -0.110, 0.199), (0, -0.170, 0.221)], 0.0290, m, 6)
    crystal((0, -0.198, 0.230), (0, -0.258, 0.252), 0.0165, m["hex"], 6)
    guard(0.05, -0.04, 0.12, 0.066, b)
    spike((0, -0.040, 0.115), (0, -0.092, 0.100), 0.0092, m["ecto"], 8, bend=(0, 0, -0.008))


# --- Gagak Penuai: burung bangkai, sabit kembar, dan arwah terkurung ---------------------------

def rifle():
    m = palette()
    b = m["bone"]
    beak = Mat("2c1c50", 0.2, wear="a07cf0", paint=shade("f0dcae", "2a1a4c", "z", -0.52, -0.62, 0.1, 40))
    # Tengkorak gagak: paruh panjang adalah moncong senjatanya.
    head = [ball((0, 0.040, -0.420), 0.052, b, (0.86, 0.90, 1.18)), ball((0, 0.036, -0.482), 0.036, b, (0.9, 0.82, 1.3))]
    for s in (1, -1):
        head += [sweep([(s * 0.016, 0.084, -0.400), (s * 0.040, 0.076, -0.448), (s * 0.026, 0.056, -0.505)], [0.009, 0.0125, 0.007], b, 9, 8), sweep([(s * 0.036, 0.010, -0.385), (s * 0.041, 0.006, -0.450), (s * 0.022, 0.018, -0.520)], [0.009, 0.0088, 0.006], b, 9, 8)]
    fuse(head, 0.0040, 3, b, 6200, lambda p, n: noise.noise(p * 70) * 0.0014)
    sweep([(0, 0.046, -0.490), (0, 0.056, -0.575), (0, 0.050, -0.665), (0, 0.030, -0.745), (0, -0.004, -0.800)], [0.0310, 0.0255, 0.0185, 0.0110, 0.0005], beak, 26, 14, (0.82, 0.92))
    was = mark()
    sweep([(0, 0.004, -0.440), (0, -0.006, -0.545), (0, -0.010, -0.650), (0, -0.014, -0.735)], [0.0245, 0.0205, 0.0135, 0.0004], beak, 20, 12, (0.86, 0.52))
    tongue = [(0, 0.012, -0.50), (0, 0.014, -0.60), (0, 0.004, -0.70)]
    sweep(tongue, [0.0085, 0.0075, 0.0006], m["sinew"], 14, 7, (1.3, 0.5))
    for s in (1, -1):
        for i in range(7):
            z = -0.545 - i * 0.026
            spike((s * (0.0150 - i * 0.0014), 0.000, z), (s * (0.0135 - i * 0.0013), 0.017, z - 0.007), 0.0040, m["eye"], 5)
    tag(was, alive.hinge((0, 0.008, -0.430), (-1, 0, 0), 0.10))
    cyl(0.0088, 0.18, (0, 0.020, -0.560), m["ecto"], sides=12)
    for s in (1, -1):
        ball((s * 0.036, 0.048, -0.446), 0.0205, m["black"], (0.7, 1, 1.05), sub=2)
        ball((s * 0.0430, 0.048, -0.450), 0.0118, m["ecto"], (0.75, 1, 1), sub=2)
        for i in range(2):
            flame((s * 0.046, 0.052, -0.446), (s * 0.42, 0.55 + 0.3 * i, 1.0), 0.115 - 0.03 * i, 0.0092, m["ecto"] if i else m["pale"], 5 + s + i * 7)
        ball((s * 0.0135, 0.068, -0.575), 0.0050, m["black"], (0.6, 0.7, 2.2), sub=1)
    # Jambul bulu gagak menyibak ke belakang.
    for i in range(13):
        a = -1.35 + i * 0.225
        d = Vector((math.sin(a) * 0.62, 0.30 + 0.42 * math.cos(a), 0.86)).normalized()
        o = Vector((math.sin(a) * 0.040, 0.046 + math.cos(a) * 0.036, -0.392 + 0.010 * (i % 2)))
        was = mark()
        feather(o, d, 0.165 + 0.045 * (i % 3), 0.0185, m["plume"] if i % 3 else m["cloth"], tuple(Vector((math.sin(a), math.cos(a), 0))))
        tag(was, alive.hinge(o, (math.cos(a), -math.sin(a), 0), 0.10, i * 0.7, 0.14))
    # Dua sabit raksasa: satu mencakar ke atas, satu menggantung ke bawah.
    was = mark()
    crescent((-0.255, 0.045), 0.215, 0.066, 0.42, 2.72, 0.0125, m["steel"], m["ecto"])
    for i in range(5):
        a = 0.62 + i * 0.36
        spike((0, 0.045 + math.sin(a) * 0.212, -0.255 + math.cos(a) * 0.212), (0, 0.045 + math.sin(a + 0.10) * 0.252, -0.255 + math.cos(a + 0.10) * 0.252), 0.0085, m["iron"], 6)
    tag(was, alive.hinge((0, 0.06, -0.06), (1, 0, 0), 0.030, 0))
    was = mark()
    crescent((-0.330, 0.020), 0.180, 0.056, -0.30, -2.42, 0.0115, m["steel"], m["hex"])
    tag(was, alive.hinge((0, 0.0, -0.17), (1, 0, 0), 0.030, 2.0))
    for p, e in (((0, 0.105, -0.062), 0.0), ((0, -0.028, -0.158), 0.0)):
        lathe([(-0.018, 0), (-0.018, 0.020), (-0.008, 0.026), (0.008, 0.026), (0.018, 0.020), (0.018, 0)], m["gold"], p, "x", 20)
        ball((0.018, p[1], p[2]), 0.0115, m["hex"], sub=2)
        ball((-0.018, p[1], p[2]), 0.0115, m["hex"], sub=2)
    # Tulang punggung sebagai rel.
    back = [(0, 0.036, -0.390), (0, 0.040, -0.250), (0, 0.040, -0.080), (0, 0.030, 0.090), (0, 0.020, 0.230)]
    spine(back, 16, 0.86, 1.12, m, 0.036)
    # Sangkar rusuk mengurung arwah yang menjerit.
    for i in range(7):
        z = -0.200 + i * 0.043
        k = math.sin((i + 1.2) / 8.4 * math.pi)
        for s in (1, -1):
            rib = [(s * 0.014, 0.036, z), (s * (0.036 + 0.036 * k), 0.022, z + 0.010), (s * (0.036 + 0.040 * k), -0.030, z + 0.004), (s * (0.018 + 0.026 * k), -0.070 - 0.014 * k, z - 0.008), (s * 0.004, -0.080 - 0.014 * k, z - 0.016)]
            was = mark()
            sweep(rib, [0.0080, 0.0078, 0.0070, 0.0058, 0.0040], b, 18, 8, (1.25, 0.85))
            tag(was, alive.bend(rib, (s * 0.006, 0.002, 0), 0, 1.0, 0.0, -i * 0.35, 4))
    was = mark()
    skull((0, -0.022, -0.095), 0.0285, m["pale"], m["black"], m["hex"], tris=2400, rot=(0.1, math.pi, 0))
    tag(was, alive.drift((0.004, 0.006, 0.020), 0, 4))
    for i in range(6):
        a = math.tau * i / 6
        flame((math.cos(a) * 0.016, -0.022 + math.sin(a) * 0.018, -0.080), (math.cos(a) * 0.16, math.sin(a) * 0.16 + 0.05, 1), 0.120 + 0.024 * (i % 2), 0.0118, m["ecto"], 30 + i)
    # Sayap tulang berbulu di sisi badan.
    for s in (1, -1):
        root = Vector((s * 0.026, 0.030, 0.090))
        elbow = Vector((s * 0.098, 0.098, 0.070))
        tip = Vector((s * 0.128, 0.088, 0.170))
        was = mark()
        bone(root, elbow, 0.0085, b)
        bone(elbow, tip, 0.0074, b)
        for i in range(8):
            t = i / 7
            o = elbow.lerp(tip, t) if i > 2 else root.lerp(elbow, 0.35 + 0.3 * i)
            d = Vector((s * (0.10 + 0.32 * t), -0.34 + 0.40 * t, 0.95)).normalized()
            feather(o, d, 0.120 + 0.085 * math.sin(t * 2.4), 0.0175, m["plume"] if i % 2 else m["cloth"], (s * 0.4, 1, 0))
        spike(elbow, elbow + Vector((s * 0.020, 0.046, -0.034)), 0.0085, beak, 7)
        tag(was, alive.hinge(root, (0.1, 0.3 * s, s), 0.16, 0, 0.2))
    # Popor: panggul dan dua tulang paha.
    for s in (1, -1):
        bone((s * 0.018, 0.014, 0.225), (s * 0.012, 0.030, 0.520), 0.0140, b)
        bone((s * 0.016, -0.018, 0.225), (s * 0.010, -0.092, 0.505), 0.0125, b)
        ball((s * 0.022, 0.0, 0.228), 0.028, b, (0.7, 1.35, 0.9))
    fuse([sweep([(0, 0.082, 0.548), (0, 0.040, 0.528), (0, -0.030, 0.522), (0, -0.100, 0.530), (0, -0.150, 0.552)], [0.012, 0.024, 0.021, 0.024, 0.010], b, 20, 12, (0.85, 1.15))] + [ball((0, y, 0.532), 0.024, b, (0.9, 1.3, 0.8)) for y in (0.040, -0.098)], 0.0045, 3, b, 2600, lambda p, n: noise.noise(p * 60) * 0.002)
    skull((0, -0.028, 0.555), 0.031, b, m["black"], m["ecto"], tris=2000, rot=(0, 0, 0))
    was = mark()
    sweep([(0, 0.012, 0.250), (0.004, -0.010, 0.330), (-0.004, -0.024, 0.410), (0, -0.030, 0.505)], [0.010, 0.0125, 0.0115, 0.0085], m["ecto"], 22, 8)
    tag(was, alive.crackle((0.0012, 0.0016, 0), 30, 8))
    # Lentera jiwa berayun di bawah popor.
    p = Vector((0, -0.158, 0.395))
    swing = lambda late: alive.hinge((0, -0.066, 0.390), (0.3, 0, 1), 0.20, late)
    was = mark()
    chain((0, -0.066, 0.390), p + Vector((0, 0.034, 0)), 5, m["iron"], 0.0072)
    lathe([(0, 0.0), (0.004, 0.020), (0.010, 0.024), (0.016, 0.024), (0.018, 0.0)], m["gold"], tuple(p + Vector((0, 0.018, 0))), "y", 16)
    lathe([(0, 0.0), (0.0, 0.024), (0.008, 0.024), (0.012, 0.018), (0.012, 0)], m["gold"], tuple(p - Vector((0, 0.042, 0))), "y", 16)
    for i in range(5):
        a = math.tau * i / 5
        d = Vector((math.cos(a), 0, math.sin(a)))
        sweep([p + d * 0.020 + Vector((0, 0.022, 0)), p + d * 0.028 - Vector((0, 0.008, 0)), p + d * 0.020 - Vector((0, 0.034, 0))], [0.0028, 0.0028, 0.0028], b, 8, 6)
    ball(p - Vector((0, 0.008, 0)), 0.0165, m["pale"], (1, 1.2, 1), sub=2)
    tag(was, swing(0))
    # Badan, gagang, dan genggaman depan.
    fuse([ball((0, 0.004, 0.130), 0.040, m["flesh"], (0.72, 1.0, 1.7)), ball((0, 0.004, 0.200), 0.034, m["flesh"], (0.8, 1.0, 1.2))], 0.0045, 3, m["flesh"], 2600, lambda p, n: noise.noise(p * 60) * 0.004)
    for s in (1, -1):
        was = mark()
        eyeball((s * 0.025, 0.010, 0.145), 0.0190, (s, 0.05, -0.35), m, m["hex"], m["sinew"])
        tag(was, alive.drift((s * 0.001, 0.0015, 0.002), s, 3))
        bone((s * 0.0095, -0.022, 0.152), (s * 0.0105, -0.206, 0.204), 0.0135, b)
    bandage([(0, -0.050, 0.160), (0, -0.110, 0.176), (0, -0.176, 0.195)], 0.0275, m, 6)
    crystal((0, -0.204, 0.202), (0, -0.262, 0.218), 0.0155, m["ecto"], 6)
    lathe([(0, 0), (0, 0.020), (0.010, 0.026), (0.080, 0.029), (0.150, 0.026), (0.160, 0.020), (0.160, 0)], m["wood"], (0, -0.056, -0.280), sides=8)
    for z in (-0.290, -0.362, -0.430):
        ring(0.0282, 0.0050, (0, -0.056, z), m["gold"], sides=22)
    for z in (-0.300, -0.420):
        for s in (1, -1):
            finger([(s * 0.014, 0.030, z), (s * 0.040, 0.006, z - 0.004), (s * 0.036, -0.052, z - 0.008), (s * 0.014, -0.086, z - 0.010)], 0.0095, b, beak, 0.016)
    guard(0.01, -0.04, 0.125, 0.064, b)
    spike((0, -0.036, 0.076), (0, -0.092, 0.060), 0.0088, m["ecto"], 6)


# --- Raja Kubur: singgasana kematian dengan enam laras tulang ------------------------------------

def minigun():
    m = palette()
    b = m["bone"]
    horn = Mat("3a2458", 0.22, wear="a47be0")
    # Enam laras: tulang paha raksasa bermoncong tengkorak yang memuntahkan api.
    was = mark()
    for i in range(6):
        a = math.tau * i / 6 + math.pi / 2
        d = Vector((math.cos(a), math.sin(a), 0))
        o = d * 0.074
        bone(o + Vector((0, 0, -0.030)), o + Vector((0, 0, -0.640)), 0.0200, b, 1.5, 11)
        for z in (-0.150, -0.265, -0.440, -0.535):
            ring(0.0185, 0.0046, tuple(o + Vector((0, 0, z))), m["gold"] if i % 2 else m["iron"], sides=18, tube=6)
        up = tuple((Matrix.Rotation(a - math.pi / 2, 3, "Z") @ Euler(FRONT).to_matrix()).to_euler())
        skull(tuple(o + Vector((0, 0, -0.672))), 0.0400, b, m["black"], m["ecto"] if i % 2 else m["hex"], tris=1900, rot=up)
        flame(o + Vector((0, 0, -0.700)) - d * 0.018, tuple(d * 0.10 + Vector((0, 0, -1))), 0.110 + 0.02 * (i % 2), 0.0125, m["ecto"] if i % 2 else m["pale"], i)
        spike(o + d * 0.024 + Vector((0, 0, -0.630)), o + d * 0.062 + Vector((0, 0, -0.700)), 0.0092, horn, 7, bend=tuple(d * 0.010))
    # Poros: tulang belakang menyala dililit arwah.
    lathe([(0, 0), (0, 0.034), (0.55, 0.026), (0.72, 0.020), (0.76, 0.0)], m["ecto"], (0, 0, 0.0), sides=14)
    for k in range(3):
        sweep([(math.cos(k * 2.094 + i * 0.52) * 0.036, math.sin(k * 2.094 + i * 0.52) * 0.036, -0.02 - i * 0.034) for i in range(21)], [0.0095, 0.0110, 0.0090, 0.0006], m["hex"] if k else m["pale"], 0, 7)
    # Gelang rahang: cincin besi berdiri gigi.
    for z in (-0.095, -0.350, -0.590):
        lathe([(0, 0.092), (0, 0.104), (0.006, 0.110), (0.022, 0.110), (0.028, 0.104), (0.028, 0.092)], m["iron"], (0, 0, z + 0.014), sides=48)
        for i in range(18):
            a = math.tau * (i + 0.5) / 18
            d = Vector((math.cos(a), math.sin(a), 0))
            spike(d * 0.106 + Vector((0, 0, z)), d * (0.146 if i % 3 == 0 else 0.128) + Vector((0, 0, z - 0.020)), 0.0092 if i % 3 == 0 else 0.0068, m["eye"] if i % 3 else horn, 6)
    tag(was, alive.spin((0, 0, 0), (0, 0, 1), 1.0))
    # Dua lengan raja memeluk laras.
    for s in (1, -1):
        bone((s * 0.112, 0.030, 0.100), (s * 0.204, 0.052, -0.080), 0.0165, b)
        bone((s * 0.204, 0.052, -0.080), (s * 0.160, 0.006, -0.225), 0.0140, b)
        ball((s * 0.204, 0.052, -0.080), 0.0235, m["gold"], sub=2)
        spike((s * 0.206, 0.058, -0.070), (s * 0.262, 0.112, -0.020), 0.0135, horn, 8, bend=(s * 0.012, 0, 0))
        for i in range(4):
            y0 = 0.034 - i * 0.020
            finger([(s * 0.160, y0, -0.236), (s * 0.166, y0 + 0.030, -0.286), (s * 0.128, y0 + 0.050, -0.318), (s * 0.106, y0 + 0.052, -0.326)], 0.0086, b, horn, 0.018)
        # Pelindung bahu tengkorak.
        skull((s * 0.128, 0.058, 0.118), 0.046, b, m["black"], m["ecto"], side=s, tris=2600)
        for i in range(3):
            spike((s * 0.128, 0.090, 0.092 + i * 0.028), (s * (0.158 + 0.012 * i), 0.150 - 0.012 * i, 0.098 + i * 0.050), 0.0108, horn, 7)
    # Rumah: peti mati raja, tutupnya berbingkai emas dengan rusuk menyala.
    case = [(-0.078, -0.062), (-0.100, 0.010), (-0.066, 0.086), (0.066, 0.086), (0.100, 0.010), (0.078, -0.062)]
    rail(case, -0.010, 0.345, m["wood"], 0.0085)
    big = [(x * 1.10, y * 1.10 - 0.001) for x, y in case]
    for z in (0.002, 0.160, 0.325):
        rail(big, z - 0.012, z + 0.012, m["gold"] if z != 0.160 else m["iron"], 0.0035)
    for s in (1, -1):
        for i in range(4):
            z = 0.045 + i * 0.028 + (0.045 if i > 1 else 0)
            sweep([(s * 0.074, 0.074, z), (s * 0.102, 0.012, z), (s * 0.084, -0.050, z)], [0.0062, 0.0088, 0.0062], m["ecto"], 10, 7)
    # Nisan di belakang dengan lambang tengkorak.
    slab = [(-0.088, -0.095), (-0.092, 0.050)] + [(math.cos(math.pi - math.pi * i / 10) * 0.092, 0.050 + math.sin(math.pi * i / 10) * 0.086) for i in range(1, 10)] + [(0.092, 0.050), (0.088, -0.095)]
    rail(slab, 0.342, 0.376, m["stone"], 0.0080)
    skull((0, 0.030, 0.378), 0.038, b, m["black"], m["ecto"], tris=2200, rot=(0, 0, 0))
    for s in (1, -1):
        bone((s * 0.052, -0.022, 0.384), (-s * 0.052, -0.066, 0.384), 0.0078, b)
    # Raja Kubur sendiri: tengkorak bermahkota di atas petinya.
    was = mark()
    skull((0, 0.166, 0.232), 0.076, b, m["black"], m["ecto"], tris=7000, rot=(0.10, math.pi, 0))
    crown((0, 0.216, 0.250), 0.064, m, (0.16, 0, 0), 8, 1.05)
    for s in (1, -1):
        sweep([(s * 0.060, 0.190, 0.262), (s * 0.120, 0.206, 0.282), (s * 0.166, 0.250, 0.262), (s * 0.172, 0.312, 0.214), (s * 0.148, 0.356, 0.170)], [0.0225, 0.0200, 0.0158, 0.0098, 0.0004], horn, 42, 11, fn=lambda a, t: 1 + 0.11 * math.sin(t * 78))
        for i in range(2):
            flame((s * 0.024, 0.186, 0.168), (s * (0.5 + 0.2 * i), 0.9, 0.55 + 0.3 * i), 0.118 - 0.03 * i, 0.0105, m["ecto"] if i else m["pale"], 60 + s + i * 5)
    for i in range(7):
        a = -0.9 + i * 0.3
        flame((math.sin(a) * 0.030, 0.225, 0.258), (math.sin(a) * 0.5, 1, 0.35), 0.125 + 0.03 * (i % 2), 0.0145, m["ecto"] if i % 2 else m["hex"], 80 + i)
    tag(was, alive.hinge((0, 0.095, 0.240), (1, 0, 0), 0.055, 0.0))
    # Jubah raja compang-camping di kedua sisi.
    for s in (1, -1):
        rows = []
        for k in range(7):
            t = k / 6
            row = []
            for i in range(9):
                u = i / 8
                rag = 0.040 * (0.5 + 0.5 * math.sin(i * 2.6)) * (t ** 3)
                row.append((s * (0.106 + 0.030 * t + 0.010 * math.sin(u * 9) * t), 0.026 - 0.190 * t + rag, 0.060 + u * 0.285 + 0.055 * t))
            rows.append(row)
        was = mark()
        sheet(rows, m["cloth"], 0.0036)
        tag(was, alive.fringe([(s * 0.106, 0.026, 0.05), (s * 0.106, 0.026, 0.36)], 0.2, (s * 0.020, 0.004, 0.016), 0.02, 5.0, s, 5))
        sweep([(s * 0.110, 0.030, 0.050), (s * 0.112, 0.032, 0.200), (s * 0.110, 0.030, 0.350)], [0.0075, 0.0075, 0.0075], m["gold"], 10, 7)
    # Sangkar amunisi: tengkorak kecil berdesakan di dalam rusuk.
    c = Vector((0, -0.112, 0.090))
    ball(c, 0.038, m["ecto"], (0.9, 0.9, 1.5))
    was = mark()
    for i in range(5):
        a = i * 1.25
        q = c + Vector((math.cos(a) * 0.036, math.sin(a) * 0.036, -0.052 + i * 0.026))
        skull(tuple(q), 0.0175, b, m["black"], m["hex"], tris=700, rot=(a, i * 1.3, 0))
    tag(was, alive.spin(c, (0, 0, 1), 0.8))
    for i in range(6):
        z = c.z - 0.070 + i * 0.028
        for s in (1, -1):
            sweep([(s * 0.012, -0.050, z), (s * 0.060, -0.074, z), (s * 0.066, -0.118, z), (s * 0.036, -0.166, z), (s * 0.004, -0.174, z)], [0.0076, 0.0076, 0.0070, 0.0062, 0.0050], b, 16, 8)
    # Pegangan atas: tulang belakang melengkung.
    for z, k in ((-0.115, 1), (0.085, -1)):
        bone((0, 0.092, z), (0, 0.184, z + k * 0.022), 0.0108, b)
        spike((0, 0.176, z + k * 0.018), (0, 0.226, z - k * 0.016), 0.0085, m["gold"], 7)
    lathe([(0, 0), (0, 0.0130), (0.006, 0.0175), (0.124, 0.0175), (0.130, 0.0130), (0.130, 0)], m["wood"], (0, 0.193, 0.050), sides=18)
    for i in range(7):
        ring(0.0180, 0.0030, (0, 0.193, 0.036 - i * 0.017), b, sides=18, tube=6)
    # Gagang: tangan kerangka membelit tulang.
    for s in (1, -1):
        bone((s * 0.012, -0.066, 0.268), (s * 0.013, -0.222, 0.318), 0.0160, b)
        for i in range(4):
            y = -0.104 - i * 0.027
            z = 0.284 + i * 0.0085
            finger([(s * 0.018, y, z + 0.040), (s * 0.033, y - 0.002, z + 0.010), (s * 0.026, y - 0.004, z - 0.020), (s * 0.008, y - 0.005, z - 0.030)], 0.0064, m["old"], horn, 0.0)
    skull((0, -0.246, 0.326), 0.029, m["gold"], m["black"], m["ecto"], tris=1900, rot=(0.5, math.pi, 0))
    guard(0.16, -0.084, 0.115, 0.07, m["gold"])
    spike((0, -0.086, 0.218), (0, -0.142, 0.200), 0.009, m["ecto"], 7, bend=(0, 0, -0.008))
    # Rantai berat bergantung dari peti ke gelang.
    for s in (1, -1):
        was = mark()
        chain((s * 0.122, 0.010, 0.330), (s * 0.166, -0.110, 0.225), 8, m["iron"], 0.0105)
        chain((s * 0.166, -0.110, 0.225), (s * 0.122, 0.010, 0.100), 8, m["iron"], 0.0105)
        tag(was, alive.fringe([(s * 0.112, -0.040, 0.32), (s * 0.112, -0.050, 0.12)], 0.09, (s * 0.012, 0.0, 0.006), 0.0, 1.0, s, 4))


BUILD = {"undead_pistol": pistol, "undead_shotgun": shotgun, "undead_rifle": rifle, "undead_minigun": minigun}
