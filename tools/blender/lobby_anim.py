"""Animasi diam prajurit di lobby, satu loop per kelas senjata, di-keyframe di Blender.

blender -b --factory-startup -P tools/blender/lobby_anim.py -- <folder keluaran>
lalu: godot --headless --path . -s tools/import_lobby.gd -- <folder keluaran>

Kaki memakai IK Blender (telapak menempel, lutut menekuk mengikuti pinggul). Badan, kepala, dan
lengan bebas di-keyframe FK. Senjata berupa satu objek kosong; kedua tangan yang memegangnya
dicari di dalam game dari bentuk tiap senjata (scripts/soldier_rig.gd), jadi genggamannya pas.
Semua angka di bawah memakai sumbu game: x = kanan prajurit, y = atas, -z = depan (ke kamera).
"""
import json
import math
import os
import sys

import bpy
from mathutils import Euler, Matrix, Quaternion, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import soldier

FPS = 30
LENGTH = 300                      # 10 detik
TO_B = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))     # game -> Blender
EXPORT = ["hips", "spine", "chest", "neck", "head", "clav_l", "arm_l", "fore_l", "hand_l",
          "thigh_r", "shin_r", "foot_r", "toe_r", "thigh_l", "shin_l", "foot_l", "toe_l"]


def b(v):
    return TO_B @ Vector(v)


def turn(pitch=0.0, yaw=0.0, roll=0.0):
    """Putaran dalam sumbu game, urutan sama dengan Basis.from_euler Godot (YXZ)."""
    return Matrix.Rotation(yaw, 3, "Y") @ Matrix.Rotation(pitch, 3, "X") @ Matrix.Rotation(roll, 3, "Z")


def turn_b(pitch=0.0, yaw=0.0, roll=0.0):
    return TO_B @ turn(pitch, yaw, roll) @ TO_B.inverted()


# --- Rig ------------------------------------------------------------------------------------

def build_rig():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    soldier.BONES.clear()
    soldier.INDEX.clear()
    soldier.build_bones()
    heads = {name: Vector(at) for name, _, at in soldier.BONES}
    arm = bpy.data.armatures.new("rig")
    rig = bpy.data.objects.new("rig", arm)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    tails = {"thigh_r": "shin_r", "shin_r": "foot_r", "thigh_l": "shin_l", "shin_l": "foot_l",
             "arm_l": "fore_l", "fore_l": "hand_l"}
    for name, parent, at in soldier.BONES:
        if name not in EXPORT:
            continue
        bone = arm.edit_bones.new(name)
        bone.head = b(at)
        bone.tail = b(heads[tails[name]]) if name in tails else bone.head + Vector((0, 0, 0.05))
        above = soldier.BONES[parent][0] if parent >= 0 else ""
        if above in arm.edit_bones:
            bone.parent = arm.edit_bones[above]
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig, heads


def empty(name, at, rot=None):
    ob = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = at
    ob.rotation_mode = "QUATERNION"
    if rot is not None:
        ob.rotation_quaternion = rot.to_quaternion()
    return ob


def aim_knee(rig, n, ik, knee):
    """Sudut pole bergantung pada putaran tulang: cari yang membuat lutut menghadap targetnya."""
    hips = rig.pose.bones["hips"]
    hips.location = rig.data.bones["hips"].matrix_local.to_3x3().inverted() @ b((0.0, -0.06, 0.0))
    best = None
    for step in range(72):
        ik.pole_angle = math.radians(step * 5 - 180)
        bpy.context.view_layer.update()
        seen = rig.evaluated_get(bpy.context.evaluated_depsgraph_get())
        gap = (seen.pose.bones["shin_" + n].head - knee.location).length
        if best is None or gap < best[0]:
            best = (gap, ik.pole_angle)
    ik.pole_angle = best[1]
    hips.location = (0.0, 0.0, 0.0)


def plant_feet(rig, heads, feet):
    """feet = {sisi: (x, z, putaran keluar)}. Telapak diam di tanah sepanjang loop.
    Arah lutut dikunci ke depan searah ujung sepatu dengan pole target."""
    for n, (x, z, out) in feet.items():
        ankle = b((x, heads["foot_" + n].y, z))
        rest = rig.data.bones["foot_" + n].matrix_local.to_3x3()
        yaw = turn_b(yaw=out)
        target = empty("ankle_" + n, ankle, yaw @ rest)
        ik = rig.pose.bones["shin_" + n].constraints.new("IK")
        ik.target, ik.chain_count, ik.iterations = target, 2, 200
        way = turn(yaw=out) @ Vector((0.0, 0.0, -1.0))
        knee = empty("knee_" + n, b((x + way.x * 0.7, heads["shin_" + n].y, z + way.z * 0.7)))
        ik.pole_target = knee
        aim_knee(rig, n, ik, knee)
        keep = rig.pose.bones["foot_" + n].constraints.new("COPY_ROTATION")
        keep.target = target


# --- Keyframe -------------------------------------------------------------------------------

def fcurves(ob):
    action = ob.animation_data.action
    if hasattr(action, "layers") and action.layers:
        return [c for layer in action.layers for strip in layer.strips for bag in strip.channelbags for c in bag.fcurves]
    return list(action.fcurves)


def smooth(ob):
    """Kurva Bezier halus yang menyambung mulus dari akhir ke awal."""
    for curve in fcurves(ob):
        curve.modifiers.new("CYCLES")
        for key in curve.keyframe_points:
            key.interpolation = "BEZIER"
            key.handle_left_type = key.handle_right_type = "AUTO_CLAMPED"
        curve.update()


def key_turn(rig, name, seconds, pitch=0.0, yaw=0.0, roll=0.0):
    """Putaran satu tulang terhadap induknya, dinyatakan dalam sumbu badan."""
    bone = rig.pose.bones[name]
    rest = rig.data.bones[name].matrix_local.to_3x3()
    bone.rotation_mode = "QUATERNION"
    bone.rotation_quaternion = (rest.inverted() @ turn_b(pitch, yaw, roll) @ rest).to_quaternion()
    bone.keyframe_insert("rotation_quaternion", frame=round(seconds * FPS))


def key_hips(rig, seconds, x=0.0, y=0.0, z=0.0, pitch=0.0, yaw=0.0, roll=0.0):
    bone = rig.pose.bones["hips"]
    rest = rig.data.bones["hips"].matrix_local.to_3x3()
    bone.location = rest.inverted() @ b((x, y, z))
    bone.keyframe_insert("location", frame=round(seconds * FPS))
    key_turn(rig, "hips", seconds, pitch, yaw, roll)


def key_gun(gun, seconds, at, pitch, yaw, roll=0.0):
    """`at` = letak genggaman tangan kanan."""
    frame = round(seconds * FPS)
    gun.location = b(at)
    q = turn_b(pitch, yaw, roll).to_quaternion()
    last = gun.get("last")
    if last is not None and q.dot(Quaternion(last)) < 0.0:
        q.negate()
    gun["last"] = list(q)
    gun.rotation_quaternion = q
    gun.keyframe_insert("location", frame=frame)
    gun.keyframe_insert("rotation_quaternion", frame=frame)


# --- Koreografi -----------------------------------------------------------------------------
# Waktu dalam detik. Pola: santai -> ancang-ancang -> angkat (sedikit kebablasan) -> diam
# memamerkan -> turun -> mengendap. Kepala dan dada menyusul senjata, tidak serentak.

def body(rig, kind):
    drop = {"pistol": -0.004, "rifle": -0.010, "shotgun": -0.010, "minigun": -0.028}[kind]
    sway = {"pistol": 0.022, "rifle": 0.018, "shotgun": 0.018, "minigun": 0.014}[kind]
    stance = {"pistol": 0.14, "rifle": -0.30, "shotgun": -0.30, "minigun": -0.26}[kind]
    lean = {"pistol": 0.0, "rifle": -0.04, "shotgun": -0.04, "minigun": 0.07}[kind]   # + = condong ke belakang
    # Berat badan: menumpu kaki kanan, lalu pindah pelan ke kiri, lalu kembali.
    for t, side, dip in ((0.0, 1, 0.0), (2.4, 0.9, -0.004), (3.1, 0.6, -0.009), (3.9, 0.3, 0.002), (5.0, -0.8, -0.002), (6.6, -1, 0.0), (7.3, -0.6, -0.007), (8.2, 0.4, 0.002), (10.0, 1, 0.0)):
        key_hips(rig, t, x=sway * side, y=drop + dip, roll=-0.028 * side, yaw=stance * 0.35 + 0.03 * side)
    # Napas: empat tarikan per loop.
    for i in range(9):
        t = i * 1.25
        air = 1.0 if i % 2 else 0.0
        side = math.cos(t / 10.0 * math.tau)
        key_turn(rig, "spine", t, pitch=lean + 0.010 * air, yaw=stance * 0.30, roll=0.025 * side)
        key_turn(rig, "clav_l", t, roll=-0.035 * air)
    for t, pitch, yaw, roll in ((0.0, 0.0, 0.0, 0.0), (3.1, -0.06, -0.05, 0.0), (4.0, 0.05, 0.09, -0.02), (4.5, 0.03, 0.06, -0.015), (6.2, 0.035, 0.07, -0.015), (7.4, -0.035, -0.02, 0.01), (8.2, 0.0, 0.0, 0.0), (10.0, 0.0, 0.0, 0.0)):
        key_turn(rig, "chest", t, pitch=lean * 0.5 + pitch, yaw=stance * 0.35 + yaw, roll=roll + 0.02)
    # Kepala: melirik kiri, menengok senjata, kembali menatap kamera, melirik kanan.
    for t, pitch, yaw, roll in ((0.0, 0.0, 0.0, 0.0), (1.3, 0.02, 0.34, 0.02), (2.3, 0.02, 0.32, 0.02), (3.3, -0.04, 0.02, 0.0), (4.2, -0.20, -0.30, -0.06),
                                (5.2, -0.17, -0.34, -0.06), (6.1, 0.03, 0.0, 0.03), (6.8, 0.04, 0.0, 0.04), (8.3, 0.0, -0.30, -0.02), (9.2, 0.0, -0.26, -0.02), (10.0, 0.0, 0.0, 0.0)):
        key_turn(rig, "neck", t, pitch=pitch * 0.4, yaw=(yaw - stance) * 0.4, roll=roll * 0.5)
        key_turn(rig, "head", t, pitch=pitch * 0.6, yaw=(yaw - stance) * 0.6, roll=roll * 0.5)


def free_arm(rig):
    """Lengan kiri saat memegang pistol satu tangan: menggantung rileks, siku sedikit menekuk."""
    # Pose dasar lengan terbuka 40 derajat; putar ke dalam supaya menggantung di sisi paha.
    down = soldier.SPREAD - 0.14
    for t, swing, bend in ((0.0, 0.0, 0.20), (2.4, 0.03, 0.22), (3.2, -0.05, 0.18), (4.2, 0.14, 0.42), (5.4, 0.11, 0.36), (6.6, 0.10, 0.34), (7.4, -0.05, 0.20), (8.4, 0.04, 0.24), (10.0, 0.0, 0.20)):
        key_turn(rig, "arm_l", t, pitch=swing * 0.6, roll=down)
        key_turn(rig, "fore_l", t, pitch=bend)
        key_turn(rig, "hand_l", t, pitch=bend * 0.35, roll=0.05)


def pistol(rig, gun):
    low = ((0.315, 0.985, -0.090), -0.95, -0.95)     # moncong ke bawah, di sisi paha
    high = ((0.275, 1.335, -0.235), 1.18, -1.30)     # tegak di samping bahu, profil ke kamera
    for t, (at, pitch, yaw), roll in (
            (0.0, low, 0.0), (1.6, ((0.320, 0.992, -0.095), -0.91, -0.92), 0.02), (2.9, ((0.318, 0.970, -0.070), -1.04, -0.98), 0.0),
            (3.9, ((0.268, 1.372, -0.250), 1.34, -1.36), -0.10), (4.3, high, 0.0), (5.3, ((0.272, 1.345, -0.245), 1.12, -1.12), 0.30),
            (6.2, high, 0.02), (7.2, ((0.322, 0.960, -0.075), -1.08, -0.98), 0.0), (7.8, low, 0.0), (10.0, low, 0.0)):
        key_gun(gun, t, at, pitch, yaw, roll)
    free_arm(rig)


def rifle(rig, gun):
    low = ((0.210, 1.095, -0.200), -0.46, 1.22)      # low ready menyilang badan
    show = ((0.225, 1.150, -0.245), 0.34, 1.42)      # port arms; moncong tetap di bawah dagu
    for t, (at, pitch, yaw), roll in (
            (0.0, low, 0.0), (1.7, ((0.212, 1.102, -0.202), -0.43, 1.20), 0.01), (2.9, ((0.205, 1.075, -0.190), -0.55, 1.24), 0.0),
            (3.9, ((0.228, 1.168, -0.255), 0.44, 1.46), 0.10), (4.3, show, 0.05), (5.3, ((0.225, 1.155, -0.248), 0.28, 1.34), 0.34),
            (6.2, show, 0.05), (7.2, ((0.206, 1.072, -0.190), -0.58, 1.20), 0.0), (7.9, low, 0.0), (10.0, low, 0.0)):
        key_gun(gun, t, at, pitch, yaw, roll)


def shotgun(rig, gun):
    low = ((0.220, 1.010, -0.155), 0.16, 1.40)       # port arms rendah, moncong naik sedikit menyamping
    level = ((0.230, 1.035, -0.185), -0.20, 1.45)
    for t, (at, pitch, yaw), roll in (
            (0.0, low, 0.0), (1.7, ((0.222, 1.018, -0.157), 0.19, 1.38), 0.01), (2.9, ((0.220, 1.028, -0.150), 0.28, 1.42), 0.02),
            (3.8, ((0.230, 1.012, -0.197), -0.30, 1.40), -0.08), (4.2, level, 0.0),
            (4.7, ((0.230, 1.035, -0.185), -0.19, 1.45), 0.0), (4.95, ((0.240, 1.045, -0.105), 0.00, 1.48), -0.16), (5.35, level, 0.0),   # kokang
            (6.2, level, 0.0), (7.2, ((0.217, 1.028, -0.150), 0.26, 1.42), 0.03), (7.9, low, 0.0), (10.0, low, 0.0)):
        key_gun(gun, t, at, pitch, yaw, roll)


def minigun(rig, gun):
    # Kamera lobby melihat dari sisi kiri prajurit, jadi laras diputar jauh menyilang badan
    # supaya panjangnya terlihat, bukan menunjuk lensa.
    low = ((0.300, 0.985, -0.085), -0.20, 1.28)      # dijinjing di pinggang, melintang
    heave = ((0.290, 1.075, -0.120), 0.24, 1.16)
    for t, (at, pitch, yaw), roll in (
            (0.0, low, 0.0), (1.7, ((0.301, 0.992, -0.087), -0.18, 1.27), 0.0), (2.9, ((0.303, 0.945, -0.075), -0.34, 1.32), 0.02),
            (4.0, ((0.288, 1.098, -0.128), 0.32, 1.13), -0.05), (4.5, heave, 0.0), (6.2, ((0.290, 1.068, -0.118), 0.21, 1.18), 0.0),
            (7.3, ((0.305, 0.945, -0.072), -0.32, 1.32), 0.02), (8.1, low, 0.0), (10.0, low, 0.0)):
        key_gun(gun, t, at, pitch, yaw, roll)


FEET = {   # (x, z, putaran telapak); -z = maju. Selebar bahu, ujung sepatu sedikit membuka.
    "pistol": {"r": (0.128, -0.018, -0.16), "l": (-0.122, 0.018, 0.14)},
    "rifle": {"r": (0.142, 0.050, -0.26), "l": (-0.128, -0.060, 0.08)},
    "shotgun": {"r": (0.142, 0.050, -0.26), "l": (-0.128, -0.060, 0.08)},
    "minigun": {"r": (0.170, 0.040, -0.24), "l": (-0.162, -0.050, 0.16)},
}
MOVES = {"pistol": pistol, "rifle": rifle, "shotgun": shotgun, "minigun": minigun}


# --- Rekam ----------------------------------------------------------------------------------

def quat(m):
    """Putaran Blender (dunia) -> quaternion game [x, y, z, w]."""
    q = (TO_B.inverted() @ m @ TO_B).to_quaternion()
    return [round(q.x, 5), round(q.y, 5), round(q.z, 5), round(q.w, 5)]


def bake(rig, gun, kind):
    scene = bpy.context.scene
    frames = []
    hips_rest = rig.data.bones["hips"].matrix_local
    chest_rest = rig.data.bones["chest"].matrix_local
    for f in range(LENGTH):
        scene.frame_set(f)
        bpy.context.view_layer.update()
        seen = rig.evaluated_get(bpy.context.evaluated_depsgraph_get())
        bones = []
        for name in EXPORT:
            delta = seen.pose.bones[name].matrix.to_3x3() @ rig.data.bones[name].matrix_local.to_3x3().inverted()
            bones.append(quat(delta.normalized()))
        hips = TO_B.inverted() @ (seen.pose.bones["hips"].head - hips_rest.translation)
        # Senjata ikut gerak dada (napas, geser badan), tidak sepenuhnya.
        chest = seen.pose.bones["chest"]
        ride = TO_B.inverted() @ (chest.head - chest_rest.translation)
        at = TO_B.inverted() @ gun.matrix_world.translation + ride * 0.8
        q = quat(gun.matrix_world.to_3x3().normalized())
        frames.append({"bones": bones, "hips": [round(v, 5) for v in hips], "gun": [round(v, 5) for v in at], "turn": q})
    return {"kind": kind, "fps": FPS, "names": EXPORT, "frames": frames}


def main():
    out = sys.argv[sys.argv.index("--") + 1]
    os.makedirs(out, exist_ok=True)
    for kind, move in MOVES.items():
        rig, heads = build_rig()
        plant_feet(rig, heads, FEET[kind])
        gun = empty("gun", Vector())
        body(rig, kind)
        move(rig, gun)
        smooth(rig)
        smooth(gun)
        data = bake(rig, gun, kind)
        with open(os.path.join(out, kind + ".json"), "w") as f:
            json.dump(data, f, separators=(",", ":"))
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.path.abspath(out), kind + ".blend"))
        print("%s: %d bingkai" % (kind, len(data["frames"])))


if __name__ == "__main__":
    main()
