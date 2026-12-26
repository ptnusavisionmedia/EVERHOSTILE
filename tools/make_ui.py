"""Buat tekstur UI (panel dan tombol 9-potong) dari nol. python tools/make_ui.py

Bahannya mengikuti pemakaman: papan peti mati hangus untuk panel, batu nisan gelap untuk tombol,
kuningan tua untuk tombol utama, dan besi merah untuk bahaya. Sudutnya dipapas, warnanya rata tanpa
gradasi. Bagian tengah tiap tekstur berulang tanpa sambungan, jadi seratnya tidak melar."""
import os
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ui")
SS = 4
INK = (18, 14, 12)
EDGE = 18                       # tepi 9-potong, sama dengan UiKit.box


def hexa(text):
    return tuple(int(text[i:i + 2], 16) for i in (0, 2, 4))


def shape(size, box, cut):
    """Kotak bersudut papas."""
    x0, y0, x1, y1 = [v * SS for v in box]
    c = max(0.0, cut) * SS
    im = Image.new("L", (size * SS, size * SS), 0)
    ImageDraw.Draw(im).polygon([(x0 + c, y0), (x1 - c - 1, y0), (x1 - 1, y0 + c), (x1 - 1, y1 - c - 1), (x1 - c - 1, y1 - 1), (x0 + c, y1 - 1), (x0, y1 - c - 1), (x0, y0 + c)], fill=255)
    return im


def cloud(n, rough, seed):
    """Derau halus yang berulang tiap n piksel, sekitar -1 sampai 1."""
    wave = np.fft.fft2(np.random.default_rng(seed).normal(size=(n, n)))
    fy, fx = np.meshgrid(np.fft.fftfreq(n), np.fft.fftfreq(n), indexing="ij")
    out = np.real(np.fft.ifft2(wave * np.exp(-((fx * rough[0]) ** 2 + (fy * rough[1]) ** 2))))
    return out / (np.abs(out).max() + 1e-6)


def wood(n, seed):
    """Tiga papan tegak: warna tiap papan sedikit beda, serat bergelombang, celah gelap."""
    y, x = np.mgrid[0:n, 0:n]
    plank = n / 3.0
    sway = cloud(n, (10, 60), seed) * 5.0
    grain = np.sin((x + sway) * 2 * np.pi * 33 / n)
    out = np.array([0.02, -0.05, 0.06])[(x // plank).astype(int) % 3] + np.where(grain > 0.86, -0.13, 0.0)
    out += np.where(cloud(n, (16, 90), seed + 1) > 0.42, 0.05, 0.0)
    gap = np.minimum(x % plank, plank - x % plank)
    return out + np.where(gap < 1.2, -0.42, np.where(gap < 2.4, 0.10, 0.0))


def stone(n, seed):
    """Batu pahat: bercak dua tingkat dan goresan pendek."""
    base = cloud(n, (44, 44), seed)
    out = np.where(base > 0.30, 0.035, np.where(base < -0.34, -0.035, 0.0))
    rng = np.random.default_rng(seed + 7)
    for _ in range(max(5, n * n // 900)):
        x, y, long = rng.integers(n), rng.integers(n), rng.integers(4, 10)
        for k in range(long):
            out[(y + k // 2) % n, (x + k) % n] = -0.17
            out[(y + k // 2 + 1) % n, (x + k) % n] = 0.12
    return out


def surface(size, pad, color, grain, strength):
    """Warna rata dikali serat; seratnya diukur dari tepi 9-potong supaya sambungannya pas."""
    m = EDGE + pad
    n = size - 2 * m
    field = grain(n, 11) * strength if grain else np.zeros((n, n))
    at = (np.arange(size) - m) % n
    k = (1.0 + field[np.ix_(at, at)])[..., None]
    im = Image.fromarray(np.clip(np.array(color) * k, 0, 255).astype("uint8"))
    return im.resize((size * SS, size * SS), Image.NEAREST)


def slab(name, size, face, lip, shine, rim=None, cut=8, pad=0, line=3, depth=3, alpha=1.0, sunk=0, grain=stone, strength=1.0):
    """`rim` garis logam di dalam tinta; `depth` tebal bibir bawah; `sunk` menurunkan badan (ditekan)."""
    n = size * SS
    out = Image.new("RGBA", (n, n), INK + (0,))
    a, b = pad, size - pad
    if pad:
        out.putalpha(shape(size, (a, a + 4, b, b + 4), cut).filter(ImageFilter.GaussianBlur(SS * 1.2)).point(lambda v: int(v * 0.5)))
    def lay(color, where):
        layer = color.convert("RGBA") if isinstance(color, Image.Image) else Image.new("RGBA", (n, n), color + (255,))
        layer.putalpha(where)
        return Image.alpha_composite(out, layer)
    def inset(d, bottom=0.0, top=0.0):
        return shape(size, (a + d, a + d + sunk + top, b - d, b - d - bottom), cut - d * 0.586)
    fade = lambda im: im.point(lambda v: int(v * alpha))
    out = lay(INK, ImageChops.subtract(inset(0), inset(line)))
    d = line
    if rim:
        out = lay(rim, ImageChops.subtract(inset(d), inset(d + 2)))
        out = lay(INK, ImageChops.subtract(inset(d + 2), inset(d + 3.2)))
        d += 3.2
    out = lay(lip, fade(inset(d)))
    out = lay(surface(size, pad, face, grain, strength), fade(inset(d, depth)))
    out = lay(shine, fade(ImageChops.subtract(inset(d, depth), inset(d, depth, 1.6))))
    out.resize((size, size), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))


def ring(name, size, color, line, cut=9):
    n = size * SS
    out = Image.new("RGBA", (n, n), color + (0,))
    out.putalpha(ImageChops.subtract(shape(size, (0, 0, size, size), cut), shape(size, (line, line, size - line, size - line), cut - line * 0.586)))
    out.resize((size, size), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))


def dot(name, w, h, draw):
    im = Image.new("RGBA", (w * SS, h * SS), INK + (0,))
    draw(ImageDraw.Draw(im))
    im.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))


def toggle(on):
    def draw(d):
        k = SS
        d.rounded_rectangle([0, 2 * k, 46 * k - 1, 24 * k], 11 * k, fill=INK + (255,))
        d.rounded_rectangle([2.5 * k, 4.5 * k, 43.5 * k, 21.5 * k], 8.5 * k, fill=hexa("7fae3c" if on else "4a453f") + (255,))
        x = 34 if on else 12
        d.ellipse([(x - 10) * k, 3 * k, (x + 10) * k, 23 * k], fill=INK + (255,))
        d.ellipse([(x - 7.5) * k, 5.5 * k, (x + 7.5) * k, 20.5 * k], fill=hexa("f7ead0") + (255,) if on else hexa("a89d8c") + (255,))
    return draw


def knob(size):
    def draw(d):
        k = SS
        d.ellipse([0, 0, size * k - 1, size * k - 1], fill=INK + (255,))
        d.ellipse([2.5 * k, 2.5 * k, (size - 2.5) * k, (size - 2.5) * k], fill=hexa("dca032") + (255,))
        d.ellipse([5.5 * k, 4 * k, 10.5 * k, 8 * k], fill=hexa("fbe09a") + (255,))
    return draw


os.makedirs(OUT, exist_ok=True)
BRASS = hexa("a37b3a")
IRON = hexa("6d6459")
slab("panel", 192, hexa("2b2420"), hexa("1a1512"), hexa("4a3f36"), rim=IRON, cut=13, pad=12, alpha=0.97, grain=wood, strength=0.75)
slab("glass", 192, hexa("26211e"), hexa("171310"), hexa("443a33"), cut=9, depth=2, alpha=0.90, strength=0.6)
slab("btn", 192, hexa("4a453f"), hexa("2c2824"), hexa("7a7166"), depth=4)
slab("btn_hover", 192, hexa("5d564d"), hexa("37312b"), hexa("9a8f80"), rim=BRASS, depth=4)
slab("btn_down", 192, hexa("38332e"), hexa("38332e"), hexa("211d1a"), rim=BRASS, depth=0, sunk=2)
slab("btn_off", 192, hexa("302c29"), hexa("221f1c"), hexa("423d38"), depth=3, alpha=0.88, strength=0.6)
slab("btn_on", 192, hexa("dca032"), hexa("8f5c14"), hexa("f6d483"), depth=4, strength=0.5)
slab("btn_pick", 192, hexa("6b4a22"), hexa("41290f"), hexa("9c7340"), rim=hexa("f0b948"), depth=3, strength=0.8)
slab("btn_danger", 192, hexa("a3302b"), hexa("5f1614"), hexa("d4695a"), depth=4, strength=0.7)
slab("cta", 192, hexa("e2a434"), hexa("8f5a12"), hexa("fbe09a"), rim=hexa("b97a1e"), cut=13, pad=8, depth=7, strength=0.45)
slab("cta_hover", 192, hexa("f2b944"), hexa("a4691a"), hexa("fff0c0"), rim=hexa("fbe09a"), cut=13, pad=8, depth=7, strength=0.45)
ring("focus", 64, hexa("f7ead0"), 3)
dot("toggle_on", 46, 26, toggle(True))
dot("toggle_off", 46, 26, toggle(False))
dot("knob", 20, 20, knob(20))


# --- Ukiran: putih bertinta gelap, diwarnai saat digambar -------------------------

def lines(d, points, width, color):
    d.line([(x * SS, y * SS) for x, y in points], fill=color, width=int(width * SS), joint="curve")
    for x, y in points:
        r = width / 2
        d.ellipse([(x - r) * SS, (y - r) * SS, (x + r) * SS, (y + r) * SS], fill=color)


def rounded(d, x, y, r, color, width=None):
    box = [(x - r) * SS, (y - r) * SS, (x + r) * SS, (y + r) * SS]
    d.ellipse(box, fill=None if width else color, outline=color if width else None, width=int((width or 0) * SS))


def diamond(d, x, y, r, tone=255):
    for k, color in [(r + 2.4, INK + (255,)), (r, (tone, tone, tone, 255)), (r * 0.42, (255, 255, 255, 255))]:
        d.polygon([(x * SS, (y - k) * SS), ((x + k) * SS, y * SS), (x * SS, (y + k) * SS), ((x - k) * SS, y * SS)], fill=color)


def corner(d):
    """Siku kiri atas 48x48 dengan sulur melingkar, daun, dan permata."""
    for color, grow in [(INK + (255,), 3.2), ((236, 236, 236, 255), 0)]:
        lines(d, [(40, 5), (15, 5), (10, 6), (6, 10), (5, 15), (5, 40)], 2.6 + grow, color)
        for x, y in [(38, 11), (11, 38)]:
            rounded(d, x, y, 6 + grow / 2, color, 2.4 + grow)
        lines(d, [(15, 5), (22, 12), (27, 13)], 1.6 + grow * 0.8, color)
        lines(d, [(5, 15), (12, 22), (13, 27)], 1.6 + grow * 0.8, color)
    diamond(d, 13, 13, 5, 225)


def crest(d):
    """Hiasan tengah atas 120x40; lencananya diisi ikon saat digambar."""
    for color, grow in [(INK + (255,), 3.2), ((236, 236, 236, 255), 0)]:
        for s in (-1, 1):
            lines(d, [(60 + s * 15, 20), (60 + s * 34, 15), (60 + s * 54, 20)], 2.2 + grow, color)
            lines(d, [(60 + s * 18, 24), (60 + s * 30, 27), (60 + s * 38, 22)], 1.6 + grow * 0.8, color)
    for s in (-1, 1):
        diamond(d, 60 + s * 34, 19, 3.6, 225)
    rounded(d, 60, 20, 16, INK + (255,))
    rounded(d, 60, 20, 13.4, (236, 236, 236, 255))
    rounded(d, 60, 20, 10.6, INK + (255,))


dot("orn_corner", 48, 48, corner)
dot("orn_crest", 120, 40, crest)
dot("orn_gem", 32, 32, lambda d: diamond(d, 16, 16, 12, 225))
