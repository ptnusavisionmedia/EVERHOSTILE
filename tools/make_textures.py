"""Membuat semua tekstur peta (bisa diulang tanpa sambungan). Butuh numpy + Pillow.
   python tools/make_textures.py [rooms]   (rooms: hanya tekstur ruang lobby)
Gaya kartun: warna rata bertingkat, garis tinta di sela, terang dan gelap dilukis di gambarnya,
jadi shader cukup membaca satu tekstur per piksel. RGB = warna, alpha = tinggi."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

N = 512
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "tex")
rng = np.random.default_rng(1931)


def noise(beta=2.0, lo=1, hi=256, n=N):
    """Derau menyambung di tepi, rata 0 dan simpangan 1."""
    f = np.fft.fftfreq(n) * n
    r = np.hypot(*np.meshgrid(f, f))
    amp = np.where((r >= lo) & (r <= hi), np.maximum(r, 1.0) ** (-beta / 2), 0)
    z = np.fft.ifft2(np.fft.fft2(rng.standard_normal((n, n))) * amp).real
    return (z - z.mean()) / z.std()


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def blur(a, r):
    f = np.fft.fftfreq(a.shape[0])
    g = np.exp(-2 * (np.pi * r) ** 2 * (f[:, None] ** 2 + f[None, :] ** 2))
    return np.fft.ifft2(np.fft.fft2(a) * g).real


def voronoi(grid, jitter=0.38, warp=0.0):
    y, x = np.mgrid[0:N, 0:N].astype(float)
    x += noise(3.4, 2, 14) * warp
    y += noise(3.4, 2, 14) * warp
    c = N / grid
    pts = [((i + 0.5 + rng.uniform(-jitter, jitter) + (0.5 if j % 2 else 0)) * c, (j + 0.5 + rng.uniform(-jitter, jitter)) * c) for j in range(grid) for i in range(grid)]
    f1 = np.full((N, N), 1e9); f2 = f1.copy(); who = np.zeros((N, N), int)
    for k, (px, py) in enumerate(pts):
        dx = np.abs(x - px) % N; dy = np.abs(y - py) % N
        d = np.hypot(np.minimum(dx, N - dx), np.minimum(dy, N - dy))
        near = d < f1
        f2 = np.where(near, f1, np.minimum(f2, d)); who = np.where(near, k, who); f1 = np.minimum(f1, d)
    return (f2 - f1) / c, who, len(pts)


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255


def mix(a, b, t):
    return a + (b - a) * np.clip(t, 0, 1)[..., None]


INK = "1d1033"          # garis tinta: ungu tua, bukan hitam


def pick(palette, level):
    """Warna rata bertingkat: `level` 0..1 memilih satu warna, tepinya sedikit dihaluskan."""
    cols = [rgb(h) for h in palette]
    out = np.tile(cols[0], (*level.shape, 1))
    for i, col in enumerate(cols[1:], 1):
        t = i / len(cols)
        out = mix(out, col, ss(t - 0.012, t + 0.012, level))
    return out


def rank(a):
    """Ratakan sebaran nilai ke 0..1 supaya tiap warna mendapat luas yang sama."""
    r = np.empty(a.size); r[np.argsort(a, axis=None)] = np.linspace(0, 1, a.size)
    return r.reshape(a.shape)


def lit(color, h, strength=26.0, light=0.42, dark=0.34):
    """Lukis cahaya gaya kartun: sisi kiri atas terang, sisi kanan bawah gelap keunguan, batasnya tegas."""
    h = blur(h, 1.6)
    slope = ((np.roll(h, -1, 1) - np.roll(h, 1, 1)) + (np.roll(h, -1, 0) - np.roll(h, 1, 0))) * strength
    color = mix(color, color + (1 - color) * light, ss(0.42, 0.62, slope))
    return mix(color, color * (1 - dark) * np.array([0.92, 0.84, 1.08]), ss(0.42, 0.62, -slope))


def save(name, color, height):
    h = (height - height.min()) / (np.ptp(height) + 1e-9)
    Image.fromarray((np.clip(np.dstack([color, h]), 0, 1) * 255).round().astype(np.uint8), "RGBA").save(f"{OUT}/{name}.png", optimize=True)


def stamp(draw, points, fill, size):
    """Gambar poligon yang menyambung di semua tepi."""
    xs, ys = [p[0] for p in points], [p[1] for p in points]
    for ox in (0, -size, size):
        for oy in (0, -size, size):
            if max(xs) + ox >= 0 and min(xs) + ox <= size and max(ys) + oy >= 0 and min(ys) + oy <= size:
                draw.polygon([(x + ox, y + oy) for x, y in points], fill=fill)


def cracks(count, length=(60, 130), width=3.0):
    """Retakan patah-patah: beberapa garis tegas, bukan jaring halus."""
    M = N * 2
    im = Image.new("L", (M, M), 0); d = ImageDraw.Draw(im)
    for _ in range(count):
        x, y = rng.uniform(0, M, 2); a = rng.uniform(0, 2 * np.pi); left = rng.uniform(*length) * 2; w = width * 2
        while left > 0 and w > 1:
            step = rng.uniform(18, 40); b = a + rng.uniform(-0.8, 0.8)
            x2, y2 = x + np.cos(b) * step, y + np.sin(b) * step
            nx, ny = -np.sin(b) * w / 2, np.cos(b) * w / 2
            stamp(d, [(x + nx, y + ny), (x - nx, y - ny), (x2 - nx * .7, y2 - ny * .7), (x2 + nx * .7, y2 + ny * .7)], 255, M)
            x, y, left, w = x2, y2, left - step, w * 0.82
    return np.asarray(im.resize((N, N), Image.LANCZOS), float) / 255


def moss(amount):
    """Bercak lumut bertepi bulat."""
    return ss(0.0, 0.05, rank(noise(3.4, 2, 26)) - (1 - amount))


def grass():
    M = N * 2
    base = pick(("1c5f68", "21706f", "2a8274"), rank(noise(3.6, 2, 9)))
    img = Image.fromarray((base * 255).astype(np.uint8)).resize((M, M), Image.LANCZOS)
    hm = Image.new("L", (M, M), 60)
    d, dh = ImageDraw.Draw(img), ImageDraw.Draw(hm)
    # Rumpun kecil bertiga atau berlima helai, seperti sapuan kuas.
    tones = ("17515c", "1f6a68", "35967a", "4cad80", "86cf86")
    for tone, count, tall in zip(tones, (70, 70, 70, 48, 20), (170, 110, 120, 125, 125)):
        fill = tuple(int(v * 255) for v in rgb(tone))
        for _ in range(count):
            x, y = rng.uniform(0, M, 2); L = tall / 2 * rng.uniform(0.7, 1.25); blades = int(rng.integers(3, 6)); lean = rng.uniform(-0.35, 0.35)
            for k in range(blades):
                a = -np.pi / 2 + lean + (k - (blades - 1) / 2) * 0.42
                l = L * (1 - 0.16 * abs(k - (blades - 1) / 2)); w = 5.5
                bx = x + (k - (blades - 1) / 2) * 6
                tip = (bx + np.cos(a) * l, y + np.sin(a) * l); mid = (bx + np.cos(a) * l * .5 - 0.06 * l * np.cos(a), y + np.sin(a) * l * .55)
                pts = [(bx - w, y), (mid[0] - w * .8, mid[1]), tip, (mid[0] + w * .8, mid[1]), (bx + w, y)]
                stamp(d, pts, fill, M); stamp(dh, pts, 200, M)
    save("grass", np.asarray(img.resize((N, N), Image.LANCZOS), float) / 255, np.asarray(hm.resize((N, N), Image.LANCZOS), float) / 255)


def soil():
    e, who, k = voronoi(17, 0.42, 4)
    peb = ss(0.10, 0.17, e) * (rng.random(k)[who] > 0.80)
    c = pick(("6d3f66", "7e4a6e", "915876"), rank(noise(3.5, 2, 12)))
    c = mix(c, rgb(INK) * 1.7, np.clip(blur(peb, 3) * 1.6, 0, 1) * 0.6)
    stone = pick(("a184bd", "b89acb", "cdb2d6"), rng.random(k)[who])
    c = mix(c, lit(stone, ss(0.1, 0.5, e), 16), peb)
    save("soil", c, blur(noise(2.6, 2, 30), 2) * 0.16 + peb * 0.7)


def cobble():
    e, who, k = voronoi(6, 0.26, 7)
    stone = ss(0.075, 0.115, e)
    base = pick(("a98cc9", "bf9fcf", "d3b2cf", "e4c4c6", "9c94d6"), rng.random(k)[who])
    base = mix(base, base * 0.90, ss(0.0, 0.05, rank(noise(3.2, 3, 30)) - 0.62))
    base = lit(base, ss(0.06, 0.34, e), 15, 0.45, 0.30)
    base = mix(base, base * 0.42, cracks(9, (30, 70), 2.6))
    gap = mix(rgb("3b2358"), rgb("2f7a62"), ss(0.0, 0.04, rank(noise(3.4, 2, 9)) - 0.60))
    save("cobble", mix(gap, base, stone), stone * (0.5 + 0.5 * ss(0.05, 0.4, e)))


def rounded(u, v, w, h, r):
    """Jarak ke dalam dari tepi kotak bersudut bulat."""
    qx, qy = np.abs(u) - (w / 2 - r), np.abs(v) - (h / 2 - r)
    return r - (np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0))


def blocks(name, rows, cols, tones, mortar, green=0.0, chips=8):
    """Tembok batu potong gemuk dengan sudut bulat."""
    y, x = np.mgrid[0:N, 0:N].astype(float)
    x += noise(3.2, 2, 14) * 1.5; y += noise(3.2, 2, 14) * 1.5
    bh, bw = N / rows, N / cols
    r = np.floor(y / bh).astype(int) % rows
    shift = np.array([0.0, 0.5, 0.18, 0.68, 0.33, 0.84, 0.08, 0.58] * 8)[r]
    u = (x / bw + shift) % cols
    col = np.floor(u).astype(int) % cols; who = r * cols + col; k = rows * cols
    gap = 7.0 * min(1.0, bh / 64)
    d = rounded((u % 1 - 0.5) * bw, (y / bh % 1 - 0.5) * bh, bw - gap, bh - gap, bh * 0.24)
    stone = ss(0.0, 1.6, d)
    c = pick(tones, rng.permutation(k)[who] / k)
    c = mix(c, c * 0.90, ss(0.0, 0.05, rank(noise(3.2, 3, 26)) - 0.66))
    c = lit(c, ss(0.0, bh * 0.17, d), 13)
    c = mix(c, c * 0.42, cracks(chips, (26, 60), 2.6))
    c = mix(rgb(mortar), c, stone)
    if green:
        m = moss(green)
        c = mix(c, lit(pick(("2f8f63", "46b36d"), rank(noise(3, 4, 40))), blur(m, 3), 10), m)
    save(name, c, stone)


def plain(name, tones, crack, green=0.0, vein=None):
    """Batu utuh: dua tiga warna rata, gores terang, dan sedikit retakan."""
    c = pick(tones, rank(noise(3.6, 1, 10)))
    if vein:
        c = mix(c, rgb(vein), (1 - ss(0.02, 0.06, np.abs(noise(3.6, 1, 9)))) * ss(-0.2, 0.1, noise(3.2, 1, 6)))
    line = cracks(crack)
    c = mix(c, c + (1 - c) * 0.4, np.clip(np.roll(line, (3, 3), (0, 1)) - line, 0, 1))
    c = mix(c, rgb(INK) * 1.3 + c * 0.18, line)
    if green:
        m = moss(green)
        c = mix(c, lit(pick(("2f8f63", "46b36d"), rank(noise(3, 4, 40))), blur(m, 3), 10), m)
    save(name, c, 1 - line)


def slate():
    """Genteng sisik ikan: tiap baris menutupi baris di bawahnya."""
    rows, cols = 10, 8
    y, x = np.mgrid[0:N, 0:N].astype(float)
    bh, bw = N / rows, N / cols
    c = np.zeros((N, N, 3)); done = np.zeros((N, N), bool); height = np.zeros((N, N))
    tones = ("5b3fb0", "6c48c4", "7f55d2", "9166da", "4c3a9c")
    for lap in (0, 1):       # bibir genteng baris atas menutupi baris di bawahnya
        row = np.floor(y / bh).astype(int) - lap
        u = x / bw + (row % 2) * 0.5
        col = np.floor(u).astype(int) % cols
        px, py = (u % 1 - 0.5) * bw, y - (row + 1) * bh       # py = 0 di garis baris berikutnya
        tip = bh * 0.42
        rim = np.where(py < 0, bw / 2 - np.abs(px), (1 - np.sqrt((px / (bw / 2)) ** 2 + (py / tip) ** 2)) * tip)
        inside = rim > 0
        k = rng.integers(0, len(tones), rows * cols)[(row % rows) * cols + col]
        tone = np.array([rgb(t) for t in tones])[k]
        tone = mix(tone, tone + (1 - tone) * 0.34, ss(3.4, 4.2, rim) * ss(9.0, 8.0, rim) * (py > -bh * 0.4))
        tone = mix(rgb(INK), tone, ss(1.6, 3.0, rim))
        tone = tone * (0.72 + 0.28 * ss(-bh, -bh * 0.35, py))[..., None]
        c = np.where(inside[..., None], tone, c); height = np.where(inside, 1 - lap * 0.5, height)
    save("slate", c, height)


def bark():
    y, x = np.mgrid[0:N, 0:N].astype(float)
    warp = blur(noise(3.2, 1, 10), 4) * 14
    wave = np.sin((x + warp) * 2 * np.pi * 7 / N)
    c = pick(("4a2a5e", "643a74", "7f4d88"), np.clip(wave * 0.5 + 0.5, 0, 0.999))
    c = mix(c, rgb(INK), ss(-0.86, -0.93, wave))
    save("bark", c, wave)


def detail():
    """Derau serbaguna: R kulit halus, G awan besar (kabut), B retakan."""
    v = voronoi(14, 0.42, 6)[0]
    skin = 0.5 + noise(1.6, 6, 200) * 0.13 + (ss(0.0, 0.25, v) - 0.7) * 0.25
    fog = 0.5 + noise(3.4, 1, 24) * 0.2
    crack = 1 - ss(0.0, 0.09, voronoi(7, 0.42, 14)[0])
    Image.fromarray((np.clip(np.dstack([skin, fog, crack]), 0, 1) * 255).astype(np.uint8)).resize((256, 256), Image.LANCZOS).save(f"{OUT}/detail.png", optimize=True)


def planks():
    """Papan kayu tebal, serat mengikuti sumbu X."""
    y, x = np.mgrid[0:N, 0:N].astype(float)
    rows = 5; bh = N / rows
    r = np.floor(y / bh).astype(int) % rows
    joint = np.array([0.1, 0.62, 0.33, 0.85, 0.48])[r] * N
    jd = (x - joint) % N - N / 2
    d = rounded(jd, (y / bh % 1 - 0.5) * bh, N - 6, bh - 6, 10)
    wood = ss(0.0, 1.6, d)
    c = pick(("b06a45", "c27c4e", "d29058", "a45f4a"), (np.array([0.1, 0.6, 0.35, 0.85, 0.5])[r]))
    grain = np.sin((y / bh) * 2 * np.pi * 2.0 + blur(noise(3.0, 1, 8), 5) * 2.6)
    c = mix(c, c * 0.80, ss(0.80, 0.90, grain))
    c = lit(c, ss(0.0, 12, d), 11)
    nail = ss(6.0, 4.6, np.hypot(np.abs(jd) - N / 2 + 18, np.abs((y / bh % 1 - 0.5) * bh) - 24))
    c = mix(c, rgb("4a2b4f"), nail)
    save("planks", mix(rgb("3a1c3d"), c, wood), wood)


def tiles():
    """Ubin dua warna dengan garis emas."""
    y, x = np.mgrid[0:N, 0:N].astype(float)
    k = 2; s = N / k
    who = (np.floor(x / s) + np.floor(y / s)).astype(int) % 2
    dx, dy = np.abs(x % s - s / 2), np.abs(y % s - s / 2)
    c = np.where(who[..., None] == 0, rgb("f3e3ff"), rgb("6a4fd0"))
    diamond = dx + dy
    c = np.where(((diamond < s * 0.40) & (diamond > s * 0.33))[..., None], np.where(who[..., None] == 0, rgb("d6b8f5"), rgb("8a6df0")), c)
    gloss = ss(0.0, 0.02, np.sin((x + y) * 2 * np.pi / N * 2) - 0.72)
    c = mix(c, c + (1 - c) * 0.22, gloss)
    edge = s / 2 - np.maximum(dx, dy)
    c = mix(c, rgb("ffc24a"), ss(7.0, 5.6, edge)); c = mix(c, rgb("b56b2a"), ss(2.4, 1.2, edge))
    save("tiles", c, edge)


def stained():
    """Kaca patri: medali trisula di atas ombak, dibingkai emas. RGB saja, tanpa normal."""
    W, H, Q = 256, 512, 2
    y, x = np.mgrid[0:H * Q, 0:W * Q].astype(float) / Q
    pts = np.column_stack([rng.uniform(0, W, 150), rng.uniform(0, H, 150)])
    for _ in range(3):   # longgarkan supaya kepingnya seragam
        who = np.argmin((x[::8, ::8, None] - pts[:, 0]) ** 2 + (y[::8, ::8, None] - pts[:, 1]) ** 2, axis=2)
        for i in range(len(pts)):
            m = who == i
            if m.any():
                pts[i] = x[::8, ::8][m].mean(), y[::8, ::8][m].mean()
    d = np.sqrt((x[..., None] - pts[:, 0]) ** 2 + (y[..., None] - pts[:, 1]) ** 2)
    o = np.sort(d, axis=2); who = np.argmin(d, axis=2)
    lead = o[..., 1] - o[..., 0] < 2.6
    shade = rng.uniform(0.65, 1.2, len(pts))[who]
    px, py = pts[who][..., 0], pts[who][..., 1]
    c = mix(rgb("1b3f9c"), rgb("2f8fd6"), py / H)
    wave = py > H * 0.70 + np.sin(px / W * 9) * 14
    c = np.where(wave[..., None], mix(rgb("0f8f8a"), rgb("0c4a78"), (py / H - 0.7) / 0.3), c)
    cx, cy = W / 2, H * 0.40
    r = np.hypot(x - cx, y - cy)
    for radius, colour in ((104, "d99a2b"), (92, "a3202c"), (74, "f0c86a")):
        c = np.where((r < radius)[..., None], rgb(colour), c)
        lead |= np.abs(r - radius) < 1.6
    rays = (np.floor(np.arctan2(y - cy, x - cx) / (np.pi / 12)) % 2 == 0) & (r < 74)
    c = np.where(rays[..., None], rgb("e08a2e"), c)
    # Trisula.
    tri = (np.abs(x - cx) < 5) & (np.abs(y - cy) < 62)
    tri |= (np.abs(np.hypot(x - cx, y - (cy - 22)) - 27) < 5) & (y > cy - 22)
    tri |= (np.abs(np.abs(x - cx) - 27) < 5) & (y > cy - 52) & (y <= cy - 20)
    for ox in (-27, 0, 27):
        top = cy - (66 if ox else 76)
        tri |= (y > top) & (y < top + 20) & (np.abs(x - cx - ox) < (y - top) * 0.5)
    im = Image.fromarray((tri * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(7))
    ring = (np.asarray(im) > 128) & ~tri
    c = np.where(tri[..., None], rgb("e9fbff"), c)
    lead = (lead & ~tri) | ring
    border = np.minimum(np.minimum(x, W - x), np.minimum(y, H - y))
    c = np.where((border < 15)[..., None], np.where((np.floor((x + y) / 22) % 2 == 0)[..., None], rgb("c8322f"), rgb("e3a93a")), c)
    lead |= (np.abs(border - 15) < 1.6) | (border < 3) | ((border < 15) & (np.abs((x + y) % 22) < 1.8))
    c = c * np.where(tri, 1.0, shade)[..., None]
    c = np.where(lead[..., None], 0.015, np.clip(c, 0, 1))
    Image.fromarray((c * 255).astype(np.uint8)).resize((W, H), Image.LANCZOS).save(f"{OUT}/stained.png", optimize=True)


def rooms():
    """Tekstur ruang lobby (scripts/ui/rooms.gd)."""
    planks(); tiles(); stained()
    blocks("flag", 4, 3, ("6f7fc4", "7f8fd4", "8f86cf", "6a93c8"), "2c1f52", 0.0, 5)


if __name__ == "__main__":
    import sys
    os.makedirs(OUT, exist_ok=True)
    if "rooms" in sys.argv:
        rooms()
        sys.exit()
    grass(); soil(); cobble(); slate(); bark(); detail()
    blocks("brick", 6, 3, ("8d7fd0", "9c86d6", "a98fd8", "7f86cf"), "33205a", 0.10)
    plain("stone", ("a9a3e0", "b8b0ea", "c6bff0"), 7, 0.10)
    plain("stone_dark", ("5f5aa8", "6c64b6", "7a70c2"), 7, 0.12)
    plain("marble", ("e3dcfa", "eee8ff", "f7f2ff"), 3, 0.0, "c9b6f2")
    rooms()
