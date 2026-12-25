"""Membuat semua tekstur peta (bisa diulang tanpa sambungan). Butuh numpy + Pillow.
   python tools/make_textures.py [rooms]   (rooms: hanya tekstur ruang lobby)
Warna: RGB + tinggi di alpha. Normal: X, Y, dan kilap di kanal biru."""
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
    x += noise(3, 2, 40) * warp
    y += noise(3, 2, 40) * warp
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


def save(name, color, height, gloss, strength):
    h = (height - height.min()) / (np.ptp(height) + 1e-9)
    # Celah digelapkan sesuai tinggi: detail tetap terbaca di cahaya redup.
    cavity = np.clip(1.0 + (h - blur(h, 7)) * 1.5, 0.45, 1.25)
    color = np.clip(color * cavity[..., None], 0, 1)
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    l = np.sqrt(dx * dx + dy * dy + 1)
    nrm = np.dstack([-dx / l * 0.5 + 0.5, dy / l * 0.5 + 0.5, np.clip(gloss, 0, 1)])
    Image.fromarray((np.dstack([color, h]) * 255).astype(np.uint8), "RGBA").save(f"{OUT}/{name}.png", optimize=True)
    Image.fromarray((nrm * 255).astype(np.uint8), "RGB").save(f"{OUT}/{name}_n.png", optimize=True)


def grass():
    soil = mix(rgb("2f261b"), rgb("4b3c2a"), 0.5 + noise(2) * 0.3)
    img = Image.fromarray((np.clip(soil, 0, 1) * 255).astype(np.uint8)).resize((N * 2, N * 2))
    hm = Image.new("L", (N * 2, N * 2), 30)
    d, dh = ImageDraw.Draw(img), ImageDraw.Draw(hm)
    dens = noise(3, 1, 10)
    tones = [rgb(c) for c in ("33401f", "46562a", "5b6a35", "6f7440", "3a4a2b", "857a4a")]
    M = N * 2
    for layer in range(4):
        for _ in range(9500):
            x, y = rng.uniform(0, M, 2)
            if dens[int(y / 2) % N, int(x / 2) % N] < rng.normal(-0.9, 0.5):
                continue
            a = rng.uniform(0, 2 * np.pi); L = rng.uniform(14, 34); bend = rng.uniform(-0.6, 0.6)
            t = tones[rng.choice(6, p=[.24, .26, .2, .1, .14, .06])] * (0.55 + 0.17 * layer) * rng.uniform(0.85, 1.15)
            p1 = (x + np.cos(a) * L * .5, y + np.sin(a) * L * .5); p2 = (p1[0] + np.cos(a + bend) * L * .5, p1[1] + np.sin(a + bend) * L * .5)
            for ox in (0, -M, M):
                for oy in (0, -M, M):
                    q = [(x + ox, y + oy), (p1[0] + ox, p1[1] + oy), (p2[0] + ox, p2[1] + oy)]
                    if max(v[0] for v in q) < 0 or min(v[0] for v in q) > M or max(v[1] for v in q) < 0 or min(v[1] for v in q) > M:
                        continue
                    d.line(q, fill=tuple(int(min(1, v) * 255) for v in t), width=3); dh.line(q, fill=70 + layer * 45, width=3)
    c = np.asarray(img.resize((N, N), Image.LANCZOS), float) / 255
    h = np.asarray(hm.resize((N, N), Image.LANCZOS), float) / 255
    save("grass", c * (1 + noise(3, 1, 8) * 0.08)[..., None], h + noise(2) * 0.03, 0.12 + h * 0.15, 3.0)


def soil():
    e, who, k = voronoi(26, 0.45, 5)
    peb = ss(0.05, 0.4, e) * (rng.random(k)[who] > 0.72)
    n = noise(1.8)
    c = mix(rgb("33271b"), rgb("5a4631"), 0.5 + n * 0.28)
    c = mix(c, rgb("5c5349") * (0.6 + 0.5 * rng.random(k)[who])[..., None], peb)
    save("soil", c, blur(n, 1) * 0.1 + peb * 0.6 + noise(2.6, 1, 30) * 0.18, 0.15 + peb * 0.25, 5.0)


def cobble():
    e, who, k = voronoi(9, 0.27, 5)
    stone = ss(0.03, 0.17, e); dome = np.sqrt(np.clip(e / 0.75, 0, 1))
    n, big = noise(1.7), noise(3, 1, 8)
    tone = rng.uniform(0.62, 1.12, k)[who]; warm = rng.random(k)[who]
    base = mix(rgb("6b6d70"), rgb("7d7364"), warm) * tone[..., None] * (1 + n * 0.10)[..., None]
    base = mix(base, rgb("a5a498"), ss(1.3, 2.4, noise(2.2, 6, 120)) * 0.35)
    gap = mix(rgb("231e17"), rgb("38401f"), ss(-0.3, 0.9, big + n * 0.3))
    h = stone * (0.35 + dome * 0.45 + rng.uniform(-.1, .1, k)[who]) + n * 0.022
    save("cobble", mix(gap, base, stone), h, stone * (0.5 + 0.2 * dome) + 0.1, 7.0)


def blocks(name, rows, cols, tones, mortar, moss, gloss=0.25):
    """Tembok batu potong dengan sudut aus."""
    y, x = np.mgrid[0:N, 0:N].astype(float)
    x += noise(3, 3, 60) * 1.3; y += noise(3, 3, 60) * 1.3
    r = np.floor(y / N * rows).astype(int) % rows
    shift = np.array([0.0, 0.5, 0.18, 0.68, 0.33, 0.84, 0.08, 0.58] * 8)[r]
    u = (x / N * cols + shift) % cols
    col = np.floor(u).astype(int) % cols; who = r * cols + col; k = rows * cols
    ex = np.minimum(u % 1, 1 - u % 1) * N / cols; ey = np.minimum(y / N * rows % 1, 1 - y / N * rows % 1) * N / rows
    edge = np.minimum(ex, ey) - np.clip(noise(2, 8, 100), -1, 2) * 1.1
    stone = ss(2.0, 6.5, edge); n = noise(1.6); big = noise(2.8, 1, 12)
    c = mix(rgb(tones[0]), rgb(tones[1]), rng.random(k)[who]) * (rng.uniform(0.78, 1.1, k)[who] * (1 + n * 0.09))[..., None]
    c = c * (1 - 0.35 * ss(1.0, 2.2, noise(2.4, 3, 60)))[..., None]
    c = mix(rgb(mortar) * (1 + n * 0.1)[..., None], c, stone)
    c = mix(c, rgb("4a5630") * (1 + n * 0.15)[..., None], ss(0.6, 1.8, big + n * 0.35 + (1 - stone) * 0.5) * moss)
    save(name, c, stone * (0.6 + rng.uniform(-.14, .14, k)[who]) + n * 0.045, gloss * stone, 6.0)


def plain(name, a, b, moss, crack, gloss, vein=0.0):
    """Batu utuh lapuk: noda aliran, lumut, retak."""
    n, big = noise(1.7), noise(2.8, 1, 14)
    c = mix(rgb(a), rgb(b), 0.5 + big * 0.2 + n * 0.16)
    pits = ss(1.5, 2.4, noise(1.2, 20, 200))
    ridge = np.abs(noise(2.6, 2, 60)); line = (1 - ss(0.0, 0.035, ridge)) * ss(0.2, 1.0, noise(3, 1, 6))
    streak = np.repeat(blur(rng.standard_normal((N, N)), 2)[:1], N, 0); streak /= streak.std()
    c = c * (1 - 0.13 * ss(0.4, 1.8, streak + big * 0.5) - 0.3 * pits - 0.6 * line * crack)[..., None]
    if vein:
        c = c * (1 - vein * (1 - ss(0.0, 0.09, np.abs(noise(3, 1, 30)))))[..., None]
    c = mix(c, rgb("9a9c88"), ss(1.4, 2.0, noise(2.4, 5, 60)) * 0.5 * min(1, moss * 2))
    c = mix(c, rgb("475330"), ss(0.7, 1.7, noise(2.6, 1, 30) + n * 0.4) * moss)
    save(name, c, n * 0.07 + big * 0.03 - pits * 0.25 - line * 0.4 * crack, np.full((N, N), gloss) * (1 - pits), 5.0)


def slate():
    rows, cols = 16, 10
    y, x = np.mgrid[0:N, 0:N].astype(float)
    x += noise(3, 4, 80) * 0.8
    r = np.floor(y / N * rows).astype(int); u = (x / N * cols + (r % 2) * 0.5) % cols
    who = r * cols + np.floor(u).astype(int) % cols; k = rows * cols
    ex = np.minimum(u % 1, 1 - u % 1) * N / cols; v = y / N * rows % 1
    v2 = v + rng.uniform(-.08, .08, k)[who]
    tile = ss(0.6, 2.4, ex) * ss(0.0, 0.1, v2); n = noise(1.8)
    c = mix(rgb("3b434f"), rgb("565b63"), rng.random(k)[who]) * (rng.uniform(.72, 1.12, k)[who] * (1 + n * .09) * (0.62 + 0.38 * np.clip(v2, 0, 1)))[..., None]
    c = mix(rgb("14161a"), c, tile)
    c = mix(c, rgb("4c5733"), ss(0.9, 1.9, noise(2.8, 1, 20) + n * 0.3) * 0.75)
    save("slate", c, tile * (0.3 + 0.6 * v2) + n * 0.03, 0.55 * tile, 5.0)


def bark():
    y, x = np.mgrid[0:N, 0:N].astype(float)
    warp = noise(3, 1, 20) * 9
    r = np.abs(np.sin((x + warp) * 2 * np.pi * 9 / N)) ** 0.6 + noise(1.8, 4, 200) * 0.16
    c = mix(rgb("211b16"), rgb("5d5147"), r * 0.75)
    save("bark", c, r, 0.12 * r, 5.0)


def detail():
    """Derau serbaguna: R kulit halus, G awan besar (kabut), B retakan."""
    v = voronoi(14, 0.42, 6)[0]
    skin = 0.5 + noise(1.6, 6, 200) * 0.13 + (ss(0.0, 0.25, v) - 0.7) * 0.25
    fog = 0.5 + noise(3.4, 1, 24) * 0.2
    crack = 1 - ss(0.0, 0.09, voronoi(7, 0.42, 14)[0])
    Image.fromarray((np.clip(np.dstack([skin, fog, crack]), 0, 1) * 255).astype(np.uint8)).resize((256, 256), Image.LANCZOS).save(f"{OUT}/detail.png", optimize=True)


def moonlit(name):
    """Tekstur tanah dengan relief bulan yang sudah dihitung: shader tak perlu normal map.
    Arah bulan sama dengan MOON_DIR di shaders/arena.gdshaderinc."""
    c = np.asarray(Image.open(f"{OUT}/{name}.png").convert("RGBA"), float) / 255
    n = np.asarray(Image.open(f"{OUT}/{name}_n.png").convert("RGB"), float) / 255
    sx, sy = n[..., 0] * 2 - 1, n[..., 1] * 2 - 1
    nl = np.clip(sx * 0.6496 + 0.6428 + sy * 0.4059, 0, None) / np.sqrt(sx ** 2 + 1 + sy ** 2)
    nl /= nl.mean()          # relief saja; terang rata-rata tidak berubah
    glint = np.clip(nl - 1.15, 0, 1) * n[..., 2] * 0.16
    out = np.clip(c[..., :3] ** 2.2 * (0.22 + 0.78 * nl)[..., None] + glint[..., None], 0, 1) ** (1 / 2.2)
    Image.fromarray((np.dstack([out, c[..., 3]]) * 255).round().astype(np.uint8)).save(f"{OUT}/{name}_lit.png", optimize=True)


def planks():
    """Papan kayu tua, serat mengikuti sumbu X."""
    y, x = np.mgrid[0:N, 0:N].astype(float)
    rows = 6
    y += noise(3, 1, 12) * 0.8
    v = y / N * rows; r = np.floor(v).astype(int) % rows
    joint = np.array([0.1, 0.62, 0.33, 0.85, 0.48, 0.2])[r] * N
    jd = np.abs((x - joint + N / 2) % N - N / 2)
    edge = np.minimum(np.minimum(v % 1, 1 - v % 1) * N / rows, jd)
    wood = ss(0.8, 3.6, edge)
    f = np.fft.fftfreq(N) * N
    fx, fy = np.meshgrid(f, f)
    amp = np.exp(-(fx / 5.0) ** 2) * (np.abs(fy) > 3) / np.maximum(np.abs(fy), 3) ** 0.55
    g = np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * amp).real; g /= g.std()
    tone = rng.uniform(0.7, 1.12, rows)[r]
    c = mix(rgb("4a3220"), rgb("8a6541"), 0.5 + g * 0.22) * tone[..., None]
    c = c * (1 - 0.35 * ss(0.8, 2.0, noise(2.6, 1, 20)))[..., None]
    nail = ss(5.0, 3.4, np.hypot(np.abs(jd - 11), np.abs((v % 1 - 0.5)) * N / rows - 22))
    c = mix(c, rgb("2a2724"), nail)
    c = mix(rgb("120c08"), c, wood)
    save("planks", c, wood * 0.7 + g * 0.05 + nail * 0.12, wood * (0.28 + 0.06 * g), 4.5)


def tiles():
    """Ubin marmer mengilap dua warna dengan garis emas."""
    y, x = np.mgrid[0:N, 0:N].astype(float)
    n, big = noise(1.8), noise(2.8, 1, 14)
    k = 2
    who = (np.floor(x / N * k) + np.floor(y / N * k)).astype(int) % 2
    vein = 1 - ss(0.0, 0.10, np.abs(noise(2.9, 1, 40)))
    pale = mix(rgb("b9b4a6"), rgb("ddd8c8"), 0.5 + big * 0.25) * (1 - 0.22 * vein)[..., None]
    dark = mix(rgb("1f2a3a"), rgb("32425a"), 0.5 + big * 0.25) + vein[..., None] * 0.13
    c = np.where(who[..., None] == 0, pale, dark) * (1 + n * 0.03)[..., None]
    d = np.minimum(np.minimum(x % (N / k), N / k - x % (N / k)), np.minimum(y % (N / k), N / k - y % (N / k)))
    gold = ss(6.0, 4.6, d)
    c = mix(c, rgb("a8843e"), gold)
    save("tiles", c, 0.5 + n * 0.012 - gold * 0.12, 0.92 - 0.12 * np.clip(n, 0, 2), 2.0)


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
    blocks("flag", 4, 3, ("5f6468", "7f8078"), "1d1f20", 0.35, 0.55)


if __name__ == "__main__":
    import sys
    os.makedirs(OUT, exist_ok=True)
    if "rooms" in sys.argv:
        rooms()
        sys.exit()
    grass(); soil(); cobble(); slate(); bark(); detail()
    blocks("brick", 8, 4, ("6f6c66", "8a8274"), "2b2823", 0.8)
    plain("stone", "7d807c", "a09f94", 0.65, 1.0, 0.2)
    plain("stone_dark", "4d5254", "6b6d69", 0.6, 1.0, 0.25)
    plain("marble", "a9a89f", "cfcdc2", 0.25, 0.5, 0.5, 0.25)
    for kind in ("grass", "soil", "cobble"):
        moonlit(kind)
    rooms()
