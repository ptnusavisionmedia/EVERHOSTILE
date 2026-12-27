"""Bunyi senjata Iblis dan Tatapan Gerhana dari rekaman CC0 (asal: docs/assets.md).

    python tools/make_demon_sounds.py <folder>

<folder> sama seperti untuk make_sounds.py (dl/ dan ex/)."""
import numpy as np

from make_sounds import SR, burst, cut, fade, high, level, load, loop, low, mix, ogg, onset, pitch, save


def punch(i, p=1.0): return pitch(onset(cut("Silencers - %d.wav" % i, 0, 0.6)), p)
def flame(i, p=1.0): return pitch(onset(load("spell_fire_%02d.ogg" % i), 0.2), p)
def gong(i, p=1.0, long=2.0): return pitch(onset(load("gong_%02d.ogg" % i))[:int(long * p * SR)], p)
def chain(i, p=1.0): return pitch(onset(load("chain_%02d.ogg" % i)), p)
def zap(i, p=1.0): return pitch(onset(load("paralyzer-discharge-%02d.wav" % i)), p)
def blade(i, p=1.0): return pitch(onset(load("seax-unsheathe-%02d.wav" % i)), p)
def part(x, a, b): return x[int(a * SR):int(b * SR)].copy()
def beast(i, p=1.0, long=0.3): return pitch(onset(load("Beast Growl %d.wav" % i), 0.2), p)[:int(long * SR)]


def guns():
    call = load("Demon Call.wav")
    growl = load("Demon Growl.wav")
    slam = onset(load("metal_slam_01.ogg"))
    boom = onset(load("cannon_fire_1.ogg"))
    # Pakta Darah: denting bilah tempaan yang menyulut lahar.
    save("demon_pistol", *[burst(0.27, (punch(a, 0.95), 0, 0.9), (blade(b, 1.7), 0.0, 0.45), (flame(f, 1.25), 0.004, 0.55), (beast(g, 1.55, 0.2), 0.0, 0.55), drive=2.7) for a, b, f, g in ((7, 1, 2, 1), (4, 2, 4, 2), (10, 1, 6, 3))])
    save("demon_pistol_tail", level(fade(high(mix((part(flame(2, 0.7), 0.2, 1.5), 0, 0.55), (gong(2, 1.6, 1.1), 0.02, 0.3)), 90), 0.9, 0.04), 0.09))
    # Gerbang Neraka: dentum meriam, bantingan besi, dan geram dari balik portal.
    save("demon_shotgun", *[burst(0.62, (boom[:int(0.5 * SR)], 0, 0.85), (slam[:int(0.5 * SR)], 0, 0.45), (part(pitch(growl, p), 0.1, 0.75), 0.01, 0.6), (flame(f, 0.8), 0.01, 0.45), drive=3.0, low_gain=1.1) for p, f in ((0.8, 3), (0.9, 5), (0.72, 7))])
    save("demon_shotgun_tail", *[level(fade(high(mix((part(flame(f, 0.6), 0.3, 1.9), 0, 0.6), (chain(c, 0.8), 0.16, 0.35), (slam, 0.3, 0.2)), 60), 1.1, 0.05), 0.11) for f, c in ((3, 1), (5, 2))])
    # Trisula Belial: cambukan petir di atas hentakan api.
    save("demon_rifle", *[burst(0.19, (punch(a, 1.15), 0, 0.9), (part(zap(z, p), 0.0, 0.2), 0.0, 0.5), (flame(f, 1.7), 0.0, 0.4), (beast(g, 1.25, 0.16), 0.0, 0.45), drive=2.9) for a, z, p, f, g in ((8, 1, 1.2, 1, 4), (3, 2, 1.35, 4, 5), (2, 1, 1.5, 6, 2))])
    save("demon_rifle_tail", level(fade(high(mix((part(zap(2, 0.7), 0.05, 0.9), 0, 0.5), (part(flame(6, 0.6), 0.2, 1.2), 0.02, 0.45)), 120), 0.8, 0.03), 0.08))
    # Gerhana Abaddon: dentum berat berdengung gong.
    save("demon_minigun", *[burst(0.17, (punch(a, 0.68), 0, 0.95), (gong(1, p, 0.3), 0, 0.4), (flame(f, 0.9)[:int(0.3 * SR)], 0, 0.45), (beast(g, 0.7, 0.18), 0.0, 0.55), drive=3.5, low_gain=1.1) for a, p, f, g in ((1, 2.6, 1, 1), (10, 2.9, 2, 3), (4, 2.3, 4, 4), (2, 3.1, 6, 5))])
    save("demon_minigun_tail", *[level(fade(high(mix((part(pitch(call, p), 0.0, 1.8), 0, 0.5), (gong(1, 0.55, 1.6), 0.0, 0.35), (part(flame(5, 0.6), 0, 1.7), 0, 0.45)), 50), 1.2, 0.03), 0.11) for p in (0.55, 0.66)])
    save("demon_minigun_spin", level(fade(high(mix((chain(1, 1.3)[:int(0.5 * SR)], 0, 0.5), (flame(7, 0.8)[:int(0.6 * SR)][::-1], 0, 0.6), (gong(2, 0.7, 0.6)[::-1], 0, 0.3)), 80), 0.14, 0.08), 0.12))
    save("demon_equip", level(fade(mix((blade(2, 0.8), 0, 0.7), (chain(3, 1.2)[:int(0.35 * SR)], 0.08, 0.35), (flame(4, 1.2)[:int(0.45 * SR)], 0.1, 0.55), (beast(2, 0.85, 0.6), 0.05, 0.75)), 0.2), 0.2))
    # Peluru kena tembok: desis bara.
    save("sizzle", *[level(fade(high(flame(i, 1.55)[:int(0.34 * SR)], 450), 0.2), 0.11) for i in (1, 4, 6)])


def eclipse():
    call = load("Demon Call.wav")
    growl = load("Demon Growl.wav")
    # Matahari hitam terbit: gong raksasa, seruan iblis, dan api yang tersedot.
    save("eclipse_rise", level(fade(high(mix((gong(1, 0.45, 2.4), 0, 0.75), (part(pitch(call, 0.62), 0, 2.0), 0.15, 0.7), (flame(3, 0.5)[:int(1.2 * SR)][::-1], 0, 0.55)), 35), 0.8, 0.05), 0.27))
    # Sinar menyapu 2,1 detik: raungan api berlapis dengan derak listrik.
    layers = [(flame(f, p)[:int(0.9 * SR)], at, 0.6) for f, p, at in ((3, 0.55, 0.0), (5, 0.6, 0.35), (7, 0.55, 0.7), (2, 0.6, 1.05), (6, 0.55, 1.4))]
    layers += [(part(zap(1 + i % 2, 0.6), 0, 0.6), 0.05 + i * 0.4, 0.35) for i in range(5)]
    layers += [(gong(2, 0.5, 2.2), 0.0, 0.25)]
    save("eclipse_beam", level(fade(high(mix(*layers), 45)[:int(2.3 * SR)], 0.35, 0.08), 0.2))
    save("eclipse_scorch", *[level(fade(high(flame(i, p)[:int(0.35 * SR)], 250), 0.2), 0.14) for i, p in ((1, 1.1), (4, 1.0), (6, 1.2))])
    # Matahari jatuh: ledakan, meriam, gong, dan auman penutup.
    nova = mix((onset(load("explosion.ogg")), 0, 0.9), (onset(load("cannon_fire_1.ogg")), 0, 0.8), (gong(1, 0.55, 2.2), 0.02, 0.5), (part(pitch(growl, 0.6), 0.05, 1.7), 0.08, 0.55), (flame(5, 0.6), 0.03, 0.45))
    save("eclipse_nova", level(fade(high(nova[:int(2.6 * SR)], 30) + 0, 1.3), 0.32, 2.2))


def hell():
    """Suasana Neraka: lahar menggelegak, angin gua, dan suara jauh milik penghuninya."""
    call = load("Demon Call.wav")
    # Bunyi jauh: seruan iblis, gemuruh lahar, dan rantai diseret (pengganti gagak dan lolongan).
    save("hell_call", *[level(fade(low(high(pitch(call, p)[:int(2.4 * SR)], 90), 2400), 0.9, 0.08), 0.12) for p in (0.62, 0.8)])
    save("hell_rumble", *[level(fade(low(high(mix((pitch(onset(load("explosion.ogg")), p)[:int(2.4 * SR)], 0, 0.8), (flame(f, 0.45)[:int(2.0 * SR)], 0.1, 0.6)), 30), 700), 1.4, 0.15), 0.12) for p, f in ((0.45, 3), (0.55, 7))])
    save("hell_chain", *[level(fade(low(high(mix((chain(c, 0.62), 0, 0.8), (chain(3, 0.7), 0.35, 0.6)), 120), 3200), 0.4), 0.09) for c in (1, 2)])
    # Lapisan latar yang diputar terus: gelembung lahar rendah, desis api, dan gua gelap.
    n = int(48 * SR)
    def stereo(x, shift):
        x = np.tile(x, n // len(x) + 2)
        a = x[:n].copy()
        b = x[int(shift * SR):int(shift * SR) + n].copy()
        return np.stack([a, b], 1)
    def rms(x, target): return np.tanh(x * target / np.sqrt((x ** 2).mean()))
    boil = load("loop_bubbles_02.ogg")
    boil = low(high(pitch(boil, 0.42), 35), 900)
    seam = int(0.5 * SR)
    t = np.linspace(0, np.pi / 2, seam)
    def looped(x):
        y = x[:-seam].copy()
        y[:seam] = x[:seam] * np.sin(t) + x[-seam:] * np.cos(t)
        return y
    hiss = looped(low(high(pitch(load("spell_fire_03.ogg"), 0.5), 200), 1800))
    deep = load("dark_cavern_ambient_002.ogg", 2)
    deep = np.stack([low(high(pitch(deep[:, c], 0.8), 40), 1200) for c in (0, 1)], 1)[:n]
    bed = rms(stereo(looped(boil), 1.7), 0.055) + rms(stereo(hiss, 0.9), 0.012)
    bed[:len(deep)] += rms(deep, 0.040)
    ogg("hell.ogg", loop(bed, 3.0), 1)


if __name__ == "__main__":
    guns()
    eclipse()
    hell()
    print("SELESAI")
