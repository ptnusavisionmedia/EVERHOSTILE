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
