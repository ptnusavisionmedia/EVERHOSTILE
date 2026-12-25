"""Senjata Arkana: benda dan makhluk gaib yang pecah, melayang, dan menyala."""
import kit
from beasts import *
from kit import _add, _lerp_list
from sea import guard


def palette():
    return dict(
        gold=Mat("f0c66c", 0.2, CLEAN, wear="fff0b8"),
        gold2=Mat("a98240", 0.36, CLEAN, wear="e2be78"),
        silver=Mat("d3dcea", 0.16, CLEAN, wear="ffffff"),
        iron=Mat("5c606e", 0.36, CLEAN, wear="a0a6b6"),
        ebony=Mat("43304f", 0.4, wear="6e5480"),
        hide=Mat("5e2c24", 0.72, wear="84473a"),
        bone=Mat("e4dac2", 0.46, wear="f6efdc"),
        old=Mat("b9aa88", 0.6, wear="d8cba8"),
        black=Mat("08070b", 0.95),
        bolt=Mat("5cc4ff", 0.1, TINTED, 1.0),
        storm=Mat("a47bff", 0.1, TINTED, 1.0),
        fire=Mat("ff7a1c", 0.1, TINTED, 1.0),
        ember=Mat("ffc23c", 0.1, TINTED, 1.0),
        frost=Mat("7fe6ff", 0.1, TINTED, 1.0),
        ice=Mat("bfe9fa", 0.1, PEARL),
        soul=Mat("4dff9e", 0.1, TINTED, 1.0),
        moon=Mat("cfe0ff", 0.1, TINTED, 1.0),
        violet=Mat("9a6cff", 0.1, TINTED, 1.0),
    )


def lightning(a, b, r, mat, seed, jag=0.018, steps=8):
    """Kilat bercabang yang patah-patah."""
    rng = random.Random(seed)
    a, b = Vector(a), Vector(b)
    pts = [a]
    for i in range(1, steps):
        pts.append(a.lerp(b, i / steps) + Vector([rng.uniform(-jag, jag) for _ in range(3)]))
    pts.append(b)
    was = mark()
    sweep(pts, [r, r * 0.9, r * 0.35], mat, 0, 5)
    if not kit.LOW:
        for i in range(2, steps - 1, 2):
            d = Vector([rng.uniform(-1, 1) for _ in range(3)]).normalized() * jag * 1.7
            sweep([pts[i], pts[i] + d, pts[i] + d * 1.5 + (b - a).normalized() * jag], [r * 0.6, r * 0.4, 0.0003], mat, 0, 4, small=True)
    tag(was, alive.crackle((r * 0.35, r * 0.45, 0)))


def zigzag(points, widths, thick, mat, bevel=0.004, x=0.0):
    """Bilah berbentuk kilat: garis tengah patah-patah (z, y) dengan lebar per titik."""
    left, right = [], []
    for i, p in enumerate(points):
        a, b = points[max(0, i - 1)], points[min(len(points) - 1, i + 1)]
        d = Vector((b[0] - a[0], b[1] - a[1])).normalized()
        w = widths[i] / 2
        left.append((p[0] - d.y * w, p[1] + d.x * w))
        right.append((p[0] + d.y * w, p[1] - d.x * w))
    return plate(left + right[::-1], thick, mat, bevel, x)


def arc_ring(at, r, thick, mat, rot, a0, a1, teeth=0, tooth=None, wide=2.4, steps=40):
    """Pecahan cincin gaib: pita melengkung dengan ujung runcing dan gigi runa."""
    e = Euler(rot).to_matrix()
    P = lambda a, q=1.0: Vector(at) + e @ Vector((math.cos(a) * r * q, math.sin(a) * r * q, 0))
    n = 14 if kit.LOW else steps
    sweep([P(a0 + (a1 - a0) * i / n) for i in range(n + 1)], [thick * 0.15, thick, thick, thick, thick * 0.15], mat, 0, 8, (wide, 0.8))
    for i in range(teeth):
        a = a0 + (a1 - a0) * (i + 0.5) / teeth
        spike(P(a, 1.02), P(a, 1.0 + thick * 3.2 / r), thick * 0.75, tooth or mat, 5)


def shard(at, way, long, wide, mat, seed=0):
    """Pecahan batu melayang, tajam di kedua ujung."""
    rng = random.Random(seed)
    at, way = Vector(at), Vector(way).normalized()
    u = way.orthogonal().normalized()
    v = way.cross(u)
    bm = bmesh.new()
    k = 5
    a0 = rng.random() * 6
    mid = [bm.verts.new(at + way * long * rng.uniform(-0.18, 0.12) + (u * math.cos(a0 + math.tau * i / k) + v * math.sin(a0 + math.tau * i / k)) * wide * rng.uniform(0.65, 1.15)) for i in range(k)]
    a, b = bm.verts.new(at - way * long * 0.5), bm.verts.new(at + way * long * 0.5)
    for i in range(k):
        bm.faces.new((a, mid[i], mid[(i + 1) % k]))
        bm.faces.new((b, mid[(i + 1) % k], mid[i]))
    ob = _add(bm, mat, wide * 0.05, 1)
    ob["flat"] = True
    return ob


def flame(at, way, long, r, mat, seed, twist=1.0):
    """Lidah api atau arwah yang meliuk."""
    rng = random.Random(seed)
    at, way = Vector(at), Vector(way).normalized()
    u = way.orthogonal().normalized()
    v = way.cross(u)
    ph = rng.random() * 6
    pts = [at + way * long * t + (u * math.cos(ph + t * 5) + v * math.sin(ph + t * 5)) * long * 0.11 * t * twist for t in (0, 0.25, 0.5, 0.75, 1)]
    was = mark()
    sweep(pts, [r * 0.55, r, r * 0.72, r * 0.36, 0.0003], mat, 16, 7)
    tag(was, alive.bend(pts, tuple((u * 0.8 + v * 0.6) * long * 0.17), 0.08, 1.2, 4.0, ph, 11))


# --- Tongkat Petir: inti badai dalam cincin pecah --------------------------------------

def pistol():
    m = palette()
    rock = Mat("3c3a63", 0.3, TINTED, wear="8f8cff", paint=magma("23203f", "4a4684", "8fd8ff", 0.03, 0.09))
    c = Vector((0, 0.062, 0.045))
    # Inti: bintang badai.
    was = mark()
    ball(c, 0.027, m["bolt"])
    for i in range(14):
        y = 1 - 2 * (i + 0.5) / 14
        q = math.sqrt(1 - y * y)
        d = Vector((math.cos(i * 2.4) * q, y, math.sin(i * 2.4) * q))
        crystal(c + d * 0.018, c + d * (0.046 + 0.012 * (i % 3)), 0.0075, m["storm"] if i % 2 else m["bolt"], 5)
    tag(was, alive.spin(c, (0.25, 1, 0.15), 1.6))
    # Tiga cincin gaib yang pecah dan miring ke segala arah.
    was = mark()
    arc_ring(c, 0.074, 0.0068, m["gold"], (0.35, 1.25, 0), 0.4, 5.4, 13)
    tag(was, alive.spin(c, alive.facing((0.35, 1.25, 0)), 1.1))
    was = mark()
    arc_ring(c, 0.092, 0.0058, m["silver"], (1.0, 1.0, 0.4), 1.2, 4.4, 9)
    arc_ring(c, 0.092, 0.0058, m["silver"], (1.0, 1.0, 0.4), 4.8, 6.9, 6)
    tag(was, alive.spin(c, alive.facing((1.0, 1.0, 0.4)), -0.8))
    was = mark()
    arc_ring(c, 0.106, 0.0062, m["gold"], (-0.25, 1.75, 0.2), -0.5, 2.5, 9)
    arc_ring(c, 0.106, 0.0062, m["gold"], (-0.25, 1.75, 0.2), 2.9, 3.7, 3)
    tag(was, alive.spin(c, alive.facing((-0.25, 1.75, 0.2)), 0.6))
    # Laras: dua bilah kilat raksasa yang tidak saling menyentuh.
    was = mark()
    # Dua bilah membuka dan menutup; ujung depannya tetap di garis tembak.
    gap = lambda p: np.stack([p[:, 0] * 0, np.sign(p[:, 1] - 0.062) * 0.008 * alive.smooth(p[:, 2], -0.34, -0.2), p[:, 0] * 0], 1)
    zigzag([(-0.02, 0.105), (-0.075, 0.134), (-0.095, 0.1), (-0.165, 0.142), (-0.185, 0.098), (-0.255, 0.122), (-0.27, 0.088), (-0.355, 0.076)], [0.012, 0.034, 0.032, 0.034, 0.028, 0.026, 0.02, 0.0015], 0.021, rock, 0.0055)
    zigzag([(-0.02, 0.02), (-0.06, -0.012), (-0.085, 0.024), (-0.14, -0.014), (-0.16, 0.028), (-0.225, 0.002), (-0.24, 0.034), (-0.325, 0.046)], [0.012, 0.03, 0.028, 0.03, 0.024, 0.022, 0.018, 0.0015], 0.021, rock, 0.0055)
    for s in (1, -1):
        sweep([(s * 0.0115, 0.105, -0.022), (s * 0.0115, 0.134, -0.075), (s * 0.0115, 0.1, -0.095), (s * 0.0115, 0.142, -0.165), (s * 0.0115, 0.098, -0.185), (s * 0.0115, 0.122, -0.255), (s * 0.0115, 0.088, -0.27), (s * 0.007, 0.077, -0.345)], [0.0028, 0.0034, 0.0028, 0.0006], m["gold"], 0, 5)
        sweep([(s * 0.0115, 0.02, -0.022), (s * 0.0115, -0.012, -0.06), (s * 0.0115, 0.024, -0.085), (s * 0.0115, -0.014, -0.14), (s * 0.0115, 0.028, -0.16), (s * 0.0115, 0.002, -0.225), (s * 0.0115, 0.034, -0.24), (s * 0.007, 0.045, -0.315)], [0.0028, 0.0034, 0.0028, 0.0006], m["gold"], 0, 5)
    tag(was, alive.drift(gap, 0, 4))
    # Kilat di antara kedua bilah, dan pecahan yang melayang di jalurnya.
    lightning((0, 0.062, 0.0), (0, 0.062, -0.33), 0.0068, m["bolt"], 3, 0.011, 13)
    for i in range(6):
        z = -0.055 - i * 0.048
        lightning((0, 0.108 - 0.004 * i, z), (0, 0.018 + 0.005 * i, z - 0.02), 0.0026, m["storm"], 30 + i, 0.009, 6)
    for i in range(9):
        a = i * 2.4
        was = mark()
        shard((math.cos(a) * 0.036, 0.062 + math.sin(a) * 0.042, -0.06 - i * 0.03), (math.cos(a) * 0.3, 0.2 * math.sin(a), -1), 0.034 + 0.01 * (i % 3), 0.0068, m["storm"] if i % 3 == 0 else rock, i)
        tag(was, alive.drift((math.cos(a) * 0.01, math.sin(a) * 0.01, 0.014), i * 1.3, 4))
    # Surai kilat di belakang: bilah-bilah petir yang meledak ke atas dan ke belakang.
    for i, (a, long) in enumerate(((0.35, 0.13), (0.7, 0.18), (1.05, 0.165), (1.4, 0.13), (1.72, 0.09))):
        o = Vector((0.07, 0.085)) + Vector((math.sin(a), math.cos(a))) * 0.05
        d = Vector((math.sin(a), math.cos(a)))
        n = Vector((d.y, -d.x))
        k = [o, o + d * long * 0.4 + n * 0.017, o + d * long * 0.42 - n * 0.012, o + d * long * 0.74 + n * 0.01, o + d * long * 0.75 - n * 0.008, o + d * long]
        was = mark()
        zigzag([(p.x, p.y) for p in k], [0.017, 0.022, 0.019, 0.014, 0.012, 0.001], 0.011, m["gold"] if i % 2 == 0 else rock, 0.0035, 0.009 * (1 if i % 2 else -1))
        tag(was, alive.hinge((0, 0.085, 0.07), (1, 0, 0), 0.07, i * 1.1), alive.drift((0, d.y * 0.012, d.x * 0.012), i * 1.1, 4))
    # Gagang pecah tiga, disatukan arus petir.
    lightning((0, 0.0, 0.118), (0, -0.23, 0.17), 0.009, m["bolt"], 8, 0.005, 9)
    for k, (y0, y1) in enumerate(((0.012, -0.066), (-0.078, -0.142), (-0.154, -0.222))):
        z0, z1 = 0.13 - y0 * 0.17, 0.13 - y1 * 0.17
        plate([(z0 - 0.042, y0 - 0.01), (z0 - 0.01, y0 + 0.006), (z0 + 0.04, y0 - 0.006), (z1 + 0.044, y1 + 0.008), (z1 + 0.012, y1 - 0.007), (z1 - 0.036, y1 + 0.004)], 0.044, rock, 0.0085, 0, 3)
        for s in (1, -1):
            zigzag([(z0 - 0.024, y0 - 0.016), (z0 + 0.014, (y0 * 0.6 + y1 * 0.4)), (z1 - 0.012, (y0 * 0.45 + y1 * 0.55)), (z1 + 0.024, y1 + 0.014)], [0.002, 0.0085, 0.0085, 0.002], 0.004, m["gold"], 0.001, s * 0.0225)
    was = mark()
    crystal((0, -0.215, 0.168), (0, -0.282, 0.182), 0.0165, m["bolt"], 6)
    for i in range(5):
        a = math.tau * i / 5
        shard((math.cos(a) * 0.03, -0.238 - 0.004 * (i % 2), 0.172 + math.sin(a) * 0.03), (math.cos(a) * 0.3, -1, math.sin(a) * 0.3), 0.034, 0.0062, m["gold"], 60 + i)
    tag(was, alive.spin((0, 0, 0.172), (0, 1, 0), 1.8))
    # Pelindung pelatuk patah-patah.
    sweep([(0, -0.004, 0.0), (0, -0.05, 0.012), (0, -0.04, 0.03), (0, -0.082, 0.052), (0, -0.07, 0.088), (0, -0.05, 0.108)], [0.0062, 0.0068, 0.0062], m["gold"], 0, 6, (1.4, 0.9))
    spike((0, 0.0, 0.066), (0, -0.05, 0.05), 0.0088, m["storm"], 6)


# --- Naga Api: hydra magma berkepala tiga -------------------------------------------------

def shotgun():
    m = palette()
    rock = Mat("4a2420", 0.42, TINTED, paint=magma("1c1214", "5a2a22", "ff8a1e", 0.03, 0.13))
    head = Mat("4a2420", 0.38, TINTED, paint=magma("4a1a18", "b03a22", "ff9a2a", 0.036, 0.085))
    horn = Mat("3a262a", 0.24, wear="a86a4e")
    plates = Mat("7a2a20", 0.28, wear="e07a48", paint=shade("2c1518", "9a3524", "Y", 0.15, 0.95, 0.35, 40))
    wing = Mat("e0481a", 0.36, TINTED, paint=lambda p, n, c: np.append(np.array([0.36, 0.06, 0.04]) + (np.array([1.0, 0.5, 0.1]) - np.array([0.36, 0.06, 0.04])) * min(1, max(0, (p.y - 0.06) / 0.17 + 0.3 * noise.noise(p * 40))), min(0.85, max(0.0, (p.y - 0.1) / 0.17 + 0.35 * noise.noise(p * 55)))))
    # Tiga kepala: satu besar di tengah, dua meliuk di samping.
    dragon_head((0, 0.012, -0.55), 0.86, head, head, m["bone"], m["ember"], horn, 10000, 0.0032, 1.3)
    necks = []
    for s, pos, rot, k in ((1, (0.1, 0.2, -0.42), (0.1, -0.2, -0.12), 0.56), (-1, (-0.11, 0.185, -0.2), (0.2, 0.32, 0.16), 0.52)):
        was = mark()
        with moved(pos, rot, k):
            dragon_head((0, 0, 0), 1.0, head, head, m["bone"], m["ember"], horn, 5200, 0.004, 1.3)
            ball((0, 0.008, -0.04), 0.036, m["fire"], (1.1, 0.85, 1.9))
            for i in range(4):
                flame((0.01 * (i - 1.5), 0.004, -0.1), (0.14 * (i - 1.5), 0.06, -1), 0.24 + 0.05 * (i % 2), 0.0165, m["fire"] if i % 2 else m["ember"], 40 + i)
        tag(was, alive.drift((0.026, 0.016 * s, 0.01), s * 1.4 - 1.4, 4))
        d = Euler(rot).to_matrix() @ Vector((0, 0.03, 0.12))
        necks.append([(s * 0.03, 0.03, 0.0), (s * 0.08, 0.075, 0.0 if s < 0 else -0.09), (s * 0.095, 0.15, -0.02 if s < 0 else -0.2), tuple(Vector(pos) + d * k * 1.2), tuple(Vector(pos) + d * k * 0.4)])
    mid = [(0, 0.022, 0.0), (0, 0.034, -0.15), (0, 0.022, -0.3), (0, 0.026, -0.44), (0, 0.03, -0.54)]
    for k, (pts, rr) in enumerate(((mid, [0.056, 0.05, 0.044, 0.044, 0.047]), (necks[0], [0.036, 0.034, 0.03, 0.026, 0.025]), (necks[1], [0.036, 0.033, 0.029, 0.025, 0.024]))):
        was = mark()
        sweep(pts, rr, rock, 60, 18)
        scales_on(pts, rr, plates, 0.024 if k == 0 else 0.019, 9 if k == 0 else 7, 0.0055, steps=100)
        thorns(pts, 13, 0.05 if k == 0 else 0.03, horn, turn=math.pi / 2 if pts is not mid else -math.pi / 2, lean=-0.7, radius=lambda t, q=rr: _lerp_list(q, t), start=0.08, end=0.95)
        thorns(pts, 13, 0.05 if k == 0 else 0.03, horn, turn=math.pi / 2, lean=-0.7, radius=lambda t, q=rr: _lerp_list(q, t), start=0.08, end=0.95) if k == 0 else None
        tag(was, alive.bend(pts, (0.0, 0.0, 0.0) if k == 0 else (0.026, 0.016 * (1 if k == 1 else -1), 0.01), 0, 1.5, 1.4, 1.4 if k == 1 else -1.4, 4))
    # Api menyembur dari kepala tengah.
    ball((0, 0.018, -0.58), 0.031, m["fire"], (1.1, 0.85, 1.9))
    for i in range(7):
        a = math.tau * i / 7
        flame((math.cos(a) * 0.016, 0.02 + math.sin(a) * 0.011, -0.62), (math.cos(a) * 0.16, 0.05 + math.sin(a) * 0.14, -1), 0.17 + 0.035 * (i % 3), 0.0115, m["fire"] if i % 2 else m["ember"], i)
    # Jantung gunung api: badan batu retak dengan kawah menyala.
    fuse([ball((0, 0.02, 0.06), 0.072, rock, (0.85, 0.95, 1.7)), ball((0, 0.05, 0.0), 0.058, rock, (1.0, 0.9, 1.3)), ball((0, 0.02, 0.17), 0.052, rock, (0.85, 0.95, 1.4))], 0.0045, 2, rock, 6500, lambda p, n: noise.noise(p * 60) * 0.0045)
    for s in (1, -1):
        was = mark()
        ball((s * 0.052, 0.022, 0.07), 0.027, m["ember"], (0.6, 1, 1.15))
        tag(was, alive.swell((0, 0.022, 0.07), 0.005, 0, 6))
        for i in range(9):
            a = math.tau * i / 9
            u, v = math.cos(a), math.sin(a)
            shard((s * 0.063, 0.022 + u * 0.034, 0.07 + v * 0.038), (s * 0.5, u, v), 0.042, 0.0105, horn, i + 20)
        # Sayap api yang mengembang ke atas.
        root = Vector((s * 0.045, 0.07, 0.02))
        elbow = Vector((s * 0.12, 0.155, 0.005))
        was = mark()
        ribs = []
        for i in range(6):
            t = i / 5
            a = 0.1 + t * 1.55
            tip = elbow + Vector((s * (0.1 - 0.03 * t), math.cos(a) * 0.125, math.sin(a) * 0.17 + 0.012))
            ribs.append([elbow - (elbow - root) * t * 0.6, elbow.lerp(tip, 0.5) + Vector((s * 0.022, 0.014, 0)), tip])
        fan(ribs, wing, 0.0028, 0.3, 7)
        sweep([root, root.lerp(elbow, 0.5) + Vector((s * 0.02, 0, -0.012)), elbow], [0.016, 0.0125, 0.0105], rock, 12, 10)
        for r in ribs:
            sweep(r, [0.0085, 0.0058, 0.0005], horn, 13, 7)
        spike(elbow, elbow + Vector((s * 0.012, 0.045, -0.05)), 0.0088, m["bone"], 7, bend=(0, 0.012, 0))
        tag(was, alive.hinge(root, (0.2, 0.25 * s, s), 0.24, 0, 0.16))
    # Ekor bergelombang sebagai popor, berujung bilah tulang.
    tail = [(0, 0.03, 0.17), (0, 0.05, 0.255), (0, 0.022, 0.34), (0, -0.045, 0.415), (0, -0.075, 0.5), (0, -0.045, 0.565)]
    rr = [0.045, 0.036, 0.03, 0.026, 0.021, 0.014]
    was = mark()
    lash = alive.bend(tail, (0.045, 0.01, 0), 0.12, 1.5, 2.6, 0, 4)
    sweep(tail, rr, rock, 60, 16)
    scales_on(tail, rr, plates, 0.021, 8, 0.0055, steps=90)
    thorns(tail, 13, 0.04, horn, turn=math.pi / 2, lean=0.8, radius=lambda t: _lerp_list(rr, t), start=0.02)
    plate(soft([(0.55, -0.05), (0.558, 0.0), (0.6, 0.062), (0.634, 0.075), (0.622, 0.01), (0.634, -0.05), (0.622, -0.11), (0.636, -0.175), (0.596, -0.15), (0.556, -0.095)], 1, 0.14), 0.024, horn, 0.0105, seg=3)
    for s in (1, -1):
        zigzag([(0.572, -0.05), (0.598, 0.0), (0.603, 0.03), (0.622, 0.06)], [0.012, 0.0085, 0.006, 0.0008], 0.004, m["fire"], 0.0008, s * 0.0112)
        zigzag([(0.572, -0.05), (0.596, -0.095), (0.601, -0.125), (0.62, -0.16)], [0.012, 0.0085, 0.006, 0.0008], 0.004, m["fire"], 0.0008, s * 0.0112)
    tag(was, lash)
    # Pompa obsidian yang dicengkeram cakar; gagang kaki naga.
    lathe([(0, 0), (0, 0.024), (0.014, 0.029), (0.09, 0.033), (0.166, 0.029), (0.18, 0.024), (0.18, 0)], rock, (0, -0.05, -0.29), sides=9)
    for s in (1, -1):
        for i in range(3):
            z = -0.315 - i * 0.056
            sweep([(s * 0.026, 0.0, z), (s * 0.05, -0.028, z - 0.004), (s * 0.04, -0.066, z - 0.012)], [0.0125, 0.0115, 0.0085], plates, 10, 8)
            spike((s * 0.04, -0.064, z - 0.012), (s * 0.012, -0.1, z - 0.034), 0.0088, m["bone"], 7, bend=(s * 0.008, -0.004, 0))
    leg = [(0, -0.02, 0.175), (0, -0.08, 0.2), (0, -0.15, 0.226), (0, -0.182, 0.234)]
    sweep(leg, [0.04, 0.031, 0.028, 0.034], rock, 26, 14, (0.72, 1.08))
    scales_on(leg, [0.04, 0.031, 0.028, 0.034], plates, 0.018, 8, 0.0035, steps=40)
    for i in range(4):
        a = -0.9 + i * 0.6
        sweep([(math.sin(a) * 0.02, -0.176, 0.225 - math.cos(a) * 0.015), (math.sin(a) * 0.044, -0.186, 0.222 - math.cos(a) * 0.05), (math.sin(a) * 0.05, -0.214, 0.22 - math.cos(a) * 0.064)], [0.0135, 0.0105, 0.0005], horn, 10, 8)
    ball((0, -0.205, 0.215), 0.0175, m["ember"])
    guard(0.05, -0.04, 0.12, 0.066, horn)
    spike((0, -0.04, 0.115), (0, -0.092, 0.1), 0.0092, m["fire"], 8, bend=(0, 0, -0.008))
    # Bara melayang.
    for i in range(12):
        a = i * 2.4
        was = mark()
        shard((math.cos(a) * 0.09, 0.09 + 0.08 * math.sin(a), -0.02 - i * 0.045), (math.sin(a), 1, math.cos(a)), 0.016, 0.0046, m["ember"], 90 + i)
        tag(was, alive.drift((0.008 * math.sin(a), 0.022, 0.012), a, 3))


# --- Busur Silang Es: tengkorak rusa iblis ---------------------------------------------------

def rifle():
    m = palette()
    rng = random.Random(21)
    bone = Mat("dfe9f0", 0.3, wear="ffffff", paint=shade("7f9fc0", "f2f8fc", "Y", 0.1, 0.75, 0.3, 40))
    dark = Mat("1b2c4a", 0.4, paint=shade("0c1526", "34567f", "Y", 0.1, 0.9, 0.2, 40))
    horn = Mat("cfeaf8", 0.12, PEARL, paint=shade("4f8fd0", "f2fdff", "y", -0.02, 0.26, 0.2))
    # Tengkorak panjang menghadap ke depan.
    with moved((0, 0.03, -0.6), (0.05, 0, 0), 1.0):
        top = [ball((0, 0.03, 0.03), 0.054, bone, (0.95, 0.92, 1.25)), sweep([(0, 0.035, 0.0), (0, 0.03, -0.09), (0, 0.012, -0.18), (0, 0.0, -0.245)], [0.05, 0.035, 0.026, 0.0155], bone, 16, 14, (0.98, 0.86))]
        for s in (1, -1):
            top += [sweep([(s * 0.022, 0.066, 0.03), (s * 0.047, 0.06, -0.02), (s * 0.034, 0.042, -0.075)], [0.0125, 0.0155, 0.007], bone, 10, 8), sweep([(s * 0.047, 0.03, 0.05), (s * 0.053, 0.012, -0.02), (s * 0.03, 0.002, -0.095)], [0.0105, 0.0125, 0.008], bone, 10, 8), sweep([(s * 0.014, 0.018, -0.15), (s * 0.017, 0.002, -0.215), (s * 0.008, -0.01, -0.255)], [0.009, 0.0085, 0.005], bone, 8, 7)]
        fuse(top, 0.0042, 3, bone, 7500, lambda p, n: noise.noise(p * 70) * 0.0014 - 0.0022 * max(0, 1 - abs(noise.noise(p * 26)) * 14))
        was = mark()
        jaw = alive.hinge((0, 0.0, 0.045), (-1, 0, 0), 0.12)
        fuse([sweep([(s * 0.042, 0.004, 0.045), (s * 0.04, -0.042, 0.02), (s * 0.026, -0.056, -0.09), (s * 0.01, -0.06, -0.2)], [0.011, 0.0145, 0.0105, 0.0062], bone, 16, 8) for s in (1, -1)] + [ball((0, -0.06, -0.2), 0.013, bone, (1.2, 0.7, 1.4))], 0.004, 3, bone, 2600)
        tag(was, jaw)
        for s in (1, -1):
            ball((s * 0.041, 0.034, -0.022), 0.0185, m["black"], (0.7, 1, 1.15), sub=2)
            ball((s * 0.0485, 0.034, -0.026), 0.0098, m["frost"], (0.7, 1, 1), sub=2)
            flame((s * 0.05, 0.036, -0.022), (s * 0.45, 0.7, 0.9), 0.095, 0.0085, m["frost"], 5 + s)
            ball((s * 0.011, 0.014, -0.225), 0.0088, m["black"], (0.6, 0.8, 1.9), sub=2)
            for i in range(9):
                t = i / 8
                z = -0.07 - t * 0.165
                x = s * (0.031 - 0.021 * t)
                spike((x, 0.0 - 0.008 * t, z), (x * 0.95, -0.026 - 0.008 * t - 0.022 * (i == 7), z - 0.003), 0.0054, bone, 5)
                was = mark()
                spike((x * 0.92, -0.05 - 0.004 * t, z + 0.012), (x * 0.9, -0.03 - 0.005 * t, z + 0.008), 0.0048, bone, 5)
                tag(was, jaw)
    # Empat tanduk es bercabang: dua ke atas, dua ke bawah. Itulah busurnya.
    tips = []
    for s in (1, -1):
        # Keempat tanduk melentur bersama talinya, seperti busur yang ditarik pelan.
        flex = alive.fringe([(0, 0.03, -0.7), (0, 0.03, 0.1)], 0.3, lambda p: np.stack([p[:, 0] * -0.05, p[:, 1] * -0.05, np.full(len(p), 0.026)], 1), 0.04, 0, 0, 3)
        for up, beam, rr in ((1, [(s * 0.03, 0.095, -0.575), (s * 0.085, 0.15, -0.62), (s * 0.175, 0.185, -0.6), (s * 0.245, 0.225, -0.5), (s * 0.262, 0.27, -0.39)], [0.0185, 0.0165, 0.0135, 0.0095, 0.0008]),
                             (-1, [(s * 0.038, 0.0, -0.57), (s * 0.095, -0.05, -0.62), (s * 0.17, -0.09, -0.585), (s * 0.215, -0.135, -0.48), (s * 0.22, -0.165, -0.38)], [0.0155, 0.0135, 0.0105, 0.0075, 0.0008])):
            was = mark()
            sweep(beam, rr, horn, 54, 11, fn=lambda a, t: 1 + 0.1 * math.sin(a * 5 + t * 24) + 0.05 * math.sin(t * 90))
            for i, (at, way, side, over, t) in enumerate(along(beam, 9)):
                if i in (0, 8):
                    continue
                r = _lerp_list(rr, t)
                d = (Vector((s * 0.1, up * 0.9, -0.55 + 0.25 * (i % 2))) + way * 0.5).normalized()
                long = (0.115 if i % 2 else 0.062) * (1.05 - 0.4 * t)
                sweep([at, at + d * long * 0.5 + way * 0.012, at + d * long + way * 0.004 + Vector((0, up * 0.016, 0))], [r * 0.8, r * 0.52, 0.0005], horn, 14, 8)
                if i % 2 == 0:
                    crystal(at - d * r * 0.4, at - d * (0.036 + 0.02 * rng.random()) + Vector((0, -0.012, 0)), 0.0062, m["frost"], 5)
            tag(was, flex)
            tips.append(Vector(beam[-1]))
    for t in tips:
        was = mark()
        sweep([t, t.lerp(Vector((0, 0.055, -0.1)), 0.5) + Vector((0, 0, 0.012)), (0, 0.055, -0.1)], [0.0024, 0.0028, 0.0024], m["frost"], 14, 5)
        tag(was, flex)
    # Ruas tulang punggung membeku menjadi rel.
    spine = [(0, 0.045, -0.54), (0, 0.022, -0.4), (0, 0.022, -0.2), (0, 0.018, 0.0), (0, 0.016, 0.2)]
    sweep(spine, [0.018, 0.018, 0.02, 0.024, 0.022], dark, 30, 12)
    for i, (at, way, side, over, t) in enumerate(along(spine, 15)):
        k = 0.85 + 0.35 * t
        lathe([(-0.0165 * k, 0), (-0.0165 * k, 0.026 * k), (-0.012 * k, 0.0285 * k), (0, 0.0205 * k), (0.012 * k, 0.0285 * k), (0.0165 * k, 0.026 * k), (0.0165 * k, 0)], bone, tuple(at), sides=18)
        spike(at + Vector((0, 0.018, 0)), at + Vector((0, 0.05 + 0.014 * (i % 2), 0.03)), 0.0092 * k, bone, 7)
        for s in (1, -1):
            if i < 11:
                was = mark()
                sweep([at + Vector((s * 0.018, 0.004, 0)), at + Vector((s * 0.05 * k, -0.012, 0.012)), at + Vector((s * 0.043 * k, -0.052, 0.006)), at + Vector((s * 0.012, -0.075 + 0.02 * (i > 6), -0.012))], [0.0072, 0.0064, 0.005, 0.0005], bone, 14, 7)
                tag(was, alive.bend([at, at + Vector((s * 0.05 * k, -0.012, 0.012)), at + Vector((s * 0.043 * k, -0.052, 0.006))], (s * 0.007, 0.002, 0), 0, 1.0, 0.0, -i * 0.35, 4))
    cyl(0.0105, 0.42, (0, -0.022, -0.32), m["frost"], sides=12)
    # Panah gaib dan lingkaran salju yang melayang.
    was = mark()
    cyl(0.0062, 0.62, (0, 0.075, -0.4), m["frost"], sides=9)
    crystal((0, 0.066, -0.7), (0, 0.02, -0.93), 0.0205, m["frost"], 6)
    for i in range(4):
        a = math.tau * i / 4 + 0.78
        d = Vector((math.cos(a), math.sin(a), 0))
        crystal(Vector((0, 0.055, -0.77)), Vector((0, 0.045, -0.83)) + d * 0.045, 0.0085, m["ice"], 5)
    tag(was, alive.drift((0, 0.0015, 0.012), 0, 3))

    def snowflake(at, r, rot, mat):
        e = Euler(rot).to_matrix()
        for i in range(6):
            a = math.tau * i / 6
            d = e @ Vector((math.cos(a), math.sin(a), 0))
            n = e @ Vector((-math.sin(a), math.cos(a), 0))
            o = Vector(at)
            sweep([o + d * r * 0.12, o + d * r * 0.6, o + d * r], [r * 0.045, r * 0.04, 0.0004], mat, 0, 5)
            for k in (0.45, 0.7):
                for q in (1, -1):
                    sweep([o + d * r * k, o + d * r * (k + 0.2) + n * q * r * 0.2], [r * 0.034, 0.0004], mat, 0, 5)
        ring(r * 0.36, r * 0.03, at, mat, sides=6, tube=5, rot=rot)
    was = mark()
    snowflake((0, 0.045, -0.735), 0.088, (0, 0, 0), m["frost"])
    tag(was, alive.spin((0, 0.045, -0.735), (0, 0, 1), 1.2))
    for s in (1, -1):
        was = mark()
        snowflake((s * 0.047, 0.016, 0.075), 0.062, (0, math.pi / 2, 0), m["frost"])
        tag(was, alive.spin((0, 0.016, 0.075), (s, 0, 0), 0.9))
        ball((s * 0.036, 0.016, 0.075), 0.022, m["frost"], (0.6, 1, 1))
    # Badan es gelap dan surai kristal yang meledak ke belakang.
    fuse([ball((0, 0.01, 0.08), 0.05, dark, (0.7, 1.0, 1.9)), ball((0, 0.01, 0.2), 0.042, dark, (0.75, 1.0, 1.5))], 0.005, 2, dark, 2500, lambda p, n: noise.noise(p * 60) * 0.004)
    for i in range(0, 30, 3 if kit.LOW else 1):
        a = i * 2.4
        t = i / 29
        d = Vector((math.cos(a) * 0.3, 0.45 + 0.4 * math.sin(a), 0.85)).normalized()
        o = Vector((math.cos(a) * 0.022, 0.03 + 0.016 * math.sin(a), 0.0 + t * 0.2))
        was = mark()
        crystal(o, o + d * (0.07 + 0.075 * rng.random()), 0.0085 + 0.004 * rng.random(), (m["ice"], horn, m["frost"])[i % 3], 6, 0.4)
        tag(was, alive.drift(tuple(d * 0.009), i * 1.9, 4))
    # Popor: bongkah gletser menusuk ke belakang.
    for i, (y, z, dy, long, r) in enumerate(((0.015, 0.22, 0.05, 0.4, 0.027), (0.0, 0.23, -0.3, 0.38, 0.029), (-0.01, 0.25, -0.12, 0.38, 0.024), (0.03, 0.24, 0.22, 0.24, 0.018), (-0.02, 0.24, -0.62, 0.25, 0.019), (0.0, 0.3, 0.02, 0.2, 0.02), (-0.06, 0.4, -0.2, 0.2, 0.018), (-0.03, 0.42, 0.35, 0.13, 0.013), (-0.1, 0.44, -0.55, 0.12, 0.013))):
        for s in ((1, -1) if i > 2 else (0,)):
            d = Vector((s * 0.09, dy, 1)).normalized()
            o = Vector((s * 0.013, y, z))
            was = mark()
            crystal(o, o + d * long, r, (m["ice"], m["ice"], m["frost"], horn)[i % 4], 6, 0.25)
            tag(was, alive.drift(tuple(d * 0.008), i * 1.4 + s, 3))
    # Gagang tulang paha beku, genggaman depan.
    sweep([(0, -0.015, 0.165), (0, -0.07, 0.17), (0, -0.15, 0.187), (0, -0.21, 0.2)], [0.036, 0.0265, 0.0255, 0.034], bone, 26, 14, (0.78, 1.15))
    for i in range(7):
        ring(0.0285, 0.0046, (0, -0.075 - i * 0.0165, 0.1715 + i * 0.0036), dark, "y", 22, 6)
    crystal((0, -0.2, 0.198), (0, -0.272, 0.214), 0.0195, m["frost"], 6)
    lathe([(0, 0), (0, 0.021), (0.01, 0.026), (0.08, 0.029), (0.15, 0.026), (0.16, 0.021), (0.16, 0)], dark, (0, -0.056, -0.28), sides=8)
    for z in (-0.285, -0.36, -0.435):
        ring(0.0275, 0.0052, (0, -0.056, z), bone, sides=22)
    guard(0.01, -0.04, 0.125, 0.064, bone)
    spike((0, -0.036, 0.076), (0, -0.092, 0.06), 0.0088, m["frost"], 6)


# --- Meriam Arwah: orgel katedral gotik ---------------------------------------------------------

def window(at, w, h, out, m, stone):
    """Jendela lancet: kaca arwah menyala dengan rangka batu. `out` arah keluar pada bidang XY."""
    o = Vector((out[0], out[1], 0)).normalized()
    u = Vector((0, 0, 1))
    v = u.cross(o)
    shape = [(-0.5, 0.0), (-0.5, 0.55), (-0.3, 0.83), (0.0, 1.0), (0.3, 0.83), (0.5, 0.55), (0.5, 0.0)]
    P = lambda a, b, k: Vector(at) + v * a * w + u * (b - 0.5) * h + o * k
    bm = bmesh.new()
    low = [bm.verts.new(P(a, b, -0.004)) for a, b in shape]
    top = [bm.verts.new(P(a, b, 0.0025)) for a, b in shape]
    bm.faces.new(low)
    bm.faces.new(top[::-1])
    for i in range(7):
        j = (i + 1) % 7
        bm.faces.new((low[i], low[j], top[j], top[i]))
    _add(bm, m["soul"])
    sweep([P(a, b, 0.004) for a, b in shape + shape[:1]], [0.0046, 0.0046], stone, 0, 6)
    sweep([P(0, 0, 0.004), P(0, 1, 0.004)], [0.0028, 0.0028], stone, 0, 5, small=True)
    for b in (0.28, 0.55):
        sweep([P(-0.5, b, 0.004), P(0.5, b, 0.004)], [0.0024, 0.0024], stone, 0, 5, small=True)


def wraith(path, r, m, bone, seed):
    """Arwah menjerit: tengkorak di depan, kain kafan bercahaya mengalir di belakang."""
    p, q = Vector(path[0]), Vector(path[1])
    way = (p - q).normalized()
    face = way * 0.45 + Vector((p.x, p.y, 0)).normalized()
    skull(tuple(p), r, bone, m["black"], m["soul"], tris=2200, rot=tuple(face.to_track_quat("Z", "Y").to_euler()))
    for i in range(5):
        a = math.tau * i / 5 + seed
        pts = [Vector(v) for v in path]
        u = way.orthogonal().normalized()
        w = way.cross(u)
        off = (u * math.cos(a) + w * math.sin(a)) * r * 0.62
        was = mark()
        sweep([v + off * (1 - 0.5 * k / (len(pts) - 1)) + off * 0.5 * math.sin(k * 2 + i) for k, v in enumerate(pts)], [r * 0.32, r * 0.42, r * 0.3, r * 0.17, 0.0004], m["soul"], 30, 7)
        tag(was, alive.bend(path, tuple((u * math.cos(a * 2) + w * math.sin(a * 2)) * r * 0.75), 0.1, 1.2, 5.0, a, 8))


def minigun():
    m = palette()
    stone = Mat("8a88a8", 0.42, wear="c9c8e4", paint=lambda p, n, c: c * (0.72 + 0.5 * (0.5 + 0.5 * noise.noise(p * 70))))
    brass = Mat("c99a4a", 0.24, METAL, wear="ffe0a0")
    # Menara segi delapan dengan jendela kaca arwah.
    eight = 8
    lathe([(0, 0), (0, 0.088), (0.012, 0.1), (0.026, 0.1), (0.034, 0.09), (0.27, 0.09), (0.278, 0.1), (0.3, 0.104), (0.312, 0.094), (0.312, 0)], stone, (0, 0, 0.33), sides=eight if not kit.LOW else 24, rot=(0, 0, 0))
    ap = 0.09 * math.cos(math.pi / 8)
    for i in range(8):
        a = math.tau * (i + 0.5) / 8
        d = (math.cos(a), math.sin(a))
        window((d[0] * ap, d[1] * ap, 0.175), 0.046, 0.2, d, m, stone)
        # Penopang melayang dengan puncak menara.
        b = math.tau * i / 8
        e = Vector((math.cos(b), math.sin(b), 0))
        if e.y > -0.5:
            tall = 0.05 + (0.062 if e.y > 0.6 else 0.0)
            for z in (0.3, 0.2, 0.1):
                k = 1.0 if e.y > 0.6 and z > 0.12 else 0.55
                sweep([e * 0.09 + Vector((0, 0, z)), e * 0.118 + Vector((0, 0, z - 0.012)), e * 0.128 + Vector((0, 0, z - 0.03))], [0.0085, 0.0068, 0.0085], stone, 10, 6)
                o = e * 0.128 + Vector((0, 0, z - 0.03))
                lathe([(-0.02, 0), (-0.018, 0.0085), (0, 0.0165), (0.006, 0.0215), (0.012, 0.0145), (0.03 * k + tall * k, 0.0)], stone, tuple(o), sides=6, rot=tuple((-e).to_track_quat("Z", "Y").to_euler()))
                ball(o + e * (0.028 * k + tall * k), 0.0052, m["soul"], sub=1, small=True)
    # Jendela mawar di belakang.
    was = mark()
    cyl(0.073, 0.004, (0, 0, 0.334), m["soul"], sides=36)
    ring(0.075, 0.0095, (0, 0, 0.336), stone, sides=40)
    ring(0.03, 0.005, (0, 0, 0.338), stone, sides=26)
    for i in range(12):
        a = math.tau * i / 12
        d = Vector((math.cos(a), math.sin(a), 0))
        sweep([d * 0.03 + Vector((0, 0, 0.338)), d * 0.072 + Vector((0, 0, 0.338))], [0.0036, 0.0036], stone, 0, 6)
        ring(0.0105, 0.0026, tuple(Vector((math.cos(a + 0.26), math.sin(a + 0.26), 0)) * 0.057 + Vector((0, 0, 0.338))), stone, sides=12, tube=5)
    tag(was, alive.spin((0, 0, 0), (0, 0, 1), 0.5))
    # Menara utama menjulang.
    for x, z, h in ((0, 0.265, 0.165), (0.045, 0.205, 0.105), (-0.045, 0.205, 0.105)):
        lathe([(0, 0), (0, 0.027), (0.035, 0.027), (0.04, 0.034), (0.047, 0.034), (0.05, 0.0255), (0.05 + h * 0.55, 0.0085), (0.05 + h * 0.75, 0.0)], stone, (x, 0.075 if x == 0 else 0.066, z), "y", 8)
        for q in range(4):
            a = math.tau * q / 4 + 0.78
            spike((x + math.cos(a) * 0.03, 0.118, z + math.sin(a) * 0.03), (x + math.cos(a) * 0.034, 0.162, z + math.sin(a) * 0.034), 0.0078, stone, 5)
        ball((x, 0.11 if x == 0 else 0.1, z), 0.022, m["soul"], (1.2, 1, 1.2), sub=2)
    # Pipa orgel sebagai laras: panjangnya berbeda-beda, bermulut dan menyala.
    for i in range(9):
        a = math.tau * i / 9 + math.pi / 2
        x, y = math.cos(a) * 0.075, math.sin(a) * 0.075
        was = mark()
        long = (0.79, 0.66, 0.74, 0.61, 0.71, 0.71, 0.61, 0.74, 0.66)[i]
        r = 0.0215 if i % 2 == 0 else 0.0185
        lathe([(0, 0), (0, r * 0.5), (0.05, r * 0.72), (0.085, r), (long - 0.03, r), (long - 0.012, r * 1.28), (long, r * 1.34), (long, r * 0.95), (long - 0.06, r * 0.8), (long - 0.06, 0)], brass if i % 2 == 0 else m["silver"], (x, y, 0.0), sides=18)
        cyl(r * 0.8, 0.003, (x, y, -long + 0.03), m["soul"], sides=14)
        d = Vector((math.cos(a), math.sin(a), 0))
        # Mulut pipa di sisi luar.
        c = Vector((x, y, -0.115)) + d * r * 0.86
        sweep([c + Vector((0, 0, 0.018)), c, c - Vector((0, 0, 0.018))], [0.0008, r * 0.42, 0.0008], m["black"], 8, 7)
        sweep([c + d * 0.003 + Vector((0, 0, 0.01)), c + d * 0.004, c + d * 0.003 - Vector((0, 0, 0.01))], [0.0004, r * 0.24, 0.0004], m["soul"], 6, 6)
        tag(was, alive.drift((0, 0, 0.0 if i == 0 else 0.02), i * 1.4, 4))
    lathe([(0, 0), (0, 0.044), (0.55, 0.036), (0.8, 0.03), (0.83, 0.036), (0.83, 0.024), (0.7, 0.02), (0.7, 0)], m["iron"], (0, 0, 0.0), sides=12)
    cyl(0.0235, 0.004, (0, 0, -0.79), m["soul"], sides=20)
    # Gelang gotik bermahkota lengkung runcing.
    for z in (-0.045, -0.3, -0.54):
        was = mark()
        lathe([(0, 0.092), (0, 0.105), (0.006, 0.11), (0.016, 0.11), (0.022, 0.105), (0.022, 0.092)], stone, (0, 0, z + 0.011), sides=48)
        for i in range(12):
            a, b, c = [math.tau * (i + q) / 12 for q in (0, 0.5, 1)]
            P = lambda q, r, k: Vector((math.cos(q) * r, math.sin(q) * r, z - k))
            sweep([P(a, 0.107, 0.008), P(a * 0.75 + b * 0.25, 0.107, 0.032), P(b, 0.107, 0.052)], [0.004, 0.0036, 0.0036], stone, 6, 5)
            sweep([P(c, 0.107, 0.008), P(c * 0.75 + b * 0.25, 0.107, 0.032), P(b, 0.107, 0.052)], [0.004, 0.0036, 0.0036], stone, 6, 5)
            spike(P(b, 0.107, 0.048), P(b, 0.112, 0.072), 0.0044, brass, 5)
        tag(was, alive.spin((0, 0, 0), (0, 0, 1), 0.7 if z == -0.3 else -0.7))
    # Arwah-arwah menjerit yang keluar dan mengitari pipa.
    for i in range(3):
        a0 = math.tau * i / 3 + 0.5
        pts = []
        for k in range(7):
            t = k / 6
            a = a0 + t * 2.9
            r = 0.15 - 0.026 * t
            pts.append((math.cos(a) * r, math.sin(a) * r, -0.66 + 0.09 * i + t * 0.42))
        was = mark()
        wraith(pts, 0.04, m, m["bone"], i)
        tag(was, alive.spin((0, 0, 0), (0, 0, 1), 0.9))
    # Pegangan: lengkung gotik.
    for z, k in ((-0.115, 1), (0.085, -1)):
        sweep([(0, 0.095, z), (0, 0.15, z), (0, 0.182, z + k * 0.02), (0, 0.196, z + k * 0.05)], [0.0115, 0.0092, 0.0092, 0.0105], stone, 14, 8)
        spike((0, 0.17, z), (0, 0.232, z - k * 0.01), 0.0082, brass, 6)
        spike((0, 0.14, z), (0, 0.152, z - k * 0.036), 0.0068, stone, 6)
    lathe([(0, 0), (0, 0.0125), (0.006, 0.0175), (0.124, 0.0175), (0.13, 0.0125), (0.13, 0)], m["hide"], (0, 0.193, 0.05), sides=18)
    for i in range(7):
        ring(0.0178, 0.0027, (0, 0.193, 0.036 - i * 0.017), brass, sides=18, tube=6)
    # Gagang: tangan tulang menggenggam batang ebony.
    plate(soft([(0.23, -0.07), (0.258, -0.14), (0.272, -0.236), (0.36, -0.226), (0.336, -0.13), (0.342, -0.06)], 2), 0.042, m["ebony"], 0.013, seg=3)
    for s in (1, -1):
        for i in range(4):
            y = -0.106 - i * 0.026
            z = 0.262 + i * 0.0065
            for p, q in (((0.019, 0.052), (0.028, 0.024)), ((0.028, 0.024), (0.017, -0.002))):
                A, B = Vector((s * p[0], y, z + p[1])), Vector((s * q[0], y - 0.003, z + q[1]))
                sweep([A, A.lerp(B, 0.5), B], [0.0062, 0.004, 0.0058], m["bone"], 6, 6)
    skull((0, -0.243, 0.312), 0.026, m["bone"], m["black"], m["soul"], tris=1700, rot=(0.5, math.pi, 0))
    guard(0.16, -0.084, 0.115, 0.07, brass)
    spike((0, -0.086, 0.218), (0, -0.142, 0.2), 0.009, m["bone"], 7, bend=(0, 0, -0.008))
    # Lonceng retak menyala, tergantung di sisi kiri.
    b = Vector((-0.165, -0.045, 0.12))
    was = mark()
    swing = lambda late: alive.hinge((-0.1, 0.075, 0.13), (0.3, 0, 1), 0.15, late)
    lathe([(0, 0), (0.0, 0.018), (0.012, 0.028), (0.05, 0.037), (0.085, 0.047), (0.102, 0.064), (0.112, 0.067), (0.112, 0.058), (0.09, 0.042), (0.09, 0)], brass, tuple(b), sides=32, rot=(-math.pi / 2, 0, 0))
    for y, r in ((-0.022, 0.0325), (-0.078, 0.0465)):
        ring(r, 0.0036, tuple(b + Vector((0, y, 0))), brass, "y", 30, 6)
    tag(was, swing(0))
    was = mark()
    ball(b + Vector((0, -0.112, 0)), 0.026, m["soul"])
    tag(was, swing(-0.7))
    was = mark()
    lightning(b + Vector((-0.036, -0.03, 0.012)), b + Vector((-0.062, -0.104, -0.01)), 0.0044, m["soul"], 7, 0.0055, 7)
    tag(was, swing(0))
    was = mark()
    ring(0.0135, 0.0042, tuple(b + Vector((0, 0.012, 0))), brass, sides=18)
    chain(b + Vector((0, 0.02, 0)), (-0.1, 0.075, 0.13), 6, m["iron"])
    tag(was, swing(0))


# --- Pedang Bulan: bilah gerhana yang pecah ---------------------------------------------------------

def knife():
    m = palette()
    steel = Mat("7f8ff0", 0.14, CLEAN, wear="dfe6ff", paint=lambda p, n, c: np.array([0.2, 0.16, 0.42]) + (np.array([0.82, 0.88, 1.0]) - np.array([0.2, 0.16, 0.42])) * min(1, max(0, (-p.z - 0.05) / 0.6 + 0.35 * noise.noise(p * 22))))
    edge = Mat("f4f2ff", 0.08, CLEAN)
    night = Mat("241c3e", 0.3, wear="7a66c8")
    # Bilah utama melengkung, pecah menjadi enam potong yang masih melayang di tempatnya.
    st = []
    for i in range(73):
        t = i / 72
        z = -0.075 - t * 0.705
        mid = -0.028 - 0.03 * math.sin(t * math.pi) + 0.125 * t ** 2.1
        wide = (0.03 + 0.016 * math.sin(t * math.pi) ** 1.4) * (1 - max(0, (t - 0.7) / 0.3) ** 1.6) + 0.0006
        st.append((z, mid + wide * 0.85, mid + wide * 0.05, mid - wide, max(0.0008, 0.0145 * (1 - t * 0.5) * (1 - max(0, (t - 0.85) / 0.15) ** 2))))
    cord = [(0, (q[1] + q[3]) / 2 + 0.004, q[0]) for q in st]
    was = mark()
    # Tiap potong bilah melayang sendiri-sendiri, makin lepas ke ujungnya.
    wave = lambda t: tuple(v * (0.25 + t) for v in (0.007, 0.009, 0.0))
    sweep(cord[:-6:2], [0.0046, 0.005, 0.004, 0.0012], m["violet"], 50, 7)
    tag(was, alive.crackle((0.002, 0.003, 0), 40, 10))
    for k, (a, b) in enumerate(((0, 11), (12, 25), (26, 35), (36, 48), (49, 58), (59, 72))):
        was = mark()
        cutout = [list(q) for q in st[a:b + 1]]
        lift = 0.0035 * (1 if k % 2 else -1)
        ob = blade([(q[0], q[1] + lift, q[2] + lift, q[3] + lift, q[4]) for q in cutout], steel, edge)
        # Patahannya miring mengikuti lengkung bilah.
        c = (st[a][1] + st[a][3]) / 2
        ob.data.transform(Matrix(((1, 0, 0, 0), (0, 1, 0, 0), (0, 0.6, 1, -0.6 * c), (0, 0, 0, 1))))
        tag(was, alive.drift(wave(k / 5), k * -0.9, 4))
    # Bilah kedua: tanduk bulan yang membalik ke atas.
    st2 = []
    for i in range(15):
        t = i / 14
        y = 0.03 + 0.15 * t ** 1.5
        w = 0.021 * (1 - t ** 1.7) + 0.0005
        st2.append((-0.07 - 0.27 * t + 0.05 * t * t, y + w * 0.9 + 0.012 * math.sin(t * 3.1), y - w * 0.1, y - w, 0.0125 * (1 - t * 0.9)))
    was = mark()
    blade(st2, steel, edge)
    tag(was, alive.drift((0.002, 0.006, 0), 2.0, 4))
    # Bulan purnama berkawah terperangkap di antara dua bilah.
    lunar = Mat("dfe4ff", 0.4, TINTED, paint=lambda p, n, c: np.append(np.array([0.5, 0.5, 0.78]) + np.array([0.5, 0.48, 0.22]) * (0.5 + 0.5 * noise.noise(p * 48)), 0.35 + 0.4 * max(0, noise.noise(p * 40))))
    c = Vector((0, 0.045, -0.23))
    was = mark()
    fuse([ball(c, 0.036, lunar, sub=4)], 0.0028, 0, lunar, 3600, lambda p, n: -0.0035 * max(0, 1 - noise.voronoi(p / 0.017)[0][0] * 2.3) + 0.0008 * noise.noise(p * 200))
    tag(was, alive.spin(c, (0.1, 1, 0.2), 0.8))
    was = mark()
    arc_ring(c, 0.052, 0.0042, m["gold"], (0.3, 1.2, 0), 0.3, 5.7, 12, m["gold"])
    tag(was, alive.spin(c, alive.facing((0.3, 1.2, 0)), 1.6))
    was = mark()
    arc_ring(c, 0.063, 0.0036, m["silver"], (1.1, 0.7, 0.4), 0.0, 4.6, 0)
    tag(was, alive.spin(c, alive.facing((1.1, 0.7, 0.4)), -1.1))
    # Pecahan bulan mengalir menuju ujung bilah.
    for i in range(16):
        t = i / 15
        a = i * 2.4
        o = Vector((math.cos(a) * (0.03 - 0.016 * t), 0.052 + 0.075 * t ** 1.6 + math.sin(a) * 0.022, -0.3 - t * 0.4))
        was = mark()
        shard(o, (math.cos(a) * 0.4, 0.4, -1), 0.046 - 0.022 * t, 0.0098 - 0.005 * t, lunar if i % 3 else m["violet"], i)
        tag(was, alive.drift((math.cos(a) * 0.008, 0.009, 0.012), i * 0.9, 5))
    # Pelindung gerhana: cakram gelap bermahkota korona.
    for s in (1, -1):
        cyl(0.034, 0.01, (s * 0.014, 0.0, -0.03), m["black"], "x", 40, 0.003)
        ring(0.0365, 0.0042, (s * 0.0165, 0.0, -0.03), m["moon"], "x", 44)
        ring(0.043, 0.0046, (s * 0.0125, 0.0, -0.03), m["gold"], "x", 44)
        for i in range(20):
            a = math.tau * i / 20
            was = mark()
            u, v = math.cos(a), math.sin(a)
            long = 0.034 if i % 2 == 0 else 0.016
            sweep([(s * 0.0125, u * 0.045, -0.03 + v * 0.045), (s * 0.0125, u * (0.045 + long * 0.5) - v * 0.004, -0.03 + v * (0.045 + long * 0.5) + u * 0.004), (s * 0.01, u * (0.045 + long), -0.03 + v * (0.045 + long))], [0.0052, 0.0036, 0.0003], m["gold"] if i % 2 == 0 else m["violet"], 8, 6)
            tag(was, alive.spin((0, 0, -0.03), (1, 0, 0), 0.7 * s))
    # Sayap kristal malam di atas dan di bawah pelindung.
    for q in (1, -1):
        for i in range(6):
            t = i / 5
            d = Vector((0, q * math.cos(0.15 + t * 1.15), -0.55 + math.sin(0.15 + t * 1.15) * 1.3)).normalized()
            for s in (1, -1):
                o = Vector((s * 0.009, q * 0.04, -0.03 + 0.012 * t))
                was = mark()
                crystal(o, o + d * (0.125 - 0.062 * t) + Vector((s * 0.02 * (1 - t), 0, 0)), 0.0098 - 0.003 * t, (m["violet"], steel, m["storm"])[(i + (s > 0)) % 3], 6, 0.3)
                tag(was, alive.hinge((0, 0, -0.03), (q, 0, 0), 0.05 + 0.012 * i, i * -0.5))
    # Gagang: pilinan perak memeluk kristal ungu.
    cyl(0.0125, 0.24, (0, 0, 0.13), m["violet"], sides=6)
    for q in range(3):
        sweep([(math.cos(k * 0.36 + q * 2.094) * 0.0195, math.sin(k * 0.36 + q * 2.094) * 0.0225, 0.022 + k * 0.0052) for k in range(43)], [0.0088, 0.0088], (m["silver"], night, m["gold2"])[q], 0, 9)
    for z in (0.026, 0.244):
        ring(0.0265, 0.0064, (0, 0, z), m["gold"], sides=30)
    # Pangkal: sabit kecil mengurung pecahan bulan.
    arc_ring((0, 0, 0.292), 0.036, 0.0082, m["gold"], (0, math.pi / 2, 0), -math.pi / 2 - 2.35 + math.pi, math.pi / 2 + 0.78 + math.pi, 0, wide=1.6)
    was = mark()
    shard((0, 0, 0.292), (0, 0.3, 1), 0.052, 0.0135, m["violet"], 3)
    for i in range(6):
        a = math.tau * i / 6
        shard((math.cos(a) * 0.024, math.sin(a) * 0.024, 0.318 + 0.006 * (i % 2)), (math.cos(a), math.sin(a), 1.5), 0.02, 0.0042, lunar, 70 + i)
    tag(was, alive.spin((0, 0, 0), (0, 0, 1), 1.5))


BUILD = {"arcane_pistol": pistol, "arcane_shotgun": shotgun, "arcane_rifle": rifle, "arcane_minigun": minigun, "arcane_knife": knife}
