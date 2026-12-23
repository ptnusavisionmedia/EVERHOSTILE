"""Buat tekstur UI (panel dan tombol 9-potong) dari nol. python tools/make_ui.py"""
import os
import random
from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ui")
SS = 4


def mask(size, pad, cut):
    """Persegi dengan sudut kiri atas dan kanan bawah terpotong."""
    n = size * SS
    a, b, c = pad * SS, n - pad * SS - 1, cut * SS
    im = Image.new("L", (n, n), 0)
    ImageDraw.Draw(im).polygon([(a + c, a), (b, a), (b, b - c), (b - c, b), (a, b), (a, a + c)], fill=255)
    return im


def slab(name, size, cut, top, bottom, alpha, edge, edge_alpha, pad=0, shadow=0, noise=3, gloss=0):
    random.seed(7)
    n = size * SS
    shape = mask(size, pad, cut)
    # Kanvas dilebarkan dulu supaya tepi gambar ikut mendapat garis.
    big = Image.new("L", (n + 4 * SS, n + 4 * SS), 0)
    big.paste(shape, (2 * SS, 2 * SS))
    inner = big.filter(ImageFilter.MinFilter(2 * SS + 1)).crop((2 * SS, 2 * SS, 2 * SS + n, 2 * SS + n))
    fill = Image.new("RGB", (size, size))
    for y in range(size):
        t = y / (size - 1)
        for x in range(size):
            # Serat logam halus searah mendatar.
            grain = random.uniform(-noise, noise)
            shine = gloss if t < 0.5 else 0
            fill.putpixel((x, y), tuple(int(max(0, min(255, top[i] + (bottom[i] - top[i]) * t + grain + shine))) for i in range(3)))
    small = shape.resize((size, size), Image.LANCZOS)
    rim = ImageChops.subtract(shape, inner).resize((size, size), Image.LANCZOS)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    if shadow:
        soft = small.filter(ImageFilter.GaussianBlur(shadow)).point(lambda v: int(v * 0.55))
        out.paste((0, 0, 0, 255), (0, 0), soft)
        out.putalpha(ImageChops.multiply(soft, ImageChops.invert(small)))
    body = fill.convert("RGBA")
    body.putalpha(small.point(lambda v: int(v * alpha)))
    out = Image.alpha_composite(out, body)
    # Tepi atas menangkap cahaya, tepi bawah redup.
    line = Image.new("RGBA", (size, size), edge + (0,))
    fade = Image.new("L", (size, size))
    for y in range(size):
        ImageDraw.Draw(fade).line([(0, y), (size, y)], fill=min(255, int(255 * edge_alpha * (1.0 - 0.65 * y / size))))
    line.putalpha(ImageChops.multiply(rim, fade))
    Image.alpha_composite(out, line).save(os.path.join(OUT, name + ".png"))


def dot(name, w, h, draw):
    im = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    draw(ImageDraw.Draw(im))
    im.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))


def toggle(on):
    def draw(d):
        k = SS
        d.rounded_rectangle([k, 3 * k, 45 * k, 23 * k], 10 * k, fill=(255, 176, 46, 255) if on else (52, 60, 70, 255), outline=(255, 255, 255, 40), width=k)
        x = 34 if on else 12
        d.ellipse([(x - 7.5) * k, 5.5 * k, (x + 7.5) * k, 20.5 * k], fill=(20, 24, 30, 255) if on else (165, 175, 186, 255))
    return draw


def knob(size):
    def draw(d):
        k = SS
        d.ellipse([k, k, (size - 1) * k, (size - 1) * k], fill=(255, 176, 46, 255), outline=(20, 24, 30, 255), width=2 * k)
        c = size / 2
        d.ellipse([(c - 2.5) * k, (c - 2.5) * k, (c + 2.5) * k, (c + 2.5) * k], fill=(60, 38, 6, 255))
    return draw


os.makedirs(OUT, exist_ok=True)
WHITE, GOLD = (255, 255, 255), (255, 196, 92)
slab("panel", 96, 16, (27, 32, 39), (11, 14, 18), 0.965, WHITE, 0.34, pad=12, shadow=5)
slab("glass", 64, 12, (20, 25, 31), (8, 10, 14), 0.74, WHITE, 0.30, noise=2)
slab("btn", 64, 10, (48, 56, 66), (27, 32, 39), 0.92, WHITE, 0.36)
slab("btn_hover", 64, 10, (70, 80, 93), (40, 47, 56), 0.96, GOLD, 0.95)
slab("btn_down", 64, 10, (150, 98, 24), (110, 70, 14), 1.0, GOLD, 1.0)
slab("btn_off", 64, 10, (30, 35, 42), (22, 26, 32), 0.70, WHITE, 0.14)
slab("btn_on", 64, 10, (255, 192, 70), (232, 142, 22), 1.0, (255, 240, 200), 0.95, gloss=6)
slab("btn_pick", 64, 10, (74, 55, 24), (38, 29, 15), 0.94, GOLD, 1.5)
slab("cta", 96, 16, (255, 204, 88), (236, 138, 14), 1.0, (255, 246, 214), 1.0, pad=8, shadow=4, noise=4, gloss=10)
slab("cta_hover", 96, 16, (255, 220, 126), (248, 158, 36), 1.0, (255, 255, 240), 1.0, pad=8, shadow=4, noise=4, gloss=10)
slab("focus", 64, 10, (0, 0, 0), (0, 0, 0), 0.0, (255, 214, 130), 2.8)
dot("toggle_on", 46, 26, toggle(True))
dot("toggle_off", 46, 26, toggle(False))
dot("knob", 20, 20, knob(20))
