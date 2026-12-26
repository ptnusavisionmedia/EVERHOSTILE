"""Menyiapkan gambar antarmuka hasil render Blender untuk game.

    blender -b -P tools/blender/ui.py -- <folder mentah>
    python tools/make_ui.py <folder mentah>

Gambarnya tetap tiga kali lebih rapat daripada ukuran logikanya (UiKit.art menyetel ukurannya),
jadi tetap tajam di layar HP. Di sini hanya ditambah bayangan dan tembus pandang."""
import pathlib
import sys

from PIL import Image, ImageFilter

SS = 3
OUT = pathlib.Path(__file__).parent.parent / "assets" / "ui"
SHADOW = {"panel", "cta", "cta_hover"}
ALPHA = {"panel": 0.97, "glass": 0.92, "btn_off": 0.88}

raw = pathlib.Path(sys.argv[1])
(OUT / "icons").mkdir(parents=True, exist_ok=True)
for f in sorted(raw.rglob("*.png")):
    name = f.stem
    im = Image.open(f).convert("RGBA")
    if name in ALPHA:
        im.putalpha(im.getchannel("A").point(lambda v: int(v * ALPHA[name])))
    if name in SHADOW:
        under = Image.new("RGBA", im.size, (12, 8, 12, 0))
        cast = Image.new("L", im.size, 0)
        cast.paste(im.getchannel("A"), (0, 4 * SS))
        under.putalpha(cast.filter(ImageFilter.GaussianBlur(SS * 2)).point(lambda v: int(v * 0.5)))
        im = Image.alpha_composite(under, im)
    im.save(OUT / f.relative_to(raw), optimize=True)


def flags():
    """Bendera bahasa: Merah Putih dan Union Jack, bersudut bulat dan berbingkai."""
    from PIL import ImageDraw
    (OUT / "flags").mkdir(parents=True, exist_ok=True)
    w, h = 384, 256
    indo = Image.new("RGBA", (w, h), (255, 255, 255, 255))
    ImageDraw.Draw(indo).rectangle((0, 0, w, h // 2 - 1), fill=(206, 17, 38, 255))
    uk = Image.new("RGBA", (w, h), (1, 33, 105, 255))
    d = ImageDraw.Draw(uk)
    for a, b in (((0, 0), (w, h)), ((w, 0), (0, h))):
        d.line((a, b), fill=(255, 255, 255, 255), width=52)
        d.line((a, b), fill=(200, 16, 46, 255), width=22)
    d.rectangle((w // 2 - 42, 0, w // 2 + 42, h), fill=(255, 255, 255, 255))
    d.rectangle((0, h // 2 - 42, w, h // 2 + 42), fill=(255, 255, 255, 255))
    d.rectangle((w // 2 - 25, 0, w // 2 + 25, h), fill=(200, 16, 46, 255))
    d.rectangle((0, h // 2 - 25, w, h // 2 + 25), fill=(200, 16, 46, 255))
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, w - 1, h - 1), 34, fill=255)
    for name, art in (("id", indo), ("en", uk)):
        art.putalpha(mask)
        ImageDraw.Draw(art).rounded_rectangle((5, 5, w - 6, h - 6), 30, outline=(40, 22, 58, 255), width=12)
        art.resize((96, 64), Image.LANCZOS).save(OUT / "flags" / (name + ".png"), optimize=True)


flags()
