"""The Echo Archive and the drowned switching station of Eridu.

Lit mint routes lead into a sealed drum, surrounded by eight incomplete fins.
Thin rings are bent in three dimensions so the pattern also reads from above.
"""

from math import pi, sin, cos, tau
from random import Random
from mathutils import Vector

from geometry import emit, cylinder, block, air_block, beam, box, camera_rail
from atelier import Face, INK, SILVER, TURQUOISE, PALE
from civic import emblem
from planting import spray, crownlet
from streets import planter
from closeups import detail

MIDNIGHT = '283654'
DUSK = '374759'
BASALT = '3e586c'
SAGE = '7f9b9f'
FERN = '499279'
MOSS = '216363'
JUNIPER = '1a484d'
FERRO = '986146'
GLASS = '3b4564'
POOL = '56858b'
SURF = '+80fff3'
RUBY = '+ff6bc9'
TANZANITE = '+a18bff'
LILAC = '756fc2'
DEEP = '465b8c'
LAGOON = '4097d0'
WARM = '+ffe998'


def arc(x, y, z, r, a, b, phase, tilt, width, height, color, n):
    """One split toroidal ribbon. The raised side is determined by phase."""
    points = []
    for j in range(n + 1):
        theta = a + (b - a) * j / n
        for dr, h in ((-width, -height), (-width, height), (width, height), (width, -height)):
            rr = r + dr * 0.5
            u = cos(theta) * rr
            v = sin(theta) * rr * cos(tilt)
            points.append(
                (
                    x + u * cos(phase) - v * sin(phase),
                    y + h * 0.5 + sin(theta) * rr * sin(tilt),
                    z + u * sin(phase) + v * cos(phase),
                )
            )
    if y>15 and width>.26:
        # Each physical arc is separate. Preserve the opening at both ends.
        axis=[(Vector(points[k])+Vector(points[k+2]))*.5 for k in range(0,len(points),4)]
        for start,end in zip(axis,axis[1:]):
            camera_rail(start,end,.308)
    faces = [(0, 1, 2, 3), tuple(4 * n + k for k in (3, 2, 1, 0))]
    for q in range(n):
        for j in range(4):
            first = 4 * q + j
            last = 4 * q + (j + 1) % 4
            faces.append((first, first + 4, last + 4, last))
    emit(points, faces, color)


def seed_crystal(x, y, z, w, h, phase):
    """Doubly terminated crystal with a staggered bevel and a chipped waist."""
    low = (x - 0.074 * w, y - h, z + 0.021 * w)
    high = (x + 0.11 * w, y + h, z - 0.031 * w)
    if w<1.:
        camera_rail(low,high,w+.17)
    else:
        camera_rail((x,y-h*.18,z),(x,y+h*.27,z),w)
    n = 7

    def ring(r, v, a):
        return [
            (x + w * r * cos(phase + tau * i / n + a), y + v * h, z + w * r * sin(phase + tau * i / n + a))
            for i in range(n)
        ]

    bottom = ring(0.595, -0.261, -0.286)
    middle = ring(1, 0.073, 0.111)
    top = ring(0.614, 0.568, 0.39)
    for i in range(n):
        j = (i + 1) % n
        emit([low, bottom[i], bottom[j]], [(0, 1, 2)], (LILAC, DEEP, LAGOON)[i % 3])
        emit(
            [bottom[i], middle[i], bottom[j], middle[j]],
            [(0, 1, 3), (0, 3, 2)],
            (RUBY, LAGOON, DEEP, LILAC)[i % 4],
        )
        emit(
            [middle[i], top[i], middle[j], top[j]],
            [(0, 1, 2), (1, 3, 2)],
            (LILAC, TANZANITE, LAGOON, DEEP, RUBY)[i % 5],
        )
        emit([top[i], high, top[j]], [(0, 1, 2)], (TANZANITE, PALE, LILAC)[i % 3])
        if w > 1:
            for a, b in ((low, bottom[i]), (bottom[i], middle[i]), (middle[i], top[i]), (top[i], high)):
                beam(a, b, 0.051, TURQUOISE if i % 2 else RUBY, 5)


def repeater(f, short, h):
    """A two-stage resonator, armoured face out, cooling vanes towards the archive."""
    f.tile(0, 0.811, 0, 2.297, 1.561, 1.998, MIDNIGHT)
    f.tile(0, 1.63, 0, 2.513, 0.236, 2.01, SAGE)
    f.tile(0, h * 0.50, -0.097, 1.722, h, 1.564, BASALT)
    f.tile(0, h * 0.54, 0.631, 1.581, h * 0.91, 0.36, MIDNIGHT)
    f.tile(0, h * 0.65, 0.716, 1.34, h * 0.52, 0.258, GLASS)
    f.ink(0, h * 0.656, 0.859, 0.104, h * 0.45, SURF)
    for s in (-1, 1):
        f.tile(s * 0.782, h * 0.47, 0.437, 0.357, h * 0.74, 0.597, SAGE)
        f.tile(s * 0.791, h * 0.47, 0.763, 0.157, h * 0.71, 0.112, DUSK)
        f.tile(s * 0.774, 6.421, 0.822, 0.069, 7.581, 0.067, RUBY if short else SURF)
        for j in range(4):
            y = 2.831 + j * 0.625
            f.tile(s * 0.551, y, 0.87, 0.384, 0.233, 0.27, FERRO)
        f.tile(s * 0.684, h - 0.219, -0.11, 0.298, 1.456, 0.778, SILVER)
    f.tile(0, h - 0.299, -0.019, 1.869, 0.732, 1.697, INK)
    f.tile(0, h + 0.031, -0.021, 1.944, 0.237, 1.748, TANZANITE if short else SURF)
    f.tile(0, h + 0.347, -0.131, 1.483, 0.532, 1.107, BASALT)
    f.tube((0, h + 0.3, 0), (0, h + 2.021, 0), 0.079, SAGE)
    f.tube((0, h + 1.945, 0), (0, h + 2.239, 0), 0.122, RUBY)
    for j in range(5):
        y = 2.69 + j * 1.764
        f.lip(0, y, 0.94, 0.626, 0.211, 0.381, SILVER)
        f.ink(0, y, 1.145, 0.369, 0.093, WARM)
    f.tile(0, 10.323, -0.102, 2.013, 0.721, 1.814, MIDNIGHT)
    f.tile(0, 10.566, -0.079, 2.056, 0.131, 1.842, SURF)
    for j in range(8 if not short else 4):
        f.tile(0, 11.219 + j * 0.637, -0.924, 1.42, 0.152, 0.689, SILVER)


def glitch(x, z):
    block(x, 4.5, z, 14, 9, 14)
    air_block(x, 0, z, 14.531, 2.147, 14.531)
    air_block(x, 2.14, z, 11.607, 7.559, 11.607)
    # Narrow illuminated plinth follows the octagonal stone drum.
    for y, h, r, tint in (
        (0.02, 0.753, 7.422, MIDNIGHT),
        (0.762, 0.232, 7.626, BASALT),
        (0.983, 0.083, 7.644, SURF),
        (1.057, 0.724, 7.49, DUSK),
        (1.768, 0.258, 7.245, SAGE),
        (2.019, 6.29, 6.077, BASALT),
        (8.273, 0.345, 6.446, MIDNIGHT),
        (8.601, 0.136, 6.542, RUBY),
        (8.717, 0.464, 6.392, SAGE),
        (9.164, 0.368, 5.82, DEEP),
        (9.531, 0.181, 5.439, SURF),
        (9.681, 0.851, 4.77, INK),
    ):
        cylinder(x, y, z, r, h, tint, 8, a=pi / 8)
    for i in range(8):
        a = i * pi / 4
        f = Face(x + sin(a) * 5.619, z + cos(a) * 5.619, a)
        f.lip(0, 5.131, 0.121, 3.829, 5.848, 0.403, MIDNIGHT)
        f.ink(0, 5.181, 0.346, 3.561, 5.471, GLASS)
        for j in (-1, 1):
            f.lip(j * 1.637, 5.341, 0.418, 0.217, 5.711, 0.371, SAGE)
            f.ink(j * 1.633, 5.401, 0.623, 0.084, 4.862, SURF)
            f.lip(j * 1.231, 4.247, 0.37, 0.516, 3.59, 0.342, DUSK)
            f.ink(j * 1.201, 4.198, 0.568, 0.088, 2.849, TANZANITE)
        f.lip(0, 3.673, 0.398, 1.81, 3.294, 0.293, BASALT)
        f.ink(0, 3.725, 0.557, 0.055, 3.249, MIDNIGHT)
        f.ink(0, 4.924, 0.571, 1.459, 0.121, SURF)
        f.type(0, 6.391, 0.462, '00', 1.347, TURQUOISE)
        f.ink(0, 7.368, 0.46, 2.858, 0.133, SAGE)
        for j in range(6):
            f.ink((j - 2.5) * 0.483, 7.74, 0.479, 0.341, 0.11, WARM if j == i % 6 else SURF)
        f.tile(0, 8.406, 0.506, 3.922, 0.227, 0.864, INK)
        f.ink(0, 8.402, 0.946, 3.443, 0.062, TANZANITE)
        b = a + pi / 8
        u, v = x + sin(b) * 6.371, z + cos(b) * 6.371
        h = 13.136 if i % 2 else 17.869
        repeater(Face(u, v, b), i % 2, h)
        air_block(u, 1.883, v, 2.101, h - 1.164, 2.167)
    for i in range(4):
        a = i * pi / 2
        arc(x, 10.694, z, 4.341, a, a + 1.469, 0, 0, 0.538, 0.205, SURF, 16)
    for i in range(24):
        a = i * tau / 24
        h = 1.084 if i % 2 else 1.732
        box(x + 3.668 * sin(a), 10.34 + h * 0.5, z + 3.668 * cos(a), 0.183, h, 0.417, BASALT, a=a)
        box(x + 3.668 * sin(a), 10.35 + h, z + 3.668 * cos(a), 0.19, 0.133, 0.441, RUBY, a=a)
    # Crossed orbits, scale marks and a helical procession of small memory shards.
    for j, (y, r, tilt) in enumerate(((19.67, 9.809, 0.322), (20.973, 10.626, -0.471), (24.071, 6.771, 0.256))):
        phase = j * 0.851
        for k in range(6):
            a = k * pi / 3
            accent = (TANZANITE, SURF, RUBY)[j]
            arc(x, y, z, r, a, a + 0.923, phase, tilt, 0.269, 0.244, DEEP, 12)
            arc(x, y + 0.12, z, r + 0.148, a, a + 0.936, phase, tilt, 0.137, 0.098, accent, 12)
            arc(x, y + 0.21, z, r - 0.52, a + 0.117, a + 0.741, phase, tilt, 0.079, 0.084, accent, 9)
            for i in range(3):
                a1 = a + i * 0.084
                arc(x, y + 0.16, z, r + 0.33, a1, a1 + 0.017, phase, tilt, 0.476, 0.136, PALE, 1)
    with detail('Archive crystal', 'Prism'):
        seed_crystal(x, 20.957, z, 3.884, 8.781, pi / 4)
        air_block(x, 13.186, z, 5.146, 14.717, 5.19)
        r = Random(868)
        for i in range(22):
            a = i * 0.739
            radius = 8.252 + 1.532 * cos(i * 0.186)
            seed_crystal(
                x + radius * sin(a),
                16 + i * 0.601,
                z + radius * cos(a),
                r.uniform(0.212, 0.651),
                r.uniform(0.497, 1.651),
                a,
            )


def lotus(x, z, r):
    size = r.uniform(0.41, 0.77)
    cylinder(x, 0.229, z, size, 0.045, FERN if r.random() > 0.5 else MOSS, 12, 0.916 * size)
    for j in range(5):
        a = j * tau / 5
        x1, z1 = x + 0.106 * cos(a), z + 0.106 * sin(a)
        beam((x1, 0.254, z1), (x + 0.179 * cos(a), 0.446, z + 0.179 * sin(a)), 0.087, 'f98ec3', 6)
    cylinder(x, 0.29, z, 0.112, 0.211, WARM, 9)


def cascade(f, u, y, v, length, seed):
    """Ivy descending from roof parapets, with a broken trailing silhouette."""
    r = Random(seed)
    for i in range(5):
        cx, cy = u + 0.28 * (i - 2), y
        n = round(length * r.uniform(0.46, 1.25) / 0.287)
        for j in range(n):
            k = r.uniform(-0.091, 0.091)
            cy = y - 0.268 * j
            f.tube((cx, cy, v), (cx + k, cy - 0.286, v + 0.034), 0.038, MOSS, 4)
            p = Vector(f.at(cx, cy, v + 0.092))
            spray(
                p,
                pi * 0.5 - f.a + (-1 if (i + j) % 2 else 1) * 1.114,
                r.uniform(0.184, 0.358),
                r.uniform(-0.349, -0.148),
                FERN if i % 2 else MOSS,
            )
            cx += k


def swamp(x, z):
    # A walled basin with emergent reeds and intermittent clusters of lilies.
    box(x, 0.104, z, 22.88, 0.176, 21.58, BASALT)
    box(x, 0.182, z, 22.51, 0.131, 21.228, POOL)
    for j in (-1, 1):
        box(x + j * 11.327, 0.344, z, 0.353, 0.597, 21.789, SAGE)
        box(x, 0.344, z + j * 10.701, 22.433, 0.597, 0.414, SAGE)
        box(x + j * 11.492, 0.314, z, 0.056, 0.153, 19.621, SURF)
        box(x, 0.314, z + j * 10.883, 20.291, 0.153, 0.079, SURF)
    r = Random(341)
    for i in range(6):
        a = i * pi / 3
        u, v = x + 9 * cos(a), z + 10 * sin(a)
        planter(u, v, 'marsh', 1.54)
        for j in range(4):
            b = a + j * 1.143
            crownlet(
                Vector((u + 1.127 * cos(b), 0.643, v + 1.167 * sin(b))),
                0.975,
                0.757,
                0.85,
                MOSS if j % 2 else FERN,
                r,
            )
    for j in range(31):
        s = 1 if j % 2 else -1
        u, v = x + r.uniform(-9.899, 9.899), z + s * r.uniform(5.53, 9.978)
        if j % 4 == 0:
            lotus(u, v, r)
        else:
            length = r.uniform(0.477, 1.911)
            box(u, 0.243, v, length, 0.039, 0.038, '8cd2cf', a=r.uniform(-0.17, 0.17))
        if j % 3 == 0:
            base = Vector((u, 0.211, v))
            for n in range(9):
                spray(
                    base, n * 0.712, r.uniform(0.156, 0.454), r.uniform(0.519, 1.12), FERN if n % 2 else JUNIPER
                )
    block(x, 0.67, z, 22, 1.3, 21)
    air_block(x, 0, z, 16.476, 8.011, 9.538)
    box(x, 3.706, z, 15.718, 7.412, 8.409, BASALT)
    box(x, 0.829, z, 16.221, 1.06, 8.986, DUSK)
    box(x, 7.676, z, 16.258, 0.592, 9.128, SAGE)
    box(x, 7.569, z, 16.492, 0.157, 9.348, SURF)
    for side in range(4):
        f = Face.on(x, z, 15.718, 8.409, side)
        if side % 2 == 0:
            f.tile(0, 3.797, 0.298, 5.391, 6.533, 0.573, MIDNIGHT)
            f.ink(0, 3.666, 0.612, 4.333, 6.028, GLASS)
            f.ink(0, 3.799, 0.624, 3.648, 5.661, BASALT)
            f.ink(0, 3.831, 0.637, 0.066, 5.47, INK)
            f.ink(0, 3.94, 0.646, 3.016, 2.334, MIDNIGHT)
            f.type(0, 4.148, 0.679, '00', 2.661, SURF)
            f.type(0, 3.128, 0.671, 'A R C H I V E', 0.446, PALE)
            for s in (-1, 1):
                f.tile(s * 2.35, 3.91, 0.636, 0.233, 6.514, 0.285, SAGE)
                f.ink(s * 2.359, 4.017, 0.794, 0.124, 5.761, SURF)
                f.tile(s * 5.096, 4.691, 0.253, 4.517, 4.867, 0.617, MIDNIGHT)
                for j in (-1, 0, 1):
                    u = s * 5.076 + 1.372 * j
                    f.ink(u, 5.102, 0.577, 1.28, 3.444, GLASS)
                    f.ink(u, 5.41, 0.593, 1.21, 0.084, SAGE)
                    for k in range(4):
                        f.ink(u, 2.611 + k * 0.189, 0.588, 1.131, 0.079, SILVER)
                cascade(f, s * 5.67, 7.866, 0.662, 3.077, 128 + side + s)
                for j in range(5):
                    f.tile(s * 5.213, 3.426 + j * 0.719, 0.689, 4.512, 0.077, 0.242, FERRO)
            f.tile(0, 7.035, 0.732, 5.967, 0.244, 1.773, DUSK)
            f.ink(0, 7.011, 1.636, 5.768, 0.111, SURF)
            for j in range(4):
                f.tile(0, 0.823 - j * 0.146, 1.011 + j * 0.548, 4.846, 0.27, 0.646, SAGE)
        else:
            for i in (-1, 1):
                u = 1.889 * i
                f.tile(u, 4.34, 0.104, 3.476, 5.142, 0.315, DUSK)
                f.ink(u, 4.38, 0.285, 3.07, 4.849, GLASS)
                for j in range(6):
                    f.tile(u, 2.412 + j * 0.754, 0.323, 2.817, 0.082, 0.095, SAGE)
                f.tube((u, 1.061, 0.469), (u, 7.147, 0.467), 0.197, FERRO)
            cascade(f, 0.896, 7.897, 0.615, 2.39, 297 + side)
    # Cracked upper water tank and photovoltaic petals.
    air_block(x, 7.814, z, 5.574, 3.249, 5.574)
    cylinder(x, 7.93, z, 2.72, 1.849, INK, 12, 2.217)
    cylinder(x, 9.717, z, 2.321, 0.208, SURF, 12)
    cylinder(x, 9.923, z, 2.467, 0.463, SAGE, 12, 2.617)
    cylinder(x, 10.349, z, 1.893, 0.666, GLASS, 12, 0.918)
    for j in range(12):
        a = j * pi / 6
        u, v = x + 2.519 * sin(a), z + 2.519 * cos(a)
        f = Face(u, v, a)
        f.tile(0, 8.823, 0, 0.702, 1.776, 0.541, BASALT)
        f.ink(0, 8.811, 0.281, 0.364, 1.392, SURF)
        if j != 2:
            arc(x, 10.469, z, 3.788, a, a + 0.479, 0, 0.235, 0.39, 0.134, RUBY if j == 7 else SURF, 8)
    for s in (-1, 1):
        u = x + 5.173 * s
        air_block(u, 7.959, z, 3.343, 1.402, 4.937)
        for j in (-1, 0, 1):
            v = z + 1.958 * j
            f = Face(u, v - 1.033, 0)
            f.tile(0, 8.501, 0.063, 3.166, 1.076, 0.186, SAGE)
            f.slope(0, 9.117, 0.011, 3.209, 1.126, 1.839, GLASS)
            for i in range(-2, 3):
                f.tube((i * 0.628, 9.124, 0.038), (i * 0.628, 8.021, 1.811), 0.027, SILVER, 4)
            if j % 2:
                p = Vector((u, 8.17, v + 1.042))
                crownlet(p, 0.972, 0.443, 0.735, MOSS, r)
                crownlet(p + Vector((0.772, 0.1, 0.03)), 0.834, 0.579, 0.68, FERN, r)
        f = Face(x, z + s * 4.48, 0 if s > 0 else pi)
        emblem(f, 0, 6.07, 0.461, 0.582, SURF)


def overgrowth(x, z, w, d, h, faces, seed):
    """A distinct stage of reclamation for every abandoned block.

    Vines attach to actual roof corners and hang over the frontage. The dark
    window shutters are braced in places with russet salvage girders.
    """
    r = Random(892 + seed)
    for index, bearing in enumerate(faces):
        f = Face.on(x, z, w, d, bearing)
        span = w if bearing % 2 == 0 else d
        sign = 1 if (index + seed) % 2 else -1
        start = sign * 0.287 * span
        p = Vector(f.at(start, h + 0.34, -0.527))
        for k in range(3 + (seed % 2)):
            t = Vector(
                f.at(
                    start + (k - 1.28) * 0.696,
                    h + 0.417 + r.uniform(-0.104, 0.216),
                    -0.646 + r.uniform(-0.252, 0.219),
                )
            )
            crownlet(
                t,
                r.uniform(0.66, 0.925),
                r.uniform(0.597, 0.997),
                r.uniform(0.619, 1.116),
                FERN if k % 2 else MOSS,
                r,
            )
        for k in range(6):
            spray(
                p,
                pi * 0.5 - f.a + r.uniform(-1.611, 1.611),
                r.uniform(0.917, 1.329),
                r.uniform(-0.18, 1.04),
                MOSS if k % 2 else FERN,
            )
        length = min(h - 3.616, r.uniform(1.551, 5.462))
        cascade(f, start, h + 0.624, 0.361, length, seed + index)
        if seed % 3 != 2:
            u = sign * span * -0.371
            y = 3.86
            for s in (-1, 1):
                f.tile(u + s * 0.49, (h + y) * 0.5, 0.303, 0.116, h - y, 0.211, FERRO)
            bays = round((h - y) / 1.49)
            for j in range(bays):
                a = 0.491 * (-1 if j % 2 else 1)
                f.tube(
                    (u + a, y + j * (h - y) / bays, 0.446),
                    (u - a, y + (j + 1) * (h - y) / bays, 0.446),
                    0.059,
                    SAGE,
                    5,
                )
                if j % 2 == 0:
                    f.tile(u, y + j * (h - y) / bays, 0.473, 1.074, 0.097, 0.107, FERRO)
                if j % 4 == 1:
                    f.tile(u, y + j * (h - y) / bays, 0.494, 1.134, 0.341, 0.205, INK)
                    f.ink(u, y + j * (h - y) / bays, 0.609, 1.037, 0.078, RUBY)
        if h > 11 and (index + seed) % 3 == 0:
            f.tile(0, h - 4.773, 0.468, span - 0.523, 0.407, 0.814, DUSK)
            for j in (-1, 0, 1):
                f.ink(j * span * 0.311, h - 4.719, 0.889, span * 0.253, 0.093, SURF)
            for j in range(4):
                f.tile((j - 1.5) * span * 0.267, h - 3.961, 0.766, 0.071, 1.232, 0.091, SILVER)
            f.tile(0, h - 3.376, 0.76, span - 0.492, 0.124, 0.117, MIDNIGHT)
        if seed % 4 == 2:
            for j in (-1, 1):
                u = j * span * 0.357
                f.tube((u, h + 0.19, -0.207), (u - 0.55, h + 3.22, -0.307), 0.119, FERRO)
                f.tube((u, h + 0.312, -1.838), (u - 0.54, h + 3.177, -0.337), 0.081, MIDNIGHT)
            f.tile(-0.553, h + 3.139, -0.306, span * 0.781, 0.257, 0.355, BASALT)
            f.tile(-0.323, h + 2.344, -0.291, span * 0.791, 0.278, 0.277, BASALT)
            f.tile(-0.553, h + 3.083, -0.096, span * 0.554, 0.077, 0.103, SURF)
            for j in range(6):
                u = (j - 2.5) * span * 0.127
                if j not in (2, 4):
                    f.tile(u, h + 2.758, -0.285, span * 0.121, 0.739, 0.093, GLASS)
