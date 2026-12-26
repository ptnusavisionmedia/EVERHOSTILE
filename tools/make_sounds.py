"""Mengolah rekaman CC0 menjadi suara game di assets/sfx dan assets/music.

Sumber dan izin tiap paket ada di docs/assets.md. Unduh paketnya ke satu folder
(arsip diekstrak ke ex/<nama>), lalu:
    python tools/make_sounds.py <folder>
Butuh numpy, scipy, dan ffmpeg. Hasilnya sudah ikut di repo; alat ini hanya
diperlukan bila suara ingin diubah.
"""
import glob, os, subprocess, sys, wave
import numpy as np
from scipy.signal import butter, sosfilt, sosfiltfilt

SR = 44100
SRC = sys.argv[1] if len(sys.argv) > 1 else "."
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets")
_cache = {}


def load(name, channels=1):
    key = (name, channels)
    if key not in _cache:
        hits = glob.glob(os.path.join(SRC, "dl", name)) + glob.glob(os.path.join(SRC, "ex", "**", name), recursive=True)
        hits = [h for h in hits if not os.path.basename(h).startswith("._")]
        if not hits:
            raise SystemExit("Tidak ditemukan: " + name)
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", hits[0], "-ac", str(channels), "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
        x = np.frombuffer(raw, np.float32).astype(np.float64)
        _cache[key] = x.reshape(-1, channels) if channels > 1 else x
    return _cache[key]


def cut(name, start=0.0, length=None):
    x = load(name)
    a = max(0, int(start * SR))
    return x[a:a + int(length * SR) if length else None].copy()


def onset(x, level=0.08):
    """Buang bagian kosong di depan; sisakan 2 ms."""
    i = int(np.argmax(np.abs(x) > np.abs(x).max() * level))
    return x[max(0, i - int(0.002 * SR)):]


def fade(x, out=0.05, into=0.001):
    x = x.copy()
    a, b = min(len(x), int(into * SR)), min(len(x), int(out * SR))
    if a:
        x[:a] *= np.linspace(0, 1, a)
    if b:
        x[-b:] *= np.cos(np.linspace(0, np.pi / 2, b)) ** 2
    return x


def pitch(x, factor):
    """factor < 1 = lebih rendah dan lebih panjang."""
    n = int(len(x) / factor)
    return np.interp(np.arange(n) * factor, np.arange(len(x)), x)


def high(x, hz): return sosfilt(butter(2, hz, "high", fs=SR, output="sos"), x)
def low(x, hz): return sosfilt(butter(2, hz, "low", fs=SR, output="sos"), x)


def bass(x, hz, gain):
    return x + sosfiltfilt(butter(1, hz, "low", fs=SR, output="sos"), x) * gain


def level(x, target, drive=1.0):
    """Samakan keras terkuat per 50 ms, lalu batasi puncak dengan halus."""
    x = x / max(1e-9, np.abs(x).max())
    if drive > 1.0:
        x = np.tanh(x * drive) / np.tanh(drive)
    w = min(len(x), int(0.05 * SR))
    rms = np.sqrt(np.convolve(x ** 2, np.ones(w) / w, "valid").max())
    x = x * target / max(1e-9, rms)
    over = np.abs(x) > 0.7
    x[over] = np.sign(x[over]) * (0.7 + 0.25 * np.tanh((np.abs(x[over]) - 0.7) / 0.25))
    return x


def mix(*parts):
    """(suara, detik mulai, kuat) ..."""
    out = np.zeros(max(int(at * SR) + len(x) for x, at, _ in parts))
    for x, at, gain in parts:
        i = int(at * SR)
        out[i:i + len(x)] += x / max(1e-9, np.abs(x).max()) * gain
    return out


def save(key, *variants):
    for i, x in enumerate(variants):
        data = (np.clip(x, -1, 1) * 32000).astype("<i2")
        with wave.open(os.path.join(OUT, "sfx", "%s_%d.wav" % (key, i)), "wb") as f:
            f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes(data.tobytes())


def burst(length, *parts, drive=2.4, low_gain=0.6, target=0.34):
    """Satu tembakan: hentakan tekanan + bunyi khas unsurnya. Semua bagian mulai serentak."""
    x = mix(*[(fade(x[:int(length * SR)], length * 0.5), at, gain) for x, at, gain in parts])
    return level(fade(bass(high(x[:int(length * SR)], 38), 170, low_gain), length * 0.5), target, drive)


def guns():
    def punch(i, p=1.0): return pitch(onset(cut("Silencers - %d.wav" % i, 0, 0.6)), p)
    def splash(i, p=1.0): return pitch(onset(load("splash_%02d.ogg" % i), 0.15), p)
    def ezwa(i, p=1.0): return pitch(onset(load("water_splash-%02d.flac" % i), 0.15), p)
    def blast(i, p=1.0): return pitch(onset(cut("WaterSurfaceExplosion%02d.wav" % i, 0, 2.6), 0.15), p)
    def tone(i, p=1.0): return pitch(onset(load("water-drop-%02d.wav" % i), 0.15), p)
    wave = [load("wave_0%d_cc0-18363__jasinski__alkaibeach.flac" % i) for i in (2, 3)]
    foam = load("wave_03_cc0-11505__transitking__wavesound.flac")
    # Duri Karang: semprotan bertekanan yang pendek, dengan tetes jernih.
    save("pistol", *[burst(0.26, (punch(a), 0, 0.9), (splash(b, 1.1), 0.004, 0.55), (tone(c, 1.25), 0.012, 0.4)) for a, b, c in ((4, 9, 1), (7, 10, 2), (4, 14, 2))])
    save("pistol_tail", level(fade(high(mix((foam[:int(0.9 * SR)], 0, 0.6), (load("bubbles-single2.wav"), 0.08, 0.5)), 90), 0.6, 0.03), 0.07))
    # Kerang Badai: ledakan air besar dari corong, disusul ombak pecah.
    boom = onset(load("cannon_fire_1.ogg"))
    save("shotgun", *[burst(0.55, (boom[:int(0.5 * SR)], 0, 0.75), (blast(b), 0, 0.9), (splash(s), 0.015, 0.4), drive=3.0, low_gain=0.9) for b, s in ((3, 5), (6, 2), (8, 8))])
    save("shotgun_tail", *[level(fade(high(w[int(0.35 * SR):int(2.1 * SR)], 70), 1.2, 0.08), 0.12) for w in wave])
    # Tombak Leviathan: sentakan logam yang rapat, seperti tombak dilepas di dalam air.
    ping = [high(onset(load("sword-clash-0%d.wav" % i)), 2200) for i in (1, 5)]
    save("rifle", *[burst(0.19, (punch(a, 1.12), 0, 0.95), (ezwa(e), 0.002, 0.42), (p[:int(0.12 * SR)], 0.001, 0.16), drive=2.8) for a, e, p in ((8, 5, ping[0]), (3, 4, ping[1]), (7, 5, ping[1]))])
    save("rifle_tail", level(fade(high(mix((blast(1)[int(0.25 * SR):int(1.7 * SR)], 0, 0.5), (foam[:int(1.3 * SR)], 0.05, 0.5)), 80), 1.0, 0.04), 0.09))
    # Pusaran Kraken: denyut rendah dan basah yang menyatu saat ditembakkan terus.
    save("minigun", *[burst(0.165, (punch(a, 0.86), 0, 0.95), (splash(b, 0.8), 0, 0.7), (tone(1, 0.7), 0.01, 0.4), drive=3.2, low_gain=0.7) for a, b in ((1, 10), (10, 14), (4, 9), (2, 14))])
    churn = load("loop_bubbles_02.ogg")
    save("minigun_tail", *[level(fade(high(mix((pitch(churn[int(t * SR):int((t + 1.5) * SR)], 0.8), 0, 0.6), (blast(4)[int(0.3 * SR):int(1.9 * SR)], 0, 0.6)), 50), 1.2, 0.03), 0.12) for t in (0.5, 3.0)])
    # Tetes air jatuh setelah tembakan (menggantikan selongsong).
    save("shell", *[level(fade(high(tone(i, p), 300), 0.1), 0.08) for i, p in ((1, 1.2), (2, 1.0), (3, 1.35))])
    save("equip", level(fade(mix((onset(load("seax-unsheathe-01.wav")), 0, 0.7), (onset(load("bubble_02.ogg")), 0.12, 0.6)), 0.12), 0.2))
    save("splash", *[level(fade(high(x[:int(0.32 * SR)], 180), 0.2), 0.13) for x in (splash(14), splash(15), ezwa(2), splash(3))])


def classic():
    """Senjata klasik: rekaman senjata api sungguhan."""
    def gun(name, at, body, drive, low_gain):
        x = onset(cut(name, at - 0.03, body + 0.05))[:int(body * SR)]
        return level(fade(bass(high(x, 35), 160, low_gain), body * 0.55), 0.34, drive)

    def tail(name, at, skip, length, target):
        return level(fade(high(cut(name, at + skip, length), 60), length * 0.8, 0.03), target)
    save("classic_pistol", *[gun("A_42P.wav", t, 0.3, 3.0, 0.9) for t in (0.94, 5.0)])
    save("classic_pistol_tail", tail("A_42P.wav", 0.94, 0.14, 1.5, 0.1))
    save("classic_shotgun", *[gun("N_26P.wav", t, 0.5, 3.5, 1.2) for t in (0.78, 4.57, 7.94)])
    rack = level(onset(cut("Rack.mp3", 0.6, 0.45)), 0.16)
    save("classic_shotgun_tail", *[mix((tail("N_26P.wav", t, 0.2, 1.8, 0.13), 0, 0.5), (rack, 0.22, 0.42)) for t in (0.78, 4.57)])
    save("classic_rifle", *[gun("D_32P.wav", t, 0.2, 3.0, 0.8) for t in (0.70, 5.64)])
    save("classic_rifle_tail", tail("D_32P.wav", 0.70, 0.1, 1.7, 0.12))
    save("classic_minigun", *[gun("C_28P.wav", t, 0.17, 4.0, 1.6) for t in (0.61, 3.25, 6.02, 9.15)])
    save("classic_minigun_tail", *[tail("C_28P.wav", t, 0.1, 2.0, 0.15) for t in (0.61, 6.02)])
    save("classic_shell", *[level(fade(high(pitch(onset(load(n)), p), 1500), 0.08), 0.1) for n, p in (("sfx100v2_metal_hit_02.ogg", 1.15), ("metal_hit_02.ogg", 1.2), ("sfx100v2_metal_hit_02.ogg", 1.4))])


def undead():
    """Senjata undead: api kubur, rahang tulang, gagak, dan raungan raja."""
    def punch(i, p=1.0): return pitch(onset(cut("Silencers - %d.wav" % i, 0, 0.6)), p)
    def flame(i, p=1.0): return pitch(onset(load("spell_fire_%02d.ogg" % i), 0.2), p)
    def snap(i, p=1.0): return pitch(onset(cut("Deep Break %d.wav" % i, 0.03, 0.5)), p)
    def spell(i, p=1.0): return pitch(onset(load("spell_%02d.ogg" % i)), p)
    def caw(at, p=1.0): return high(pitch(cut("crows.ogg", at, 0.5), p), 500)
    shout = load("Spirit Shout.wav")
    boom = onset(load("cannon_fire_1.ogg"))
    # Jari Lich: jentikan tulang yang menyulut api kubur.
    save("undead_pistol", *[burst(0.26, (punch(a, 1.1), 0, 0.85), (snap(b, 1.35), 0, 0.75), (flame(f, 1.4), 0.004, 0.6), drive=2.6) for a, b, f in ((4, 1, 3), (7, 4, 5), (4, 9, 7))])
    save("undead_pistol_tail", level(fade(high(mix((flame(4, 0.75)[int(0.25 * SR):int(1.5 * SR)], 0, 0.6), (pitch(shout, 0.55)[int(0.2 * SR):int(1.3 * SR)], 0.05, 0.4)), 90), 1.0, 0.05), 0.09))
    # Rahang Kubur: ledakan, gigitan tulang, dan auman pendek dari dalam tenggorokan.
    save("undead_shotgun", *[burst(0.6, (boom[:int(0.5 * SR)], 0, 0.8), (snap(b, 0.7), 0, 0.9), (pitch(cut("troll-roars.ogg", t, 0.8), 0.72), 0.0, 0.6), (flame(6, 0.8), 0.01, 0.4), drive=3.0, low_gain=1.0) for b, t in ((2, 1.85), (7, 5.35), (3, 9.37))])
    save("undead_shotgun_tail", *[level(fade(high(mix((flame(i, 0.65)[int(0.35 * SR):int(2.0 * SR)], 0, 0.6), (snap(b, 0.9), 0.16, 0.35), (snap(b, 1.2), 0.30, 0.25)), 60), 1.1, 0.05), 0.11) for i, b in ((3, 8), (4, 5))])
    # Gagak Penuai: letusan rapat dengan kepak dan kaok yang terpotong.
    save("undead_rifle", *[burst(0.19, (punch(a, 1.05), 0, 0.95), (snap(b, 1.6), 0, 0.4), (caw(c, 1.5)[:int(0.2 * SR)], 0.0, 0.28), (high(load("swish-%d.wav" % w), 300)[:int(0.2 * SR)], 0, 0.25), drive=2.7) for a, b, c, w in ((8, 1, 0.55, 3), (3, 4, 3.4, 4), (7, 9, 6.5, 9))])
    save("undead_rifle_tail", level(fade(high(mix((caw(3.3, 0.8), 0.02, 0.35), (pitch(load("swish-3.wav"), 0.5), 0, 0.5), (spell(2, 0.6), 0, 0.35)), 150), 0.9, 0.03), 0.08))
    # Raja Kubur: dentum berat dari dalam makam, dengan geram yang diseret.
    save("undead_minigun", *[burst(0.17, (punch(a, 0.72), 0, 0.95), (snap(b, 0.8), 0, 0.5), (spell(sp, 0.65)[:int(0.3 * SR)], 0, 0.45), drive=3.4, low_gain=1.0) for a, b, sp in ((1, 2, 1), (10, 7, 2), (4, 3, 2), (2, 5, 1))])
    save("undead_minigun_tail", *[level(fade(high(mix((pitch(shout, p)[:int(1.8 * SR)], 0, 0.55), (flame(5, 0.6)[:int(1.7 * SR)], 0, 0.5)), 50), 1.2, 0.03), 0.11) for p in (0.5, 0.6)])
    save("undead_minigun_spin", level(fade(high(mix((pitch(cut("troll-idle.ogg", 6.92, 0.6), 1.0), 0, 0.6), (pitch(shout, 0.8)[int(0.1 * SR):][:int(0.45 * SR)][::-1], 0, 0.6)), 80), 0.14, 0.05), 0.12))
    # Pecahan tulang jatuh setelah tembakan (menggantikan selongsong).
    save("undead_shell", *[level(fade(high(snap(i, p)[:int(0.2 * SR)], 900), 0.1), 0.08) for i, p in ((1, 2.0), (4, 2.3), (9, 1.8))])
    save("undead_equip", level(fade(mix((snap(5, 1.2), 0, 0.6), (snap(8, 1.4), 0.12, 0.5), (spell(2, 0.9), 0.06, 0.5)), 0.2), 0.2))
    # Peluru kena tembok: bara, tulang remuk, gagak, dan bisikan arwah.
    save("ember", *[level(fade(high(flame(i, 1.35)[:int(0.4 * SR)], 300), 0.22), 0.12) for i in (3, 5, 7)])
    save("crunch", *[level(fade(high(mix((snap(i, 1.1)[:int(0.3 * SR)], 0, 0.9), (snap(j, 1.6)[:int(0.2 * SR)], 0.05, 0.4)), 200), 0.15), 0.13) for i, j in ((2, 1), (7, 4), (3, 9))])
    save("caw", *[level(fade(high(mix((caw(t, p)[:int(0.28 * SR)], 0, 0.6), (load("swish-%d.wav" % w)[:int(0.25 * SR)], 0, 0.5)), 350), 0.15), 0.11) for t, p, w in ((0.55, 1.5, 3), (3.4, 1.7, 4), (6.5, 1.4, 9))])
    save("haunt", *[level(fade(high(spell(i, 0.8)[:int(0.3 * SR)], 250), 0.18), 0.11) for i in (1, 2)])
    # Token undead: koin tulang yang terpental lalu tertangkap.
    ring = cut("glocke.ogg", 0.99, 2.0)
    save("token_drop", *[level(fade(mix((onset(load("item_coins_0%d.ogg" % i))[:int(0.3 * SR)], 0, 0.6), (snap(b, 1.7)[:int(0.15 * SR)], 0, 0.6)), 0.12), 0.12) for i, b in ((1, 1), (2, 4))])
    save("token", *[level(fade(mix((onset(load("item_coins_0%d.ogg" % i))[:int(0.35 * SR)], 0, 0.5), (pitch(ring, p)[:int(0.7 * SR)], 0, 0.4), (high(pitch(shout, 1.6)[int(0.2 * SR):][:int(0.4 * SR)], 500), 0.02, 0.3)), 0.4), 0.14) for i, p in ((1, 1.9), (2, 2.13), (3, 2.4))])


def bodies():
    def wet(n, at, length):
        return onset(cut("impactsplat0%d.mp3.flac" % n, at, length))
    save("hit", *[level(fade(wet(n, t, 0.16), 0.09), 0.2) for n, t in ((3, 0.09), (4, 0.17), (7, 0.05), (2, 0.15))])
    save("head", *[level(fade(mix((onset(cut("Deep Break %d.wav" % b, 0.04, 0.16)), 0, 0.8), (wet(n, t, 0.2), 0.01, 0.7)), 0.1), 0.26) for b, n, t in ((1, 3, 0.09), (4, 7, 0.05), (9, 4, 0.17))])
    save("kill", *[level(fade(mix((wet(n, t, 0.45), 0, 0.9), (onset(cut("Deep Break %d.wav" % b, 0.05, 0.35)), 0.03, 0.6)), 0.25), 0.26) for n, t, b in ((3, 0.09, 2), (5, 0.1, 7), (2, 0.15, 3))])
    save("hurt", *[level(fade(onset(cut("slightscream-%02d.flac" % i)), 0.08), 0.24) for i in (1, 3, 6, 8, 11, 14)])
    thud = level(low(onset(load("stomp_01.ogg")), 900), 0.25)
    save("down", *[level(fade(mix((cut("pain.wav", t, d), 0, 0.9), (thud, d * 0.7, 0.8)), 0.2), 0.26) for t, d in ((0.48, 1.3), (14.43, 1.6), (35.95, 1.25))])
    save("revive", level(fade(mix((onset(load("cloth2.ogg")), 0, 0.5), (onset(load("clothBelt.ogg")), 0.18, 0.5), (load("breath.ogg"), 0.35, 0.8)), 0.1), 0.2))
    save("heart", level(fade(cut("heart.wav", 0.27, 0.75), 0.1, 0.01) + 0, 0.3, 3.0))
    save("step_grass", *[level(fade(low(load("Fantozzi-Sand%s.flac" % s), 5500), 0.06), 0.12) for s in ("L1", "R1", "L2", "R2", "L3", "R3")])
    save("step_stone", *[level(fade(low(load("Fantozzi-Stone%s.flac" % s), 6500), 0.06), 0.12) for s in ("L1", "R1", "L2", "R2", "L3", "R3")])


def zombies():
    def seg(name, at, length, p=1.0, hz=60):
        return level(fade(high(pitch(cut(name, at, length), p), hz), 0.15, 0.015), 0.24)
    # Zombie warga: erangan manusia yang diperlambat, diselingi geraman serak.
    save("growl_walker", *[seg("human_%02d.ogg" % i, 0, None, 0.56) for i in (6, 7, 3)], *[seg("monster-%d.wav" % i, 0, None, 0.9) for i in (1, 7)], seg("troll-roars.ogg", 3.6, 0.85, 1.12))
    save("attack_walker", *[seg("monster-snarl-attack.ogg", t, d, 0.95) for t, d in ((0.07, 0.8), (6.74, 0.85), (10.56, 0.9))])
    save("die_walker", *[seg("troll-roars.ogg", t, d, p) for t, d, p in ((1.85, 1.0, 1.05), (5.35, 0.9, 1.1), (9.37, 0.75, 0.95))], seg("human_08.ogg", 0, None, 0.6))
    # Pelari: suara lebih tinggi dan panik.
    save("growl_runner", *[seg("human_%02d.ogg" % i, 0, None, 0.8) for i in (2, 5)], seg("monster-snarl-5.ogg", 2.0, 1.2), seg("monster-snarl-5.ogg", 13.07, 1.2))
    save("attack_runner", *[seg("human_%02d.ogg" % i, 0, None, 0.88) for i in (1, 4)], seg("monster-snarl-attack.ogg", 5.18, 0.75, 1.1))
    save("die_runner", *[seg("human_%02d.ogg" % i, 0, None, 0.7) for i in (4, 8)], seg("monster-snarl-attack.ogg", 14.25, 0.75, 1.25))
    # Ksatria zombie: berat dan rendah.
    save("growl_armored", seg("Beast Growl 2.wav", 0.1, 1.7, 0.95, 45), seg("troll-idle.ogg", 6.92, 1.5, 0.9, 45), seg("troll-idle.ogg", 16.82, 1.8, 0.9, 45))
    clank = onset(load("metal_08.ogg"))
    save("attack_armored", *[level(fade(mix((cut("troll-roars.ogg", t, d), 0, 0.9), (clank, 0.25, 0.35)), 0.15), 0.26) for t, d in ((0.03, 0.95), (7.06, 1.3))])
    save("die_armored", *[level(fade(mix((pitch(cut("troll-roars.ogg", t, d), 0.78), 0, 0.9), (onset(load("metal_falling_01.ogg")), 0.45, 0.3)), 0.3), 0.26) for t, d in ((1.85, 1.05), (7.06, 1.6))])
    # Raja Zombie: raungan panjang dan dalam.
    save("growl_crusher", seg("troll-idle.ogg", 0.14, 2.6, 0.7, 35), seg("troll-idle.ogg", 8.75, 2.8, 0.7, 35))
    roar = pitch(cut("roar.wav", 0.1, 4.6), 1.15)
    save("boss", level(fade(bass(high(roar, 35), 300, 0.4) + 0.5 * np.pad(pitch(cut("troll-roars.ogg", 7.06, 1.6), 0.6), (int(0.15 * SR), len(roar)))[:len(roar)], 1.2, 0.03), 0.34, 2.0))
    save("warn", level(fade(high(pitch(cut("troll-roars.ogg", 7.06, 1.61), 0.72), 40), 0.4, 0.02), 0.3, 1.6))
    save("die_crusher", level(fade(high(pitch(cut("roar.wav", 0.4, 3.2), 0.95), 35), 1.4, 0.02), 0.34, 2.0))
    # Raungan jauh untuk skip wave dan gerbang baru.
    save("siren", level(fade(high(cut("Demon Call.wav", 0.0, 4.5), 50), 2.2, 0.3), 0.24))
    boom = cut("boom.wav", 0, 1.6)
    save("slam", level(fade(mix((boom, 0, 0.9), (onset(load("slam_02.ogg")), 0, 0.9), (onset(load("explosion.ogg")), 0.01, 0.5), (onset(load("stones_03.ogg")), 0.12, 0.45)), 0.7), 0.36, 1.8))


def world():
    hinge = level(high(load("iron_door.ogg"), 80), 0.2)
    save("gate", level(fade(mix((hinge, 0, 0.6), (onset(load("metal_slam_01.ogg")), 0.28, 0.7)), 0.25), 0.24), level(fade(mix((pitch(hinge, 0.85), 0, 0.6), (onset(load("metal_09.ogg")), 0.35, 0.7)), 0.25), 0.24))
    bell = cut("glocke.ogg", 0.99, 9.0)
    toll = level(fade(pitch(bell, 0.42)[:int(5.5 * SR)], 3.5), 0.2)
    save("wave", level(mix((toll, 0, 0.9), (toll[:int(4.2 * SR)] * np.linspace(1, 0, int(4.2 * SR)), 1.3, 0.75)), 0.24))
    save("clear", level(fade(pitch(bell, 0.63)[:int(4.0 * SR)], 3.0), 0.2))
    save("crow", *[level(fade(low(cut("crows.ogg", t, d), 5000), 0.3, 0.05), 0.12) for t, d in ((0.5, 1.6), (3.3, 1.9), (6.4, 2.2))])
    save("creak", level(fade(cut("tree.ogg", 0.1, 1.8), 0.3, 0.05), 0.12), level(fade(cut("tree.ogg", 2.2, 1.3), 0.3, 0.05), 0.12))
    save("howl", level(fade(low(cut("Demon Call One Voice.wav", 0.2, 4.0), 1400), 2.0, 0.5), 0.12))


def interface():
    save("tick", level(fade(onset(load("switch_01.ogg"))[:int(0.12 * SR)], 0.05), 0.16))
    save("cash", *[level(fade(onset(load("item_coins_0%d.ogg" % i))[:int(0.4 * SR)], 0.12), 0.13) for i in (1, 2, 3)])
    save("buy", level(fade(mix((onset(load("handleCoins2.ogg")), 0, 0.6), (onset(load("bubble_01.ogg")), 0.28, 0.6)), 0.1), 0.2))
    save("deny", level(fade(onset(load("lock_02.ogg"))[:int(0.3 * SR)], 0.1), 0.16))


def skills():
    """Skill senjata tahap 4 dan pemanasan laras."""
    boom = cut("boom.wav", 0, 2.2)
    metal = lambda n, p=1.0: pitch(onset(load(n)), p)
    stones = [metal("stones_01.ogg"), metal("sfx100v2_stones_02.ogg", 0.9), metal("stones_03.ogg")]
    # Hujan Roket: peluncur mengunci, roket mendesis pergi, ledakan dengan batu berjatuhan.
    save("pod", level(fade(mix((metal("metal_close_01.ogg"), 0, 0.8), (metal("handcuffs-metal-lock-01.wav"), 0.14, 0.45), (metal("switch_02.ogg", 0.8), 0.3, 0.5)), 0.1), 0.24))
    def rocket(shot, i, p):
        hiss = pitch(onset(load("sfx100v2_air_0%d.ogg" % i)), p)[:int(0.9 * SR)]
        flame = pitch(onset(load("spell_fire_03.ogg"), 0.2), 0.75)[:int(0.8 * SR)]
        return level(fade(high(mix((onset(cut("Silencers - %d.wav" % shot, 0, 0.5)), 0, 0.9), (low(hiss, 6500), 0.01, 0.75), (flame, 0.02, 0.6)), 60), 0.6), 0.28, 2.0)
    save("rocket", rocket(1, 2, 0.8), rocket(4, 1, 0.9), rocket(10, 2, 0.7))
    def blast(gun, at, stone, p):
        body = pitch(onset(cut(gun, at - 0.03, 1.5)), p)
        return level(fade(bass(high(mix((boom, 0, 0.9), (body, 0, 0.9), (metal("ExplosionMetal.wav", 0.8), 0.0, 0.4), (stone, 0.22, 0.28)), 32), 140, 0.8), 1.1), 0.36, 2.6)
    save("rocket_boom", blast("N_26P.wav", 0.78, stones[0], 0.7), blast("N_26P.wav", 4.57, stones[1], 0.62), blast("C_28P.wav", 6.02, stones[2], 0.6))
    # Amukan Kraken: air pecah, pusaran bergemuruh, hantaman tentakel basah.
    def surf(i, p): return pitch(onset(cut("WaterSurfaceExplosion%02d.wav" % i, 0, 2.6), 0.15), p)
    moan = high(pitch(cut("troll-idle.ogg", 8.75, 2.0), 0.5), 35)
    save("kraken_rise", level(fade(bass(mix((surf(3, 0.75), 0, 0.95), (moan[:int(2.4 * SR)], 0.1, 0.6), (pitch(load("swim.wav"), 0.8), 0.15, 0.5)), 160, 0.6), 1.0), 0.32, 2.0))
    rush = load("loop_water_02.ogg")
    churn = mix((low(pitch(rush[:int(2.6 * SR)], 0.8), 4500), 0, 0.8), (pitch(load("loop_bubbles_02.ogg")[:int(2.4 * SR)], 0.6), 0, 0.6), (low(load("sfx100v2_loop_water_01.ogg")[:int(3.1 * SR)], 900), 0, 0.7))[:int(3.1 * SR)]
    swell = 0.55 + 0.45 * np.sin(np.arange(len(churn)) / SR * 2 * np.pi * 1.3 - 1.5)
    save("kraken_churn", level(fade(bass(high(churn * swell, 40), 200, 0.7), 0.35, 0.35), 0.2))
    slap = pitch(onset(load("slam_02.ogg")), 0.75)
    save("kraken_slam", *[level(fade(bass(mix((boom, 0, 0.8), (slap, 0, 0.8), (surf(i, 0.85), 0.01, 0.95), (pitch(onset(load("slime_08.ogg")), 0.7), 0.0, 0.5)), 150, 0.8), 1.0), 0.36, 2.4) for i in (6, 8)])
    # Kebangkitan Raja Kubur: tanah merekah, tangan menembus, raungan raja, dan tebasan sabit.
    shout = load("Spirit Shout.wav")
    crack = lambda i, p: pitch(onset(cut("Deep Break %d.wav" % i, 0.03, 0.6)), p)
    save("grave_open", level(fade(bass(mix((boom, 0, 0.8), (stones[0], 0.02, 0.7), (pitch(stones[2], 0.7), 0.25, 0.7), (crack(2, 0.5), 0.05, 0.6), (pitch(shout, 0.45), 0.1, 0.5)), 150, 0.8), 1.0), 0.32, 2.0))
    save("grave_hand", *[level(fade(bass(mix((metal(n, 1.1)[:int(0.6 * SR)], 0, 0.7), (crack(i, 0.85), 0.02, 0.8), (crack(j, 1.3), 0.12, 0.45)), 150, 0.4), 0.3), 0.22) for n, i, j in (("stones_01.ogg", 1, 4), ("stones_03.ogg", 7, 9), ("sfx100v2_stones_02.ogg", 3, 5))])
    roar = pitch(cut("roar.wav", 0.1, 2.6), 0.85)
    save("grave_king", level(fade(bass(high(mix((roar, 0, 0.9), (pitch(cut("troll-roars.ogg", 7.06, 1.6), 0.55), 0.05, 0.6), (pitch(cut("glocke.ogg", 0.99, 3.0), 0.38)[:int(2.6 * SR)], 0, 0.45)), 35), 200, 0.6), 1.2, 0.03), 0.34, 2.0))
    save("grave_reap", *[level(fade(bass(mix((pitch(load("swish-%d.wav" % w), 0.45), 0, 0.9), (high(metal("sword-clash-0%d.wav" % c, 0.6), 700), 0.12, 0.45), (boom[:int(1.0 * SR)], 0.12, 0.7), (crack(i, 0.7), 0.13, 0.7)), 150, 0.6), 0.7), 0.34, 2.2) for w, c, i in ((3, 1, 2), (9, 5, 7))])
    save("soul_catch", *[level(fade(high(pitch(shout, p)[int(0.2 * SR):][:int(0.35 * SR)], 500), 0.25, 0.08), 0.1) for p in (1.5, 1.75)])
    # Laras mulai berputar saat pelatuk ditekan.
    motor = load("sfx100v2_loop_machine_01.ogg")[:int(1.2 * SR)]
    ramp = np.cumsum(np.linspace(0.7, 2.1, int(0.42 * SR)))
    spin = np.interp(ramp, np.arange(len(motor)), motor)
    save("classic_minigun_spin", level(fade(mix((high(spin, 180), 0, 0.8), (metal("metal_hit_04.ogg", 1.3)[:int(0.1 * SR)], 0, 0.4)), 0.2, 0.02), 0.13))
    save("minigun_spin", level(fade(mix((pitch(load("bubble_02.ogg"), 0.6), 0, 0.6), (pitch(load("swim.wav")[int(1.1 * SR):], 1.2)[:int(0.45 * SR)], 0, 0.6)), 0.2, 0.03), 0.13))


def details():
    """Bunyi kecil yang melengkapi: mengganti senjata, benturan peluru, langkah Raja Zombie, menu."""
    g = lambda n, p=1.0, lev=0.08: pitch(onset(load(n), lev), p)
    save("classic_equip", level(fade(mix((g("clothBelt2.ogg"), 0, 0.4), (cut("Rack.mp3", 0.6, 0.45), 0.08, 0.8)), 0.1), 0.2))
    # Timah mengenai batu: pecahan kering, kadang berdenting.
    save("ricochet", *[level(fade(high(mix((g(s, p), 0, 0.8), (high(g(m, 1.5), 2500)[:int(0.18 * SR)], 0.0, w)), 350), 0.12), 0.13) for s, p, m, w in (("sfx100v2_stones_01.ogg", 1.1, "metal_hit_04.ogg", 0.3), ("sfx100v2_stones_03.ogg", 1.2, "metal_hit_02.ogg", 0.12), ("stones_04.ogg", 1.0, "metal_hit_04.ogg", 0.4), ("sfx100v2_stones_02.ogg", 1.3, "metal_hit_02.ogg", 0.15))])
    # Tubuh zombie larut setelah roboh.
    save("burn", *[level(fade(low(high(g("spell_fire_0%d.ogg" % i, 0.8, 0.2)[:int(1.3 * SR)], 200), 5000), 0.8, 0.12), 0.13) for i in (4, 6)])
    boom = cut("boom.wav", 0, 0.7)
    save("step_crusher", *[level(fade(bass(mix((low(g("stomp_01.ogg", p), 1400), 0, 0.9), (boom, 0, 0.6), (g("stones_01.ogg", 0.8), 0.03, 0.15)), 120, 0.6), 0.35), 0.28) for p in (0.62, 0.7)])
    save("pant", level(fade(low(g("breath_02.ogg", 0.9), 5000), 0.08), 0.14), level(fade(low(g("breath.ogg"), 5000), 0.1), 0.14))
    # Menu: lembar halaman, siap, hitung mundur, naik tahap, membuka senjata, hasil akhir.
    save("page", *[level(fade(high(g(n)[:int(0.5 * SR)], 200), 0.2, 0.01), 0.11) for n in ("book-page-01.wav", "book-page-02.wav")])
    save("ready", level(fade(mix((g("lock_01.ogg"), 0, 0.7), (g("metal_close_01.ogg", 1.2), 0.06, 0.6)), 0.15), 0.2))
    save("count", level(fade(high(g("wood_hit_02.ogg", 0.8), 120), 0.15), 0.16))
    ring = cut("glocke.ogg", 0.99, 3.5)
    save("start", level(fade(mix((cut("boom.wav", 0, 1.5), 0, 0.7), (g("metal_slam_01.ogg", 0.8), 0, 0.7), (pitch(ring, 0.8)[:int(2.2 * SR)], 0.02, 0.4)), 1.2), 0.26))
    save("upgrade", level(fade(mix((cut("Rack.mp3", 0.6, 0.45), 0, 0.8), (g("metal_hit_03.ogg", 0.9), 0.3, 0.5), (pitch(ring, 1.5)[:int(1.2 * SR)], 0.34, 0.35)), 0.6), 0.22))
    save("unlock", level(fade(mix((g("handleCoins2.ogg"), 0, 0.55), (g("key_open_01.ogg"), 0.22, 0.7), (pitch(ring, 1.2)[:int(1.5 * SR)], 0.55, 0.4)), 0.8), 0.22))
    save("defeat", level(fade(mix((pitch(ring, 0.34)[:int(5.0 * SR)], 0, 0.9), (pitch(cut("Demon Call One Voice.wav", 0.2, 3.0), 0.8), 0.4, 0.4)), 2.8), 0.24))
    save("record", level(fade(mix((ring[:int(2.6 * SR)], 0, 0.6), (pitch(ring, 1.26)[:int(2.4 * SR)], 0.22, 0.55), (pitch(ring, 1.5)[:int(2.2 * SR)], 0.44, 0.6)), 1.8), 0.2))


def loop(x, seam):
    """Ujung akhir dilebur ke awal supaya sambungan tidak terdengar."""
    n = int(seam * SR)
    t = np.linspace(0, np.pi / 2, n)[:, None]
    out = x[:-n].copy()
    out[:n] = x[:n] * np.sin(t) + x[-n:] * np.cos(t)
    return out


def ogg(name, x, quality):
    p = subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", str(quality), os.path.join(OUT, "music", name)], input=np.clip(x, -1, 1).astype("<f4").tobytes())
    p.check_returncode()


def beds():
    def rms(x, target):
        x = x * target / np.sqrt((x ** 2).mean())
        return np.tanh(x)
    wind = load("arwen.flac", 2)[int(14 * SR):int(82 * SR)]
    wind = np.stack([high(wind[:, c], 70) for c in (0, 1)], 1)
    night = loop(rms(wind, 0.07), 4.0)
    chirp = load("crickets.mp3", 2)
    chirp = loop(chirp[int(0.1 * SR):-int(0.1 * SR)], 0.4)
    chirp = np.tile(chirp, (len(night) // len(chirp) + 2, 1))[:len(night) + 2 * SR]
    ogg("night.ogg", night + loop(rms(chirp, 0.010), 2.0)[:len(night)], 2)
    ogg("lobby.ogg", rms(load("Kokopelli's Graveyard.wav", 2), 0.09), 3)
    deep = load("dark_cavern_ambient_002.ogg", 2)
    deep = np.stack([high(deep[:, c], 45) for c in (0, 1)], 1)
    ogg("battle.ogg", rms(deep, 0.11), 1)


if __name__ == "__main__":
    for d in ("sfx", "music"):
        os.makedirs(os.path.join(OUT, d), exist_ok=True)
    for part in sys.argv[2:] or ["guns", "classic", "undead", "bodies", "zombies", "world", "interface", "skills", "details", "beds"]:
        globals()[part]()
    print(len(glob.glob(os.path.join(OUT, "sfx", "*.wav"))), "suara,", sum(os.path.getsize(f) for f in glob.glob(os.path.join(OUT, "*", "*.wav")) + glob.glob(os.path.join(OUT, "music", "*.ogg"))) // 1024, "KB")
