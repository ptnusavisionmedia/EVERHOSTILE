"""Gerak senjata: tiap titik menyimpan cara bergeraknya, shader yang menjalankannya.

Pakai: `k = mark()`, buat beberapa bagian, lalu `tag(k, bend(...))`. Gerak dihitung dari letak titik,
jadi bagian yang menempel di tubuh yang sama ikut bergerak bersama tubuhnya.
Tiap titik punya paling banyak satu goyangan (geser) dan satu putaran; keduanya boleh bergabung:
rahang membuka sambil kepalanya mengayun. Titik tanpa tanda tetap diam (gagang dan mulut laras).
Artinya ada di shaders/relic_motion.gdshaderinc.
"""
import numpy as np
from mathutils import Matrix, Vector

import kit

MOVES = []


def reset():
    MOVES.clear()


def mark():
    return {o.name for o in kit.PARTS}


def tag(old, *moves):
    """Beri gerak ke semua bagian yang dibuat sejak `old`."""
    for move in moves:
        MOVES.append(move)
        for ob in kit.PARTS:
            if ob.name not in old:
                ob["move"] = ob.get("move", "") + "%d," % (len(MOVES) - 1)


def shift(ob, matrix):
    """Bagian dipindah setelah diberi gerak: geraknya ikut dipindah."""
    if ob.get("move"):
        MOVES.append(matrix.copy())
        ob["move"] = ob["move"] + "%d," % (len(MOVES) - 1)


def _v(value, p):
    return np.asarray(value(p) if callable(value) else np.tile(np.array(tuple(value), float), (len(p), 1)), float)


def _path(points):
    return np.array([tuple(v) for v in (kit.spline(points, 48) if len(points) > 2 else points)])


def _nearest(p, path):
    """(letak 0..1 di sepanjang jalur, jarak ke jalur) untuk tiap titik."""
    a, d = path[:-1], path[1:] - path[:-1]
    u = np.clip(((p[:, None] - a) * d).sum(2) / np.maximum((d * d).sum(1), 1e-12), 0, 1)
    far = np.linalg.norm(p[:, None] - (a + d * u[..., None]), axis=2)
    k = far.argmin(1)
    n = np.arange(len(p))
    return (k + u[n, k]) / len(d), far[n, k]


def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# --- Goyangan ---------------------------------------------------------------------

def drift(way, phase=0.0, rate=4):
    """Seluruh bagian melayang bersama."""
    return lambda p: ("sway", _v(way, p), np.full(len(p), float(phase)), rate)


def bend(points, way, start=0.0, power=1.6, lag=2.0, phase=0.0, rate=5):
    """Pangkal jalur diam, makin ke ujung makin lebar ayunannya; gelombangnya merambat ke ujung."""
    path = _path(points)

    def move(p):
        t, _ = _nearest(p, path)
        w = np.clip((t - start) / (1 - start), 0, 1)
        return "sway", _v(way, p) * (w ** power)[:, None], phase - lag * w, rate
    return move


def slither(points, way, waves=9.0, phase=0.0, rate=5, ends=0.12):
    """Gelombang yang berjalan di sepanjang tubuh; kedua ujungnya diam."""
    path = _path(points)

    def move(p):
        t, _ = _nearest(p, path)
        return "sway", _v(way, p) * (smooth(t, 0, ends) * smooth(1 - t, 0, ends))[:, None], phase - waves * t, rate
    return move


def fringe(points, reach, way, base=0.0, lag=4.0, phase=0.0, rate=5):
    """Sirip dan rumbai: diam di akar, berombak di tepi luar."""
    path = _path(points)

    def move(p):
        t, far = _nearest(p, path)
        w = np.clip((far - base) / reach, 0, 1.2)
        return "sway", _v(way, p) * (w ** 1.3)[:, None], phase - lag * t - 1.2 * w, rate
    return move


def swell(center, amount, phase=0.0, rate=4, only=None):
    """Bernapas: menjauh dan mendekat dari pusatnya."""
    c = np.array(tuple(center))

    def move(p):
        d = p - c
        w = amount * (only(p) if only else 1.0)
        return "sway", d / np.maximum(np.linalg.norm(d, axis=1), 1e-6)[:, None] * np.reshape(w, (-1, 1)), np.full(len(p), float(phase)), rate
    return move


def crackle(way, freq=60.0, rate=15):
    """Kilat yang bergetar."""
    return lambda p: ("sway", _v(way, p), p.sum(1) * freq, rate)


# --- Putaran ----------------------------------------------------------------------

def hinge(pivot, axis, amount, phase=0.0, lag=None):
    """Berayun pada engsel. `amount` (radian) boleh fungsi dari letak titik; `lag` = jarak yang tertinggal satu radian."""
    c = np.array(tuple(pivot))

    def move(p):
        a = np.broadcast_to(np.asarray(amount(p) if callable(amount) else amount, float), len(p))
        late = np.linalg.norm(p - c, axis=1) / lag if lag else 0.0
        return "turn", c, axis, a, np.full(len(p), float(phase)) - late
    return move


def spin(center, axis, speed):
    """Berputar terus, `speed` radian per detik; ikut makin cepat saat menembak."""
    if speed < 0:
        axis, speed = [-v for v in axis], -speed
    return lambda p: ("turn", np.array(tuple(center)), axis, np.full(len(p), 10.0 + speed), np.zeros(len(p)))


def facing(rot):
    """Arah hadap cincin yang diputar dengan `rot`."""
    from mathutils import Euler
    return tuple(Euler(rot).to_matrix() @ Vector((0, 0, 1)))


# --- Hasil ------------------------------------------------------------------------

def solve(ob, p):
    """(goyangan 4, engsel 4, sumbu 4) untuk titik-titik `p` milik bagian `ob`."""
    sway, turn, axis = np.zeros((len(p), 4)), np.zeros((len(p), 4)), np.zeros((len(p), 4))
    steps = [MOVES[int(i)] for i in ob.get("move", "").split(",") if i]
    after = Matrix.Identity(4)
    for step in reversed(steps):
        if isinstance(step, Matrix):
            after = after @ step
            continue
        m, back = np.array(after), np.array(after.inverted())
        out = step(p @ back[:3, :3].T + back[:3, 3])
        if out[0] == "sway":
            _, way, phase, rate = out
            old = np.linalg.norm(sway[:, :3], axis=1)
            way = way @ m[:3, :3].T
            lead = np.linalg.norm(way, axis=1) >= old
            sway[:, :3] += way
            sway[lead, 3] = (rate + np.mod(phase / (2 * np.pi), 1.0) * 0.996)[lead]
        else:
            _, pivot, way, amount, phase = out
            way = m[:3, :3] @ np.array(tuple(way), float)
            pick = np.abs(amount) > 1e-4
            turn[pick, :3], turn[pick, 3] = m[:3, :3] @ pivot + m[:3, 3], amount[pick]
            axis[pick, :3] = way / np.linalg.norm(way)
            axis[pick, 3] = np.mod(phase / np.pi + 1.0, 2.0)[pick] - 1.0
    still = np.linalg.norm(sway[:, :3], axis=1) < 1e-5
    sway[still] = 0
    return sway, turn, axis
