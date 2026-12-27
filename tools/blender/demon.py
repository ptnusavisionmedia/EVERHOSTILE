"""Senjata Iblis: relik tempaan neraka. Bilah obsidian, segel pentagram, gerbang portal,
pecahan yang melayang, dan matahari gerhana. Sengaja tanpa tulang dan kepala makhluk (itu Undead)."""
import kit
from beasts import *
from kit import _add, _lerp_list
from undead import flame


def palette():
    def grain(dark, light, freq):
        a, b = [np.array([int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)]) for c in (dark, light)]
        return lambda p, n, c: a + (b - a) * (0.5 + 0.5 * noise.noise(p * freq))
    return dict(
        obsid=Mat("24121c", 0.16, CLEAN, wear="a8303c", paint=grain("160a12", "3a1a2a", 30)),
        iron=Mat("34303c", 0.34, CLEAN, wear="9a94a4"),
        lacquer=Mat("a5121e", 0.2, CLEAN, wear="ff6a50"),
        blood=Mat("5a0812", 0.3, wear="c02a30"),
        gold=Mat("e6a02c", 0.2, CLEAN, wear="ffe690"),
        hilt=Mat("3a1418", 0.6, wear="7a3028"),
        black=Mat("08040a", 0.95),
        ecto=Mat("ff5a0e", 0.1, TINTED, 1.0),      # lava
        pale=Mat("ffd864", 0.1, TINTED, 1.0),      # inti api
        hex=Mat("ff1c34", 0.1, TINTED, 1.0),       # darah menyala
    )


# --- Bahan bangunan ------------------------------------------------------------------------

def forged(points, width, m, x=0.0, rim=None, edge=0.0026, bevel=0.0, mat="obsid"):
    """Bilah tempaan: siluet (z, y) dengan garis mata bilah menyala di sekelilingnya."""
    plate(points, width, m[mat], bevel or width * 0.42, x, 1)
    if rim:
        loop = [Vector((x, y, z)) for z, y in points]
        for i, (a, b) in enumerate(zip(loop, loop[1:] + loop[:1])):
            sweep([a, b], [edge, edge], m[rim], 0, 5, small=True)


def vein(path, x, m, seed=1, thick=0.0030, mat="ecto"):
    """Urat lava patah-patah di kedua sisi. `path` = [(z, y)]."""
    rng = random.Random(seed)
    pts = []
    for a, b in zip(path, path[1:]):
        for i in range(3):
            t = i / 3
            pts.append((a[1] + (b[1] - a[1]) * t + rng.uniform(-0.009, 0.009), a[0] + (b[0] - a[0]) * t))
    pts.append((path[-1][1], path[-1][0]))
    for s in (1, -1):
        main = [Vector((s * x, y, z)) for y, z in pts]
        sweep(main, [thick * 0.3] + [thick] * (len(main) - 2) + [thick * 0.2], m[mat], 0, 4, small=True)
        for k in range(2, len(main) - 1, 3):
            end = main[k] + Vector((0, rng.choice((-1, 1)) * 0.019, rng.uniform(-0.012, 0.016)))
            sweep([main[k], end], [thick * 0.7, 0.0003], m[mat], 0, 4, small=True)


def sigil(c, r, m, points=5, tilt=0.0, line=None, glow=None, teeth=12):
    """Segel pemanggil tegak lurus laras: dua lingkar, bintang terbalik, aksara, dan taji."""
    c = Vector(c)
    line, glow = line or m["ecto"], glow or m["pale"]
    lean = Matrix.Rotation(tilt, 3, "Y")
    at = lambda a, k: c + lean @ Vector((math.cos(a) * r * k, math.sin(a) * r * k, 0))
    for k, thick, mat in ((1.0, 0.060, line), (0.80, 0.030, glow)):
        core(ring(r * k, r * thick, tuple(c), mat, sides=44, tube=6, rot=(0, tilt, 0)))
    ring(r * 1.14, r * 0.035, tuple(c), m["gold"], sides=44, tube=5, rot=(0, tilt, 0))
    step = 2 if points % 2 else 3
    corners = [at(-math.pi / 2 + math.tau * i * step / points, 0.80) for i in range(points + 1)]
    for a, b in zip(corners, corners[1:]):
        core(sweep([a, b], [r * 0.030, r * 0.030], line, 0, 4))
    for i in range(points):
        ball(corners[i], r * 0.075, glow, sub=1, small=True)
    for i in range(teeth):
        a = math.tau * i / teeth
        sweep([at(a - 0.09, 0.90), at(a + 0.05, 0.96), at(a - 0.02, 0.86)], [r * 0.020] * 3, glow, 0, 4, small=True)
        spike(at(a, 1.15), at(a, 1.42 if i % 3 == 0 else 1.28), r * (0.070 if i % 3 == 0 else 0.045), m["gold"] if i % 3 else m["obsid"], 4)


def gem(at, r, m, look=(1, 0, 0), mat="hex"):
    """Permata belah ketupat dalam bingkai emas."""
    at, look = Vector(at), Vector(look).normalized()
    rot = tuple(look.to_track_quat("Z", "Y").to_euler())
    ring(r * 1.05, r * 0.26, tuple(at), m["gold"], sides=4, tube=6, rot=rot)
    crystal(at - look * r * 0.2, at + look * r * 0.95, r * 0.92, m[mat], 4)
    for s in (1, -1):
        up = look.orthogonal().normalized() * s
        spike(at + up * r * 1.1, at + up * r * 2.0, r * 0.34, m["gold"], 4)


def shard(a, b, r, m, mat="obsid", tip="ecto", sides=4):
    """Pecahan melayang runcing di kedua ujung, ujungnya membara."""
    a, b = Vector(a), Vector(b)
    mid = a.lerp(b, 0.34)
    crystal(mid, b, r, m[mat], sides)
    crystal(mid, a, r, m[mat], sides)
    sweep([a, a.lerp(mid, 0.45)], [0.0004, r * 0.34], m[tip], 0, 4, small=True)
    ring(r * 0.92, r * 0.17, tuple(mid), m["gold"], sides=sides, tube=4, rot=tuple((b - a).to_track_quat("Z", "Y").to_euler()))


def grip(points, r, m, wraps=8):
    """Gagang belati: balutan kulit, cincin emas, dan paku pangkal berpermata."""
    path = [Vector(p) for p in points]
    sweep(path, [r * 1.10, r * 0.92, r, r * 0.86], m["hilt"], 26, 8, (0.85, 1.12))
    for at, way, side, over, t in along(path, wraps):
        ring(r * 1.02, r * 0.14, tuple(at), m["gold"] if round(t * wraps) % 3 == 0 else m["iron"], sides=14, tube=5, rot=tuple(way.to_track_quat("Z", "Y").to_euler()))
    end, way = path[-1], (path[-1] - path[-2]).normalized()
    gem(end + way * r * 0.5, r * 0.9, m, way)
    crystal(end + way * r * 0.9, end + way * r * 3.2, r * 0.62, m["obsid"], 4)


def trigger(z, y, m):
    guard(z - 0.045, y, 0.100, 0.062, m["gold"])
    spike((0, y - 0.002, z), (0, y - 0.052, z - 0.010), 0.0082, m["ecto"], 4, bend=(0, 0, -0.008))


def floaty(was, way, phase, rate=3):
    tag(was, alive.drift(way, phase, rate))


# --- Pakta Darah: tanpa laras, hanya dua cakar obsidian dan inti yang melayang -------------------

def pistol():
    m = palette()
    y = 0.062
    # Rahang bilah: atas panjang dan melengkung, bawah pendek.
    forged([(0.105, 0.048), (0.060, 0.128), (-0.050, 0.150), (-0.175, 0.146), (-0.318, 0.098), (-0.215, 0.116), (-0.160, 0.100), (-0.135, 0.118), (-0.100, 0.102), (0.000, 0.098), (0.040, 0.066)], 0.030, m, rim="ecto")
    forged([(0.098, 0.040), (0.040, 0.050), (-0.020, 0.024), (-0.120, 0.028), (-0.145, 0.006), (-0.170, 0.024), (-0.288, 0.030), (-0.160, -0.022), (-0.040, -0.018), (0.070, -0.004)], 0.030, m, rim="ecto")
    vein([(0.055, 0.110), (-0.050, 0.128), (-0.175, 0.128), (-0.260, 0.108)], 0.0158, m, 3, 0.0026)
    vein([(0.060, 0.022), (-0.040, 0.004), (-0.150, -0.008), (-0.240, 0.014)], 0.0158, m, 8, 0.0024)
    # Sirip punggung.
    for z, h in ((0.040, 0.205), (-0.030, 0.196), (-0.100, 0.180)):
        forged([(z + 0.030, 0.135), (z + 0.048, h), (z - 0.022, 0.140)], 0.012, m, rim="hex", edge=0.0018, mat="lacquer")
    # Engsel belakang: cakram emas dan permata.
    for s in (1, -1):
        lathe([(0, 0), (0, 0.040), (0.010, 0.034), (0.010, 0)], m["lacquer"], (s * 0.012, 0.060, 0.060), "x", 8, rot=(0, -s * math.pi / 2, 0))
        gem((s * 0.026, 0.060, 0.060), 0.019, m, (s, 0, 0))
    # Inti lahar di antara rahang, dikurung dua gelang giroskop.
    heart = (0, y, -0.105)
    was = mark()
    core(ball(heart, 0.024, m["pale"], sub=2))
    for i in range(6):
        a = math.tau * i / 6
        d = Vector((math.cos(a) * 0.5, math.sin(a), math.cos(a) * 0.8)).normalized()
        crystal(Vector(heart) + d * 0.014, Vector(heart) + d * 0.046, 0.0070, m["ecto"], 4)
    tag(was, alive.spin(heart, (0.3, 1, 0.2), 2.6))
    for i, (rot, axis, speed) in enumerate((((math.pi / 2, 0, 0), (1, 0, 0), 2.2), ((0, math.pi / 2, 0), (0, 0.4, 1), -1.7))):
        was = mark()
        ring(0.040 + 0.006 * i, 0.0036, heart, m["gold"], sides=30, tube=5, rot=rot)
        tag(was, alive.spin(heart, axis, speed))
    # Segel tembak di depan mulut.
    was = mark()
    sigil((0, y, -0.338), 0.050, m, 5, teeth=9)
    tag(was, alive.spin((0, y, -0.338), (0, 0, 1), 1.8))
    # Pecahan bilah yang mengorbit.
    for i, (a, b) in enumerate((((0.052, 0.120, -0.150), (0.062, 0.134, -0.250)), ((-0.052, 0.120, -0.150), (-0.062, 0.134, -0.250)),
                                ((0.055, 0.000, -0.120), (0.068, -0.020, -0.215)), ((-0.055, 0.000, -0.120), (-0.068, -0.020, -0.215)),
                                ((0, 0.196, -0.170), (0, 0.222, -0.270)))):
        was = mark()
        shard(a, b, 0.012, m, "lacquer" if i == 4 else "obsid")
        floaty(was, (0.004 if i % 2 else -0.004, 0.012, 0.006), i * 1.25)
    grip([(0, -0.002, 0.062), (0, -0.070, 0.090), (0, -0.140, 0.116), (0, -0.196, 0.146)], 0.024, m, 9)
    trigger(0.030, -0.006, m)


# --- Gerbang Neraka: katedral hitam yang moncongnya adalah portal ---------------------------------

def shotgun():
    m = palette()
    y, z = 0.030, -0.640
    # Portal: pusaran di dalam gerbang lancip.
    was = mark()
    core(lathe([(0, 0), (0, 0.098), (0.004, 0.098), (0.004, 0)], m["blood"], (0, y, z + 0.004), sides=36))
    for k in range(4):
        pts, rad = [], []
        for i in range(17):
            t = i / 16
            a = math.tau * k / 4 + t * 4.4
            pts.append((math.cos(a) * 0.096 * (1 - t), y + math.sin(a) * 0.096 * (1 - t), z - 0.006 - 0.030 * t))
            rad.append(0.0016 + 0.0100 * math.sin(math.pi * min(0.92, t + 0.12)))
        core(sweep(pts, rad, m["ecto"] if k % 2 else m["hex"], 0, 6))
    ball((0, y, z - 0.034), 0.024, m["pale"], sub=2)
    tag(was, alive.spin((0, y, z), (0, 0, -1), 2.4))
    # Kusen: dua menara dan lengkung lancip.
    was = mark()
    arch = [(0.118, -0.095), (0.118, 0.055), (0.085, 0.125), (0.0, 0.185), (-0.085, 0.125), (-0.118, 0.055), (-0.118, -0.095)]
    for dz, r, mat in ((0.0, 0.020, "obsid"), (-0.022, 0.0065, "gold"), (0.024, 0.0075, "lacquer")):
        core(sweep([(x, y + h, z + dz) for x, h in arch], [r] * len(arch), m[mat], 0, 8))
    core(sweep([(-0.140, y - 0.100, z), (0.140, y - 0.100, z)], [0.024, 0.024], m["obsid"], 0, 6))
    for s in (1, -1):
        for x, tall, wide in ((s * 0.135, 0.175, 0.022), (s * 0.172, 0.095, 0.015)):
            crystal((x, y - 0.115, z), (x, y + tall, z), wide, m["obsid"], 4)
            crystal((x, y + tall * 0.72, z), (x + s * 0.010, y + tall + 0.075, z), wide * 0.55, m["iron"], 4)
            gem((x, y + tall * 0.30, z - wide * 1.0), wide * 0.55, m, (0, 0, -1), "ecto")
            crystal((x, y - 0.100, z), (x, y - 0.185, z), wide * 0.7, m["iron"], 4)
    gem((0, y + 0.212, z), 0.024, m, (0, 0, -1))
    for a in (0.55, 0.95, 2.19, 2.59):
        d = Vector((math.cos(a), math.sin(a), 0))
        spike(Vector((0, y + 0.050, z)) + d * 0.125, Vector((0, y + 0.050, z - 0.020)) + d * 0.205, 0.0115, m["gold"], 4)
    # Seluruh gerbang melayang pelan, seperti ditahan tenaga portalnya.
    floaty(was, (0, 0.0055, 0), 0.8, 2)
    # Cakar arwah neraka meraih keluar dari portal.
    for i, a in enumerate((0.5, 2.6, 3.9, 5.5)):
        o = Vector((math.cos(a), math.sin(a), 0))
        side = Vector((-o.y, o.x, 0))
        root = Vector((0, y, z - 0.008)) + o * 0.070
        wrist = root + o * 0.030 + Vector((0, 0, -0.060))
        was = mark()
        sweep([root, root.lerp(wrist, 0.5) + o * 0.016, wrist], [0.0160, 0.0125, 0.0105], m["blood"], 12, 8)
        for k in (-1, 0, 1):
            end = wrist + side * k * 0.030 + Vector((0, 0, -0.050 + 0.010 * abs(k))) - o * 0.014
            sweep([wrist, wrist.lerp(end, 0.55) + o * 0.022 + side * k * 0.010, end], [0.0088, 0.0064, 0.0003], m["lacquer"], 10, 6)
            spike(end, end + Vector((0, 0, -0.026)) - o * 0.018, 0.0042, m["pale"], 4)
        tag(was, alive.hinge(tuple(root), tuple(side), 0.26, i * 1.6))
    # Saluran lahar dari tungku ke gerbang.
    rail([(-0.036, -0.030), (-0.046, 0.012), (-0.026, 0.044), (0.026, 0.044), (0.046, 0.012), (0.036, -0.030)], -0.625, -0.240, m["obsid"], 0.006, y - 0.004)
    for s in (1, -1):
        sweep([(s * 0.045, y + 0.004, -0.250), (s * 0.047, y + 0.004, -0.610)], [0.0082, 0.0082], m["ecto"], 0, 6)
        for i in range(5):
            zz = -0.285 - i * 0.072
            ring(0.016, 0.0052, (s * 0.048, y + 0.004, zz), m["iron"], "x", 6, 5)
        for dz in (-0.34, -0.48):
            core(sweep([(s * 0.040, y + 0.030, dz + 0.090), (s * 0.085, y + 0.085, dz + 0.020), (s * 0.108, y + 0.092, dz - 0.050), (s * 0.116, y + 0.070, z + 0.020)], [0.0100, 0.0088, 0.0076, 0.0070], m["iron"], 16, 6))
    # Tungku katedral: jendela lancip menyala.
    forged([(-0.245, -0.052), (-0.265, 0.060), (-0.200, 0.092), (0.110, 0.092), (0.190, 0.050), (0.170, -0.048), (0.040, -0.064)], 0.090, m, bevel=0.012)
    for s in (1, -1):
        for i in range(4):
            zz = -0.190 + i * 0.078
            window = [(zz - 0.022, -0.034), (zz - 0.022, 0.030), (zz, 0.064), (zz + 0.022, 0.030), (zz + 0.022, -0.034)]
            plate(window, 0.006, m["ecto"], 0.001, s * 0.047, 1)
            for a, b in zip(window, window[1:] + window[:1]):
                sweep([(s * 0.050, a[1], a[0]), (s * 0.050, b[1], b[0])], [0.0042, 0.0042], m["gold"], 0, 5)
            sweep([(s * 0.052, -0.034, zz), (s * 0.052, 0.058, zz)], [0.0022, 0.0022], m["iron"], 0, 4, small=True)
        for i in range(5):
            zz = -0.229 + i * 0.078
            crystal((s * 0.048, -0.060, zz), (s * 0.058, 0.108, zz), 0.0092, m["iron"], 4)
            spike((s * 0.058, 0.100, zz), (s * 0.072, 0.142, zz + 0.014), 0.0062, m["gold"], 4)
    # Pipa organ neraka menyemburkan api.
    for i, (zz, tall) in enumerate(((-0.170, 0.075), (-0.105, 0.130), (-0.040, 0.170), (0.025, 0.125), (0.090, 0.085))):
        cyl(0.0170, tall, (0, 0.085 + tall / 2, zz), m["iron"], "y", 10)
        ring(0.0195, 0.0046, (0, 0.085 + tall, zz), m["gold"], "y", 14, 5)
        ring(0.0185, 0.0040, (0, 0.100, zz), m["gold"], "y", 14, 5)
        box((0.006, 0.024, 0.004), (0, 0.085 + tall - 0.030, zz - 0.017), m["pale"], 0.001, small=True)
        flame((0, 0.085 + tall, zz), (0, 1, 0.35), 0.070 + 0.018 * (i % 2), 0.0125, m["ecto"] if i % 2 else m["pale"], 30 + i)
    # Popor bilah berlubang.
    forged([(0.175, 0.062), (0.300, 0.078), (0.440, 0.128), (0.520, 0.118), (0.462, 0.070), (0.448, 0.020), (0.400, 0.034), (0.300, 0.038), (0.175, 0.030)], 0.040, m, rim="ecto")
    forged([(0.448, 0.020), (0.482, -0.030), (0.545, -0.150), (0.430, -0.092), (0.300, -0.050), (0.175, -0.030), (0.175, -0.008), (0.300, -0.018), (0.400, -0.028)], 0.034, m, rim="ecto")
    gem((0.024, 0.040, 0.462), 0.024, m, (1, 0, 0))
    gem((-0.024, 0.040, 0.462), 0.024, m, (-1, 0, 0))
    # Pompa bergerigi.
    lathe([(0, 0), (0, 0.022), (0.012, 0.031), (0.150, 0.031), (0.162, 0.022), (0.162, 0)], m["lacquer"], (0, -0.066, -0.200), sides=8)
    for zz in (-0.214, -0.250, -0.286, -0.322, -0.350):
        ring(0.0318, 0.0052, (0, -0.066, zz), m["iron"], sides=8, tube=6)
    spike((0, -0.090, -0.350), (0, -0.142, -0.392), 0.016, m["obsid"], 4, bend=(0, -0.010, 0))
    grip([(0, -0.040, 0.140), (0, -0.100, 0.172), (0, -0.165, 0.198), (0, -0.215, 0.228)], 0.029, m, 8)
    trigger(0.098, -0.048, m)


# --- Trisula Belial: tiga mata tombak mengurung bola petir darah -----------------------------------

def rifle():
    m = palette()
    y = 0.020
    # Mata atas dan bawah: bilah panjang berkait.
    forged([(-0.120, 0.062), (-0.180, 0.104), (-0.330, 0.098), (-0.370, 0.150), (-0.400, 0.102), (-0.580, 0.098), (-0.640, 0.150), (-0.822, 0.108), (-0.700, 0.070), (-0.640, 0.086), (-0.560, 0.064), (-0.300, 0.060)], 0.026, m, rim="ecto")
    forged([(-0.150, -0.022), (-0.300, -0.020), (-0.560, -0.024), (-0.640, -0.046), (-0.700, -0.030), (-0.812, -0.066), (-0.660, -0.108), (-0.590, -0.060), (-0.420, -0.062), (-0.390, -0.104), (-0.355, -0.058), (-0.180, -0.064)], 0.026, m, rim="ecto")
    vein([(-0.160, 0.080), (-0.300, 0.080), (-0.450, 0.082), (-0.580, 0.080), (-0.720, 0.102)], 0.0138, m, 5, 0.0026)
    vein([(-0.180, -0.042), (-0.330, -0.040), (-0.480, -0.044), (-0.600, -0.044), (-0.730, -0.068)], 0.0138, m, 12, 0.0026)
    # Jarum tengah dan petir yang melompat antar mata.
    core(sweep([(0, y, -0.180), (0, y, -0.420), (0, y, -0.560), (0, y, -0.650)], [0.020, 0.012, 0.009, 0.0006], m["pale"], 24, 8))
    rng = random.Random(9)
    for i in range(7):
        zz = -0.230 - i * 0.065
        was = mark()
        for end in (0.060, -0.022):
            pts = [(0, y, zz), (rng.uniform(-0.012, 0.012), y + (end - y) * 0.35, zz - rng.uniform(0.004, 0.026)), (rng.uniform(-0.012, 0.012), y + (end - y) * 0.68, zz + rng.uniform(0.0, 0.020)), (0, end, zz - 0.014)]
            sweep(pts, [0.0036, 0.0030, 0.0024, 0.0016], m["ecto"] if i % 2 else m["hex"], 0, 4, small=True)
        tag(was, alive.crackle((0.006, 0.002, 0.003), 45 + i * 4, 14))
    # Bingkai wajik melayang di sepanjang laras, berputar berselang-seling.
    for i, zz in enumerate((-0.255, -0.385, -0.515)):
        c = (0, y, zz)
        r = 0.106 - 0.010 * i
        was = mark()
        core(ring(r, 0.0095, c, m["obsid"], sides=4, tube=6))
        ring(r * 0.86, 0.0036, c, m["ecto"], sides=4, tube=5)
        for k in range(4):
            a = math.tau * k / 4
            d = Vector((math.cos(a), math.sin(a), 0))
            crystal(Vector(c) + d * r, Vector(c) + d * (r + 0.048), 0.0105, m["lacquer"] if k % 2 else m["gold"], 4)
        tag(was, alive.spin(c, (0, 0, 1), 1.3 if i % 2 == 0 else -1.6))
    # Bola darah di ujung.
    orb = (0, y, -0.720)
    was = mark()
    core(ball(orb, 0.028, m["hex"], sub=3))
    for i in range(10):
        d = Vector((math.cos(i * 2.4), math.sin(i * 2.4), math.cos(i * 1.7))).normalized()
        spike(Vector(orb) + d * 0.022, Vector(orb) + d * (0.062 if i % 2 else 0.048), 0.0062, m["pale"] if i % 3 == 0 else m["hex"], 4)
    tag(was, alive.spin(orb, (0.4, 0.3, 1), 3.2), alive.swell(orb, 0.0045, 0, 9))
    was = mark()
    sigil((0, y, -0.778), 0.036, m, 6, line=m["hex"], teeth=6)
    tag(was, alive.spin((0, y, -0.778), (0, 0, -1), 2.0))
    # Badan.
    forged([(-0.190, -0.052), (-0.210, 0.070), (-0.100, 0.074), (-0.080, 0.050), (0.070, 0.050), (0.095, 0.080), (0.210, 0.062), (0.230, -0.012), (0.120, -0.050)], 0.062, m, bevel=0.010)
    vein([(-0.180, 0.012), (-0.050, -0.012), (0.070, 0.018), (0.200, 0.010)], 0.0325, m, 21, 0.0038)
    for s in (1, -1):
        sigil_at = (s * 0.036, 0.008, 0.040)
        ring(0.034, 0.0044, sigil_at, m["gold"], "x", 26, 5)
        gem(sigil_at, 0.019, m, (s, 0, 0))
    # Jam pasir darah di atas badan, berputar.
    c = Vector((0, 0.140, -0.020))
    was = mark()
    for s in (1, -1):
        lathe([(0, 0.0035), (0.012, 0.012), (0.036, 0.028), (0.052, 0.024), (0.052, 0)], m["hex"], tuple(c), "y", 16, rot=None if s > 0 else (math.pi / 2, 0, 0))
        core(ring(0.036, 0.0058, (0, c.y + s * 0.058, c.z), m["gold"], "y", 20, 6))
    for i in range(3):
        a = math.tau * i / 3
        sweep([(math.cos(a) * 0.036, c.y - 0.058, c.z + math.sin(a) * 0.036), (math.cos(a) * 0.016, c.y, c.z + math.sin(a) * 0.016), (math.cos(a) * 0.036, c.y + 0.058, c.z + math.sin(a) * 0.036)], [0.0042, 0.0036, 0.0042], m["iron"], 10, 5)
    tag(was, alive.spin(tuple(c), (0, 1, 0), 1.5))
    crystal((0, 0.200, c.z), (0, 0.252, c.z), 0.012, m["obsid"], 4)
    for dz in (-0.070, 0.050):
        forged([(dz - 0.030, 0.048), (dz - 0.018, 0.078), (dz + 0.018, 0.078), (dz + 0.030, 0.048)], 0.018, m, mat="lacquer")
    # Sayap pedang: bilah-bilah baja lepas yang melayang di kedua sisi popor.
    for s in (1, -1):
        for i in range(5):
            t = i / 4
            root = Vector((s * (0.060 + 0.012 * i), 0.078 - 0.012 * i, 0.070 + 0.042 * i))
            d = Vector((s * (0.36 + 0.10 * t), 0.78 - 0.92 * t, 0.62 + 0.30 * t)).normalized()
            long = 0.205 - 0.030 * abs(i - 1)
            was = mark()
            crystal(root + d * long * 0.20, root + d * long, 0.0165, m["obsid"] if i % 2 else m["lacquer"], 4)
            crystal(root + d * long * 0.20, root, 0.0165, m["iron"], 4)
            sweep([root + d * long * 0.62, root + d * long * 1.04], [0.0040, 0.0003], m["ecto"], 0, 4)
            floaty(was, (s * 0.008, 0.010, 0), i * 0.9 + (0 if s > 0 else 2.0), 3)
    # Popor: taji tunggal.
    forged([(0.215, 0.050), (0.330, 0.040), (0.470, 0.072), (0.610, 0.030), (0.470, 0.012), (0.520, -0.060), (0.455, -0.100), (0.400, -0.030), (0.215, -0.008)], 0.034, m, rim="ecto")
    # Pegangan depan dan gagang.
    lathe([(0, 0), (0, 0.020), (0.010, 0.027), (0.130, 0.027), (0.140, 0.020), (0.140, 0)], m["lacquer"], (0, -0.066, -0.180), sides=8)
    for zz in (-0.194, -0.248, -0.304):
        ring(0.029, 0.0048, (0, -0.066, zz), m["gold"], sides=8, tube=6)
    grip([(0, -0.035, 0.120), (0, -0.092, 0.150), (0, -0.155, 0.176), (0, -0.205, 0.204)], 0.027, m, 8)
    trigger(0.080, -0.044, m)


# --- Gerhana Abaddon: matahari hitam di atas enam tombak yang melayang mengelilingi segel -----------

def minigun():
    m = palette()
    # Enam tombak obsidian tidak tersambung ke apa pun, berputar sebagai laras.
    was = mark()
    for i in range(6):
        a = math.tau * i / 6 + math.pi / 2
        d = Vector((math.cos(a), math.sin(a), 0))
        o = d * 0.082
        P = lambda z, out=0.0: o + d * out + Vector((0, 0, z))
        core(crystal(P(-0.235), P(-0.705), 0.0240, m["obsid"] if i % 2 else m["lacquer"], 4))
        crystal(P(-0.235), P(-0.160), 0.0240, m["iron"], 4)
        sweep([P(-0.270, 0.020), P(-0.600, 0.017)], [0.0052, 0.0036], m["ecto"] if i % 2 else m["pale"], 0, 5)
        for z in (-0.285, -0.520):
            ring(0.0250, 0.0060, tuple(P(z)), m["gold"], sides=4, tube=5, rot=(0, 0, a))
        forged_at = [P(-0.560, 0.016), P(-0.610, 0.064), P(-0.650, 0.016)]
        sweep(forged_at, [0.0080, 0.0050, 0.0003], m["iron"], 0, 4)
        ball(P(-0.712), 0.0090, m["pale"], sub=1)
    tag(was, alive.spin((0, 0, 0), (0, 0, 1), 1.0))
    # Poros lahar di tengah.
    core(lathe([(0, 0), (0, 0.030), (0.30, 0.020), (0.52, 0.010), (0.56, 0)], m["ecto"], (0, 0, -0.130), sides=10))
    was = mark()
    for i in range(3):
        c = (0, 0, -0.250 - i * 0.135)
        ring(0.040 - 0.004 * i, 0.0058, c, m["gold"], sides=6, tube=5)
        ring(0.040 - 0.004 * i + 0.010, 0.0024, c, m["hex"], sides=6, tube=4)
    tag(was, alive.spin((0, 0, 0), (0, 0, -1), 2.2))
    # Segel pemanggil raksasa di moncong.
    was = mark()
    sigil((0, 0, -0.758), 0.096, m, 7, teeth=14)
    tag(was, alive.spin((0, 0, -0.758), (0, 0, -1), 1.1))
    # Reaktor bersegi delapan.
    case = [(-0.052, -0.076), (-0.098, -0.030), (-0.098, 0.040), (-0.052, 0.090), (0.052, 0.090), (0.098, 0.040), (0.098, -0.030), (0.052, -0.076)]
    rail(case, -0.115, 0.315, m["obsid"], 0.012)
    big = [(x * 1.14, y * 1.14 - 0.001) for x, y in case]
    for z in (-0.105, 0.095, 0.300):
        rail(big, z - 0.014, z + 0.014, m["lacquer"], 0.005)
        for x, yy in big:
            spike((x, yy, z), (x * 1.34, yy * 1.34, z + 0.026), 0.0095, m["gold"], 4)
    for s in (1, -1):
        for zz in (-0.005, 0.195):
            window = [(zz - 0.062, 0.004), (zz, 0.046), (zz + 0.062, 0.004), (zz, -0.038)]
            plate(window, 0.008, m["ecto"], 0.001, s * 0.100, 1)
            for a, b in zip(window, window[1:] + window[:1]):
                sweep([(s * 0.104, a[1], a[0]), (s * 0.104, b[1], b[0])], [0.0060, 0.0060], m["gold"], 0, 5)
            crystal((s * 0.100, 0.004, zz), (s * 0.128, 0.004, zz), 0.020, m["hex"], 4)
    # Matahari hitam bermahkota korona, di atas reaktor.
    sun = Vector((0, 0.222, 0.180))
    core(ball(tuple(sun), 0.062, m["black"], sub=3))
    was = mark()
    core(ring(0.066, 0.0070, tuple(sun), m["pale"], sides=44, tube=6))
    for i in range(16):
        a = math.tau * i / 16
        d = Vector((math.cos(a), math.sin(a), 0))
        flame(sun + d * 0.062, tuple(d + Vector((0, 0, 0.35))), 0.085 if i % 2 else 0.052, 0.0105, m["ecto"] if i % 2 else m["pale"], 50 + i)
    tag(was, alive.spin(tuple(sun), (0, 0, 1), 0.9))
    for i, (rot, axis, speed, r) in enumerate((((math.pi / 2 - 0.45, 0, 0), (0, 1, 0.45), 1.4, 0.094), ((0, math.pi / 2 - 0.55, 0), (1, 0, 0.55), -1.1, 0.108))):
        was = mark()
        core(ring(r, 0.0060, tuple(sun), m["gold"] if i == 0 else m["iron"], sides=48, tube=6, rot=rot))
        e = Euler(rot).to_matrix()
        for k in range(6):
            a = math.tau * k / 6
            p = sun + e @ Vector((math.cos(a) * r, math.sin(a) * r, 0))
            crystal(p, p + (p - sun).normalized() * 0.034, 0.0085, m["hex"] if k % 2 else m["obsid"], 4)
        tag(was, alive.spin(tuple(sun), axis, speed))
    for s in (1, -1):
        forged([(0.100, 0.080), (0.130, 0.170), (0.168, 0.128), (0.190, 0.080)], 0.018, m, x=s * 0.058, mat="lacquer")
    # Dua golok raksasa melayang di sisi.
    for s in (1, -1):
        was = mark()
        forged([(-0.030, 0.030), (0.090, 0.088), (0.250, 0.110), (0.430, 0.225), (0.395, 0.105), (0.500, 0.090), (0.380, 0.030), (0.430, -0.050), (0.250, -0.010), (0.070, -0.004)], 0.016, m, x=s * 0.186, rim="ecto", edge=0.0046)
        for k, zz in enumerate((0.090, 0.190, 0.290)):
            gem((s * 0.198, 0.044 + 0.006 * k, zz), 0.017 - 0.002 * k, m, (s, 0, 0))
        floaty(was, (s * 0.008, 0.012, 0), 0.0 if s > 0 else 3.1, 2)
        for i in range(3):
            was = mark()
            zz = 0.015 + i * 0.090
            shard((s * 0.150, -0.070 - 0.012 * i, zz - 0.020), (s * 0.176, -0.104 - 0.016 * i, zz + 0.050), 0.014, m, "lacquer")
            floaty(was, (s * 0.004, 0.014, 0.004), i * 1.7 + s, 3)
    # Gugus kubus darah di bawah perut.
    c = Vector((0, -0.150, 0.055))
    for i, (size, rot, axis, speed) in enumerate(((0.062, (0.6, 0.8, 0.0), (0, 1, 0), 1.6), (0.040, (0.2, 0.3, 0.7), (1, 0, 1), -2.3))):
        was = mark()
        e = Euler(rot).to_matrix()
        if i:
            core(box((size, size, size), tuple(c), m["hex"], 0.006, rot))
        else:
            h = size / 2
            for u in (-h, h):
                for v in (-h, h):
                    for q in (Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))):
                        o = Vector((u, v, v)) if q.x else (Vector((u, u, v)) if q.y else Vector((u, v, u)))
                        o = Vector((0 if q.x else u, v if q.x else (0 if q.y else v), v if (q.x or q.y) else 0))
                        o = Vector((0, u, v)) if q.x else (Vector((u, 0, v)) if q.y else Vector((u, v, 0)))
                        core(sweep([c + e @ (o - q * h), c + e @ (o + q * h)], [0.0050, 0.0050], m["gold"], 0, 4))
        tag(was, alive.spin(tuple(c), axis, speed))
    # Pegangan atas dan gagang.
    forged([(-0.062, 0.088), (-0.085, 0.190), (-0.030, 0.212), (0.072, 0.190), (0.058, 0.088), (0.040, 0.092), (0.048, 0.166), (-0.030, 0.184), (-0.058, 0.170), (-0.040, 0.090)], 0.030, m, rim="ecto", edge=0.0022)
    grip([(0, -0.060, 0.255), (0, -0.125, 0.284), (0, -0.185, 0.308), (0, -0.232, 0.338)], 0.031, m, 8)
    trigger(0.212, -0.076, m)


BUILD = {"demon_pistol": pistol, "demon_shotgun": shotgun, "demon_rifle": rifle, "demon_minigun": minigun}
