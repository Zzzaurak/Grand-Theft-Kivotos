"""Gantry cranes and ore refinery. The high visibility bands and cream
stripes tie the yard, workboats and the old boiler house together.
"""

from math import pi, cos, sin, tau
from random import Random
from geometry import block, air_block, box, beam, cylinder
from atelier import INK, SILVER, IVORY, LAMP, Face
from elevations import build as building

IRON = '39445c'
IRON_RED = '8d5256'
STEEL = '657d99'
STRIPE = 'ffcb4b'
HOT = 'e95b37'
SUNSET = 'e16b37'
OXIDE = 'b54246'
CRIMSON = 'ca4448'
BEACON = '+ff587d'
BLUE = '31779c'
SHEET = 'cc785b'
PANE = '356988'


def crate(x, y, z, tint, serial):
    """Ribbed side walls, corner castings and paired locking rods."""
    box(x, y, z, 3.643, 2.544, 7.128, tint)
    for side in (-1, 1):
        f = Face(x + side * 1.819, z, side * pi / 2)
        for n in range(-7, 8):
            u = n * 0.444
            f.ink(u, y, 0.009, 0.088, 2.426, IRON_RED if tint != IRON_RED else IRON)
            f.ink(u + 0.059, y, 0.01, 0.027, 2.413, SILVER)
        f.ink(-1.857, y + 0.609, 0.024, 2.604, 0.724, tint)
        f.ink(-2.68, y + 0.616, 0.032, 0.559, 0.199, IVORY)
        for d in (-1, 1):
            f.stroke(-2.672, y + 0.614, -2.226, y + 0.616 + d * 0.19, 0.035, 0.074, IVORY)
            f.lip(0, y + d * 1.211, 0.01, 7.165, 0.15, 0.047, tint)
        f.ink(-1.38, y + 0.611, 0.049, 1.204, 0.147, IVORY)
        f = Face(x, z + side * 3.568, 0 if side > 0 else pi)
        f.ink(0, y, 0.009, 3.599, 2.54, IRON)
        for j in (-1, 1):
            u = j * 0.859
            f.ink(u, y, 0.021, 1.663, 2.32, tint)
            for k in (-1, 1):
                a = u + k * 0.48
                f.lip(a, y, 0.046, 0.068, 2.371, 0.073, SILVER)
                f.ink(a, y + 0.763, 0.093, 0.141, 0.133, IRON)
                f.ink(a, y - 0.609, 0.093, 0.143, 0.137, IRON)
            f.ink(u, y - 0.497, 0.094, 0.622, 0.056, IVORY)
            f.ink(u, y + 0.562, 0.045, 0.564, 0.389, IVORY if j == 1 else STRIPE)
            for k in range(3):
                f.ink(u - 0.088, y + 0.462 + k * 0.093, 0.064, 0.278, 0.028, IRON)
            for k in (-1, 1):
                f.lip(j * 1.735, y + k * 1.19, 0.018, 0.171, 0.182, 0.04, IRON)
        if serial % 3 == 0:
            f.type(0, y + 0.998, 0.096, '68', 0.352, IVORY)
    for j in (-2, -1, 0, 1, 2):
        box(x + j * 0.707, y + 1.275, z, 0.087, 0.047, 6.76, IRON_RED if tint != IRON_RED else STEEL)


def crane(x, z):
    railed = x > 50
    for sx in (-1, 1):
        for sz in (-1, 1):
            u, v = x + sx * 5, z + sz * 4
            block(u, 3, v, 1.2, 6, 1.2)
            # Four cast shoes. Upper legs taper to a very small working platform.
            box(u, 0.44, v, 1.392, 0.884, 1.499, IRON)
            box(u, 0.857, v, 1.443, 0.264, 1.53, STRIPE)
            beam((u, 0.88, v), (x + sx * 1.782, 20, z + sz * 1.686), 0.538, HOT, 8)
            for level in range(4):
                y = 0.88 + level * 4.756
                w = 5 - level * 0.8
                d = 4 - level * 0.574
                if not railed and level == 0:
                    continue
                beam(
                    (x + sx * w, y, z + sz * d),
                    (x - sx * (w - 0.8), y + 4.755, z + sz * (d - 0.574)),
                    0.121,
                    STRIPE,
                    5,
                )
                if (level % 2 == 0) == (sz == 1):
                    beam(
                        (x + sx * w, y, z + sz * d),
                        (x + sx * (w - 0.8), y + 4.755, z - sz * (d - 0.574)),
                        0.136,
                        IVORY,
                        5,
                    )
                box(x + sx * w, y, z + sz * d, 1.08, 0.324, 1.061, OXIDE)
            air_block(x + sx * 4, 0.12, z + sz * 3.3, 1.925, 10, 1.811)
            air_block(x + sx * 2.55, 10, z + sz * 2.338, 1.843, 10, 1.555)
    for j in (1, 2, 3, 4):
        if j == 1 and not railed:
            continue
        y = 0.88 + j * 4.756
        w, d = 5 - j * 0.8, 4 - j * 0.574
        for s in (-1, 1):
            box(x, y, z + s * d, w * 2, 0.19, 0.28, OXIDE)
            box(x + s * w, y, z, 0.28, 0.19, d * 2, OXIDE)
    # Ladder rising from the container yard to the engine room.
    y = 0 if railed else 7.921
    for s in (-1, 1):
        box(x + s * 0.409, (19.92 + y) * 0.5, z, 0.083, 19.92 - y, 0.096, STRIPE)
    for i in range(round((19.92 - y) / 0.427)):
        box(x, y + i * 0.427, z, 0.882, 0.071, 0.078, IVORY)
    box(x, 19.987, z, 5.739, 0.561, 5.211, OXIDE)
    cylinder(x, 20.22, z, 2.271, 1.527, IRON, 16)
    for i in range(3):
        cylinder(x, 20.39 + i * 0.553, z, 2.324, 0.192, STRIPE, 16)
    air_block(x, 19.6, z, 5.787, 2.244, 5.254)
    # Twin open trusses, with a sheave carriage running on the underside.
    for s in (-1, 1):
        v = z + s * 1.552
        box(x + 5, 22, v, 29.3, 0.418, 0.417, HOT)
        box(x + 5, 24, v, 29.3, 0.417, 0.47, STRIPE)
        box(x + 5, 21.748, v, 29.42, 0.134, 0.351, IRON)
        for k in range(15):
            a = x - 9.486 + k * 1.916
            b = a + 1.916
            y0 = 22.086 if k % 2 else 23.968
            y1 = 46.054 - y0
            beam((a, y0, v), (b, y1, v), 0.138, SUNSET, 6)
            if k % 3 == 1:
                box(a, 23, v, 0.257, 2.039, 0.267, STRIPE)
            if s == 1 and k % 2:
                box(a, 24, z, 0.213, 0.204, 3.187, HOT)
        for u in (-9.221, 19.145):
            cylinder(x + u, 24.152, v, 0.103, 0.523, STEEL, 8)
            cylinder(x + u, 24.661, v, 0.162, 0.266, BEACON, 8)
        beam((x - 8, 24, v), (x - 1.377, 28.82, v), 0.072, IRON, 6)
        beam((x - 1.377, 28.82, v), (x + 17.909, 23.959, v), 0.066, IRON, 6)
        beam((x - 1.377, 28.82, v), (x + 9.681, 23.971, v), 0.072, IRON, 6)
        for u in (-3.468, 1.1):
            beam((x - 1.377, 28.82, v), (x + u, 24, v), 0.191, STRIPE, 7)
    for u in (-9.321, 19.259):
        box(x + u, 23, z, 0.323, 2.435, 3.524, HOT)
        box(x + u, 22, z, 0.451, 0.235, 3.568, STRIPE)
    box(x - 1.377, 28.82, z, 0.492, 0.333, 3.568, HOT)
    air_block(x + 5, 21.734, z, 29.492, 2.58, 3.649)
    # Counterweight lettering and glazed driver's gondola.
    box(x - 6.42, 20.991, z, 5.58, 3.167, 4.022, OXIDE)
    box(x - 6.42, 19.61, z, 5.682, 0.432, 4.185, IRON)
    air_block(x - 6.42, 19.293, z, 5.681, 3.494, 4.266)
    for s in (-1, 1):
        f = Face(x - 6.42, z + s * 2.011, 0 if s > 0 else pi)
        f.ink(0, 21.002, 0.017, 5.394, 2.221, IVORY)
        f.type(0, 21.069, 0.045, '68', 2.293, OXIDE)
        for a in (-1, 1):
            for i in range(3):
                u = 1.331 * a + i * 0.451 * a
                f.stroke(u - 0.178, 20.47, u + 0.178, 21.493, 0.029, 0.214, HOT)
        box(x + 4.463, 20.732, z + 1.363 * s, 3.235, 2.045, 0.132, HOT)
    box(x + 4.487, 20.397, z, 2.98, 2.379, 2.853, IVORY)
    box(x + 4.513, 20.454, z, 3.098, 1.393, 2.993, PANE)
    box(x + 4.486, 21.248, z, 3.394, 0.173, 3.182, IRON)
    for s in (-1, 1):
        for k in (-1, 1):
            box(x + 4.503 + 1.477 * s, 20.466, z + 1.462 * k, 0.112, 1.532, 0.128, IVORY)
        box(x + 4.645, 19.653, z + s * 1.498, 2.516, 0.088, 0.157, LAMP)
    air_block(x + 4.49, 19.169, z, 3.288, 2.431, 3.193)
    # Four-point cargo sling and two pulleys. Keep the quay above the ship clear.
    u = x + (13.474 if railed else 14.132)
    low = 12.93 if z < 0 else (9.672 if railed else 11.288)
    box(u, 21.503, z, 3.839, 0.421, 3.792, STRIPE)
    for s in (-1, 1):
        for k in (-1, 1):
            beam((u + s * 1.34, 21.701, z + k * 1.547), (u + s * 1.34, 21.701, z + k * 1.919), 0.379, IRON, 12)
            beam((u + s * 1.32, 21.4, z + k * 1.28), (u + s * 2.32, low + 2.536, z + k * 1.14), 0.043, IRON, 5)
    box(u, low + 2.542, z, 5.234, 0.269, 2.847, STRIPE)
    box(u, low + 1.272, z, 5.132, 2.418, 2.722, BLUE if z < 0 else OXIDE)
    air_block(u, low, z, 5.267, 2.747, 2.863)
    for s in (-1, 1):
        f = Face(u, z + s * 1.367, 0 if s > 0 else pi)
        for k in range(-7, 8):
            f.ink(k * 0.329, low + 1.181, 0.022, 0.068, 2.061, IRON)
        f.ink(0, low + 1.153, 0.047, 2.591, 1.078, IVORY)
        f.type(0, low + 1.15, 0.062, 'P O R T', 0.748, IRON)
        for k in (-1, 1):
            box(u + 2.538 * s, low + 1.213, z + k * 0.578, 0.204, 2.251, 0.086, SILVER)


def port(x, z):
    crane(x, z)
    stacks = iter((2, 2, 3, 1, 2, 2, 1, 2, 1, 1, 3, 3, 1, 1))
    r = Random(860)
    for i in range(-2, 3):
        for j in range(-1, 2):
            if i == 0 and j == 0:
                continue
            n = next(stacks)
            cx, cz = x + i * 3.98, z + j * 7.42
            for k in range(n):
                tint = r.choice([CRIMSON, BLUE, IRON_RED, 'e5a545'])
                crate(cx, 1.31 + 2.65 * k, cz, tint, k + j * 2 + i)
            block(cx, n * 1.3, cz, 3.71, n * 2.65, 7.18)
            air_block(cx, 0, cz, 3.85, n * 2.65, 7.29)


def factory(x, z):
    building('gehenna', x, z, 19.3, 18.3, 13, [0, 1, 2, 3], 17, 'MOTORS 68')
    for i in (-1, 0, 1):
        u = x + i * 5
        # Red & white refractory concrete flues, fitted with maintenance walks.
        for k in range(9):
            radius = 1.46 - 0.06 * k
            y = 13 + k * 2.1
            cylinder(u, y, z, radius, 2.1, IVORY if k % 2 else OXIDE, 24, radius - 0.06)
            cylinder(u, y - 0.042, z, radius + 0.061, 0.101, IRON_RED, 24)
            if k in (2, 6):
                cylinder(u, y - 0.13, z, radius + 0.498, 0.158, IRON, 20)
                for j in range(12):
                    a, b = j * pi / 6, (j + 1) * pi / 6
                    v = radius + 0.437
                    p = u + v * cos(a), y + 0.768, z + v * sin(a)
                    beam((p[0], y, p[2]), p, 0.041, IVORY, 5)
                    beam(p, (u + v * cos(b), p[1], z + v * sin(b)), 0.048, STRIPE, 5)
        cylinder(u, 31.789, z, 1.061, 0.402, IRON, 24)
        cylinder(u, 32.18, z, 0.866, 0.021, INK, 24)
        air_block(u, 13, z, 2.785, 19.213, 2.773)
        for j in range(4):
            angle = tau * j / 4
            a, b = u + 0.928 * cos(angle), z + 0.928 * sin(angle)
            cylinder(a, 32.151, b, 0.098, 0.41, STEEL, 7)
            cylinder(a, 32.54, b, 0.141, 0.261, BEACON, 8)
        for s in (-1, 1):
            beam((u + s * 0.351, 13.09, z + 1.561), (u + s * 0.351, 32.696, z + 1.055), 0.039, STRIPE, 5)
        for j in range(36):
            box(u, 13.64 + j * 0.534, z + 1.543 - j * 0.0137, 0.691, 0.061, 0.076, IVORY)
    for s in (-1, 1):
        # Split-level brass return with elbow bends above the loading arcade.
        z1 = z + s * 9.691
        beam((x - 8.308, 10.977, z1), (x + 8.308, 10.977, z1), 0.258, 'e2a04b', 10)
        for j in range(-4, 5):
            u = x + j * 1.891
            beam((u - 0.104, 10.977, z1), (u + 0.104, 10.977, z1), 0.319, IRON_RED, 10)
        for k in (-1, 1):
            u = x + k * 8.262
            beam((u, 10.977, z1), (u, 14.781, z1), 0.255, 'e2a04b', 10)
            beam((u, 14.781, z1), (u, 14.781, z + 4.47 * s), 0.258, 'e2a04b', 10)
            beam((u, 14.781, z + 4.47 * s), (u, 13.01, z + 4.47 * s), 0.258, IRON_RED, 10)
            box(u, 14.794, z1, 0.514, 0.519, 0.524, OXIDE)
