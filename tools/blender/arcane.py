"""Senjata Arkana: petir, naga api, es, arwah, dan bulan."""
from beasts import *
from sea import guard, hook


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
    sweep(pts, [r, r * 0.9, r * 0.35], mat, 0, 5)
    if not LOW:
        for i in range(2, steps - 1, 2):
            d = Vector([rng.uniform(-1, 1) for _ in range(3)]).normalized() * jag * 1.7
            sweep([pts[i], pts[i] + d, pts[i] + d * 1.5 + (b - a).normalized() * jag], [r * 0.6, r * 0.4, 0.0003], mat, 0, 4, small=True)


def scroll(at, r, side, mat, turns=1.4, flip=1, thick=0.0042):
    """Ukiran sulur melingkar di sisi badan."""
    x, y, z = at
    pts = []
    for i in range(19):
        t = i / 18
        a = t * turns * math.tau
        q = r * (1 - 0.82 * t)
        pts.append((x + side * 0.0008, y + math.sin(a) * q * flip, z - r + math.cos(a) * q))
    sweep(pts, [thick * 0.3, thick, thick * 0.9, thick * 0.5], mat, 34, 7)


def grip(z, top, m, body, trim, cheek, gem, lean=0.08):
    """Gagang berukir dengan pipi berpola dan permata di pangkalnya."""
    plate(soft([(z - 0.07, top), (z - 0.04, top - 0.07), (z - 0.034, top - 0.17), (z - 0.022, top - 0.205), (z + 0.07, top - 0.2), (z + 0.062, top - 0.16), (z + 0.036, top - 0.07), (z + 0.062, top)], 2), 0.044, body, 0.012, seg=3)
    for s in (1, -1):
        plate(soft([(z - 0.026, top - 0.045), (z - 0.018, top - 0.1), (z - 0.012, top - 0.176), (z + 0.044, top - 0.174), (z + 0.022, top - 0.1), (z + 0.03, top - 0.045)], 2), 0.006, cheek, 0.0025, s * 0.0225)
        for i in range(5):
            y = top - 0.064 - i * 0.025
            c = z + 0.004 + i * 0.0036
            sweep([(s * 0.026, y + 0.011, c - 0.018), (s * 0.0275, y - 0.004, c), (s * 0.026, y + 0.011, c + 0.02)], [0.0008, 0.0026, 0.0008], trim, 10, 6)
    box((0.054, 0.018, 0.108), (0, top - 0.207, z + 0.024), trim, 0.007, (0.05, 0, 0), 3)
    crystal((0, top - 0.204, z + 0.026), (0, top - 0.25, z + 0.032), 0.018, gem, 6)


# --- Tongkat Petir -----------------------------------------------------------------

def pistol():
    m = palette()
    # Badan emas dengan ukiran sulur.
    plate(soft([(-0.09, 0.09), (0.02, 0.104), (0.14, 0.108), (0.226, 0.082), (0.248, 0.036), (0.214, -0.012), (0.1, -0.03), (-0.09, 0.024)], 2), 0.046, m["ebony"], 0.011, seg=3)
    rim = soft([(-0.095, 0.094), (0.02, 0.109), (0.14, 0.113), (0.232, 0.086), (0.254, 0.036), (0.218, -0.017), (0.1, -0.035), (-0.095, 0.019)], 2)
    for s in (1, -1):
        sweep([(s * 0.0215, y, z) for z, y in rim + rim[:1]], [0.0044, 0.0044], m["gold"], 0, 7)
        scroll((s * 0.024, 0.044, 0.21), 0.026, s, m["gold"], 1.5)
        scroll((s * 0.024, 0.012, 0.13), 0.017, s, m["gold"], 1.3, -1, 0.0034)
        scroll((s * 0.024, 0.078, -0.015), 0.016, s, m["gold"], 1.3, 1, 0.0034)
    # Jantung badai: kristal di dalam cincin runa.
    crystal((0, 0.012, 0.07), (0, 0.128, 0.07), 0.034, m["bolt"], 6)
    for s in (1, -1):
        ring(0.034, 0.0056, (s * 0.024, 0.056, 0.07), m["gold"], "x", 30)
        for i in range(6):
            a = math.tau * i / 6
            spike((s * 0.025, 0.056 + math.cos(a) * 0.036, 0.07 + math.sin(a) * 0.036), (s * 0.033, 0.056 + math.cos(a) * 0.017, 0.07 + math.sin(a) * 0.017), 0.0052, m["gold"], 6)
    # Laras: batang kristal petir diapit tiga rel bercakar dan kumparan.
    c = Vector((0, 0.062, 0))
    cyl(0.0125, 0.2, (0, 0.062, -0.175), m["bolt"], sides=14)
    for i in range(3):
        a = math.tau * i / 3 + math.pi / 2
        d = Vector((math.cos(a), math.sin(a), 0))
        F = lambda r, z: c + d * r + Vector((0, 0, z))
        sweep([F(0.026, -0.07), F(0.036, -0.13), F(0.03, -0.2), F(0.043, -0.262), F(0.034, -0.305), F(0.016, -0.322)], [0.0095, 0.009, 0.0074, 0.0085, 0.0055, 0.0004], m["gold"], 28, 9)
        lightning(F(0.034, -0.268), c + Vector((0, 0, -0.226)), 0.0026, m["storm"], 4 + i, 0.006, 5)
        spike(F(0.04, -0.245), F(0.062, -0.222), 0.0062, m["gold"], 7)
    for i in range(7):
        ring(0.0235, 0.0038, (0, 0.062, -0.092 - i * 0.0175), m["silver"] if i % 2 else m["gold2"], sides=28)
    ring(0.031, 0.0066, (0, 0.062, -0.076), m["gold"], sides=30)
    ring(0.0285, 0.0052, (0, 0.062, -0.222), m["gold"], sides=30)
    ball((0, 0.062, -0.272), 0.0185, m["storm"], sub=3)
    # Kilat merambat di luar.
    for i in range(3):
        a = math.tau * i / 3 + 0.6
        lightning((math.cos(a) * 0.036, 0.062 + math.sin(a) * 0.036, -0.08), (math.cos(a + 1.8) * 0.035, 0.062 + math.sin(a + 1.8) * 0.035, -0.225), 0.0025, m["bolt"], 20 + i, 0.007, 8)
    # Sayap petir di sisi dan mahkota kristal.
    for s in (1, -1):
        feather_wing((s * 0.023, 0.07, 0.11), s, (m["gold"], m["silver"]), 6, lift=0.085, back=0.13)
    for i, (z, h) in enumerate(((0.005, 0.036), (0.03, 0.055), (0.115, 0.045), (0.14, 0.03))):
        crystal((0, 0.094, z), (0, 0.1 + h, z + 0.02), 0.0095, m["storm"] if i % 2 else m["bolt"], 6)
    grip(0.146, -0.018, m, m["ebony"], m["gold"], m["hide"], m["bolt"])
    guard(-0.02, -0.02, 0.118, 0.062, m["gold"])
    hook(0.036, -0.022, m["silver"])
    runes(5, -0.06, 0.02, 0.05, 0.0056, m["bolt"], 0.0236, 2)


# --- Naga Api -----------------------------------------------------------------------

def shotgun():
    m = palette()
    red = Mat("b02a1c", 0.28, paint=shade("e0a04c", "a3201a", "Y", 0.05, 0.75, 0.16, 50))
    jaw = Mat("d8a052", 0.36, paint=shade("7d1a14", "e8b566", "y", 0.03, -0.05, 0.12))
    horn = Mat("3a2a2a", 0.3, paint=shade("5a3a30", "181214", "z", -0.58, -0.36, 0.05))
    # Kepala naga; api menyala di kerongkongannya.
    dragon_head((0, 0.012, -0.56), 0.84, red, jaw, m["bone"], m["ember"], horn, 11000, 0.0026, 1.15)
    ball((0, 0.018, -0.585), 0.03, m["fire"], (1.1, 0.85, 1.9))
    ball((0, 0.018, -0.655), 0.0165, m["ember"], (1, 0.8, 1.5))
    for i in range(6):
        a = math.tau * i / 6 + 0.3
        x, y = math.cos(a) * 0.02, 0.016 + math.sin(a) * 0.014
        sweep([(x, y, -0.6), (x * 1.4, y + 0.002, -0.67), (x * 0.9, y + 0.006, -0.72 - 0.02 * (i % 2))], [0.0085, 0.0075, 0.0004], m["fire"] if i % 2 else m["ember"], 8, 7)
    # Leher bersisik lapis menyatu dengan laras.
    lathe([(0, 0), (0, 0.044), (0.18, 0.04), (0.36, 0.044), (0.46, 0.05), (0.46, 0)], Mat("701810", 0.4), (0, 0.028, -0.06), sides=26)
    for row in range(13):
        z = -0.095 - row * 0.034
        r = 0.043 + 0.004 * abs(row - 5) / 6
        for i in range(9):
            a = math.pi * (-0.12 + 1.24 * (i + 0.5 * (row % 2)) / 8.5)
            d = Vector((math.cos(a), math.sin(a), 0))
            p = Vector((0, 0.028, z)) + d * r
            sweep([p + Vector((0, 0, -0.016)), p + d * 0.0045, p + d * 0.0075 + Vector((0, 0, 0.024))], [0.009, 0.0105, 0.0006], red, 0, 6, (1.0, 0.36), up=tuple(d))
    for i in range(8):
        z = -0.1 - i * 0.052
        ring(0.041, 0.006, (0, 0.024, z), m["gold2"], sides=26, tube=6)
    for i in range(10):
        z = -0.08 - i * 0.046
        h = 0.026 + 0.012 * math.sin(i / 9 * math.pi)
        plate(soft([(z - 0.014, 0.068), (z + 0.006, 0.07 + h * 0.6), (z + 0.028, 0.074 + h), (z + 0.018, 0.068)], 1, 0.12), 0.0085, horn, 0.003)
    # Rahim api: badan dengan tungku berjeruji.
    plate(soft([(-0.075, -0.048), (-0.085, 0.05), (-0.02, 0.078), (0.12, 0.08), (0.22, 0.054), (0.245, -0.01), (0.19, -0.058), (0.02, -0.062)], 2), 0.06, m["iron"], 0.013, seg=3)
    ball((0, 0.012, 0.055), 0.04, m["fire"], (0.84, 1, 1.35))
    for s in (1, -1):
        ring(0.043, 0.0062, (s * 0.0285, 0.012, 0.055), m["gold"], "x", 34)
        for i in range(4):
            z = 0.026 + i * 0.0195
            h = math.sqrt(max(0, 0.042 ** 2 - (z - 0.055) ** 2))
            sweep([(s * 0.03, 0.012 - h, z), (s * 0.04, 0.012, z), (s * 0.03, 0.012 + h, z)], [0.0036, 0.0045, 0.0036], m["gold2"], 8, 7)
        scroll((s * 0.031, 0.008, 0.196), 0.03, s, m["gold"], 1.5)
        scroll((s * 0.031, 0.05, 0.13), 0.016, s, m["gold"], 1.3, -1, 0.0034)
        # Sayap naga terlipat.
        bones = [[(s * 0.034, 0.05, 0.0), (s * (0.075 + i * 0.006), 0.105 - i * 0.017, 0.055 + i * 0.012), (s * (0.09 - i * 0.004), 0.16 - i * 0.045, 0.17 + i * 0.018)] for i in range(4)]
        fan(bones, Mat("c2451c", 0.45, paint=shade("6e140e", "f08a34", "z", 0.0, 0.2, 0.1)), 0.0026, 0.2, 5)
        for b in bones:
            sweep(b, [0.0072, 0.0052, 0.0006], horn, 12, 7)
        spike((s * 0.075, 0.105, 0.055), (s * 0.088, 0.135, 0.03), 0.0055, m["bone"], 6)
    # Pompa: cakar naga menggenggam gagang.
    lathe([(0, 0), (0, 0.022), (0.01, 0.027), (0.09, 0.031), (0.17, 0.027), (0.18, 0.022), (0.18, 0)], m["hide"], (0, -0.047, -0.29), sides=22)
    for i in range(8):
        ring(0.0298, 0.0034, (0, -0.047, -0.31 - i * 0.0195), m["gold2"], sides=22, tube=6)
    for s in (1, -1):
        for i in range(3):
            z = -0.32 - i * 0.055
            sweep([(s * 0.02, -0.004, z), (s * 0.042, -0.03, z - 0.004), (s * 0.034, -0.062, z - 0.012)], [0.0095, 0.0085, 0.0062], red, 10, 8)
            spike((s * 0.034, -0.06, z - 0.012), (s * 0.012, -0.088, z - 0.03), 0.0066, m["bone"], 7, bend=(s * 0.006, -0.004, 0))
    # Popor: kayu hitam dengan ekor berduri memeluknya.
    plate(soft([(0.19, 0.046), (0.29, 0.012), (0.4, 0.024), (0.52, 0.03), (0.61, 0.036), (0.626, -0.02), (0.6, -0.09), (0.63, -0.15), (0.596, -0.17), (0.54, -0.16), (0.44, -0.106), (0.36, -0.08), (0.3, -0.08), (0.26, -0.17), (0.178, -0.152), (0.21, -0.055)], 2), 0.046, m["ebony"], 0.014, seg=4)
    tail = [(0, 0.05, 0.17), (0.004, 0.05, 0.24), (-0.006, 0.026, 0.31), (0.005, 0.036, 0.39), (-0.004, 0.044, 0.47), (0.016, 0.044, 0.535), (0.034, 0.012, 0.572), (0.035, -0.04, 0.56), (0.033, -0.058, 0.52), (0.031, -0.038, 0.49), (0.03, -0.022, 0.505)]
    sweep(tail, [0.024, 0.021, 0.0175, 0.014, 0.0105, 0.0065, 0.001], red, 70, 11, fn=lambda a, t: 1 + 0.06 * math.sin(t * 150))
    for i in range(9):
        z = 0.215 + i * 0.036
        y = 0.062 - 0.02 * math.sin(min(1, i / 2.6) * math.pi / 2) + 0.012 * max(0, i - 3) / 5
        plate(soft([(z - 0.011, y - 0.006), (z + 0.004, y + 0.012), (z + 0.024, y + 0.024 - i * 0.0012), (z + 0.014, y - 0.006)], 1, 0.12), 0.007, horn, 0.0025)
    for s in (1, -1):
        scroll((s * 0.024, -0.07, 0.6), 0.03, s, m["gold"], 1.5)
        for i in range(5):
            y = -0.07 - i * 0.018
            sweep([(s * 0.0235, y + 0.008, 0.208 + i * 0.001), (s * 0.026, y - 0.003, 0.232 - i * 0.001), (s * 0.0235, y + 0.008, 0.258 - i * 0.002)], [0.0008, 0.0028, 0.0008], m["gold"], 9, 6)
    plate(soft([(0.594, 0.04), (0.616, 0.044), (0.638, -0.02), (0.612, -0.09), (0.642, -0.155), (0.606, -0.176), (0.592, -0.15), (0.594, -0.09), (0.61, -0.02)], 2), 0.052, m["gold"], 0.007)
    guard(0.066, -0.05, 0.12, 0.058, m["gold"])
    hook(0.112, -0.052, m["ember"])
    runes(6, -0.05, 0.02, -0.044, 0.005, m["fire"], 0.0305, 8)


# --- Busur Silang Es ------------------------------------------------------------------

def rifle():
    m = palette()
    rng = random.Random(21)
    # Rel panjang berukir dengan alur beku.
    plate(soft([(-0.8, 0.012), (-0.79, 0.03), (-0.5, 0.042), (-0.1, 0.052), (0.14, 0.056), (0.25, 0.034), (0.25, -0.02), (0.17, -0.054), (-0.02, -0.05), (-0.22, -0.034), (-0.6, -0.014), (-0.79, -0.004)], 1), 0.046, m["silver"], 0.01, seg=3)
    for s in (1, -1):
        sweep([(s * 0.0236, 0.02, 0.2), (s * 0.0236, 0.026, -0.1), (s * 0.0236, 0.02, -0.4), (s * 0.0236, 0.014, -0.76)], [0.002, 0.0046, 0.0042, 0.0012], m["frost"], 30, 7)
        scroll((s * 0.0236, 0.0, 0.22), 0.03, s, m["gold"], 1.5)
        scroll((s * 0.0236, -0.016, 0.02), 0.02, s, m["gold"], 1.3, -1, 0.0036)
        scroll((s * 0.0236, 0.0, -0.14), 0.018, s, m["gold"], 1.3, 1, 0.0034)
    # Sayap busur: tulang perak berlapis bilah kristal es.
    for s in (1, -1):
        arm = [(0, 0.022, -0.62), (s * 0.1, 0.034, -0.665), (s * 0.2, 0.038, -0.645), (s * 0.285, 0.03, -0.56), (s * 0.33, 0.022, -0.455)]
        sweep(arm, [0.02, 0.0165, 0.013, 0.0095, 0.004], m["silver"], 34, 10, (0.8, 1.15))
        path = spline(arm, 40)
        n = len(path)
        for i in range(12):
            k = min(n - 2, int((0.08 + i / 11 * 0.82) * (n - 1)))
            p = path[k]
            way = (path[k + 1] - path[max(0, k - 1)]).normalized()
            out = Vector((way.z * s, 0, -way.x * s)).normalized()
            if out.z > 0 and i < 6:
                out = -out
            long = 0.04 + 0.075 * math.sin((i + 1) / 13 * math.pi) * (1.0 if i % 2 == 0 else 0.62)
            crystal(p - out * 0.006, p + out * long + way * long * 0.75 + Vector((0, 0.012 * (1 if i % 2 else -1), 0)), 0.0105 + 0.004 * (i % 2 == 0), m["ice"] if i % 3 else m["frost"], 6, 0.3)
        for k in (0.25, 0.5, 0.75):
            p = path[int(k * (n - 1))]
            ball(p, 0.0165 - k * 0.006, m["gold"], sub=2)
        crystal(path[-1] - Vector((0, 0, 0.02)), path[-1] + Vector((s * 0.012, 0, 0.06)), 0.0125, m["frost"], 6)
        # Tali cahaya ke kait.
        sweep([path[-1], (s * 0.16, 0.04, -0.27), (0, 0.054, -0.09)], [0.0026, 0.0026], m["frost"], 16, 6)
    # Mahkota es di sambungan busur.
    ball((0, 0.024, -0.62), 0.033, m["silver"], (1.05, 1.0, 1.25))
    ring(0.035, 0.0058, (0, 0.024, -0.62), m["gold"], sides=30)
    for i in range(9):
        a = math.tau * i / 9
        d = Vector((math.cos(a), math.sin(a), 0))
        crystal(Vector((0, 0.024, -0.64)) + d * 0.026, Vector((0, 0.024, -0.72 - 0.03 * (i % 2))) + d * 0.055, 0.0085, m["ice"] if i % 2 else m["frost"], 6)
    # Anak panah es dengan inti cahaya.
    cyl(0.0078, 0.72, (0, 0.062, -0.46), m["frost"], sides=10)
    for i in range(4):
        a = math.tau * i / 4
        d = Vector((math.cos(a), math.sin(a), 0))
        crystal((0, 0.062, -0.75), tuple(Vector((0, 0.045, -0.83)) + d * 0.028), 0.0085, m["ice"], 5)
    crystal((0, 0.058, -0.73), (0, 0.02, -0.9), 0.019, m["frost"], 6)
    for i in range(6):
        z = -0.16 - i * 0.075
        plate([(z + 0.012, 0.038), (z + 0.004, 0.056), (z - 0.006, 0.056), (z - 0.012, 0.038)], 0.02, m["gold2"], 0.002)
    # Kait, roda pengerek, dan reaktor es.
    box((0.034, 0.03, 0.05), (0, 0.064, -0.075), m["iron"], 0.006)
    for s in (1, -1):
        sweep([(s * 0.013, 0.07, -0.06), (s * 0.014, 0.098, -0.085), (s * 0.012, 0.088, -0.112)], [0.0068, 0.0055, 0.0006], m["gold"], 10, 7)
        lathe([(0, 0), (0, 0.027), (0.004, 0.03), (0.01, 0.03), (0.013, 0.026), (0.013, 0)], m["gold2"], (s * 0.0225 + (0 if s < 0 else 0.013), 0.012, 0.062), "x", 28, fn=lambda a, d: 1 + 0.07 * (1 if math.sin(a * 12) > 0 else -1))
        crystal((s * 0.03, 0.012, 0.062), (s * 0.056, 0.012, 0.062), 0.0145, m["frost"], 6)
    for i in range(7):
        z = 0.02 + i * 0.024
        h = 0.03 + 0.05 * math.sin((i + 1) / 8 * math.pi)
        x = 0.01 * (1 if i % 2 else -1)
        crystal((x * 0.6, 0.044, z), (x * 1.8, 0.056 + h, z + 0.026), 0.0125, m["ice"] if i % 2 else m["frost"], 6, 0.4)
    # Pegangan depan dan gagang.
    lathe([(0, 0), (0, 0.021), (0.01, 0.026), (0.08, 0.029), (0.15, 0.026), (0.16, 0.021), (0.16, 0)], m["ebony"], (0, -0.048, -0.28), sides=20)
    for i in range(8):
        ring(0.0278, 0.0032, (0, -0.048, -0.298 - i * 0.0178), m["silver"], sides=20, tube=6)
    for z in (-0.276, -0.444):
        ring(0.0265, 0.0064, (0, -0.048, z), m["gold"], sides=24)
    crystal((0, -0.048, -0.44), (0, -0.058, -0.5), 0.0165, m["frost"], 6)
    grip(0.176, -0.028, m, m["ebony"], m["silver"], m["hide"], m["frost"])
    guard(0.01, -0.044, 0.118, 0.06, m["silver"])
    hook(0.066, -0.044, m["gold"])
    # Popor rangka perak mengapit bongkah es.
    sweep([(0, 0.022, 0.23), (0, 0.034, 0.36), (0, 0.04, 0.5), (0, 0.03, 0.6)], [0.016, 0.0125, 0.0125, 0.016], m["silver"], 22, 11)
    sweep([(0, -0.03, 0.22), (0, -0.045, 0.33), (0, -0.09, 0.46), (0, -0.148, 0.6)], [0.014, 0.0115, 0.0115, 0.015], m["silver"], 22, 11)
    plate(soft([(0.585, 0.05), (0.61, 0.05), (0.624, -0.05), (0.612, -0.165), (0.585, -0.165), (0.602, -0.05)], 2), 0.046, m["gold"], 0.008)
    for i in range(7):
        t = i / 6
        z = 0.3 + t * 0.26
        crystal((0, 0.034, z), (rng.uniform(-0.01, 0.01), -0.02 - t * 0.075, z + 0.02), 0.011 + 0.009 * t, m["ice"] if i % 2 else m["frost"], 6, 0.3)
    # Teropong kristal.
    lathe([(0, 0), (0, 0.02), (0.006, 0.0235), (0.03, 0.0225), (0.05, 0.0165), (0.11, 0.0165), (0.13, 0.0235), (0.15, 0.025), (0.156, 0.022), (0.15, 0.018), (0.14, 0)], m["silver"], (0, 0.142, 0.19), sides=28)
    for z in (0.189, 0.05):
        cyl(0.0185, 0.003, (0, 0.142, z), m["frost"], sides=24)
    for z in (0.155, 0.08):
        ring(0.0195, 0.0048, (0, 0.142, z), m["gold"], sides=26)
        sweep([(0, 0.05, z), (0, 0.09, z + 0.004), (0, 0.124, z)], [0.009, 0.006, 0.009], m["gold2"], 10, 9)
    runes(8, -0.6, -0.26, 0.0, 0.006, m["frost"], 0.0236, 6)


# --- Meriam Arwah ----------------------------------------------------------------------

def minigun():
    m = palette()
    # Tungku arwah: rusuk besar mengurung nyala hijau.
    lathe([(0, 0), (0.004, 0.05), (0.04, 0.078), (0.12, 0.086), (0.22, 0.08), (0.27, 0.06), (0.28, 0)], m["soul"], (0, 0, 0.31), sides=30, fn=lambda a, d: 1 + 0.05 * math.sin(a * 5 + d * 40))
    for i in range(9):
        z = 0.285 - i * 0.031
        w = 0.1 + 0.014 * math.sin(i / 8 * math.pi)
        for s in (1, -1):
            sweep([(s * 0.008, 0.1 + 0.012 * math.sin(i / 8 * math.pi), z + 0.012), (s * w * 0.72, w * 0.76, z), (s * w, 0.0, z - 0.01), (s * w * 0.72, -w * 0.72, z - 0.006), (s * 0.018, -w * 0.96, z)], [0.0115, 0.0105, 0.0092, 0.0085, 0.0062], m["bone"], 22, 8, (0.75, 1.15))
        ball((0, 0.108 + 0.012 * math.sin(i / 8 * math.pi), z + 0.012), 0.018, m["old"], (1.15, 0.8, 0.8), sub=2)
        spike((0, 0.115 + 0.012 * math.sin(i / 8 * math.pi), z + 0.012), (0, 0.15 + 0.012 * math.sin(i / 8 * math.pi), z + 0.036), 0.0082, m["bone"], 7)
    sweep([(0, -0.098, 0.3), (0, -0.112, 0.16), (0, -0.098, 0.03)], [0.014, 0.017, 0.013], m["old"], 14, 9)
    for z, r in ((0.325, 0.098), (0.018, 0.106)):
        lathe([(0, 0), (0, r - 0.008), (0.006, r), (0.024, r), (0.03, r - 0.008), (0.03, 0)], m["iron"], (0, 0, z), sides=44)
        for i in range(10):
            a = math.tau * i / 10
            spike((math.cos(a) * r * 0.94, math.sin(a) * r * 0.94, z - 0.015), (math.cos(a) * r * 1.17, math.sin(a) * r * 1.17, z - 0.015), 0.0085, m["gold2"], 6)
    # Tengkorak besar di pangkal menatap ke belakang, dua di sisi.
    skull((0, 0.012, 0.345), 0.058, m["bone"], m["black"], m["soul"], tris=3600, rot=(0, 0, 0))
    for s in (1, -1):
        skull((s * 0.112, 0.012, 0.16), 0.036, m["bone"], m["black"], m["soul"], s, 2400)
        ring(0.044, 0.0055, (s * 0.1, 0.012, 0.16), m["gold2"], "x", 30)
        for q in (1, -1):
            sweep([(s * 0.1, 0.03, 0.16 + q * 0.03), (s * 0.128, 0.056, 0.16 + q * 0.05), (s * 0.13, 0.092, 0.16 + q * 0.052)], [0.0082, 0.0065, 0.0004], m["old"], 14, 8, fn=lambda a, t: 1 + 0.09 * math.sin(t * 60))
    # Enam laras tulang mengelilingi inti arwah.
    lathe([(0.76 * i / 30, 0.028) for i in range(31)] + [(0.765, 0)], m["soul"], (0, 0, -0.03), sides=18, fn=lambda a, d: 1 + 0.2 * math.sin(a * 2 + d * 30))
    for i in range(6):
        a = math.tau * i / 6
        x, y = math.cos(a) * 0.068, math.sin(a) * 0.068
        lathe([(0, 0), (0, 0.0245), (0.02, 0.026), (0.05, 0.0185), (0.2, 0.0165), (0.31, 0.0185), (0.335, 0.0255), (0.36, 0.0255), (0.385, 0.0185), (0.55, 0.0165), (0.7, 0.0185), (0.73, 0.0265), (0.768, 0.0275), (0.776, 0.023), (0.776, 0.0145), (0.72, 0.0135), (0.72, 0)], m["bone"] if i % 2 == 0 else m["iron"], (x, y, -0.02), sides=18)
        cyl(0.0136, 0.003, (x, y, -0.765), m["soul"], sides=14)
    for z in (-0.07, -0.405, -0.74):
        lathe([(0, 0.086), (0, 0.1), (0.005, 0.105), (0.021, 0.105), (0.026, 0.1), (0.026, 0.086)], m["iron"], (0, 0, z + 0.013), sides=44)
        for i in range(8):
            a = math.tau * (i + 0.5) / 8
            d = Vector((math.cos(a), math.sin(a), 0))
            crystal(d * 0.1 + Vector((0, 0, z)), d * 0.125 + Vector((0, 0, z)), 0.0075, m["soul"] if i % 2 else m["gold2"], 5)
    # Tangan tulang mencengkeram ujung laras.
    for i in range(5):
        a = math.tau * i / 5 + 0.3
        d = Vector((math.cos(a), math.sin(a), 0))
        P = lambda r, z: d * r + Vector((0, 0, z))
        joints = [P(0.1, -0.62), P(0.121, -0.68), P(0.12, -0.75), P(0.104, -0.8)]
        for p, q in zip(joints, joints[1:]):
            sweep([p, p.lerp(q, 0.5), q], [0.0105, 0.0066, 0.0095], m["bone"], 8, 8)
            ball(q, 0.0108, m["old"], sub=2)
        spike(joints[-1], P(0.078, -0.838), 0.0085, m["bone"], 7)
    # Arwah melilit laras.
    for i in range(3):
        a0 = math.tau * i / 3
        pts = [(math.cos(a0 + t * 4.4) * (0.108 + 0.012 * math.sin(t * 11)), math.sin(a0 + t * 4.4) * (0.108 + 0.012 * math.sin(t * 11)), -0.09 - t * 0.55) for t in [k / 15 for k in range(16)]]
        sweep(pts, [0.0008, 0.0078, 0.0095, 0.007, 0.0006], m["soul"], 60, 8)
    # Pegangan atas dari tulang paha.
    for z in (-0.11, 0.07):
        sweep([(0, 0.1, z), (0, 0.15, z * 1.12), (0, 0.186, z)], [0.013, 0.0095, 0.0125], m["iron"], 12, 11)
    lathe([(0, 0), (0.002, 0.014), (0.014, 0.0225), (0.034, 0.0155), (0.1, 0.0165), (0.186, 0.0155), (0.206, 0.0225), (0.218, 0.014), (0.22, 0)], m["bone"], (0, 0.19, 0.09), sides=20)
    for i in range(6):
        ring(0.0172, 0.0026, (0, 0.19, 0.03 - i * 0.02), m["hide"], sides=18, tube=6)
    # Gagang belakang.
    grip(0.292, -0.07, m, m["ebony"], m["gold2"], m["hide"], m["soul"])
    guard(0.165, -0.09, 0.115, 0.062, m["gold2"])
    hook(0.215, -0.09, m["bone"])
    # Lentera arwah tergantung pada rantai.
    c = Vector((-0.165, -0.125, 0.12))
    ball(c, 0.046, m["soul"], (1, 1.2, 1))
    for y, r in ((0.062, 0.05), (-0.062, 0.054)):
        lathe([(0, 0), (0, r), (0.004, r + 0.004), (0.012, r + 0.004), (0.016, r), (0.016, 0)], m["iron"], tuple(c + Vector((0, y - 0.008, 0))), "y", 8)
    lathe([(0, 0.052), (0.02, 0.036), (0.034, 0.014), (0.045, 0.012), (0.045, 0)], m["iron"], tuple(c + Vector((0, 0.066, 0))), "y", 8, fn=None)
    for i in range(6):
        a = math.tau * i / 6
        d = Vector((math.cos(a), 0, math.sin(a)))
        sweep([c + d * 0.05 + Vector((0, 0.062, 0)), c + d * 0.057, c + d * 0.052 - Vector((0, 0.062, 0))], [0.005, 0.0042, 0.005], m["gold2"], 8, 7)
        spike(c + d * 0.045 - Vector((0, 0.07, 0)), c + d * 0.036 - Vector((0, 0.108, 0)), 0.0085, m["iron"], 6)
    skull(tuple(c + Vector((0, 0.002, 0))), 0.026, m["bone"], m["black"], m["ember"], -1, 1500)
    for i in range(6):
        t = i / 5
        p = Vector((-0.165, -0.012, 0.12)).lerp(Vector((-0.092, 0.07, 0.12)), t)
        ring(0.0095, 0.0028, tuple(p), m["gold2"], sides=12, tube=6, rot=(0, math.pi / 2 * (i % 2), 0.7))


# --- Pedang Bulan -------------------------------------------------------------------------

def knife():
    m = palette()
    # Bilah lengkung panjang; punggungnya membentuk sabit.
    st = []
    for i in range(23):
        t = i / 22
        z = -0.045 - t * 0.735
        mid = 0.012 * math.sin(t * math.pi) - 0.004 + 0.066 * t ** 2.4
        wide = (0.031 + 0.0055 * math.sin(t * math.pi * 1.1)) * (1 - max(0, (t - 0.72) / 0.28) ** 1.7) + 0.0006
        st.append((z, mid + wide * 0.82, mid + wide * 0.1, mid - wide, max(0.0008, 0.0125 * (1 - t * 0.55) * (1 - max(0, (t - 0.85) / 0.15) ** 2))))
    b = blade(st, Mat("b9c6e6", 0.16, CLEAN), Mat("f6f9ff", 0.08, CLEAN))
    holes = []
    for i, (t, r) in enumerate(((0.1, 0.0125), (0.17, 0.0105), (0.235, 0.0085))):
        k = st[int(t * 22)]
        holes.append((k[0], (k[1] + k[2]) / 2 + 0.002, r))
    for s in (1, -1):
        # Alur cahaya bulan dan fase bulan.
        sweep([(s * (0.0064 * (1 - t * 0.6)), 0.0135 * math.sin(t * math.pi) + 0.007 + 0.062 * t ** 2.4, -0.055 - t * 0.66) for t in [i / 18 for i in range(19)]], [0.0006, 0.0042, 0.0038, 0.003, 0.0003], m["moon"], 44, 7)
        for z, y, r in holes:
            cyl(r, 0.0016, (s * 0.0066, y - 0.002, z), m["violet"], "x", 22, 0.0003)
            ring(r, 0.0016, (s * 0.0068, y - 0.002, z), m["gold"], "x", 24, 6)
    runes(12, -0.29, -0.6, 0.024, 0.0052, m["violet"], 0.0056, 9)
    # Pelindung: dua sabit bulan bertolak belakang dan permata purnama.
    def crescent(r, thick, open_, mat, w, z0, y0, turn, bevel=0.004):
        out = []
        n = 9 if LOW else 26
        for i in range(n + 1):
            a = turn + open_ * (i / n * 2 - 1)
            out.append((z0 + math.cos(a) * r, y0 + math.sin(a) * r))
        for i in range(n, -1, -1):
            u = i / n * 2 - 1
            a = turn + open_ * u
            q = r - thick * (1 - u * u)
            out.append((z0 + math.cos(a) * q, y0 + math.sin(a) * q))
        return plate(out[:n + 1] + out[n + 2:-1], w, mat, bevel)
    crescent(0.098, 0.03, 2.05, m["gold"], 0.02, -0.035, 0.0, 0.0)
    crescent(0.066, 0.017, 1.8, m["silver"], 0.026, -0.026, 0.0, 0.0, 0.003)
    for s in (1, -1):
        ball((s * 0.0125, 0.0, -0.012), 0.0215, m["moon"], (0.62, 1, 1))
        ring(0.0225, 0.0044, (s * 0.0135, 0.0, -0.012), m["gold"], "x", 30)
        for i in range(8):
            a = math.tau * i / 8
            u, v = math.cos(a), math.sin(a)
            spike((s * 0.0135, u * 0.025, -0.012 + v * 0.025), (s * 0.012, u * (0.041 if i % 2 == 0 else 0.034), -0.012 + v * (0.041 if i % 2 == 0 else 0.034)), 0.0046, m["gold"], 6)
        for i in range(5):
            a = -1.3 + i * 0.65
            ball((s * 0.0105, math.sin(a) * 0.083, -0.035 + math.cos(a) * 0.083), 0.0048, m["violet"] if i % 2 else m["moon"], sub=2, small=True)
    for q in (1, -1):
        crystal((0, q * 0.083, -0.078), (0, q * 0.098, -0.125), 0.0078, m["violet"], 6)
    # Gagang: belah ketupat sutra di atas kulit pari.
    lathe([(0, 0), (0, 0.0175), (0.05, 0.0205), (0.13, 0.021), (0.2, 0.0185), (0.215, 0.0185), (0.215, 0)], Mat("e6e9f4", 0.4), (0, 0, 0.27), sides=22, squash=(0.88, 1.15))
    silk = Mat("4a3488", 0.62, wear="6e56b8")
    for q in range(4):
        way = 1 if q % 2 else -1
        pts = [(math.cos(way * k + q * math.pi / 2) * 0.0192, math.sin(way * k + q * math.pi / 2) * 0.0246, 0.075 + k * 0.0149) for k in [i * 0.42 for i in range(31)]]
        sweep(pts, [0.0052, 0.0052], silk, 0, 7, (1.2, 0.7))
    for z in (0.066, 0.268):
        ring(0.0215, 0.0058, (0, 0, z), m["gold"], sides=28)
    # Pommel sabit dengan kristal ungu dan rumbai.
    crescent(0.032, 0.014, 2.3, m["gold"], 0.019, 0.296, 0.0, math.pi, 0.003)
    crystal((0, 0, 0.272), (0, 0, 0.326), 0.0135, m["violet"], 6)
    for i in range(5):
        x = (i - 2) * 0.0036
        sweep([(x * 0.3, -0.03, 0.296), (x, -0.06, 0.304 + abs(x)), (x * 1.8, -0.096, 0.297 + 0.004 * (i % 2))], [0.0028, 0.0034, 0.0016], silk, 10, 6)
    ball((0, -0.036, 0.297), 0.0078, m["gold"], sub=2)


BUILD = {"arcane_pistol": pistol, "arcane_shotgun": shotgun, "arcane_rifle": rifle, "arcane_minigun": minigun, "arcane_knife": knife}
