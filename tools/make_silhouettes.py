"""Siluet putih tiap senjata untuk HUD dan halaman Senjata, dari hasil Blender.

python tools/make_silhouettes.py <folder keluaran Blender>
"""
import array
import pathlib
import struct
import sys

from PIL import Image, ImageDraw, ImageFilter

OUT = pathlib.Path(__file__).parent.parent / "assets" / "weapons" / "icons"
WIDE, SS = 320, 4

OUT.mkdir(exist_ok=True)
for f in sorted(pathlib.Path(sys.argv[1]).glob("*.bin")):
    if f.stem.endswith("_arena"):
        continue
    raw = f.read_bytes()
    count, size = struct.unpack_from("<ii", raw)
    v = array.array("f", raw[8:8 + count * 12])
    tri = array.array("i", raw[8 + count * 48:8 + count * 48 + size * 4])
    # Dilihat dari samping, laras ke kanan.
    x, y = [-q for q in v[2::3]], [-q for q in v[1::3]]
    left, top, k = min(x), min(y), (WIDE - 8) * SS / (max(x) - min(x))
    p = [((a - left) * k + 4 * SS, (b - top) * k + 4 * SS) for a, b in zip(x, y)]
    img = Image.new("L", (WIDE * SS, int(max(q[1] for q in p)) + 4 * SS))
    pen = ImageDraw.Draw(img)
    for i in range(0, size, 3):
        pen.polygon([p[tri[i]], p[tri[i + 1]], p[tri[i + 2]]], fill=255)
    # Bagian tipis ditebalkan sedikit supaya tetap terbaca saat kecil.
    img = img.filter(ImageFilter.MaxFilter(5)).resize((WIDE, img.height // SS), Image.LANCZOS)
    out = Image.new("RGBA", img.size, (255, 255, 255, 0))
    out.putalpha(img)
    out.save(OUT / (f.stem + ".png"), optimize=True)
