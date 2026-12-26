"""Buat tekstur UI bergaya kartun (panel dan tombol 9-potong) dari nol. python tools/make_ui.py

Semua bentuk bulat dan tebal: garis tinta ungu tua, badan bergradasi, pita terang di atas,
dan bibir gelap di bawah seperti tombol mainan. Warna tinta sama dengan garis tinta di dunia 3D."""
import os
from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ui")
SS = 4
INK = (24, 11, 46)


def hexa(text):
    return tuple(int(text[i:i + 2], 16) for i in (0, 2, 4))


def shape(size, box, radius):
    im = Image.new("L", (size * SS, size * SS), 0)
    ImageDraw.Draw(im).rounded_rectangle([int(box[0] * SS), int(box[1] * SS), int(box[2] * SS) - 1, int(box[3] * SS) - 1], int(radius * SS), fill=255)
    return im


def ramp(size, y0, y1, top, bottom):
    im = Image.new("RGB", (1, size * SS))
    for y in range(size * SS):
        t = max(0.0, min(1.0, (y / SS - y0) / (y1 - y0)))
        im.putpixel((0, y), tuple(int(a + (b - a) * t) for a, b in zip(top, bottom)))
    return im.resize((size * SS, size * SS))


def slab(name, size, top, bottom, lip, shine, radius=13, pad=0, line=3, depth=4, alpha=1.0, ink=INK, sunk=0):
    """`depth` tebal bibir bawah; `sunk` menurunkan badan (tombol ditekan)."""
    n = size * SS
    out = Image.new("RGBA", (n, n), INK + (0,))
    a, b = pad, size - pad
    if pad:
        # Bayangan tegas sedikit ke bawah, bukan kabur.
        drop = shape(size, (a, a + 4, b, b + 4), radius).filter(ImageFilter.GaussianBlur(SS * 1.2)).point(lambda v: int(v * 0.45))
        out.putalpha(drop)
    def lay(color, where):
        layer = color.convert("RGBA") if isinstance(color, Image.Image) else Image.new("RGBA", (n, n), color + (255,))
        layer.putalpha(where)
        return Image.alpha_composite(out, layer)
    fade = lambda im: im.point(lambda v: int(v * alpha))
    full = shape(size, (a, a + sunk, b, b), radius)
    inner = shape(size, (a + line, a + line + sunk, b - line, b - line), radius - line)
    out = lay(ink, ImageChops.subtract(full, inner))
    out = lay(lip, fade(inner))
    face = shape(size, (a + line, a + line + sunk, b - line, b - line - depth), radius - line)
    out = lay(ramp(size, a + line, b - line - depth, top, bottom), fade(face))
    # Garis terang mengikuti lengkung tepi atas.
    under = shape(size, (a + line, a + line + sunk + 2, b - line, b - line + 20), radius - line)
    out = lay(shine, fade(ImageChops.subtract(face, under)))
    out.resize((size, size), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))


def ring(name, size, color, line, radius=14):
    n = size * SS
    out = Image.new("RGBA", (n, n), color + (0,))
    out.putalpha(ImageChops.subtract(shape(size, (0, 0, size, size), radius), shape(size, (line, line, size - line, size - line), radius - line)))
    out.resize((size, size), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))


def dot(name, w, h, draw):
    im = Image.new("RGBA", (w * SS, h * SS), INK + (0,))
    draw(ImageDraw.Draw(im))
    im.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))


def toggle(on):
    def draw(d):
        k = SS
        d.rounded_rectangle([0, 2 * k, 46 * k - 1, 24 * k], 11 * k, fill=INK + (255,))
        d.rounded_rectangle([2.5 * k, 4.5 * k, 43.5 * k, 21.5 * k], 8.5 * k, fill=hexa("4fd672" if on else "5a48a0") + (255,))
        x = 34 if on else 12
        d.ellipse([(x - 10) * k, 3 * k, (x + 10) * k, 23 * k], fill=INK + (255,))
        d.ellipse([(x - 7.5) * k, 5.5 * k, (x + 7.5) * k, 20.5 * k], fill=(255, 255, 255, 255) if on else hexa("c3b6f2") + (255,))
    return draw


def knob(size):
    def draw(d):
        k = SS
        d.ellipse([0, 0, size * k - 1, size * k - 1], fill=INK + (255,))
        d.ellipse([2.5 * k, 2.5 * k, (size - 2.5) * k, (size - 2.5) * k], fill=hexa("ffc928") + (255,))
        d.ellipse([5.5 * k, 4 * k, 10.5 * k, 8 * k], fill=hexa("fff0a8") + (255,))
    return draw


os.makedirs(OUT, exist_ok=True)
slab("panel", 96, hexa("4a34a6"), hexa("35227e"), hexa("241460"), hexa("7a62dc"), radius=18, pad=12, line=3, depth=4, alpha=0.96)
slab("glass", 64, hexa("3f2c92"), hexa("2f1e72"), hexa("231258"), hexa("6a54c8"), depth=3, alpha=0.88)
slab("btn", 64, hexa("7a62ea"), hexa("5f48cc"), hexa("3f2c98"), hexa("a795ff"))
slab("btn_hover", 64, hexa("5aa8ff"), hexa("3f82f0"), hexa("2856b4"), hexa("a8d6ff"))
slab("btn_down", 64, hexa("3f74dc"), hexa("3f82f0"), hexa("3f82f0"), hexa("2c56b0"), depth=0, sunk=3)
slab("btn_off", 64, hexa("5a4d92"), hexa("4c407e"), hexa("3a3066"), hexa("6c60a4"), alpha=0.85)
slab("btn_on", 64, hexa("ffde45"), hexa("ffb81f"), hexa("d97a10"), hexa("fff5b0"))
slab("btn_pick", 64, hexa("ff6bab"), hexa("ec3f8c"), hexa("a81f62"), hexa("ffb3d6"))
slab("cta", 96, hexa("ffe04a"), hexa("ffae1c"), hexa("dc6f0c"), hexa("fff8c4"), radius=20, pad=8, line=4, depth=7)
slab("cta_hover", 96, hexa("fff07a"), hexa("ffc83a"), hexa("ea8418"), hexa("ffffff"), radius=20, pad=8, line=4, depth=7)
ring("focus", 64, (255, 255, 255), 3)
dot("toggle_on", 46, 26, toggle(True))
dot("toggle_off", 46, 26, toggle(False))
dot("knob", 20, 20, knob(20))
