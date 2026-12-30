"""Sandstone, enamel and copper. The north bank and the beach hotel share
a muted turquoise stripe, a pair of sun discs and carved geometric trims.
"""

from math import cos, sin, pi, tau
import geometry as g
from geometry import air_block, block, box, cylinder, beam
from atelier import Face, IVORY, LAMP, BRASS, INK, SILVER
from civic import emblem
from elevations import hip
from streets import planter
from closeups import exchange

SAND = 'ffe1ae'
SHELL = 'fffaf0'
GOLD = 'df9757'
CINNABAR = 'ef975e'
CORAL = 'e7795d'
MARINE = '216382'
POOL = '55c9da'
GLASS = '4a9eb0'
BLUE = '146282'
PINK = '+ff587d'
SIGN = '+fff3c6'


def sun(f, x, y, out, r):
    f.disc(x, y, out, r, 'ffc532', 24)
    f.disc(x, y, out + 0.015, r * 0.74, GOLD, 24)
    for j in range(12):
        a = j * tau / 12
        f.stroke(
            x + r * 0.818 * cos(a),
            y + r * 0.818 * sin(a),
            x + r * 1.11 * cos(a),
            y + r * 1.11 * sin(a),
            out + 0.023,
            0.094 * r,
            IVORY,
        )
    emblem(f, x, y, out + 0.032, r * 0.718, SIGN)


def lotus(x, z):
    # Moorish tapered shafts with paired golden spools and a flared capital.
    cylinder(x, 0.046, z, 0.613, 0.524, GOLD, 16)
    cylinder(x, 0.524, z, 0.684, 0.256, IVORY, 16, 0.601)
    cylinder(x, 0.737, z, 0.489, 6.845, SHELL, 16, 0.34)
    for i in range(8):
        a = i * pi / 4
        beam(
            (x + 0.467 * cos(a), 1.2, z + 0.467 * sin(a)),
            (x + 0.341 * cos(a), 7.654, z + 0.341 * sin(a)),
            0.032,
            SAND,
            5,
        )
    for y, r in ((0.82, 0.559), (1.166, 0.514), (7.544, 0.415), (8.031, 0.652)):
        cylinder(x, y, z, r, 0.13, BRASS, 16)
    cylinder(x, 7.652, z, 0.353, 0.581, MARINE, 16, 0.718)
    cylinder(x, 8.187, z, 0.738, 0.377, GOLD, 16, 0.811)
    box(x, 8.649, z, 1.625, 0.378, 1.536, IVORY)


def bank(x, z):
    block(x, 6, z, 20, 12, 17)
    air_block(x, 0, z, 20.42, 8.76, 15.47)
    air_block(x, 8.768, z, 21.87, 2.51, 20.521)
    air_block(x, 11.132, z, 15.85, 2.189, 14.68)
    air_block(x, 13.287, z, 7.63, 1.63, 5.3)
    air_block(x, 14.917, z, 6.94, 5.81, 0.761)
    box(x, 4.41, z, 20, 8.829, 15, 'f4bb74')
    for k in (-1, 1):
        # Leave the centre of the portico clear for F01's live door and rewards.
        for u in (-8.644, -6.157, -3.665, 3.665, 6.157, 8.644):
            lotus(x + u, z + k * 9.073)
            air_block(x + u, 0, z + k * 9.073, 1.041, 8.63, 1.041)
        f = Face(x, z + k * 7.503, 0 if k == 1 else pi)
        f.lip(0, 0.397, 0.227, 20, 0.722, 0.578, SAND)
        f.lip(0, 8.405, 0.877, 20.899, 0.436, 2.48, GOLD)
        for j in range(-4, 5):
            a = j * 2.099
            f.lip(a, 4.489, 0.119, 1.743, 7.605, 0.338, MARINE)
            f.ink(a, 4.425, 0.298, 1.611, 7.117, GLASS)
            for i in range(3):
                y = 1.608 + i * 2.443
                f.ink(a, y + 0.17, 0.32, 1.664, 0.071, IVORY)
                f.ink(a, y + 0.91, 0.32, 1.664, 0.091, GOLD)
            f.ink(a, 4.48, 0.34, 0.078, 7.01, SAND)
        f.lip(0, 2.16, 0.368, 4.991, 4.078, 0.487, GOLD)
        f.lip(0, 2.187, 0.54, 4.494, 3.78, 0.288, MARINE)
        exchange(f, k==1)
        sun(f, 0, 5.93, 0.397, 1.417)
        f.lip(0, 9.782, 0.722, 21.109, 2.407, 3.677, IVORY)
        f.lip(0, 9.797, 2.543, 20.152, 1.794, 0.213, MARINE)
        f.ink(0, 9.79, 2.668, 19.86, 1.586, SAND)
        f.type(0, 9.829, 2.716, 'ABYDOS  BANK', 2.103, MARINE)
        for j in (-1, 1):
            f.lip(0, 9.78 + j * 1.096, 2.49, 21.522, 0.17, 0.613, GOLD)
            sun(f, 8.388 * j, 9.79, 2.699, 0.636)
    for k in (-1, 1):
        f = Face(x + k * 10, z, k * pi * 0.5)
        f.lip(0, 4.687, 0.083, 14.462, 8.194, 0.247, SAND)
        f.lip(0, 9.735, 0.148, 12.974, 2.326, 0.452, IVORY)
        for j in range(-2, 3):
            u = j * 2.588
            f.lip(u, 4.575, 0.276, 1.938, 5.991, 0.212, BLUE)
            f.ink(u, 4.582, 0.404, 1.668, 5.668, GLASS)
            f.ink(u, 4.581, 0.419, 0.076, 5.722, GOLD)
            for h in (2.577, 4.573, 6.566):
                f.ink(u, h, 0.431, 1.692, 0.119, IVORY)
        for i in range(7):
            sun(f, (i - 3) * 1.777, 9.711, 0.412, 0.418)
    box(x, 10.984, z, 21.411, 0.372, 20.94, SAND)
    # Broad terracotta tiers are tapered in both directions.
    for i in range(4):
        h = 11.158 + i * 0.656
        w, d = 20.899 - i * 3.587, 20.276 - i * 3.174
        hip(x, h, z, w, d, 0.584, w - 3.586, d - 3.175, CINNABAR)
        box(x, h + 0.606, z, w - 3.523, 0.135, d - 3.121, IVORY if i % 2 else GOLD)
    for i in (-1, 1):
        cylinder(x + 2.144 * i, 13.758, z, 0.261, 2.098, BRASS, 10)
        beam((x + 2.144 * i, 13.891, z), (x, 17, z), 0.098, BLUE)
    cylinder(x, 13.791, z, 2.171, 1.134, SAND, 18, 1.042)
    beam((x, 17.262, z - 0.324), (x, 17.262, z + 0.324), 3.429, MARINE, 44)
    for k in (-1, 1):
        f = Face(x, z + k * 0.326, pi if k < 0 else 0)
        f.disc(0, 17.262, 0.024, 3.211, 'ffc532', 44)
        f.disc(0, 17.262, 0.042, 2.855, GOLD, 44)
        f.type(0, 17.262, 0.088, 'B', 5.241, SIGN)
        for i in range(32):
            a = i * tau / 32
            f.stroke(
                2.911 * cos(a),
                17.262 + 2.911 * sin(a),
                3.146 * cos(a),
                17.262 + 3.146 * sin(a),
                0.074,
                0.073,
                SHELL,
            )


def parasol(x, z, h, r, tint):
    cylinder(x, h - 2.41, z, 0.073, 3.086, '98754e', 8)
    for i in range(14):
        c = IVORY if i % 2 else tint
        a, b = i * pi / 7, (i + 1) * pi / 7

        def pt(theta, rad, y):
            return x + cos(theta) * rad, h + y, z + sin(theta) * rad

        pts = [
            (x, h + 0.731, z),
            pt(a, r * 0.59, 0.495),
            pt(b, r * 0.59, 0.495),
            pt(a, r, 0),
            pt(b, r, 0),
            pt(a, r, -0.157),
            pt(b, r, -0.157),
        ]
        g.emit(pts, [(0, 2, 1), (1, 2, 4, 3), (3, 4, 6, 5)], c)
        # Thin lining under the canvas seen by the shoulder camera below.
        g.emit([(px, y - 0.037, pz) for px, y, pz in pts[:5]], [(0, 1, 2), (1, 3, 4, 2)], c)
        beam((x, h + 0.029, z), pt(a, r * 0.843, 0.165), 0.024, INK, 5)
    cylinder(x, h + 0.702, z, 0.133, 0.152, GOLD, 9)


def resort(x, z):
    block(x, 6, z, 19, 12, 15)
    for k in range(4):
        width = 18.785 - 1.95 * k
        depth = 14.728 - k * 0.685
        floor = 0.087 + 3.096 * k
        air_block(x, floor, z, width + 0.92, 3.179, depth + 1.57)
        box(x, floor + 1.456, z, width, 2.919, depth, SHELL)
        for side in range(4):
            f = Face.on(x, z, width, depth, side)
            span = width if side % 2 == 0 else depth
            count = round(span / 2.937)
            for j in range(count):
                u = (j + 0.5 - count / 2) * span / count
                f.lip(u, floor + 1.453, 0.071, span / count - 0.217, 2.543, 0.194, BLUE)
                f.ink(u, floor + 1.469, 0.19, span / count - 0.406, 2.329, '4097d0')
                f.ink(u, floor + 1.46, 0.201, 0.071, 2.369, SHELL)
                f.ink(u, floor + 1.91, 0.217, span / count - 0.279, 0.063, SHELL)
                if (j + k) % 4 == 1:
                    f.lip(u, floor + 2.257, 0.19, span / count - 0.32, 0.782, 0.208, CORAL)
                    for m in range(4):
                        f.ink(u, floor + 1.988 + 0.17 * m, 0.305, span / count - 0.519, 0.053, GOLD)
                if k:
                    f.tile(u, floor + 0.44, 0.719, span / count - 0.084, 0.794, 0.075, '42b1b8')
                    f.ink(u, floor + 0.681, 0.768, span / count - 0.128, 0.067, IVORY)
                    f.tile(u, floor + 0.871, 0.721, span / count, 0.084, 0.117, IVORY)
                    f.tile(u - span / count * 0.492, floor + 0.398, 0.707, 0.077, 0.879, 0.116, SILVER)
            if not k:
                f.tile(0, 2.669, 0.941, span - 0.397, 0.198, 1.529, CORAL)
                f.ink(0, 2.668, 1.721, span - 0.489, 0.052, LAMP)
        box(x, floor + 2.897, z, width + 1.836, 0.167, depth + 1.627, IVORY)
        box(x, floor + 3.057, z, width + 1.747, 0.166, depth + 1.596, CORAL)
    # Rooftop sun deck and lap pool.
    y = 12.491
    box(x, y + 0.055, z, width + 1.5, 0.092, depth + 1.21, 'f1ba84')
    box(x, y + 0.166, z, 5.872, 0.213, 9.417, IVORY)
    box(x, y + 0.241, z, 5.533, 0.093, 9.138, POOL)
    for k in range(9):
        box(x, y + 0.322, z + (k - 4) * 0.92, 5.31, 0.033, 0.051, 'b1faff')
    for s in (-1, 1):
        for j in (-1, 0, 1):
            parasol(x + 5.22 * s, z + j * 3.464, y + 2.461, 1.521, CORAL if j else BLUE)
            box(x + 4.316 * s, y + 0.459, z + j * 3.446, 0.774, 0.166, 1.928, IVORY)
        f = Face(x, z + s * 6.116, 0 if s == 1 else pi)
        air_block(f.x, y + 0.872, f.z, 11.4, 2.29, 0.24)
        f.tile(0, y + 1.99, 0, 11.382, 2.14, 0.169, BLUE)
        f.type(0, y + 2.024, 0.123, 'A B Y D O S', 2.137, SIGN)
        f.ink(0, y + 1.132, 0.103, 11.228, 0.105, PINK)
        for j in (-1, 1):
            f.tile(j * 4.8, y + 0.776, 0, 0.188, 1.497, 0.158, CORAL)
    for i in (-1, 1):
        for j in (-1, 1):
            planter(x + i * 10.9, z + j * 8.97, 'palm', 1.37)
