"""Bunyi menu, hadiah, dan tambahan suara monster bernuansa fantasi dari rekaman CC0.

    python tools/make_fantasy_sounds.py <folder>

<folder> berisi dl/ (berkas lepas) dan ex/ (arsip yang diekstrak). Sumbernya ada di docs/assets.md.
Hanya butuh ffmpeg. Dijalankan setelah make_sounds.py karena menimpa sebagian hasilnya."""
import array
import glob
import math
import os
import subprocess
import sys
import wave

SR = 44100
SRC = sys.argv[1] if len(sys.argv) > 1 else "."
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "sfx")


def cut(name, pitch=1.0, length=None, low=0, high=60):
    """Muat satu rekaman, buang hening di depan, lalu ubah nadanya (>1 = lebih tinggi dan pendek)."""
    hits = [h for h in glob.glob(os.path.join(SRC, "**", name), recursive=True) if "__MACOSX" not in h]
    if not hits:
        raise SystemExit("Tidak ditemukan: " + name)
    chain = "aresample=%d,silenceremove=start_periods=1:start_threshold=-42dB,asetrate=%d,aresample=%d,highpass=f=%d" % (SR, int(SR * pitch), SR, high)
    if low:
        chain += ",lowpass=f=%d" % low
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", hits[0], "-ac", "1", "-af", chain, "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = array.array("f", raw)
    if length:
        del x[int(length * SR):]
    return x


def make(key, index, target, *parts, out=0.3):
    """parts = (suara, detik mulai, kuat). Keras terkuat per 50 ms disamakan ke `target`."""
    mixed = [0.0] * max(int(at * SR) + len(x) for x, at, _ in parts)
    for x, at, gain in parts:
        start, scale = int(at * SR), gain / max(1e-9, max(abs(v) for v in x))
        for i, v in enumerate(x):
            mixed[start + i] += v * scale
    tail = min(len(mixed), int(out * SR))
    for i in range(tail):
        mixed[len(mixed) - tail + i] *= math.cos(math.pi / 2 * i / tail) ** 2
    for i in range(min(44, len(mixed))):
        mixed[i] *= i / 44
    window = min(len(mixed), int(0.05 * SR))
    energy = best = sum(v * v for v in mixed[:window])
    for i in range(window, len(mixed)):
        energy += mixed[i] * mixed[i] - mixed[i - window] * mixed[i - window]
        best = max(best, energy)
    scale = target / max(1e-9, math.sqrt(best / window))
    data = array.array("h")
    for v in mixed:
        v *= scale
        if abs(v) > 0.7:
            v = math.copysign(0.7 + 0.25 * math.tanh((abs(v) - 0.7) / 0.25), v)
        data.append(int(v * 32000))
    with wave.open(os.path.join(OUT, "%s_%d.wav" % (key, index)), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(data.tobytes())


def interface():
    make("tick", 0, 0.15, (cut("interface1.wav"), 0, 1.0), out=0.05)
    make("page", 0, 0.11, (cut("interface2.wav"), 0, 0.8), (cut("cloth.wav"), 0, 0.3), out=0.1)
    make("page", 1, 0.11, (cut("interface3.wav"), 0, 0.8), (cut("cloth.wav", 1.15), 0, 0.3), out=0.1)
    make("deny", 0, 0.16, (cut("negative.wav", 0.9, 0.5), 0, 1.0), out=0.15)
    make("ready", 0, 0.2, (cut("sword-unsheathe2.wav"), 0, 0.8), (cut("positive.wav", 1.0, 0.8), 0.05, 0.6), out=0.3)
    make("count", 0, 0.16, (cut("wood-small.wav", 0.8), 0, 0.9), (cut("metal-ringing.wav", 1.3), 0, 0.25), out=0.2)
    make("start", 0, 0.26, (cut("sword-unsheathe.wav", 0.75), 0, 0.8), (cut("magical_4.ogg", 0.8), 0.08, 0.8), (cut("spell.wav", 0.7, 1.8), 0, 0.5), out=1.0)
    # Senjata diangkat: desing logam.
    make("equip", 0, 0.2, (cut("sword-unsheathe4.wav", 1.05), 0, 0.9), (cut("bubble.wav"), 0.04, 0.4), out=0.15)
    make("classic_equip", 0, 0.2, (cut("sword-unsheathe3.wav"), 0, 0.9), (cut("metal-small1.wav"), 0.1, 0.5), out=0.15)
    make("undead_equip", 0, 0.2, (cut("sword-unsheathe5.wav", 0.8), 0, 0.9), (cut("beads.wav"), 0.06, 0.6), out=0.15)


def rewards():
    make("cash", 0, 0.13, (cut("coin.wav", 1.1, 0.4), 0, 1.0), out=0.12)
    make("cash", 1, 0.13, (cut("coin3.wav", 1.0), 0, 1.0), out=0.08)
    make("cash", 2, 0.13, (cut("coin.wav", 1.25, 0.4), 0, 1.0), out=0.12)
    for i, p in enumerate((1.0, 1.12, 1.26)):
        make("token", i, 0.15, (cut("coin2.wav", p, 0.6), 0, 0.8), (cut("magical_2.ogg", p * 1.3, 0.7), 0.03, 0.5), out=0.3)
    make("token_drop", 0, 0.12, (cut("metal-small2.wav", 1.2), 0, 0.8), (cut("coin3.wav", 1.3), 0.04, 0.6), out=0.12)
    make("token_drop", 1, 0.12, (cut("metal-small3.wav", 1.3), 0, 0.8), (cut("beads.wav", 1.3, 0.3), 0.02, 0.5), out=0.12)
    make("upgrade", 0, 0.23, (cut("sword-unsheathe.wav"), 0, 0.6), (cut("Cure4.wav"), 0.1, 0.9), out=0.4)
    make("heal", 0, 0.22, (cut("Cure1.wav"), 0, 0.9), (cut("bottle.wav"), 0, 0.5), out=0.5)
    make("revive", 0, 0.22, (cut("Cure7.wav"), 0, 1.0), out=0.6)
    make("unlock", 0, 0.23, (cut("chainmail1.wav"), 0, 0.5), (cut("magical_1.ogg"), 0.2, 0.9), (cut("Cure5.wav"), 0.25, 0.6), out=0.6)
    make("record", 0, 0.21, (cut("Cure8.wav"), 0, 0.8), (cut("magical_3.ogg"), 0.25, 0.9), out=0.8)
    make("wave", 0, 0.24, (cut("magical_4.ogg", 0.55), 0, 0.8), (cut("spell.wav", 0.55, 2.6), 0, 0.7), (cut("metal-ringing.wav", 0.35), 0, 0.7), out=1.2)
    make("clear", 0, 0.21, (cut("Cure6.wav"), 0, 0.9), (cut("magical_2.ogg"), 0.3, 0.6), out=0.9)


def monsters():
    """Menambah ragam suara mayat hidup dengan hantu, raksasa, dan ogre."""
    make("growl_walker", 4, 0.24, (cut("shade3.wav", 0.95), 0, 1.0), out=0.15)
    make("growl_walker", 5, 0.24, (cut("shade8.wav", 0.95), 0, 1.0), out=0.15)
    make("growl_runner", 3, 0.24, (cut("shade12.wav", 1.15), 0, 1.0), out=0.15)
    make("growl_armored", 2, 0.25, (cut("ogre2.wav", 0.85), 0, 1.0), out=0.2)
    make("attack_armored", 1, 0.26, (cut("ogre4.wav"), 0, 0.9), (cut("chainmail2.wav", 0.8), 0.05, 0.4), out=0.2)
    make("die_armored", 1, 0.26, (cut("ogre5.wav", 0.85), 0, 0.9), (cut("armor-light.wav", 0.7), 0.35, 0.5), out=0.25)
    make("growl_crusher", 1, 0.26, (cut("giant2.wav", 0.8), 0, 1.0), out=0.4)


interface()
rewards()
monsters()
print("SELESAI")
