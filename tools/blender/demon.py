"""Senjata Iblis: makhluk neraka yang hidup dan lapar. Rahang bertaring, mata celah menyala, tanduk
melingkar, sayap selaput, ekor berkait, dan rantai penjinak. Sengaja tanpa tulang dan tengkorak (itu Undead)."""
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
        hide=Mat("6a0e18", 0.34, wear="d8404a", paint=grain("3c0610", "861622", 46)),   # kulit iblis
        horn=Mat("1c1016", 0.22, CLEAN, wear="c07a50"),
        fang=Mat("ecdcc0", 0.18, CLEAN, wear="fff4dc"),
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
        for a, b in zip(loop, loop[1:] + loop[:1]):
            sweep([a, b], [edge, edge], m[rim], 0, 5, small=True)


# --- Anatomi iblis -------------------------------------------------------------------------

def horn(points, r, m, mat="horn", ridge=34, glow=True, steps=22):
    """Tanduk beralur dari pangkal tebal ke ujung membara. `points` = jalur (x, y, z)."""
    pts = [Vector(p) for p in points]
    steps = 0 if kit.LOW else steps
    sweep(pts, [r, r * 0.80, r * 0.48, 0.0004], m[mat], steps, 9, fn=None if kit.LOW else (lambda a, t: 1.0 + 0.13 * math.sin(t * ridge)))
    if glow and not kit.LOW:
        sweep([pts[-2].lerp(pts[-1], 0.45), pts[-1] * 1.012 - pts[-2] * 0.012], [r * 0.20, 0.0003], m["ecto"], 0, 5, small=True)


def fang(a, b, r, m, bend=(0, 0, 0), mat="fang"):
    spike(a, b, r, m[mat], 4 if kit.LOW else 6, bend=bend)


def eye(at, r, look, m, iris="pale"):
    """Mata iblis: bola menyala berpupil celah, kelopak daging, dan alis berduri. `look` = arah pandang."""
    at, look = Vector(at), Vector(look).normalized()
    up = Vector((0, 1, 0))
    up = (up - look * up.dot(look)).normalized()
    side = look.cross(up)
    core(ball(tuple(at), r, m[iris], sub=2))
    lens = at + look * r * 0.86
    sweep([lens - up * r * 0.72, lens + look * r * 0.20, lens + up * r * 0.72], [r * 0.03, r * 0.19, r * 0.03], m["black"], 0 if kit.LOW else 8, 6)
    rim = at + look * r * 0.45
    for k in (1, -1):
        sweep([rim - side * r * 1.15, rim + up * r * 0.86 * k + look * r * 0.28, rim + side * r * 1.15], [r * 0.14, r * (0.34 if k > 0 else 0.22), r * 0.14], m["hide"], 0 if kit.LOW else 10, 6)
    if not kit.LOW:
        for k, long in ((-0.6, 0.9), (0.1, 1.5), (0.8, 1.1)):
            a = rim + up * r * 1.0 + side * r * k
            spike(a, a + up * r * long + side * r * k * 0.6, r * 0.20, m["horn"], 5)


def wing(root, tips, m, flap=0.16, axis=(0, 0, 1), phase=0.0, thick=0.0070):
    """Sayap selaput: jari-jari obsidian berkuku, selaput merah darah bertepi melengkung, mengepak pelan."""
    root = Vector(root)
    was = mark()
    ribs = []
    for tip in tips:
        tip = Vector(tip)
        knee = root.lerp(tip, 0.52) + Vector((0, 0.030, -0.012))
        ribs.append([root, knee, tip])
    fan(ribs, m["blood"], 0.0020, 0.22, 4 if kit.LOW else 6)
    for i, r in enumerate(ribs):
        sweep(r, [thick, thick * 0.6, 0.0006], m["horn"], 0 if kit.LOW else 14, 6)
        if not kit.LOW:
            way = (r[2] - r[1]).normalized()
            spike(r[1], r[1] + Vector((0, 0.038, -0.018)), thick * 0.7, m["fang"], 5)
            spike(r[2], r[2] + way * 0.028 + Vector((0, -0.012, 0)), thick * 0.45, m["fang"], 4)
    if flap:
        tag(was, alive.hinge(tuple(root), axis, flap, phase))


def tail(points, r, m, barb=0.030, sway=(0.012, 0.004, 0), phase=0.0):
    """Ekor berkait bermata panah, mengibas."""
    pts = [Vector(p) for p in points]
    was = mark()
    sweep(pts, [r, r * 0.80, r * 0.55, r * 0.30], m["hide"], 0 if kit.LOW else 30, 8)
    end, way = pts[-1], (pts[-1] - pts[-2]).normalized()
    side = way.orthogonal().normalized()
    crystal(end - way * barb * 0.2, end + way * barb * 1.7, barb * 0.42, m["horn"], 4)
    for k in (1, -1):
        for axis in (side, way.cross(side)):
            spike(end + way * barb * 0.25, end - way * barb * 0.55 + axis * k * barb * 0.95, barb * 0.24, m["lacquer"], 4)
            if kit.LOW:
                break
    tag(was, alive.bend([tuple(p) for p in pts], sway, 0.05, 1.5, 3.0, phase, 3))


def maw(z_back, z_tip, y, half, m, up=1.0, teeth=6, wide=0.030):
    """Satu rahang: daging dari engsel ke moncong dengan deretan taring menghadap rahang lawan.
    `up` = 1 rahang atas, -1 rahang bawah. `half` = tebal di pangkal."""
    long = z_back - z_tip
    pts = [(0, y, z_back), (0, y + up * half * 0.34, z_back - long * 0.35), (0, y + up * half * 0.22, z_back - long * 0.72), (0, y - up * half * 0.10, z_tip)]
    sweep(pts, [half, half * 0.90, half * 0.60, half * 0.22], m["hide"], 0 if kit.LOW else 24, 12, (1.15, 0.78))
    count = 3 if kit.LOW else teeth
    for i in range(count):
        t = (i + 0.6) / count
        z = z_back - long * (0.30 + 0.68 * t)
        size = 0.040 if i == count - 1 else 0.022 + 0.010 * (i % 2)
        for s in (1, -1):
            x = s * wide * (1.0 - 0.45 * t)
            fang((x, y - up * half * 0.12, z), (x * 0.82, y - up * (half * 0.12 + size), z - 0.012), size * 0.19, m, (0, 0, 0.006))


def spikes(points, count, size, m, lean=0.9, radius=0.0):
    """Duri punggung condong ke belakang."""
    if kit.LOW:
        count = max(2, count // 2)
    for at, way, side, over, t in along(points, count):
        out = Vector((0, 1, 0))
        base = at + out * radius * 0.8
        k = size * (0.65 + 0.35 * math.sin(math.pi * min(1.0, t + 0.15)))
        spike(base, base + out * k - way * k * lean, k * 0.24, m["horn"], 4 if kit.LOW else 5, bend=(0, k * 0.16, 0))


def magma_crack(path, x, m, seed=1, thick=0.0026):
    """Retakan lava patah-patah di kedua sisi badan. `path` = [(z, y)]."""
    if kit.LOW:
        return
    rng = random.Random(seed)
    pts = []
    for a, b in zip(path, path[1:]):
        for i in range(3):
            t = i / 3
            pts.append((a[1] + (b[1] - a[1]) * t + rng.uniform(-0.008, 0.008), a[0] + (b[0] - a[0]) * t))
    pts.append((path[-1][1], path[-1][0]))
    for s in (1, -1):
        main = [Vector((s * x, y, z)) for y, z in pts]
        sweep(main, [thick * 0.3] + [thick] * (len(main) - 2) + [thick * 0.2], m["ecto"], 0, 4, small=True)
        for k in range(2, len(main) - 1, 3):
            end = main[k] + Vector((0, rng.choice((-1, 1)) * 0.016, rng.uniform(-0.010, 0.014)))
            sweep([main[k], end], [thick * 0.7, 0.0003], m["ecto"], 0, 4, small=True)


def grip(points, r, m, wraps=8):
    """Gagang: daging berlilit cincin besi, pangkalnya cakar mencengkeram bara."""
    path = [Vector(p) for p in points]
    sweep(path, [r * 1.10, r * 0.92, r, r * 0.86], m["hilt"], 26, 8, (0.85, 1.12))
    for at, way, side, over, t in along(path, max(3, wraps // 2) if kit.LOW else wraps):
        ring(r * 1.02, r * 0.14, tuple(at), m["gold"] if round(t * wraps) % 3 == 0 else m["iron"], sides=14, tube=5, rot=tuple(way.to_track_quat("Z", "Y").to_euler()))
    end, way = path[-1], (path[-1] - path[-2]).normalized()
    core(ball(tuple(end + way * r * 1.5), r * 0.66, m["ecto"], sub=1))
    a = way.orthogonal().normalized()
    for k in range(4):
        o = a * math.cos(math.tau * k / 4) + way.cross(a) * math.sin(math.tau * k / 4)
        sweep([end + o * r * 0.6, end + way * r * 1.5 + o * r * 1.35, end + way * r * 2.7 + o * r * 0.2], [r * 0.30, r * 0.22, 0.0003], m["horn"], 0 if kit.LOW else 10, 5)


def trigger(z, y, m):
    guard(z - 0.045, y, 0.100, 0.062, m["horn"])
    fang((0, y - 0.002, z), (0, y - 0.052, z - 0.012), 0.0085, m, (0, 0, -0.008), "ecto")


def floaty(was, way, phase, rate=3):
    tag(was, alive.drift(way, phase, rate))


def sigil(c, r, m, points=5, teeth=12):
    """Segel pemanggil menyala tegak lurus laras: dua lingkar dan bintang terbalik."""
    c = Vector(c)
    at = lambda a, k: c + Vector((math.cos(a) * r * k, math.sin(a) * r * k, 0))
    core(ring(r, r * 0.060, tuple(c), m["ecto"], sides=44, tube=6))
    ring(r * 0.80, r * 0.030, tuple(c), m["pale"], sides=44, tube=6)
    step = 2 if points % 2 else 3
    corners = [at(-math.pi / 2 + math.tau * i * step / points, 0.80) for i in range(points + 1)]
    for a, b in zip(corners, corners[1:]):
        core(sweep([a, b], [r * 0.030, r * 0.030], m["hex"], 0, 4))
    if not kit.LOW:
        for i in range(teeth):
            a = math.tau * i / teeth
            spike(at(a, 1.05), at(a, 1.42 if i % 3 == 0 else 1.24), r * 0.055, m["horn"], 4)


# --- Pakta Darah: kepala iblis buas berparuh kait. Taring pedang, lidah lava bercabang, empat tanduk ---

def pistol():
    m = palette()
    head = mark()
    # Rahang atas: tempurung obsidian berjambul gerigi dengan moncong berkait ke bawah.
    forged([(0.090, 0.036), (0.098, 0.100), (0.052, 0.112), (0.022, 0.104), (-0.040, 0.116), (-0.070, 0.100), (-0.150, 0.102), (-0.222, 0.088), (-0.266, 0.050),
            (-0.262, 0.004), (-0.238, 0.048), (-0.186, 0.050), (-0.040, 0.038)], 0.062, m, rim="hex", edge=0.0026, bevel=0.016)
    # Duri punggung condong ke belakang.
    for z, y, k in ((-0.205, 0.092, 0.030), (-0.150, 0.100, 0.040), (-0.095, 0.100, 0.052), (-0.030, 0.112, 0.064), (0.040, 0.108, 0.050)):
        spike((0, y - 0.006, z), (0, y + k, z + k * 0.9), k * 0.22, m["horn"], 4 if kit.LOW else 5, bend=(0, k * 0.2, 0))
    for s in (1, -1):
        # Taring pedang di ujung moncong, lalu deretan gigi tak rata.
        fang((s * 0.024, 0.062, -0.222), (s * 0.030, -0.038, -0.236), 0.0125, m, (0, 0, -0.016))
        for z, top, long, r in ((-0.182, 0.052, 0.046, 0.0070), (-0.152, 0.049, 0.022, 0.0050), (-0.122, 0.046, 0.040, 0.0064), (-0.090, 0.043, 0.020, 0.0046), (-0.062, 0.041, 0.028, 0.0050)):
            fang((s * 0.023, top, z), (s * 0.022, top - long, z - 0.008), r, m, (0, 0, 0.005))
        # Alis tulang berduri yang menekan mata: tampang murka.
        sweep([(s * 0.032, 0.072, -0.150), (s * 0.045, 0.100, -0.092), (s * 0.034, 0.110, -0.010)], [0.0016, 0.0105, 0.0030], m["horn"], 0 if kit.LOW else 12, 6)
        x = s * 0.0325
        plate([(-0.140, 0.066), (-0.092, 0.092), (-0.046, 0.090), (-0.084, 0.062)], 0.005, m["pale"], 0.0008, x, 1)
        sweep([(s * 0.0356, 0.064, -0.098), (s * 0.0368, 0.078, -0.092), (s * 0.0356, 0.091, -0.086)], [0.0006, 0.0036, 0.0006], m["black"], 0, 5)
        # Mata kedua yang kecil di belakangnya.
        plate([(-0.028, 0.076), (-0.006, 0.090), (0.012, 0.086), (-0.012, 0.072)], 0.004, m["hex"], 0.0006, x, 1)
        # Tanduk besar menekuk ke depan, tanduk kedua menyapu ke belakang.
        horn([(s * 0.024, 0.096, 0.040), (s * 0.074, 0.146, 0.082), (s * 0.096, 0.205, 0.052), (s * 0.078, 0.234, -0.044)], 0.024, m, ridge=40)
        horn([(s * 0.026, 0.078, 0.064), (s * 0.056, 0.102, 0.124), (s * 0.066, 0.096, 0.184), (s * 0.060, 0.128, 0.238)], 0.016, m)
        # Duri pipi.
        for z, y, out, k in ((0.040, 0.050, 0.072, 0.060), (0.074, 0.070, 0.064, 0.072), (0.072, 0.028, 0.058, 0.052)):
            spike((s * 0.028, y, z), (s * out, y - 0.008, z + k), 0.0085, m["horn"], 4 if kit.LOW else 5, bend=(s * 0.010, 0, 0))
    magma_crack([(-0.205, 0.072), (-0.130, 0.058), (-0.050, 0.060), (0.020, 0.048), (0.084, 0.064)], 0.0322, m, 11, 0.0028)
    floaty(head, (0, 0.0028, 0), 0.0, 3)
    # Rahang bawah: menganga lebar dan mengatup-ngatup.
    jaw = mark()
    forged([(0.085, 0.032), (-0.040, 0.020), (-0.150, -0.030), (-0.212, -0.040), (-0.240, -0.006), (-0.236, -0.050), (-0.190, -0.068), (-0.130, -0.052),
            (-0.096, -0.066), (-0.060, -0.040), (0.030, -0.020), (0.085, 0.004)], 0.050, m, rim="hex", edge=0.0026, bevel=0.013)
    for s in (1, -1):
        fang((s * 0.020, -0.034, -0.206), (s * 0.026, 0.034, -0.214), 0.0100, m, (0, 0, -0.008))
        for z, foot, long, r in ((-0.168, -0.028, 0.026, 0.0054), (-0.134, -0.016, 0.042, 0.0064), (-0.102, -0.003, 0.020, 0.0046), (-0.070, 0.010, 0.026, 0.0048)):
            fang((s * 0.019, foot, z), (s * 0.017, foot + long, z - 0.006), r, m, (0, 0, 0.004))
    # Janggut duri di dagu.
    for z, y, k in ((-0.185, -0.064, 0.042), (-0.135, -0.050, 0.030)):
        spike((0, y + 0.004, z), (0, y - k, z + k * 0.7), k * 0.20, m["horn"], 4 if kit.LOW else 5)
    tag(jaw, alive.hinge((0, 0.030, 0.075), (1, 0, 0), 0.11, 0.0))
    # Lidah lava bercabang menjulur keluar mulut.
    core(sweep([(0, 0.034, 0.020), (0, 0.022, -0.070), (0, 0.006, -0.140)], [0.016, 0.010, 0.0070], m["ecto"], 0, 6))
    tongue = [(0, 0.006, -0.140), (0, -0.008, -0.205), (0, -0.004, -0.262)]
    was = mark()
    sweep(tongue, [0.0070, 0.0058, 0.0046], m["ecto"], 0 if kit.LOW else 12, 6)
    for s in (1, -1):
        sweep([tongue[-1], (s * 0.014, 0.006, -0.296), (s * 0.028, 0.026, -0.318)], [0.0044, 0.0030, 0.0003], m["hex"], 0 if kit.LOW else 8, 5)
    tag(was, alive.bend([tongue[0], (0, 0.026, -0.318)], (0.012, 0.006, 0), 0.05, 1.4, 3.0, 0.0, 6))
    # Ekor berkait melengkung di atas pergelangan.
    tail([(0, 0.060, 0.092), (0, 0.082, 0.160), (0, 0.052, 0.214), (0, 0.006, 0.212)], 0.015, m, 0.022, (0.010, 0.004, 0), 0.6)
    # Gagang daging berlilit cincin, pangkalnya cakar mencengkeram bara.
    grip([(0, -0.002, 0.062), (0, -0.066, 0.089), (0, -0.128, 0.111), (0, -0.180, 0.138)], 0.025, m, 7)
    trigger(0.030, -0.006, m)


# --- Gerbang Neraka: kepala raksasa bertanduk empat; mulutnya adalah portal -------------------------

def shotgun():
    m = palette()
    y, z = 0.030, -0.640
    # Portal: pusaran di dalam mulut.
    was = mark()
    core(lathe([(0, 0), (0, 0.092), (0.004, 0.092), (0.004, 0)], m["blood"], (0, y, z + 0.030), sides=28))
    for k in range(4):
        pts, rad = [], []
        for i in range(17):
            t = i / 16
            a = math.tau * k / 4 + t * 4.4
            pts.append((math.cos(a) * 0.088 * (1 - t), y + math.sin(a) * 0.088 * (1 - t), z + 0.022 - 0.030 * t))
            rad.append(0.0016 + 0.0100 * math.sin(math.pi * min(0.92, t + 0.12)))
        core(sweep(pts, rad, m["ecto"] if k % 2 else m["hex"], 0, 6))
    ball((0, y, z - 0.008), 0.026, m["pale"], sub=2)
    tag(was, alive.spin((0, y, z), (0, 0, -1), 2.4))
    # Bibir daging dan dua lapis taring yang mengatup.
    core(ring(0.106, 0.032, (0, y, z + 0.020), m["hide"], sides=28, tube=10))
    ring(0.130, 0.012, (0, y, z + 0.055), m["iron"], sides=28, tube=6)
    teeth = 8 if kit.LOW else 16
    for i in range(teeth):
        a = math.tau * i / teeth + 0.2
        o = Vector((math.cos(a), math.sin(a), 0))
        long = 0.078 if i % 4 == 0 else (0.056 if i % 2 == 0 else 0.036)
        root = Vector((0, y, z - 0.002)) + o * 0.104
        was = mark()
        fang(root, root - o * long * 0.72 + Vector((0, 0, -long * 0.70)), long * 0.17, m, tuple(o * long * 0.12 + Vector((0, 0, -long * 0.20))))
        tag(was, alive.hinge(tuple(root), (-o.y, o.x, 0), 0.11, 0.0))
    # Leher dan tengkuk: daging beralur sampai ke badan.
    sweep([(0, y, z + 0.055), (0, y + 0.012, -0.500), (0, y + 0.006, -0.360), (0, y - 0.008, -0.235)], [0.118, 0.078, 0.072, 0.084], m["hide"], 0 if kit.LOW else 36, 14, (0.92, 1.0),
          fn=None if kit.LOW else (lambda a, t: 1.0 + 0.07 * math.sin(t * 44)))
    for s in (1, -1):
        eye((s * 0.070, y + 0.122, z + 0.040), 0.026, (s * 0.5, 0.30, -0.8), m)
        eye((s * 0.106, y + 0.020, -0.505), 0.015, (s, 0.1, -0.3), m, "hex")
        # Tanduk mahkota melengkung ke belakang lalu menusuk ke depan, dan gading bawah.
        horn([(s * 0.082, y + 0.105, z + 0.075), (s * 0.130, y + 0.210, z + 0.110), (s * 0.168, y + 0.210, z + 0.010), (s * 0.146, y + 0.150, z - 0.095), (s * 0.108, y + 0.135, z - 0.165)], 0.044, m, ridge=46, steps=30)
        horn([(s * 0.098, y - 0.072, z + 0.060), (s * 0.130, y - 0.118, z + 0.010), (s * 0.124, y - 0.075, z - 0.075), (s * 0.105, y - 0.035, z - 0.110)], 0.030, m)
        horn([(s * 0.110, y + 0.030, z + 0.085), (s * 0.132, y + 0.055, z + 0.165), (s * 0.138, y + 0.040, z + 0.260)], 0.020, m, glow=False)
        if not kit.LOW:
            chain((s * 0.146, y + 0.150, z - 0.090), (s * 0.072, y - 0.010, -0.330), 17, m["iron"], 0.012)
        wing((s * 0.062, y + 0.045, -0.090), [(s * 0.140, y + 0.215, 0.060), (s * 0.165, y + 0.110, 0.190), (s * 0.145, y - 0.010, 0.215), (s * 0.105, y - 0.060, 0.150)], m, 0.14 * s, phase=0.0, thick=0.0090)
    horn([(0, y + 0.135, z + 0.050), (0, y + 0.235, z + 0.030), (0, y + 0.262, z - 0.070)], 0.026, m)
    eye((0, y + 0.162, z + 0.018), 0.019, (0, 0.2, -1), m, "hex")
    spikes([(0, y + 0.105, z + 0.090), (0, y + 0.086, -0.420), (0, y + 0.080, -0.250), (0, y + 0.092, -0.050)], 11, 0.078, m, radius=0.0)
    magma_crack([(-0.560, y + 0.020), (-0.460, y + 0.000), (-0.350, y + 0.022), (-0.260, y)], 0.072, m, 17, 0.0042)
    # Badan tungku: jendela menyala di balik jeruji taring.
    forged([(-0.245, -0.052), (-0.265, 0.060), (-0.200, 0.092), (0.110, 0.092), (0.190, 0.050), (0.170, -0.048), (0.040, -0.064)], 0.090, m, bevel=0.012)
    for s in (1, -1):
        for i in range(3):
            zz = -0.165 + i * 0.100
            window = [(zz - 0.030, 0.000), (zz, 0.052), (zz + 0.030, 0.000), (zz, -0.036)]
            plate(window, 0.006, m["ecto"], 0.001, s * 0.047, 1)
            for k in (-1, 1):
                fang((s * 0.052, 0.050, zz + k * 0.020), (s * 0.055, 0.004, zz + k * 0.006), 0.0075, m)
                fang((s * 0.052, -0.038, zz + k * 0.014), (s * 0.055, -0.002, zz + k * 0.004), 0.0060, m)
    for i, (zz, tall) in enumerate(((-0.130, 0.080), (-0.030, 0.105), (0.070, 0.075))):
        flame((0, 0.092, zz), (0, 1, 0.55), tall, 0.0135, m["ecto"] if i % 2 else m["pale"], 30 + i)
    # Popor: ekor iblis berkait.
    sweep([(0, 0.030, 0.150), (0, 0.072, 0.290), (0, 0.040, 0.410), (0, 0.078, 0.485)], [0.046, 0.033, 0.024, 0.018], m["hide"], 0 if kit.LOW else 24, 10)
    tail([(0, 0.078, 0.480), (0, 0.100, 0.520), (0, 0.072, 0.560), (0, 0.028, 0.556)], 0.017, m, 0.036, (0.010, 0.006, 0), 1.0)
    forged([(0.175, -0.030), (0.300, -0.042), (0.430, -0.102), (0.520, -0.150), (0.470, -0.060), (0.400, -0.008), (0.280, 0.000), (0.175, 0.000)], 0.030, m, rim="ecto")
    spikes([(0, 0.060, 0.180), (0, 0.092, 0.300), (0, 0.062, 0.420)], 5, 0.052, m, radius=0.020)
    # Pompa: digenggam cakar.
    lathe([(0, 0), (0, 0.022), (0.012, 0.031), (0.150, 0.031), (0.162, 0.022), (0.162, 0)], m["hide"], (0, -0.066, -0.200), sides=8)
    for zz in (-0.222, -0.274, -0.326):
        ring(0.0320, 0.0055, (0, -0.066, zz), m["iron"], sides=8, tube=6)
        for s in (1, -1):
            sweep([(s * 0.026, -0.050, zz), (s * 0.052, -0.084, zz - 0.006), (s * 0.018, -0.112, zz - 0.026)], [0.010, 0.007, 0.0003], m["horn"], 0 if kit.LOW else 10, 5)
    grip([(0, -0.040, 0.140), (0, -0.100, 0.172), (0, -0.165, 0.198), (0, -0.215, 0.228)], 0.029, m, 8)
    trigger(0.098, -0.048, m)


# --- Trisula Belial: tombak bermata tiga berkait yang dijaga mata raksasa ---------------------------

def rifle():
    m = palette()
    y = 0.020
    # Mata tengah: tombak bergerigi panjang dengan urat lava.
    forged([(-0.420, y + 0.014), (-0.560, y + 0.022), (-0.610, y + 0.062), (-0.625, y + 0.022), (-0.720, y + 0.026), (-0.755, y + 0.058), (-0.885, y), (-0.755, y - 0.058), (-0.720, y - 0.026), (-0.625, y - 0.022), (-0.610, y - 0.062), (-0.560, y - 0.022), (-0.420, y - 0.014)], 0.028, m, rim="ecto", edge=0.0036)
    core(sweep([(0, y, -0.420), (0, y, -0.660), (0, y, -0.800)], [0.014, 0.010, 0.001], m["pale"], 0, 6))
    # Dua mata samping: tanduk raksasa yang membuka lalu menusuk ke depan, berkait.
    for k in (1, -1):
        path = [(0, y + k * 0.040, -0.385), (0, y + k * 0.122, -0.450), (0, y + k * 0.138, -0.590), (0, y + k * 0.108, -0.705), (0, y + k * 0.092, -0.815)]
        horn(path, 0.033, m, ridge=40, steps=30)
        fang((0, y + k * 0.132, -0.560), (0, y + k * 0.190, -0.485), 0.014, m, (0, k * 0.010, -0.006), "lacquer")
        fang((0, y + k * 0.118, -0.670), (0, y + k * 0.052, -0.615), 0.011, m, mat="horn")
        sweep([Vector(p) + Vector((0, k * 0.022, 0)) for p in path[1:4]], [0.0046, 0.0052, 0.0028], m["hex"], 0 if kit.LOW else 16, 5)
    # Petir darah melompat antar mata trisula.
    rng = random.Random(9)
    for i in range(3 if kit.LOW else 6):
        zz = -0.455 - i * (0.110 if kit.LOW else 0.052)
        was = mark()
        for end in (0.105, -0.105):
            pts = [(0, y, zz), (rng.uniform(-0.014, 0.014), y + end * 0.35, zz - rng.uniform(0.004, 0.028)), (rng.uniform(-0.014, 0.014), y + end * 0.68, zz + rng.uniform(0.0, 0.022)), (0, y + end, zz - 0.016)]
            sweep(pts, [0.0036, 0.0030, 0.0024, 0.0012], m["ecto"] if i % 2 else m["hex"], 0, 4, small=True)
        tag(was, alive.crackle((0.007, 0.002, 0.003), 45 + i * 4, 14))
    # Sigil berputar di ujung.
    was = mark()
    sigil((0, y, -0.905), 0.030, m, 5, 8)
    tag(was, alive.spin((0, y, -0.905), (0, 0, -1), 2.2))
    # Pangkal trisula: kepala iblis dengan mata besar di kedua sisi dan rahang menggigit mata tombak.
    core(sweep([(0, y, -0.250), (0, y, -0.350), (0, y, -0.440)], [0.052, 0.070, 0.030], m["hide"], 0 if kit.LOW else 16, 12, (0.86, 1.0)))
    for s in (1, -1):
        eye((s * 0.056, y + 0.012, -0.350), 0.028, (s, 0.05, -0.25), m, "pale")
        for k in (1, -1):
            fang((s * 0.026, y + k * 0.050, -0.415), (s * 0.010, y + k * 0.010, -0.485), 0.011, m, (0, k * 0.014, 0))
        horn([(s * 0.036, y + 0.052, -0.320), (s * 0.078, y + 0.118, -0.255), (s * 0.090, y + 0.104, -0.160), (s * 0.076, y + 0.064, -0.130)], 0.023, m)
    # Gagang tombak: kulit iblis berlilit rantai.
    sweep([(0, y, -0.262), (0, y - 0.004, -0.100), (0, y, 0.040)], [0.040, 0.034, 0.046], m["hide"], 0 if kit.LOW else 20, 10)
    if not kit.LOW:
        pts = [(math.cos(t * 0.9) * 0.046, y + math.sin(t * 0.9) * 0.046, -0.250 + t * 0.0118) for t in range(24)]
        for a, b in zip(pts, pts[1:]):
            chain(a, b, 2, m["iron"], 0.0095)
    forged([(-0.040, -0.052), (-0.060, 0.062), (0.070, 0.052), (0.095, 0.082), (0.210, 0.062), (0.230, -0.012), (0.120, -0.050)], 0.060, m, bevel=0.010)
    magma_crack([(-0.030, 0.010), (0.070, 0.018), (0.200, 0.010)], 0.031, m, 21, 0.0038)
    for s in (1, -1):
        eye((s * 0.028, 0.012, 0.062), 0.017, (s, 0, 0), m, "hex")
        wing((s * 0.030, 0.052, 0.060), [(s * 0.130, 0.186, 0.200), (s * 0.160, 0.120, 0.360), (s * 0.135, 0.030, 0.400), (s * 0.085, -0.010, 0.300)], m, 0.17 * s, phase=0.8, thick=0.0075)
    spikes([(0, 0.052, -0.270), (0, 0.046, -0.090), (0, 0.078, 0.110), (0, 0.064, 0.220)], 9, 0.052, m, radius=0.006)
    # Popor: ekor berkait.
    sweep([(0, 0.022, 0.190), (0, 0.048, 0.320), (0, 0.016, 0.430), (0, 0.046, 0.510)], [0.036, 0.028, 0.022, 0.017], m["hide"], 0 if kit.LOW else 24, 9)
    tail([(0, 0.046, 0.505), (0, 0.064, 0.560), (0, 0.036, 0.605), (0, -0.008, 0.600)], 0.016, m, 0.032, (0.010, 0.006, 0), 2.0)
    forged([(0.215, -0.008), (0.330, -0.026), (0.455, -0.100), (0.520, -0.062), (0.470, 0.006), (0.330, 0.018), (0.215, 0.018)], 0.028, m, rim="ecto")
    # Pegangan depan dan gagang.
    lathe([(0, 0), (0, 0.020), (0.010, 0.027), (0.130, 0.027), (0.140, 0.020), (0.140, 0)], m["lacquer"], (0, -0.066, -0.180), sides=8)
    for zz in (-0.194, -0.248, -0.304):
        ring(0.029, 0.0048, (0, -0.066, zz), m["iron"], sides=8, tube=6)
        fang((0, -0.090, zz), (0, -0.126, zz - 0.028), 0.0090, m, mat="horn")
    grip([(0, -0.035, 0.120), (0, -0.092, 0.150), (0, -0.155, 0.176), (0, -0.205, 0.204)], 0.027, m, 8)
    trigger(0.080, -0.044, m)


# --- Gerhana Abaddon: enam gading pemintal di dalam rahang raksasa, matahari hitam bermata ----------

def minigun():
    m = palette()
    # Enam laras gading hitam berkait, berputar.
    was = mark()
    for i in range(6):
        a = math.tau * i / 6 + math.pi / 2
        d = Vector((math.cos(a), math.sin(a), 0))
        o = d * 0.074
        P = lambda z, out=0.0: o + d * out + Vector((0, 0, z))
        core(sweep([P(-0.160), P(-0.420, 0.006), P(-0.640, 0.004), P(-0.740, -0.014)], [0.027, 0.022, 0.016, 0.0006], m["horn"] if i % 2 else m["lacquer"], 0 if kit.LOW else 18, 8,
                   fn=None if kit.LOW else (lambda q, t: 1.0 + 0.11 * math.sin(t * 52))))
        sweep([P(-0.260, 0.022), P(-0.600, 0.016)], [0.0050, 0.0036], m["ecto"] if i % 2 else m["pale"], 0, 5)
        fang(P(-0.470, 0.014), P(-0.560, 0.062), 0.013, m, mat="iron")
        ball(P(-0.700, -0.010), 0.0095, m["pale"], sub=1)
    for zz in (-0.300, -0.520):
        ring(0.094, 0.011, (0, 0, zz), m["iron"], sides=6, tube=6)
    tag(was, alive.spin((0, 0, 0), (0, 0, 1), 1.0))
    core(lathe([(0, 0), (0, 0.030), (0.30, 0.020), (0.52, 0.010), (0.56, 0)], m["ecto"], (0, 0, -0.130), sides=8))
    was = mark()
    sigil((0, 0, -0.775), 0.072, m, 7, 14)
    tag(was, alive.spin((0, 0, -0.775), (0, 0, -1), 1.1))
    # Rahang raksasa mengelilingi pangkal laras: taring atas dan bawah mengatup pelan.
    core(ring(0.112, 0.030, (0, 0, -0.118), m["hide"], sides=26, tube=9))
    count = 8 if kit.LOW else 14
    for i in range(count):
        a = math.tau * i / count + math.pi / 2
        o = Vector((math.cos(a), math.sin(a), 0))
        long = 0.150 if i % (count // 2) == 0 else (0.100 if i % 2 == 0 else 0.062)
        root = o * 0.122 + Vector((0, 0, -0.130))
        was = mark()
        fang(root, root + o * long * 0.16 + Vector((0, 0, -long)), 0.011 + long * 0.075, m, tuple(o * long * 0.28))
        tag(was, alive.hinge(tuple(root), (-o.y, o.x, 0), -0.10, 0.6))
    # Reaktor berdaging dengan jendela lahar.
    sweep([(0, 0, -0.105), (0, 0.004, 0.040), (0, 0.010, 0.190), (0, 0, 0.318)], [0.112, 0.098, 0.096, 0.062], m["hide"], 0 if kit.LOW else 30, 14, (1.0, 0.94),
          fn=None if kit.LOW else (lambda a, t: 1.0 + 0.06 * math.sin(t * 36)))
    for s in (1, -1):
        for zz in (-0.010, 0.170):
            window = [(zz - 0.056, 0.000), (zz, 0.042), (zz + 0.056, 0.000), (zz, -0.036)]
            plate(window, 0.012, m["ecto"], 0.001, s * 0.096, 1)
            for k in (-1, 1):
                fang((s * 0.104, 0.044, zz + k * 0.030), (s * 0.112, 0.000, zz + k * 0.010), 0.011, m)
                fang((s * 0.104, -0.040, zz + k * 0.022), (s * 0.112, -0.002, zz + k * 0.008), 0.009, m)
    spikes([(0, 0.098, -0.090), (0, 0.108, 0.020), (0, 0.098, 0.080)], 4, 0.060, m, radius=0.0)
    # Matahari hitam: satu mata raksasa yang menatap ke depan dan samping, bermahkota api dan tanduk.
    sun = Vector((0, 0.208, 0.160))
    core(ball(tuple(sun), 0.060, m["black"], sub=3))
    eye(sun + Vector((0, 0, -0.038)), 0.034, (0, 0.06, -1), m)
    for s in (1, -1):
        eye(sun + Vector((s * 0.040, 0, 0)), 0.030, (s, 0.05, -0.2), m)
        horn([(s * 0.040, 0.128, 0.215), (s * 0.135, 0.205, 0.240), (s * 0.158, 0.315, 0.175), (s * 0.112, 0.362, 0.085), (s * 0.058, 0.345, 0.030)], 0.040, m, ridge=44, steps=30)
    was = mark()
    core(ring(0.068, 0.0075, tuple(sun), m["pale"], sides=36, tube=6))
    rays = 8 if kit.LOW else 16
    for i in range(rays):
        a = math.tau * i / rays
        d = Vector((math.cos(a), math.sin(a), 0))
        flame(sun + d * 0.064, tuple(d + Vector((0, 0, 0.55))), 0.090 if i % 2 else 0.056, 0.0110, m["ecto"] if i % 2 else m["pale"], 50 + i)
    tag(was, alive.spin(tuple(sun), (0, 0, 1), 0.9))
    for s in (1, -1):
        # Sayap terkembang.
        wing((s * 0.088, 0.052, 0.120), [(s * 0.230, 0.300, 0.200), (s * 0.315, 0.205, 0.350), (s * 0.300, 0.075, 0.420), (s * 0.230, -0.025, 0.375), (s * 0.140, -0.045, 0.270)], m, 0.19 * s, phase=0.0, thick=0.0125)
        # Rantai penjinak dari rahang ke reaktor.
        if not kit.LOW:
            chain((s * 0.132, -0.040, -0.120), (s * 0.095, -0.090, 0.220), 15, m["iron"], 0.014)
    magma_crack([(-0.070, -0.040), (0.060, -0.056), (0.180, -0.038), (0.270, -0.030)], 0.090, m, 33, 0.0045)
    # Ekor melingkar di bawah perut.
    tail([(0, -0.080, 0.240), (0, -0.180, 0.160), (0, -0.190, 0.030), (0, -0.135, -0.040)], 0.030, m, 0.044, (0.016, 0.006, 0), 0.5)
    # Pegangan atas dan gagang.
    forged([(-0.062, 0.088), (-0.085, 0.190), (-0.030, 0.212), (0.072, 0.190), (0.058, 0.088), (0.040, 0.092), (0.048, 0.166), (-0.030, 0.184), (-0.058, 0.170), (-0.040, 0.090)], 0.030, m, rim="ecto", edge=0.0022)
    grip([(0, -0.060, 0.255), (0, -0.125, 0.284), (0, -0.185, 0.308), (0, -0.232, 0.338)], 0.031, m, 8)
    trigger(0.212, -0.076, m)


BUILD = {"demon_pistol": pistol, "demon_shotgun": shotgun, "demon_rifle": rifle, "demon_minigun": minigun}
