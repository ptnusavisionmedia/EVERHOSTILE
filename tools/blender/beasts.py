"""Bagian makhluk yang dipakai senjata Laut dan Arkana: kepala naga, tengkorak, sayap, tentakel."""
from kit import *
from kit import _lerp_list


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


def dragon_head(at, s, skin, jaw, tooth, eye, horn, tris=9000, relief=0.0022, open_=1.0):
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
    fuse(low, 0.006 * s, 3, jaw, tris * 0.45, scales(0.015 * s, relief * s))
    for q in (1, -1):
        for i in range(8):
            t = i / 7
            z = -0.075 - t * 0.2
            x = 0.0375 - 0.024 * max(0, t - 0.35) / 0.65 - 0.003 * t
            long = (0.042 if i in (5, 6) else 0.02 + 0.008 * (i % 2))
            spike(P(q * x, 0.038, z), P(q * x * 0.96, 0.038 - long, z + 0.006), 0.0062 * s, tooth, 6)
            if i < 7:
                y = -0.034 * o - t * 0.024 * o
                spike(P(q * x * 0.88, y, z + 0.012), P(q * x * 0.86, y + 0.02 + 0.012 * (i == 5), z + 0.008), 0.0054 * s, tooth, 6)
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
        if not LOW:
            spike(P(q * 0.05, -0.24, 0.86), P(q * 0.06, 0.0, 0.86), 0.06 * r, black, 5)
    if not LOW:
        for i in range(7):
            x = -0.27 + i * 0.09
            z = 0.8 - abs(x) * 0.45
            for y, h in ((-0.6, 0.15), (-0.77, 0.13)):
                ball(P(x, y, z - (0.1 if y < -0.7 else 0)), 0.058 * r, bone, (0.85, 1.6, 0.8), sub=1, small=True)
    return b


def tentacle(points, thick, steps, skin, sucker, under, rows=2):
    """Tentakel meruncing dengan dua baris pengisap bercincin."""
    path = spline(points, steps)
    sweep([tuple(p) for p in path], [thick, thick * 0.92, thick * 0.74, thick * 0.5, thick * 0.12], skin, 0, 14, fn=lambda a, t: 1.0 + 0.05 * math.sin(t * 90))
    if LOW:
        return
    under = Vector(under)
    n = len(path)
    gap = max(1, round(n / (sum((b - a).length for a, b in zip(path, path[1:])) / (thick * 0.95))))
    for i in range(1, n - 3, gap):
        t = i / (n - 1)
        r = thick * _lerp_list([1, 0.92, 0.74, 0.5, 0.12], t)
        way = (path[i + 1] - path[i - 1]).normalized()
        out = (under - way * under.dot(way))
        if out.length < 0.1:
            continue
        out.normalize()
        side = way.cross(out)
        for q in ((1, -1) if rows == 2 else (0,)):
            d = (out + side * q * 0.55).normalized()
            p = path[i] + d * r * 0.94
            e = tuple(d.to_track_quat("Z", "Y").to_euler())
            ring(r * 0.27, r * 0.1, tuple(p), sucker, sides=8, tube=4, rot=e)


def feather_wing(root, side, mats, n=6, length=0.12, lift=0.07, back=0.1):
    """Sayap berbulu logam yang terlipat ke belakang."""
    x, y, z = root
    for layer, (mat, k) in enumerate(zip(mats, (1.0, 0.66))):
        for i in range(n):
            t = i / (n - 1)
            a = Vector((x + side * (0.004 + layer * 0.004), y + 0.01 * (1 - t), z + 0.012 * i * k))
            tip = a + Vector((side * (0.035 + 0.02 * (1 - t)) * k, (lift * (1 - t) + 0.008) * k, (back * (0.55 + 0.55 * t)) * k))
            sweep([a, a.lerp(tip, 0.5) + Vector((side * 0.012, 0.012 * (1 - t), 0)), tip], [0.004, 0.0098 * (0.7 + 0.3 * k), 0.0004], mat, 9, 8, (0.32, 1.0))
