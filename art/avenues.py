"""Small-scale road furniture and built-up guideways for the academy avenues."""

from math import sin, cos, pi, tau
import geometry as g
from atelier import Face, INK, SHADE, SILVER, PALE, IVORY, BRASS, LAMP, TURQUOISE
from marquee import logo

WIRE = '344662'
METAL = '657d99'
WOOD = 'db985a'
LEMON = 'ffcb4b'
GO = '+4deaba'
STOP = '+ff5c71'
OCEAN = '146282'


def paint(x, z, w, d, c, y=0.011):
    """One top face per inlaid stripe, no hidden boxes or long thin end faces."""
    g.emit(
        [
            (x - w / 2, y, z - d / 2),
            (x - w / 2, y, z + d / 2),
            (x + w / 2, y, z + d / 2),
            (x + w / 2, y, z - d / 2),
        ],
        [(0, 1, 2, 3)],
        c,
    )


def lane(u, v, sign, swap):
    """Lane-centre arrows follow the clockwise four-block traffic circuits."""

    def at(dx, dy):
        x, z = u + dx, v + dy * sign
        return (z, 0.025, x) if swap else (x, 0.025, z)

    points = [
        (-0.143, -1.74),
        (0.143, -1.74),
        (0.143, 0.235),
        (0.573, 0.086),
        (0, 1.62),
        (-0.573, 0.086),
        (-0.143, 0.235),
    ]
    faces = [(0, 1, 2, 6), (2, 3, 4), (2, 4, 6), (4, 5, 6)]
    if (sign < 0) == swap:
        faces = [tuple(reversed(f)) for f in faces]
    g.emit([at(*p) for p in points], faces, IVORY)


def road_details(sunny=False):
    width = 36 if sunny else 46
    edge = 5.82 if sunny else 6.71
    for swap in (0, 1):
        for street in (-width, 0, width):
            for block in (-width / 2, width / 2):
                for s in (-1, 1):
                    direction = s if swap else -s
                    lane(street + 2.22 * s, block + direction * (5.1 if sunny else 7.61), direction, swap)
                    x, z = street + s * edge, block

                    def grate(u, v, w, d, color, y):
                        if swap:
                            paint(v, u, d, w, color, y)
                        else:
                            paint(u, v, w, d, color, y)

                    for offset in (-5, 5):
                        grate(x, z + offset, 0.285, 0.93, METAL, 0.009)
                        for j in (-2, -1, 0, 1, 2):
                            grate(x, z + offset + 0.15 * j, 0.224, 0.06, WIRE, 0.022)
                # Small circular manhole with an inlaid three-spoke seal.
                x, z = (street - 3.66, block + 1.61) if not swap else (block - 1.93, street + 3.63)
                g.cylinder(x, 0.003, z, 0.43, 0.012, SHADE, 16)
                g.cylinder(x, 0.015, z, 0.343, 0.006, METAL, 16)
                for j in range(3):
                    angle = tau * j / 3
                    g.box(
                        x + 0.134 * cos(angle), 0.027, z - 0.134 * sin(angle), 0.32, 0.005, 0.068, WIRE, a=angle
                    )
        # Junction kerbs: dotted warning tiles sit at the end of the tactile path.
        for sx in (-1, 1):
            for sz in (-1, 1):
                center = width / 2
                offset = 10.4 if sunny else 11.92
                for sign in (-1, 1):
                    u = sx * center + sign * offset
                    for end in (-1, 1):
                        v = sz * center + end * (11.36 if sunny else 15.11)
                        x, z = (u, v) if not swap else (v, u)
                        paint(x, z, 0.66, 0.66, LEMON, 0.052)
                        for dx in (-0.193, 0, 0.193):
                            for dz in (-0.193, 0, 0.193):
                                paint(x + dx, z + dz, 0.074, 0.074, IVORY, 0.060)


def crossing_light(f, side, stop=False):
    """Cantilever and signal hoods. These attach to existing pavement posts."""

    def bar(a, b, r, c):
        f.tube((a[0] * side, a[1], 0), (b[0] * side, b[1], 0), r, c)

    bar((0, 4.43), (0, 5.69), 0.078, WIRE)
    bar((0, 5.61), (3.07, 5.61), 0.071, WIRE)
    bar((0, 5.05), (1.52, 5.61), 0.053, METAL)
    pos = side * 2.31
    f.tile(pos, 5.31, 0, 1.71, 0.689, 0.297, PALE)
    horizontal = abs(f.c) > 0.5
    g.air_block(*f.at(pos, 4.93, 0), 1.71 if horizontal else 0.46, 0.741, 0.46 if horizontal else 1.71)
    f.tile(pos, 5.31, 0.033, 1.61, 0.597, 0.332, WIRE)
    x, _, z = f.at(pos, 5.31, -0.16)
    back = Face(x, z, f.a + pi)
    back.ink(0, 5.31, 0.005, 1.54, 0.56, METAL)
    for i in (-1, 0, 1):
        back.ink(i * 0.486, 5.31, 0.017, 0.312, 0.353, WIRE)
        back.ink(i * 0.486, 5.31, 0.029, 0.196, 0.053, SILVER)
    for i in (-1, 0, 1):
        x = pos + 0.51 * i
        f.tile(x, 5.533, 0.244, 0.459, 0.079, 0.277, INK)
        tint = ('167269', '694e44', STOP) if stop else (GO, '694e44', '683551')
        f.disc(x, 5.281, 0.208, 0.213, INK, 14)
        f.disc(x, 5.281, 0.216, 0.177, tint[i + 1], 14)
        f.ink(x - 0.043, 5.383, 0.224, 0.057, 0.021, PALE)
    f.tile(0.444 * side, 3.88, 0, 0.503, 0.863, 0.247, WIRE)
    f.tile(0.444 * side, 4.277, 0.127, 0.58, 0.071, 0.216, WIRE)
    f.disc(0.444 * side, 4.08, 0.137, 0.141, '683551' if stop else STOP, 12)
    f.disc(0.444 * side, 3.671, 0.137, 0.141, GO if stop else '167269', 12)
    f.tile(0.182 * side, 3.89, 0, 0.31, 0.13, 0.13, WIRE)
    f.tile(0, 1.16, 0.092, 0.261, 0.433, 0.19, LEMON)
    f.disc(0, 1.181, 0.199, 0.082, WIRE, 12)
    f.disc(0, 1.181, 0.206, 0.052, STOP, 10)
    for i in (0, 1):
        f.ink(0, 1.298 + i * 0.038, 0.206, 0.153 - 0.063 * i, 0.018, WIRE)
    for k in (-1, 1):
        f.tile(k * 0.086, 1.069, 0.171, 0.033, 0.035, 0.082, SILVER)


def streetlight(x, z, style, tint, axis, face):
    """The arm faces the traffic lane, double-sided banners face the driver."""
    standard = '5d5169' if style == 'trinity' else '465173'
    glow = TURQUOISE if style in ('millennium', 'eridu') else LAMP
    f = Face(x, z, axis)
    g.cylinder(x, 0, z, 0.184, 0.412, standard, 9)
    g.cylinder(x, 0.412, z, 0.184, 0.147, standard, 9, 0.117)
    g.cylinder(x, 0.54, z, 0.104, 4.37, standard, 9, 0.068)
    for y in (0.579, 3.88):
        g.cylinder(x, y, z, 0.129, 0.081, BRASS if style == 'trinity' else SILVER, 9)
    if style == 'trinity':
        for s in (-1, 1):
            f.tube((0, 3.821, 0), (0.594 * s, 4.419, 0), 0.058, standard)
            x1, _, z1 = f.at(0.594 * s, 4, 0)
            g.cylinder(x1, 4.33, z1, 0.17, 0.144, BRASS, 8, 0.28)
            g.cylinder(x1, 4.449, z1, 0.191, 0.58, glow, 8, 0.302)
            g.cylinder(x1, 5.014, z1, 0.356, 0.117, standard, 8)
            g.cylinder(x1, 5.116, z1, 0.373, 0.35, standard, 8, 0.044)
            for q in (-1, 1):
                f.tube(
                    (0.594 * s + 0.18 * q, 4.41, 0.056),
                    (0.594 * s + 0.27 * q, 5.055, 0.072),
                    0.026,
                    standard,
                    5,
                )
            f.tube((0, 4.22, 0), (0.483 * s, 4.369, 0), 0.032, BRASS)
        g.cylinder(x, 4.86, z, 0.141, 0.593, BRASS, 7, 0.014)
    elif style in ('millennium', 'eridu'):
        f.tube((0, 4.48, 0), (0.48 * face, 5.119, 0), 0.093, standard)
        f.tile(0.916 * face, 5.04, 0, 1.29, 0.159, 0.334, standard)
        f.tile(0.91 * face, 4.923, 0, 1.21, 0.087, 0.357, glow)
        f.tile(0.53 * face, 5.127, 0, 0.093, 0.337, 0.348, tint)
        f.tile(0, 3.05, 0, 0.216, 1.38, 0.21, tint)
        f.tile(0, 3.05, 0, 0.079, 1.213, 0.225, glow)
    else:
        dome = style == 'sunny'
        for a, b in [
            ((0, 4.52, 0), (0.28 * face, 4.986, 0)),
            ((0.28 * face, 4.986, 0), (0.604 * face, 5.11, 0)),
            ((0.604 * face, 5.11, 0), (0.989 * face, 4.896, 0)),
        ]:
            f.tube(a, b, 0.061, standard)
        xx, _, zz = f.at(0.986 * face, 4.67, 0)
        g.cylinder(xx, 4.547, zz, 0.339, 0.323, standard, 10, 0.122)
        g.cylinder(xx, 4.46, zz, 0.285, 0.094, BRASS, 10)
        g.cylinder(xx, 4.284 if dome else 4.357, zz, 0.155, 0.199 if dome else 0.122, glow, 10, 0.271)
    # Avoid hanging banners in front of traffic lights and route plates.
    crossing = max(abs(x), abs(z)) < 11
    crowded = crossing and (axis == 0 if x * z > 0 else axis != 0)
    if style != 'trinity' and not crowded and (int(abs(x) + abs(z)) % 3 != 0 or style == 'sunny'):
        # Banners beneath the arm, counterpart on the opposite face.
        u = 0.46 * face
        f.tile(u, 3.498, 0, 0.857, 0.066, 0.081, standard)
        f.tile(u, 2.904, 0, 0.624, 1.146, 0.071, tint)
        for angle in (axis, axis + pi):
            view = Face(x, z, angle)
            center = u if angle == axis else -u
            logo(
                view,
                center,
                3.028,
                0.042,
                0.461,
                {
                    'abydos': 'sweets',
                    'gehenna': 'service',
                    'millennium': 'cabinet',
                    'sunny': 'drinks',
                    'eridu': 'service',
                }.get(style, 'flower'),
                IVORY,
            )
            view.ink(center, 2.603, 0.045, 0.384, 0.064, IVORY)
            view.ink(center, 2.494, 0.045, 0.281, 0.045, IVORY)


def network_signs(zone):
    """Traffic control at the central junction, projected out from the corners."""
    sunny = zone == 'sunny'
    u, v = (7.04, 8.60) if sunny else (8.65, 9.68)
    for sx in (-1, 1):
        for sz in (-1, 1):
            if sx * sz == 1:
                angle = pi if sz == 1 else 0
                crossing_light(Face(sx * u, sz * v, angle), 1)
            else:
                angle = -pi / 2 if sx == 1 else pi / 2
                crossing_light(Face(sx * u, sz * v, angle), 1, True)


def seat(x, z, angle):
    bench = Face(x, z, angle)
    for u in (-0.91, 0.91):
        bench.tile(u, 0.307, 0, 0.18, 0.51, 0.692, WIRE)
        bench.tile(u, 0.825, -0.344, 0.083, 0.691, 0.128, METAL)
        bench.tile(u, 0.663, 0.236, 0.084, 0.264, 0.102, METAL)
        bench.tile(u, 0.814, -0.023, 0.101, 0.091, 0.553, METAL)
    for i in range(4):
        bench.tile(0, 0.559, -0.279 + 0.19 * i, 2.757, 0.112, 0.173, WOOD)
    for i in range(2):
        bench.tile(0, 0.778 + i * 0.208, -0.369, 2.741, 0.193, 0.099, WOOD)


def feeders(f, sign):
    """Transformer cans, isolators and route plate under the feeder cables."""
    f.tile(0, 6.884, 0.176, 0.534, 0.046, 0.357, WIRE)
    for k in (-1, 1):
        f.tube((k * 0.351, 6.601, 0), (k * 0.351, 7.373, 0), 0.156, '9faeb9', 8)
        f.tube((k * 0.351, 7.281, 0), (k * 0.351, 7.379, 0), 0.169, WIRE, 8)
        for j in (0, 1):
            f.tube((k * 0.351, 7.37 + 0.11 * j, 0), (k * 0.351, 7.459 + 0.11 * j, 0), 0.074, PALE, 7)
    for i in (-1, 0, 1):
        for j in (0, 1):
            f.tube((i * 0.67, 7.89 + 0.144 * j, 0), (i * 0.67, 7.956 + 0.144 * j, 0), 0.136, PALE)
    f.tile(0, 2.412, 0, 0.278, 0.664, 0.243, OCEAN)
    for angle in (0, pi):
        face = Face(f.x, f.z, angle)
        face.ink(0, 2.556, 0.131, 0.194, 0.091, PALE)
        face.ink(0, 2.372, 0.131, 0.194, 0.057, PALE)
        face.ink(0, 2.195, 0.131, 0.123, 0.037, PALE)
        u = sign * (-0.54 if angle == 0 else 0.54)
        face.ink(u, 3.548, 0.181, 0.517, 1.214, INK)
        face.disc(u, 3.854, 0.193, 0.183, TURQUOISE, 10)
        face.ink(u, 3.359, 0.193, 0.308, 0.097, PALE)
        face.ink(u, 3.122, 0.193, 0.232, 0.088, PALE)


def footbridge():
    """Enclosed upper crosswalk over the northern shopping street, Sunny."""
    x = 17.1
    g.air_block(x, 6.05, -36, 3.11, 3.11, 20.59)
    g.box(x, 6.275, -36, 2.78, 0.378, 20.4, INK)
    g.box(x, 6.492, -36, 2.88, 0.121, 20.51, PALE)
    g.box(x, 8.842, -36, 2.94, 0.14, 20.51, SILVER)
    g.box(x, 8.955, -36, 2.896, 0.118, 20.49, IVORY)
    for s in (-1, 1):
        f = Face(x + s * 1.31, -36, s * pi / 2)
        f.tile(0, 7.691, 0.006, 20.08, 2.23, 0.081, '6dc4da')
        f.tile(0, 6.845, 0.081, 20.24, 0.65, 0.153, SILVER)
        f.tile(0, 6.443, 0.21, 20.51, 0.177, 0.141, TURQUOISE)
        for i in range(-5, 5):
            f.tube(
                (i * 2, 6.57 if i % 2 else 8.77, 0.11), (i * 2 + 2, 8.77 if i % 2 else 6.57, 0.11), 0.069, IVORY
            )
            f.tile(i * 2, 7.653, 0.091, 0.075, 2.36, 0.156, SILVER)
        f.tile(0, 7.678, 0.262, 7.78, 1.249, 0.241, OCEAN)
        f.ink(0, 8.231, 0.394, 7.62, 0.057, LEMON)
        f.type(0, 7.633, 0.405, 'S U N N Y   /   01', 0.82, '+fff3c6')
    for i in range(8):
        g.box(x, 9.065, -42.75 + 1.93 * i, 2.52, 0.125, 1.67, '4a91b2')
