"""Civic landmarks. The observatory clock, computer centre and radio mast
all read in profile, from the street, from the water and from the air.
"""

from math import cos, sin, pi, tau

import geometry as g
from geometry import box, beam, cylinder, ring, ball, block, air_block
from atelier import Face, IVORY, LAMP, TURQUOISE, SILVER, BRASS
from elevations import arched, hip, build as building
from streets import planter

LIMESTONE = 'fff4db'
WARM = 'ffe6c1'
GOLD = 'cf9652'
SLATE = '465b8c'
ROSE = '916280'
MIDNIGHT = '293b60'
STEEL = '657d99'
BLUE = '5f99c8'
MINT = '6dc4da'
FROST = 'f4faff'
ION = '+4ceaff'
SOFT = '+fff3c6'


def emblem(face, u, y, out, size, color, sides=4):
    points = [
        face.at(
            u + (1 if j % 2 == 0 else 0.31) * size * cos(pi * j / sides),
            y + (1 if j % 2 == 0 else 0.31) * size * sin(pi * j / sides),
            out,
        )
        for j in range(2 * sides)
    ]
    points.append(face.at(u, y, out))
    g.emit(points, [(j, (j + 1) % (2 * sides), 2 * sides) for j in range(2 * sides)], color)


def rose_window(f, y):
    f.tube((0, y, -0.14), (0, y, 0.144), 2.18, LIMESTONE, 32)
    f.disc(0, y, 0.152, 2.014, SLATE, 32)
    for n in range(12):
        a = n * pi / 6
        u, b = cos(a), sin(a)
        f.disc(1.264 * u, y + 1.264 * b, 0.173, 0.52, IVORY, 16)
        f.disc(1.264 * u, y + 1.264 * b, 0.184, 0.419, BLUE if n % 2 else MINT, 12)
        f.stroke(0.58 * u, y + 0.58 * b, 1.83 * u, y + 1.83 * b, 0.198, 0.067, LIMESTONE)
        f.disc(1.264 * u, y + 1.264 * b, 0.211, 0.141, SOFT, 8)
    f.disc(0, y, 0.217, 0.81, GOLD, 18)
    f.disc(0, y, 0.227, 0.711, SLATE, 18)
    emblem(f, 0, y, 0.242, 0.64, SOFT)


def cloister(face, axis):
    # The gate and two lancets frame a glazed rose. Both axes have stone returns.
    f = face
    run = 11.83 if not axis else 7.79
    f.lip(0, 2.41, -0.24, run + 0.78, 4.43, 0.29, 'edd29e')
    for i in (-1, 1):
        u = i * run * 0.39
        for j in range(2):
            k = u + i * (j - 0.5) * 1.78 if not axis else u
            if axis and j:
                break
            arched(f, k, 2.51, 1.49, 3.41, BLUE, LIMESTONE, GOLD)
            f.ink(k, 2.31, 0.056, 0.073, 1.88, GOLD)
            f.lip(k, 0.851, 0.067, 1.65, 0.23, 0.55, LIMESTONE)
        f.lip(2.01 * i, 2.49, 0.26, 0.74, 4.8, 0.88, LIMESTONE)
        for y in (0.46, 3.91, 4.36):
            f.lip(2.01 * i, y, 0.35, 0.976, 0.209, 0.904, GOLD if y == 3.91 else IVORY)
        f.lip(2.01 * i, 2.80, 0.787, 0.345, 1.391, 0.256, SLATE)
        f.ink(2.01 * i, 2.96, 0.937, 0.248, 0.871, LAMP)
    f.lip(0, 4.77, 0.34, 5.71, 0.485, 1.155, LIMESTONE)
    f.lip(0, 4.861, 0.368, 5.87, 0.153, 1.31, GOLD)
    arched(f, 0, 2.325, 3.29, 4.01, '5f99c8', IVORY, GOLD)
    f.ink(0, 1.576, 0.107, 2.75, 2.612, '775168')
    for i in (-1, 1):
        f.ink(i * 0.693, 1.605, 0.127, 1.28, 2.456, '9f665d')
        f.ink(i * 0.693, 1.697, 0.141, 1.061, 1.715, SLATE)
        f.ink(i * 0.693, 1.697, 0.167, 0.947, 1.609, BLUE)
        f.ink(i * 0.693, 1.697, 0.177, 0.072, 1.61, IVORY)
        f.ink(i * 0.141, 1.25, 0.194, 0.093, 0.47, BRASS)
    f.lip(0, 0.121, 0.268, 4.72, 0.21, 0.967, WARM)
    f.lip(0, 0.225, 0.166, 4.12, 0.153, 0.824, IVORY)
    f.lip(0, 4.61, 0.953, 3.069, 0.561, 0.161, IVORY)
    f.type(0, 4.619, 1.048, 'T R I N I T Y', 0.498, '775168')
    for s in (-1, 1):
        emblem(f, s * 1.226, 4.635, 1.056, 0.144, GOLD)


def clock_face(f, y):
    f.tube((0, y, -0.141), (0, y, 0.307), 3.59, ROSE, 48)
    f.tube((0, y, 0.298), (0, y, 0.41), 3.412, GOLD, 48)
    f.disc(0, y, 0.424, 3.22, SLATE, 48)
    f.disc(0, y, 0.447, 3.07, '+fff9da', 48)
    f.disc(0, y, 0.453, 2.29, GOLD, 48)
    f.disc(0, y, 0.46, 2.212, LIMESTONE, 48)
    for j in range(60):
        a = j * pi / 30
        i, k = cos(a), sin(a)
        r = 2.493 if j % 5 == 0 else 2.806
        if j % 15 == 0:
            symbol = {0: 'III', 15: 'XII', 30: 'IX', 45: 'VI'}[j]
            f.type(i * 2.661, y + k * 2.661, 0.501, symbol, 0.625, MIDNIGHT)
        else:
            f.stroke(i * r, y + k * r, i * 2.89, y + k * 2.89, 0.49, 0.177 if j % 5 == 0 else 0.046, MIDNIGHT)
    for j in range(8):
        a = pi / 4 * j
        emblem(f, cos(a) * 1.935, y + sin(a) * 1.935, 0.51, 0.188, BRASS)
    for dx, dy, w, out in ((-1.28, 0.794, 0.222, 0.551), (1.763, 1.329, 0.117, 0.644)):
        f.tube((-0.18 * dx, y - 0.18 * dy, out), (dx, y + dy, out), w * 0.5, MIDNIGHT, 8)
        f.disc(dx * 0.86, y + dy * 0.86, out + w * 0.5, w, MIDNIGHT, 7)
    f.tube((0, y, 0.486), (0, y, 0.808), 0.316, ROSE, 14)
    f.disc(0, y, 0.82, 0.212, BRASS, 12)


def clock_campus(x, z):
    block(x, 6, z, 20, 12, 15)
    air_block(x, 0, z, 20.32, 5.6, 15.72)
    air_block(x, 5.42, z, 16.62, 7.96, 14.14)
    for y, h, w, d, c in (
        (0, 5, 20, 15, WARM),
        (0.096, 0.436, 20.55, 15.46, LIMESTONE),
        (4.91, 0.41, 20.56, 15.5, LIMESTONE),
        (5.318, 0.14, 20.14, 15.3, GOLD),
        (5.39, 7.16, 16.25, 13.57, LIMESTONE),
        (12.32, 0.373, 17.06, 14.07, WARM),
        (12.67, 0.16, 17.28, 14.37, GOLD),
        (12.814, 0.43, 17.67, 14.66, LIMESTONE),
    ):
        box(x, y + h * 0.5, z, w, h, d, c)
    hip(x, 13.216, z, 17.94, 14.69, 2.07, 10.84, 8.96, SLATE)
    for angle in range(4):
        cloister(Face.on(x, z, 20.25, 15.25, angle), angle % 2)
        face = Face.on(x, z, 16.50, 13.82, angle)
        if angle % 2 == 0:
            rose_window(face, 9.27)
            positions = (-5.436, -3.407, 3.407, 5.436)
        else:
            positions = (-3.74, -1.248, 1.248, 3.74)
        for u in positions:
            arched(face, u, 8.981, 1.69, 5.113, BLUE, IVORY, GOLD)
            face.ink(u, 8.37, 0.054, 0.088, 3.086, IVORY)
            face.ink(u, 7.34, 0.068, 1.48, 0.114, GOLD)
            face.ink(u, 8.9, 0.068, 1.48, 0.114, GOLD)
        for s in (-1, 1):
            u = 2.62 * s
            face.lip(u, 8.911, 0.054, 0.293, 6.681, 0.432, WARM)
            face.lip(u, 6.077, 0.089, 0.416, 0.744, 0.457, GOLD)
    # Four separate bell turrets, with arrow windows and ribbed conical caps.
    for sx in (-1, 1):
        for sz in (-1, 1):
            a, b = x + 8.116 * sx, z + 6.16 * sz
            air_block(a, 4.79, b, 4.03, 11.75, 4.03)
            air_block(a, 16.54, b, 2.48, 5.14, 2.48)
            for y, r, h, c in (
                (0.13, 1.919, 16.49, LIMESTONE),
                (0.15, 2.18, 0.866, WARM),
                (5, 2.079, 0.397, GOLD),
                (5.41, 2.14, 0.225, LIMESTONE),
                (12.276, 2.16, 0.294, GOLD),
                (12.565, 2.213, 0.326, WARM),
                (16.32, 2.31, 0.449, GOLD),
                (16.759, 2.442, 0.172, LIMESTONE),
            ):
                cylinder(a, y, b, r, h, c, 10, a=pi / 10)
            for i in range(10):
                theta = pi / 10 + i * tau / 10
                xx, zz = a + sin(theta) * 1.849, b + cos(theta) * 1.849
                f = Face(xx, zz, theta)
                f.ink(0, 14.647, 0, 0.676, 2.14, SLATE)
                f.ink(0, 14.65, 0.023, 0.454, 1.931, BLUE)
                f.disc(0, 15.663, 0.01, 0.33, SLATE, 10)
                f.ink(0, 14.68, 0.047, 0.068, 2.150, GOLD)
                if i % 2 == 0:
                    f.ink(0, 9.177, 0.019, 0.609, 3.556, SLATE)
                    f.ink(0, 9.177, 0.039, 0.422, 3.379, MINT)
                    f.ink(0, 9.177, 0.059, 0.096, 3.45, GOLD)
                top = Face(a, b, theta)
                top.tube((0, 16.923, 2.304), (0, 23.886, 0.049), 0.04, GOLD)
            cylinder(a, 16.913, b, 2.37, 7.01, SLATE, 10, 0.06, pi / 10)
            cylinder(a, 17.837, b, 2.14, 0.103, GOLD, 10, 2.08, pi / 10)
            cylinder(a, 23.7, b, 0.085, 1.56, GOLD, 8)
            ball(a, 24.18, b, 0.192, 0.23, 0.193, BRASS)
    air_block(x, 13.22, z, 10.33, 10.39, 9.48)
    air_block(x, 23.55, z, 6.46, 7.174, 6.134)
    box(x, 18.18, z, 9.36, 10.47, 8.774, WARM)
    for side in range(4):
        face = Face.on(x, z, 9.596, 9.02, side)
        for sign in (-1, 1):
            face.lip(sign * 3.933, 18.48, 0.154, 0.675, 8.44, 0.496, LIMESTONE)
            face.lip(sign * 3.933, 22.533, 0.26, 0.849, 0.578, 0.633, GOLD)
        clock_face(face, 18.83)
    box(x, 23.23, z, 10.26, 0.54, 9.72, LIMESTONE)
    box(x, 23.635, z, 10.532, 0.29, 10.039, GOLD)
    hip(x, 23.781, z, 10.75, 10.211, 6.331, 3.481, 3.27, SLATE)
    for sign in (-1, 1):
        for side in (-1, 1):
            for d in (-1, 0, 1):
                beam(
                    (x + sign * 5.337 + d * 0.101, 23.81, z + side * 5.091),
                    (x + sign * 1.711 + d * 0.101, 30.131, z + side * 1.629),
                    0.052,
                    GOLD if not d else MIDNIGHT,
                    6,
                )
    for k in range(1, 4):
        t = k * 0.215
        # Horizontal flashing wraps the slate crown and softens its far silhouette.
        hip(
            x,
            23.78 + 6.33 * t,
            z,
            10.89 - 7.27 * t,
            10.35 - 6.94 * t,
            0.095,
            10.77 - 7.27 * t,
            10.23 - 6.94 * t,
            '344662',
        )
    air_block(x, 30.422, z, 3.666, 4.471, 3.614)
    air_block(x, 34.806, z, 1.831, 2.174, 1.833)
    box(x, 30.228, z, 3.694, 0.245, 3.46, GOLD)
    for sign in (-1, 1):
        for side in (-1, 1):
            cylinder(x + sign * 1.144, 30.314, z + side * 1.103, 0.189, 2.16, LIMESTONE, 8)
    cylinder(x, 30.806, z, 1.093, 1.316, BRASS, 16, 0.691)
    cylinder(x, 30.711, z, 1.132, 0.193, GOLD, 16)
    ball(x, 30.559, z, 0.169, 0.224, 0.172, BRASS)
    cylinder(x, 32.397, z, 2.322, 0.242, GOLD, 8)
    cylinder(x, 32.569, z, 2.257, 4.4, SLATE, 8, 0.063)
    ball(x, 37, z, 0.262, 0.252, 0.262, BRASS)
    cylinder(x, 36.815, z, 0.101, 2.243, BRASS, 8)
    box(x, 38.339, z, 1.218, 0.201, 0.21, BRASS)


def fountain(x, z):
    block(x, 0.55, z, 11.9, 1.15, 11.9)
    air_block(x, 0, z, 12.57, 1.09, 12.57)
    air_block(x, 1, z, 4.44, 6.48, 4.44)
    for y, r, h, tint in [
        (0.024, 6.45, 0.251, 'e1cdb4'),
        (0.262, 6.14, 0.453, WARM),
        (0.713, 6.31, 0.169, IVORY),
        (0.852, 6.12, 0.122, GOLD),
        (0.95, 5.84, 0.055, '55c9da'),
        (1, 2.24, 0.341, IVORY),
        (1.32, 1.75, 0.312, GOLD),
        (3.18, 2.55, 0.111, IVORY),
        (3.28, 2.487, 0.149, '69d9d3'),
    ]:
        cylinder(x, y, z, r, h, tint, 44)
    cylinder(x, 1.621, z, 1.187, 1.16, LIMESTONE, 18, 0.602)
    cylinder(x, 2.77, z, 0.605, 0.448, WARM, 22, 2.47)
    cylinder(x, 3.43, z, 0.713, 1.14, IVORY, 18, 0.47)
    cylinder(x, 4.541, z, 0.47, 0.481, WARM, 18, 1.32)
    cylinder(x, 4.985, z, 1.386, 0.162, GOLD, 22)
    cylinder(x, 5.118, z, 1.276, 0.065, '55c9da', 24)
    for i in range(16):
        a = i * pi / 8

        # Tangent directions change throughout the three arcs on each jet.
        def water(t):
            h = 5.15 + 2.44 * t - 6.53 * t * t
            r = 0.86 + 4.42 * t
            return x + r * cos(a), h, z + r * sin(a)

        for j in range(7):
            beam(water(j / 7), water((j + 1) / 7), 0.054 if i % 2 else 0.078, 'b1faff', 6)
        ball(*water(1), 0.218, 0.213, 0.217, '+85fbff')
        px, pz = x + 6.137 * cos(a), z + 6.137 * sin(a)
        cylinder(px, 0.334, pz, 0.314, 0.716, IVORY, 9)
        cylinder(px, 1.037, pz, 0.361, 0.144, GOLD, 9)
        if i % 2 == 0:
            ball(px, 1.329, pz, 0.239, 0.271, 0.239, SOFT)
        else:
            for j in range(4):
                b = a + 0.087 * j
                r = 2.231 + 0.46 * j
                ball(x + cos(b) * r, 1.027, z + sin(b) * r, 0.189, 0.04, 0.217, '53c2ba')
    for r, c in ((1.397, GOLD), (1.581, '+85fbff')):
        ring(x, 6.943, z, r, 0.061, c, True, 28)
    for i in range(3):
        a = i * tau / 3
        ball(x + 0.46 * cos(a), 6.276, z + 0.46 * sin(a), 0.221, 0.931, 0.228, '+85fbff')
    for k in range(8):
        a = k * tau / 8
        planter(x + 10.5 * cos(a), z + 10.5 * sin(a), 'plum', 1.14)


def guideway():
    for sign in (-1, 1):
        z = sign * 36
        for pos in (-16, 16, 39, -39):
            box(pos, 5.4, z, 1.18, 10.81, 1.06, 'a2c2d7')
            block(pos, 5.4, z, 1.18, 10.81, 1.06)
            air_block(pos, 0, z, 1.231, 10.501, 1.113)
            for side in (-1, 1):
                beam((pos, 8.26, z), (pos + 1.827 * side, 10.668, z), 0.219, FROST)
            box(pos, 0.481, z, 1.441, 0.965, 1.252, STEEL)
            box(pos, 1.14, z, 1.353, 0.205, 1.231, ION)
            box(pos, 10.214, z, 4.264, 0.279, 1.51, STEEL)
        air_block(0, 10.49, z, 152, 0.977, 2.78)
        box(0, 11, z, 152, 0.8, 2.37, IVORY)
        box(0, 10.861, z, 152, 0.247, 2.58, ION)
        box(0, 10.499, z, 152, 0.241, 1.638, MIDNIGHT)
        for s in (-1, 1):
            box(0, 11.41, z + s * 0.716, 152, 0.124, 0.111, STEEL)
            box(0, 11.38, z + s * 1.264, 152, 0.184, 0.115, STEEL)
            for k in range(-12, 13):
                box(6 * k, 10.823, z + s * 1.12, 0.182, 0.918, 0.443, SILVER)
            f = Face(0, z + s * 1.361, 0 if s > 0 else pi)
            f.lip(0, 10.412, 0.057, 11.52, 1.409, 0.33, MIDNIGHT)
            f.type(0, 10.419, 0.241, 'M I L L E N N I U M    /    R A I L', 0.811, SOFT)
            f.ink(0, 9.82, 0.241, 11.33, 0.066, ION)
            for k in (-1, 1):
                f.lip(5.911 * k, 10.426, 0.017, 0.519, 1.447, 0.441, '1382db')
                f.ink(5.911 * k, 10.427, 0.25, 0.29, 0.669, ION)


def audit(x, z):
    building('millennium', x, z, 19, 19, 31, [0, 1, 2, 3], 61, 'S E M I N A R')
    # Tapered technical towers flank an airborne accounting console.
    for sign in (-1, 1):
        for cross in (-1, 1):
            bx, bz = x + 9.172 * sign, z + 7.891 * cross
            height = 36.37 if sign * cross == 1 else 33.58
            air_block(bx, 4.03, bz, 2.71, height - 4.03, 3.528)
            box(bx, height * 0.5 + 2, bz, 2.59, height - 4, 3.478, 'cad9fc')
            box(bx, height * 0.5 + 1.87, bz, 2.86, height - 5.4, 1.416, MIDNIGHT)
            box(bx, height * 0.5 + 1.582, bz, 2.947, height - 6.55, 0.388, ION)
            box(bx, height - 0.26, bz, 2.73, 0.372, 3.56, TURQUOISE)
            for k in range(7):
                y = 6.61 + 3.68 * k
                box(bx, y, bz, 2.937, 0.209, 3.497, FROST)
            for side in (-1, 1):
                box(bx + 0.717 * side, height + 0.819, bz, 0.18, 2.317, 2.35, FROST)
            flank = Face(bx, bz + cross * 1.773, 0 if cross == 1 else pi)
            flank.ink(0, height * 0.51 + 2.017, 0.017, 1.518, height - 6.911, '4785b2')
            for j in range(6):
                y = 8.31 + 3.68 * j
                flank.lip(0, y, 0.065, 1.822, 0.19, 0.247, MIDNIGHT)
                flank.ink(0, y + 0.013, 0.201, 1.692, 0.095, ION if j % 3 == 2 else FROST)
                for k in (-1, 1):
                    flank.ink(k * 0.82, y + 1.16, 0.047, 0.122, 1.266, MIDNIGHT)
    for side in range(4):
        face = Face.on(x, z, 19.56, 19.56, side)
        face.lip(0, 29.543, 0.202, 10.82, 2.82, 0.636, MIDNIGHT)
        face.type(0, 29.64, 0.566, 'S E M I N A R', 1.575, ION)
        face.ink(0, 28.312, 0.552, 10.67, 0.098, '1382db')
        for s in (-1, 1):
            face.lip(s * 5.84, 29.51, 0.222, 0.284, 2.765, 0.693, ION)
    for y, r in ((37.48, 10.61), (38.671, 8.73), (50.72, 5.838)):
        ring(x, y, z, r, 0.137, ION, False, 52)
    air_block(x, 39.312, z, 8.78, 11.26, 2.0)
    box(x, 44.927, z, 8.119, 10.864, 1.492, 'eba946')
    box(x, 44.927, z, 8.414, 10.605, 1.424, FROST)
    for sign in (-1, 1):
        face = Face(x, z + sign * 0.754, 0 if sign == 1 else pi)
        face.lip(0, 47.951, 0.059, 7.409, 3.033, 0.287, MIDNIGHT)
        face.type(0, 47.978, 0.21, '- 9999', 1.937, '+ffee72')
        for i in range(-1, 2):
            for j in range(3):
                face.lip(
                    i * 2.233,
                    40.769 + j * 2.069,
                    0.082,
                    1.738,
                    1.479,
                    0.39,
                    '+ffe275' if j < 2 or i else TURQUOISE,
                )
    guideway()


def broadcast(x, z):
    block(x, 1.9, z, 17, 4, 16)
    air_block(x, 0, z, 17, 4.37, 16)
    air_block(x, 4.31, z, 7.517, 8.4, 7.517)
    air_block(x, 12.43, z, 10.4, 5.41, 10.4)
    air_block(x, 17.84, z, 3.99, 22.8, 3.99)
    cylinder(x, 0, z, 9.35, 3.977, '2e6aba', 8, 7.63, pi / 8)
    cylinder(x, 0.381, z, 8.78, 2.71, '4785b2', 8, 8.97, pi / 8)
    for y, r, h, c in (
        (0.12, 9.366, 0.354, MIDNIGHT),
        (3.101, 9.051, 0.324, TURQUOISE),
        (3.811, 8.79, 0.266, 'a6d9fc'),
        (4.119, 7.981, 0.211, FROST),
    ):
        cylinder(x, y, z, r, h, c, 8, a=pi / 8)
    for k in range(8):
        a = k * pi / 4
        f = Face(x, z, a)
        f.tile(0, 2.614, 8.663, 5.376, 0.821, 0.288, MIDNIGHT)
        f.type(0, 2.631, 8.846, 'ON AIR    /    88.8', 0.503, '+fff3c6')
        f.tile(0, 1.267, 8.686, 2.895, 1.843, 0.357, '5973c2')
        for side in (-1, 1):
            f.ink(side * 0.673, 1.421, 8.881, 1.17, 1.432, '1b627b')
            f.ink(side * 0.144, 1.167, 8.899, 0.078, 0.531, TURQUOISE)
            f.tube((side * 3.489, 0.23, 8.747), (side * 3.108, 4.082, 7.657), 0.132, FROST)
    cylinder(x, 4, z, 2.272, 29.326, '5973c2', 12, 0.871)
    for i in range(6):
        theta = i * pi / 3

        def point(j, k):
            radial = 5.91 - j * 0.671 if j < 6 else 1.889
            return x + radial * cos(theta + k), 4.304 + j * 4.533, z + radial * sin(theta + k)

        for j in range(7):
            beam(point(j, 0), point(j + 1, 0), 0.227, IVORY)
            beam(point(j, 0), point(j + 1, pi / 3), 0.097, SILVER)
            beam(point(j, 0.0), point(j, pi / 3), 0.111, '2e6aba')
    for k, y in enumerate((12.621, 22.089, 31.913)):
        radius = 5.73 - k * 0.994
        cylinder(x, y, z, radius * 0.715, 1.268, FROST, 20, radius)
        cylinder(x, y + 1.261, z, radius, 1.817, '4785b2', 20, radius * 0.949)
        cylinder(x, y + 3.033, z, radius, 0.362, FROST, 20)
        for j in range(16):
            a = j * pi / 8
            f = Face(x, z, a)
            f.tile(0, y + 2.111, radius - 0.047, 0.128, 1.824, 0.263, IVORY)
        ring(x, y + 1.303, z, radius + 0.087, 0.103, ION, False, 32)
        ring(x, y + 3.526, z, radius + 0.266, 0.082, TURQUOISE, False, 32)
    for i in range(12):
        cylinder(
            x,
            34.67 + i * 1.175,
            z,
            1.174 - 0.076 * i,
            1.227,
            FROST if i % 2 else '2e6aba',
            12,
            1.098 - 0.076 * i,
        )
    for j in range(6):
        a = j * pi / 3
        beam(
            (x + 0.986 * cos(a), 35.02, z + 0.986 * sin(a)),
            (x + 1.457 * cos(a), 40.53, z + 1.457 * sin(a)),
            0.116,
            TURQUOISE,
        )
    ball(x, 48.91, z, 0.557, 0.589, 0.553, '+fa4197')
    # Segmented signal lights spiral up between the observation decks.
    for i in range(38):
        a = 0.33 * i
        radius = 6.38 - 0.061 * i
        box(
            x + cos(a) * radius,
            5.91 + i * 0.737,
            z + sin(a) * radius,
            0.69,
            0.34,
            1.123,
            '+f35db3' if i % 5 == 0 else ION,
            a=-a,
        )
