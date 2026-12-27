"""Buat semua model senjata dari skrip.

blender -b --factory-startup -P tools/blender/build_weapons.py -- <folder keluaran> [id ...]
lalu: godot --headless --path . -s tools/import_weapons.gd -- <folder keluaran>
"""
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit

BUILD = {}
for name in ("classic", "sea", "undead", "demon"):
    try:
        BUILD.update(__import__(name).BUILD)
    except ModuleNotFoundError as e:
        if e.name != name:
            raise
HIGH, ARENA = 42000, 1600

args = sys.argv[sys.argv.index("--") + 1:]
for wid in args[1:] or BUILD:
    for low in (False, True):
        began = time.time()
        kit.reset(low)
        BUILD[wid]()
        kit.export("%s/%s%s.bin" % (args[0].replace("\\", "/"), wid, "_arena" if low else ""), ARENA if low else HIGH)
        print("   %.1f detik" % (time.time() - began))
