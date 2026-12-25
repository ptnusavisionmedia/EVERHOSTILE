"""Motif loreng digital hijau sage (PDL TNI 2025), 128 x 128 petak, tersambung di semua tepi.
Dibuat dari gelombang acak, bukan salinan motif resmi. Jalankan dari akar proyek: python tools/make_camo.py
"""
import numpy as np
from PIL import Image

N = 128


def field(kx, ky, seed):
    q = np.random.default_rng(seed)
    out = np.zeros((N, N))
    yy, xx = np.mgrid[0:N, 0:N] / N
    for octave, amp in ((1, 1.0), (2, 0.62), (4, 0.38)):
        for _ in range(26):
            fx, fy = q.integers(-kx * octave, kx * octave + 1), q.integers(-ky * octave, ky * octave + 1)
            if fx or fy:
                out += amp * np.cos(2 * np.pi * (fx * xx + fy * yy) + q.random() * 6.283)
    return (out - out.mean()) / out.std()


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


img = np.tile(rgb("9c9676"), (N, N, 1))
for color, seed, level in (("757d58", 1, -0.15), ("868b68", 5, 0.75), ("47553a", 2, 0.55), ("5a4835", 3, 0.98), ("2f3828", 4, 1.35), ("b3ab8b", 6, 1.45)):
    grain = np.random.default_rng(seed + 20).normal(0, 0.30, (N, N))
    img[field(3, 7, seed) + grain > level] = rgb(color)
Image.fromarray(np.kron(img, np.ones((4, 4, 1))).astype("uint8")).save("assets/tex/camo.png")
