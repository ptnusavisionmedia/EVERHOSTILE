"""Motif loreng digital hijau sage (PDL TNI) versi kartun: bercak besar berwarna cerah, 64 x 64 petak, tersambung di semua tepi.
Dibuat dari gelombang acak, bukan salinan motif resmi. Jalankan dari akar proyek: python tools/make_camo.py
"""
import numpy as np
from PIL import Image

N = 64


def field(kx, ky, seed):
    q = np.random.default_rng(seed)
    out = np.zeros((N, N))
    yy, xx = np.mgrid[0:N, 0:N] / N
    for octave, amp in ((1, 1.0), (2, 0.5)):
        for _ in range(26):
            fx, fy = q.integers(-kx * octave, kx * octave + 1), q.integers(-ky * octave, ky * octave + 1)
            if fx or fy:
                out += amp * np.cos(2 * np.pi * (fx * xx + fy * yy) + q.random() * 6.283)
    return (out - out.mean()) / out.std()


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


img = np.tile(rgb("c9c486"), (N, N, 1))
for color, seed, level in (("8fae5a", 1, -0.15), ("a9bd72", 5, 0.85), ("4f8a48", 2, 0.55), ("8a6240", 3, 1.05), ("2f5a3c", 4, 1.40)):
    grain = np.random.default_rng(seed + 20).normal(0, 0.10, (N, N))
    img[field(3, 5, seed) + grain > level] = rgb(color)
Image.fromarray(np.kron(img, np.ones((8, 8, 1))).astype("uint8")).save("assets/tex/camo.png")
