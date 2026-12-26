"""Menyiapkan hasil tools/blender/brand.py untuk game: judul ditulis di layar pembuka, gambar diperkecil.

    python tools/make_brand.py <folder keluaran Blender>"""
import pathlib
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = pathlib.Path(__file__).parent.parent
OUT = ROOT / "assets" / "brand"
raw = pathlib.Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)

for name in ("app_icon", "app_back", "app_fore"):
    im = Image.open(raw / (name + ".png")).convert("RGBA")
    if name == "app_icon":
        im = im.resize((192, 192), Image.LANCZOS)
    im.save(OUT / (name + ".png"), optimize=True)

splash = Image.open(raw / "splash.png").convert("RGBA")
wide, tall = splash.size
font = ImageFont.truetype(str(ROOT / "assets" / "fonts" / "Cinzel.ttf"), 168)
font.set_variation_by_axes([900])
at = (wide // 2, int(tall * 0.785))


def words(fill, stroke=0, offset=(0, 0)):
    layer = Image.new("L", splash.size, 0)
    ImageDraw.Draw(layer).text((at[0] + offset[0], at[1] + offset[1]), "EVERHOSTILE", font=font, anchor="mm", fill=255, stroke_width=stroke, stroke_fill=255)
    return layer


def lay(color, mask):
    splash.paste(Image.new("RGBA", splash.size, color), (0, 0), mask)


lay((8, 3, 18, 255), words(255, 14, (0, 12)).filter(ImageFilter.GaussianBlur(14)).point(lambda v: int(v * 0.8)))
lay((28, 12, 44, 255), words(255, 8, (0, 7)))
# Emas bergradasi: terang di atas, tembaga di bawah.
face = words(255)
box = face.getbbox()
ramp = Image.new("RGBA", splash.size, (0, 0, 0, 255))
draw = ImageDraw.Draw(ramp)
for y in range(box[1], box[3]):
    t = (y - box[1]) / (box[3] - box[1])
    a, b, k = ((255, 242, 180), (246, 185, 62), t * 2) if t < 0.5 else ((246, 185, 62), (176, 108, 34), t * 2 - 1)
    draw.line([(0, y), (wide, y)], fill=tuple(int(a[i] + (b[i] - a[i]) * k) for i in range(3)) + (255,))
splash.paste(ramp, (0, 0), face)
splash.convert("RGB").save(OUT / "splash.png", optimize=True)

# Ikon bertema Android: siluet putih kepala zombie; mata, mulut, dan jahitan yang gelap dibiarkan bolong.
fore = Image.open(OUT / "app_fore.png").convert("RGBA")
dark = fore.convert("L").point(lambda v: 0 if v < 55 else 255)
mask = Image.composite(fore.getchannel("A"), Image.new("L", fore.size, 0), dark)
white = Image.new("RGBA", fore.size, (255, 255, 255, 0))
white.putalpha(mask)
white.save(OUT / "app_mono.png", optimize=True)
