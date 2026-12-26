"""Bagian makhluk yang dipakai senjata Laut dan Arkana: kepala naga, tengkorak, sayap, tentakel."""
import kit
from kit import *
from kit import _lerp_list
import alive
from alive import mark, tag


def scales(size, height, stretch=1.0):
    """Relief sisik: sel berbatas alur."""
    def bump(p, n):
        d, _ = noise.voronoi(Vector((p.x / size, p.y / size, p.z / (size * stretch))))
        return (min(d[1] - d[0], 0.45) / 0.45 - 0.5) * height
    return bump


def shade(dark, light, axis, lo, hi, spots=0.0, freq=40):
    """Gradasi warna menurut posisi, ditambah belang halus."""
    a = np.array([int(dark[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    b = np.array([int(light[i:i + 2], 16) / 255 for i in (0, 2, 4)])

    def paint(p, n, rgb):
        t = (p["xyz".index(axis)] - lo) / (hi - lo) if axis in "xyz" else 0.5 + 0.5 * n["XYZ".index(axis)]
        t = min(1.0, max(0.0, t + noise.noise(p * freq) * spots))
        return a + (b - a) * t
    return paint


def dragon_head(at, s, skin, jaw, tooth, eye, horn, tris=9000, relief=0.0022, open_=1.0, bite_at=0.0):
    """Kepala naga menghadap -Z. `at` = engsel rahang; mulut terbuka di ketinggian `at`."""
    ox, oy, oz = at
    P = lambda x, y, z: (ox + x * s, oy + y * s, oz + z * s)
    o = open_
    top = [ball(P(0, 0.072, -0.02), 0.055 * s, skin, (1.0, 0.86, 1.35)),
           sweep([P(0, 0.075, -0.04), P(0, 0.074, -0.13), P(0, 0.066, -0.22), P(0, 0.058, -0.292)], [0.05 * s, 0.043 * s, 0.034 * s, 0.021 * s], skin, 14, 14, (1.05, 0.66)),
           ball(P(0, 0.063, -0.268), 0.029 * s, skin, (1.12, 0.74, 1.1)),
           sweep([P(0, 0.1, 0.02), P(0, 0.1, -0.1), P(0, 0.086, -0.2), P(0, 0.078, -0.27)], [0.014 * s, 0.011 * s, 0.008 * s, 0.005 * s], skin, 10, 8),
           sweep([P(0, 0.07, 0.03), P(0, 0.05, 0.09), P(0, 0.02, 0.17)], [0.054 * s, 0.056 * s, 0.05 * s], skin, 8, 14)]
    for q in (1, -1):
        top += [sweep([P(q * 0.034, 0.108, 0.02), P(q * 0.05, 0.112, -0.05), P(q * 0.04, 0.094, -0.115)], [0.016 * s, 0.019 * s, 0.007 * s], skin, 8, 8),
                ball(P(q * 0.046, 0.052, -0.005), 0.034 * s, skin, (0.75, 0.9, 1.4)),
                ball(P(q * 0.019, 0.079, -0.268), 0.012 * s, skin),
                sweep([P(q * 0.041, 0.048, -0.03), P(q * 0.038, 0.04, -0.13), P(q * 0.027, 0.036, -0.23), P(q * 0.012, 0.036, -0.283)], [0.013 * s, 0.011 * s, 0.009 * s, 0.007 * s], skin, 12, 7)]
    fuse(top, 0.0062 * s, 4, skin, tris, scales(0.017 * s, relief * s))
    low = [sweep([P(0, 0.02, 0.03), P(0, -0.03 * o, -0.03), P(0, -0.056 * o, -0.13), P(0, -0.07 * o, -0.235)], [0.038 * s, 0.036 * s, 0.028 * s, 0.013 * s], jaw, 14, 12, (1.12, 0.5))]
    for q in (1, -1):
        low.append(sweep([P(q * 0.038, 0.03, 0.02), P(q * 0.038, -0.018 * o, -0.04), P(q * 0.029, -0.042 * o, -0.14), P(q * 0.011, -0.058 * o, -0.235)], [0.016 * s, 0.012 * s, 0.009 * s, 0.006 * s], jaw, 12, 7))
    bite = alive.hinge(P(0, 0.03, 0.02), (-1, 0, 0), 0.13, bite_at)
    k = mark()
    fuse(low, 0.006 * s, 3, jaw, tris * 0.45, scales(0.015 * s, relief * s))
    tag(k, bite)
    for q in (1, -1):
        for i in range(8):
            t = i / 7
            z = -0.075 - t * 0.2
            x = 0.0375 - 0.024 * max(0, t - 0.35) / 0.65 - 0.003 * t
            long = (0.042 if i in (5, 6) else 0.02 + 0.008 * (i % 2))
            spike(P(q * x, 0.038, z), P(q * x * 0.96, 0.038 - long, z + 0.006), 0.0062 * s, tooth, 6)
            if i < 7:
                y = -0.034 * o - t * 0.024 * o
                k = mark()
                spike(P(q * x * 0.88, y, z + 0.012), P(q * x * 0.86, y + 0.02 + 0.012 * (i == 5), z + 0.008), 0.0054 * s, tooth, 6)
                tag(k, bite)
        ball(P(q * 0.047, 0.086, -0.058), 0.0145 * s, eye, (0.6, 0.85, 1.35), sub=2)
        ball(P(q * 0.022, 0.082, -0.281), 0.0052 * s, Mat("120608", 0.9), sub=1, small=True)
        # Tanduk utama beralur, tanduk pipi, duri rahang.
        ridge = lambda a, t: 1.0 + 0.11 * math.sin(t * 75) * (1 - t)
        sweep([P(q * 0.034, 0.105, 0.03), P(q * 0.075, 0.148, 0.09), P(q * 0.098, 0.17, 0.175), P(q * 0.088, 0.205, 0.265), P(q * 0.066, 0.25, 0.32)], [0.022 * s, 0.019 * s, 0.0135 * s, 0.007 * s, 0.0004], horn, 40, 10, fn=ridge)
        sweep([P(q * 0.05, 0.075, 0.035), P(q * 0.088, 0.085, 0.09), P(q * 0.1, 0.105, 0.16)], [0.0125 * s, 0.0085 * s, 0.0004], horn, 16, 8, fn=ridge)
        for i in range(3):
            spike(P(q * 0.045, 0.03 - i * 0.016, 0.03 - i * 0.02), P(q * (0.082 - i * 0.008), 0.016 - i * 0.026, 0.085 - i * 0.014), 0.0085 * s, horn, 6)


def skull(at, r, bone, black, glow, side=1, tris=2600, rot=None):
    """Tengkorak kecil yang menghadap ke `side` pada sumbu X (atau diputar dengan `rot`)."""
    m = Euler(rot).to_matrix() if rot else Euler((0, side * math.pi / 2, 0)).to_matrix()
    A = Vector(at)
    P = lambda x, y, z: tuple(A + m @ (Vector((x, y, z)) * r))          # wajah menghadap +Z lokal
    head = [ball(P(0, 0.25, -0.2), 0.86 * r, bone), ball(P(0, 0.42, 0.18), 0.68 * r, bone), ball(P(0, -0.32, 0.3), 0.42 * r, bone)]
    for q in (1, -1):
        head += [ball(P(q * 0.44, -0.12, 0.42), 0.24 * r, bone), ball(P(q * 0.3, 0.34, 0.72), 0.2 * r, bone), sweep([P(q * 0.6, -0.1, 0.0), P(q * 0.5, -0.62, 0.22), P(q * 0.18, -0.9, 0.52), P(0, -0.92, 0.58)], [0.13 * r, 0.14 * r, 0.16 * r, 0.16 * r], bone, 8, 7)]
    head.append(sweep([P(-0.34, -0.46, 0.5), P(0, -0.44, 0.7), P(0.34, -0.46, 0.5)], [0.17 * r, 0.2 * r, 0.17 * r], bone, 8, 7))
    b = fuse(head, 0.085 * r, 3, bone, tris)
    for q in (1, -1):
        ball(P(q * 0.29, 0.1, 0.72), 0.215 * r, black, sub=2)
        ball(P(q * 0.29, 0.1, 0.84), 0.115 * r, glow, sub=2)
        if not kit.LOW:
            spike(P(q * 0.05, -0.24, 0.86), P(q * 0.06, 0.0, 0.86), 0.06 * r, black, 5)
    if not kit.LOW:
        for i in range(7):
            x = -0.27 + i * 0.09
            z = 0.8 - abs(x) * 0.45
            for y, h in ((-0.6, 0.15), (-0.77, 0.13)):
                ball(P(x, y, z - (0.1 if y < -0.7 else 0)), 0.058 * r, bone, (0.85, 1.6, 0.8), sub=1, small=True)
    return b


def biolume(dark, light, axis, lo, hi, glow, size=0.03, r=0.2, spots=0.2, freq=40):
    """Kulit bergradasi dengan bintik yang menyala sendiri. Pakai jenis TINTED."""
    base = shade(dark, light, axis, lo, hi, spots, freq)
    hot = np.array([int(glow[i:i + 2], 16) / 255 for i in (0, 2, 4)])

    def paint(p, n, rgb):
        d, _ = noise.voronoi(p / size)
        g = min(1.0, max(0.0, (r - d[0]) / (r * 0.35)))
        return np.append(base(p, n, rgb) * (1 - g) + hot * g, g)
    return paint


def magma(rock, crust, hot, size=0.035, width=0.16):
    """Batu hitam retak dengan lava menyala di celahnya. Pakai jenis TINTED."""
    a, b, h = [np.array([int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)]) for c in (rock, crust, hot)]

    def paint(p, n, rgb):
        q = p / size + Vector((0.35 * noise.noise(p * 60), 0.35 * noise.noise(p * 60 + Vector((7, 0, 0))), 0))
        d, _ = noise.voronoi(q)
        g = min(1.0, max(0.0, 1.25 - (d[1] - d[0]) / width))
        t = 0.5 + 0.5 * noise.noise(p * 45)
        return np.append((a + (b - a) * t) * (1 - g) + h * g, g)
    return paint


class moved:
    """Semua bagian yang dibuat di dalam blok `with` dipindah dan diputar bersama."""
    def __init__(self, pos=(0, 0, 0), rot=(0, 0, 0), scale=1.0):
        self.m = Matrix.Translation(Vector(pos)) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Scale(scale, 4)

    def __enter__(self):
        self.old = {o.name for o in PARTS}

    def __exit__(self, *_):
        for o in PARTS:
            if o.name not in self.old:
                o.data.transform(self.m)
                alive.shift(o, self.m)


def along(points, count, steps=0):
    """`count` tempat berjarak sama sepanjang jalur: (titik, arah, samping, atas, t)."""
    path = spline(points, steps or max(24, count * 3))
    out, side = [], None
    for i, at in enumerate(path):
        way = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        if side is None:
            side = way.cross(Vector((0, 1, 0)) if abs(way.y) < 0.9 else Vector((1, 0, 0))).normalized()
        side = (side - way * side.dot(way)).normalized()
        out.append((at, way, side.copy(), side.cross(way), i / (len(path) - 1)))
    return [out[round(k * (len(out) - 1) / max(1, count - 1))] for k in range(count)]


def scales_on(points, radii, mat, gap=0.016, around=9, lift=0.0035, arc=(0.0, math.tau), steps=90):
    """Sisik bertumpuk di sepanjang tubuh: satu bagian, empat segitiga per sisik."""
    if kit.LOW:
        return
    path = spline(points, steps)
    total = sum((b - a).length for a, b in zip(path, path[1:]))
    rows = max(2, int(total / gap))
    bm = bmesh.new()
    full = arc[1] - arc[0] > 6.2
    for k, (at, way, side, over, t) in enumerate(along(points, rows, steps)):
        r = _lerp_list(radii, t)
        half = (arc[1] - arc[0]) / around * 0.62
        for i in range(around):
            a = arc[0] + (arc[1] - arc[0]) * (i + (0.5 if k % 2 else 0.0)) / around
            on = lambda b, q: (side * math.cos(b) + over * math.sin(b)) * q
            size = min(gap * 1.25, r * 1.4)
            q = [at + on(a, r * 0.98) - way * size * 0.55, at + on(a + half, r * 1.01 + lift * 0.3), at + on(a, r * 1.02 + lift) + way * size * 0.95, at + on(a - half, r * 1.01 + lift * 0.3), at + on(a, r * 1.05 + lift)]
            v = [bm.verts.new(p) for p in q]
            for one, two in ((0, 1), (1, 2), (2, 3), (3, 0)):
                f = bm.faces.new((v[one], v[two], v[4]))
                f.normal_update()
                if f.normal.dot(on(a, 1.0)) < 0:
                    f.normal_flip()
    mesh = bpy.data.meshes.new("scales")
    bm.to_mesh(mesh)
    bm.free()
    ob = bpy.data.objects.new("scales", mesh)
    bpy.context.scene.collection.objects.link(ob)
    mesh.materials.append(mat.slot)
    ob["bevel"], ob["seg"], ob["small"], ob["flat"], ob["keep"] = 0.0, 1, True, True, True
    PARTS.append(ob)


def thorns(points, count, size, mat, turn=0.0, lean=0.7, radius=0.0, start=0.0, end=1.0, sides=6, grow=None):
    """Duri berbaris di punggung sebuah jalur, condong ke belakang."""
    for at, way, side, over, t in along(points, count):
        if not start <= t <= end:
            continue
        out = side * math.cos(turn) + over * math.sin(turn)
        r = radius(t) if callable(radius) else radius
        s = size * (grow(t) if grow else 1.0)
        spike(at + out * r * 0.8, at + out * (r + s) + way * s * lean, s * 0.24, mat, sides, bend=tuple(out * s * 0.14))


def suckers(points, radii, count, mat, core, turn=0.0, spread=0.5, start=0.05, end=0.93):
    """Dua baris pengisap; bagian tengahnya menyala."""
    if kit.LOW:
        return
    for at, way, side, over, t in along(points, count):
        if not start <= t <= end:
            continue
        r = _lerp_list(radii, t)
        for q in (1, -1):
            d = side * math.cos(turn + q * spread) + over * math.sin(turn + q * spread)
            e = tuple(d.to_track_quat("Z", "Y").to_euler())
            ring(r * 0.27, r * 0.11, tuple(at + d * r * 0.95), mat, sides=8, tube=4, rot=e)
            ball(at + d * r * 0.9, r * 0.2, core, sub=1, small=True)


def serpent_head(at, s, skin, inner, tooth, eye, fin, rib, rot=(0, 0, 0), tris=4200, throat=None, bite_at=0.0):
    """Kepala ular laut: rahang menganga lebar, taring jarum, dan kerah sirip yang mengembang."""
    with moved(at, rot, s):
        top = [sweep([(0, 0.0, 0.1), (0, 0.035, 0.03), (0, 0.055, -0.05), (0, 0.045, -0.15), (0, 0.034, -0.25), (0, 0.03, -0.285)], [0.047, 0.057, 0.055, 0.038, 0.024, 0.012], skin, 18, 14, (1.12, 0.66)),
               sweep([(0, 0.085, 0.05), (0, 0.096, -0.04), (0, 0.074, -0.16), (0, 0.052, -0.27)], [0.008, 0.015, 0.01, 0.006], skin, 12, 8)]
        for q in (1, -1):
            top += [sweep([(q * 0.03, 0.082, 0.05), (q * 0.055, 0.088, -0.03), (q * 0.042, 0.07, -0.12), (q * 0.022, 0.052, -0.24)], [0.011, 0.019, 0.011, 0.006], skin, 12, 8),
                    ball((q * 0.05, 0.02, 0.02), 0.034, skin, (0.7, 1, 1.4)),
                    ball((q * 0.014, 0.05, -0.265), 0.011, skin)]
        fuse(top, 0.0062, 4, skin, tris, scales(0.02, 0.003))
        low = [sweep([(0, -0.008, 0.07), (0, -0.05, 0.0), (0, -0.1, -0.08), (0, -0.128, -0.2)], [0.042, 0.038, 0.029, 0.011], skin, 14, 12, (1.12, 0.5))]
        for q in (1, -1):
            low.append(sweep([(q * 0.044, 0.01, 0.03), (q * 0.044, -0.045, -0.02), (q * 0.031, -0.088, -0.1), (q * 0.011, -0.118, -0.2)], [0.017, 0.013, 0.01, 0.006], skin, 12, 7))
        bite = alive.hinge((0, 0.0, 0.05), (-1, 0, 0), 0.15, bite_at)
        k = mark()
        fuse(low, 0.006, 3, skin, tris * 0.45, scales(0.018, 0.0025))
        tag(k, bite)
        ball((0, -0.012, -0.015), 0.036, throat or inner, (1.0, 0.95, 1.5))
        k = mark()
        tongue = [(0, -0.03, -0.02), (0, -0.05, -0.1), (0, -0.045, -0.17), (0, -0.07, -0.24)]
        sweep(tongue, [0.013, 0.012, 0.008, 0.001], inner, 14, 8, (1.4, 0.5))
        tag(k, bite, alive.bend(tongue, (0.012, 0.03, 0), rate=8))
        for q in (1, -1):
            for i in range(9):
                t = i / 8
                x, z = q * (0.04 - 0.027 * t), -0.055 - t * 0.215
                long = 0.072 if i in (6, 7) else 0.026 + 0.016 * (i % 2)
                spike((x, 0.032 - 0.006 * t, z), (x * 0.92, 0.032 - long, z + 0.012), 0.0062, tooth, 6, bend=(q * 0.003, 0, -0.005))
                y = -0.058 - t * 0.055
                k = mark()
                spike((x * 0.92, y, z + 0.015), (x * 0.88, y + (0.058 if i == 7 else 0.02 + 0.012 * (i % 2)), z), 0.0056, tooth, 6, bend=(q * 0.003, 0, -0.004))
                tag(k, bite)
            ball((q * 0.052, 0.067, -0.055), 0.0165, eye, (0.6, 0.85, 1.4), sub=2)
            # Kerah sirip.
            k = mark()
            ribs = []
            for i in range(6):
                a = 1.25 - i * 0.52
                d = Vector((q * math.cos(a) * 0.75, math.sin(a), 0))
                root = Vector((0, 0.012, 0.045)) + d * 0.045
                tip = root + d * (0.125 - 0.012 * abs(i - 1.5)) + Vector((0, 0, 0.095))
                ribs.append([root, root.lerp(tip, 0.55) + d * 0.022, tip])
            fan(ribs, fin, 0.0028, 0.3, 5)
            for r in ribs:
                sweep(r, [0.0062, 0.0046, 0.0004], rib, 10, 6)
            tag(k, alive.fringe([(0, 0.012, 0.03), (0, 0.012, 0.05)], 0.12, lambda p: np.stack([p[:, 0] * -0.12, p[:, 1] * -0.12, np.full(len(p), 0.03)], 1), 0.05, 0, bite_at))
            k = mark()
            feeler = [(q * 0.018, 0.045, -0.27), (q * 0.05, 0.02, -0.31), (q * 0.075, -0.03, -0.29), (q * 0.085, -0.065, -0.22)]
            sweep(feeler, [0.0052, 0.004, 0.003, 0.0004], rib, 16, 6)
            tag(k, alive.bend(feeler, (q * 0.022, 0.02, 0.012), phase=q))


def chain(a, b, count, mat, r=0.0095):
    """Rantai bergantung."""
    a, b = Vector(a), Vector(b)
    e = (b - a).to_track_quat("X", "Z").to_euler()
    for i in range(count):
        p = a.lerp(b, (i + 0.5) / count)
        ring(r, r * 0.3, tuple(p), mat, sides=12, tube=6, rot=tuple((e.to_matrix() @ Euler((math.pi / 2 * (i % 2), 0, 0)).to_matrix()).to_euler()))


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


def guard(z, y, length, drop, mat):
    sweep([(0, y, z), (0, y - drop * 0.75, z + length * 0.04), (0, y - drop, z + length * 0.4), (0, y - drop * 0.92, z + length * 0.85), (0, y - drop * 0.3, z + length)], [0.0066, 0.0056, 0.0056, 0.0058, 0.0066], mat, 20, 8, (1.4, 0.8))
