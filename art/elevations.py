"""Street blocks: real openings, arcades, balconies, roof profiles and rail stations.

Parcel heights are the original collision heights. Keep this schedule independent
of decorative randomness so moving a planter cannot change the route of a quest.
"""

from math import cos, sin, pi
from random import Random

import geometry as g
import promenade
from atelier import Face, INK, IVORY, LAMP, TURQUOISE, PALE, SHADE, SILVER, SILHOUETTES
from marquee import BRANDS, WOOD, WARM, MINT, PINK, shop, logo

# Core blocks first, then in pairs on the enclosure in street order.
# Sunny uses floors above the shops; the other zones are measured in metres.
LOTS = {
    'sunny': (
        1,
        3,
        2,
        2,
        3,
        1,
        2,
        1,
        2,
        4,
        4,
        1,
        2,
        2,
        2,
        3,
        3,
        5,
        3,
        4,
        3,
        3,
        4,
        5,
        5,
        2,
        4,
        2,
        4,
        2,
        4,
        3,
        3,
        5,
        2,
        2,
        5,
        5,
        3,
        3,
        5,
        4,
        2,
        2,
        2,
        4,
        2,
        3,
    ),
    'millennium': (
        22,
        40,
        22,
        28,
        19,
        19,
        28,
        19,
        22,
        40,
        19,
        19,
        40,
        22,
        40,
        40,
        28,
        40,
        22,
        22,
        40,
        28,
        19,
        22,
        22,
        28,
        28,
        22,
        19,
        40,
        19,
        40,
        28,
        19,
        28,
        22,
        22,
        40,
        40,
        28,
        19,
        19,
        28,
        28,
        40,
        40,
        19,
        40,
    ),
    'abydos': (
        7,
        13,
        13,
        7,
        7,
        10,
        13,
        10,
        7,
        7,
        7,
        7,
        10,
        7,
        13,
        10,
        13,
        7,
        10,
        13,
        7,
        13,
        7,
        7,
        13,
        13,
        7,
        7,
    ),
    'gehenna': (
        7,
        13,
        10,
        10,
        16,
        13,
        16,
        7,
        7,
        16,
        13,
        7,
        16,
        16,
        16,
        16,
        7,
        13,
        10,
        10,
        13,
        16,
        10,
        13,
        10,
        13,
        16,
        7,
    ),
    'trinity': (
        13,
        13,
        13,
        13,
        10,
        10,
        10,
        13,
        13,
        13,
        10,
        10,
        13,
        10,
        10,
        13,
        10,
        10,
        10,
        10,
        10,
        13,
        13,
        10,
        10,
        13,
        13,
        13,
        10,
        13,
        10,
        13,
        13,
        13,
        10,
        13,
        10,
        10,
        13,
        13,
        10,
        10,
        10,
        10,
        10,
        13,
        10,
        10,
    ),
    'eridu': (
        16,
        22,
        10,
        16,
        10,
        22,
        10,
        16,
        22,
        10,
        7,
        7,
        10,
        10,
        10,
        22,
        22,
        10,
        10,
        7,
        22,
        16,
        22,
        22,
        22,
        7,
        10,
        7,
        10,
        10,
        7,
        16,
        7,
        16,
        7,
        16,
    ),
}
SLATE = '6d6f89'
OCHRE = 'cf9652'
SEA = '1b627b'
STEEL = '657d99'
PORCELAIN = 'f4faff'
SAGE = '75c8af'
SUN = '+fff9da'
COPPER = '986146'
COBALT = '305476'
IRON = '39445c'
ROSE = 'd8805f'


def reveal(f, u, y, w, h, pane, rim, *, height=0.102):
    """Splayed masonry reveal. A true 16 cm return catches raking sunlight."""

    def loop(width, tall, out):
        return [
            f.at(u + width * i * 0.5, y + tall * j * 0.5, out) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))
        ]

    a = loop(w, h, -0.127)
    b = loop(w - 0.076, h - 0.076, height)
    c = loop(w - 0.25, h - 0.25, height)
    d = loop(w - 0.30, h - 0.30, -0.071)
    sides = [(n, (n + 1) % 4, (n + 1) % 4 + 4, n + 4) for n in range(4)]
    g.emit(a + b, sides, rim)
    g.emit(b + c, sides, rim)
    g.emit(c + d, sides, INK)
    g.emit(d, [(0, 1, 2, 3)], pane)


def arched(f, u, y, w, h, pane, rim, accent):
    # Curved stonework and a recessed fanlight; the arch is visible from the side.
    base = y - h * 0.5
    spring = y + 0.24 * h
    radius = w * 0.5
    rise = h * 0.26

    def frame(inset, out):
        return [
            f.at(u + (radius - inset) * cos(i * pi / 10), spring + (rise - inset) * sin(i * pi / 10), out)
            for i in range(11)
        ]

    def band(first, last, color):
        g.emit(first + last, [(j, j + 1, j + 12, j + 11) for j in range(10)], color)

    front = frame(0, 0.084)
    top = frame(0, -0.124)
    inner = frame(0.137, 0.084)
    jamb = frame(0.137, -0.041)
    band(top, front, rim)
    band(front, inner, rim)
    band(inner, jamb, SHADE)
    g.emit(jamb, [tuple(range(11))], pane)
    f.ink(u, (base + spring) * 0.5, -0.041, w - 0.26, spring - base, pane)
    for side in (-1, 1):
        f.lip(u + side * (radius - 0.061), (spring + base) * 0.5, -0.018, 0.14, spring - base, 0.212, rim)
    f.ink(u, spring, 0.037, w - 0.24, 0.085, rim)
    f.ink(u, (spring + base) * 0.5, 0.031, 0.064, spring - base, rim)
    f.ink(u, base + 0.64 * (spring - base), 0.032, w - 0.28, 0.066, rim)
    for sign in (-1, 1):
        f.stroke(
            u, spring, u + sign * 0.63 * (radius - 0.13), spring + 0.75 * (rise - 0.13), 0.021, 0.051, accent
        )
    f.lip(u, spring + rise - 0.036, 0.089, 0.23, 0.22, 0.12, accent)
    f.lip(u, base, -0.031, w + 0.21, 0.15, 0.51, rim)


def balcony(f, u, y, width, shade, metal, skirt, glass=False):
    """Full-depth loggia with returns. A solid shoe hides the slab joint."""
    f.lip(u, y, 0.314, width, 0.16, 0.93, shade)
    f.lip(u, y - 0.091, 0.706, width, 0.122, 0.104, metal)
    f.tile(u, y + 0.79, 0.726, width, 0.069, 0.081, metal)
    for s in (-1, 1):
        edge = u + s * (width / 2 - 0.047)
        f.tile(edge, y + 0.43, 0.317, 0.071, 0.78, 0.825, shade)
        f.tile(edge, y + 0.79, 0.317, 0.095, 0.072, 0.854, metal)
    if glass:
        f.tile(u, y + 0.405, 0.705, width - 0.184, 0.62, 0.059, skirt)
        f.ink(u, y + 0.556, 0.749, width - 0.223, 0.055, shade)
    else:
        f.tile(u, y + 0.23, 0.687, width - 0.167, 0.26, 0.13, skirt)
        count = max(4, int(width / 0.52))
        for i in range(1, count):
            f.tile(u + (i / count - 0.5) * width, y + 0.531, 0.707, 0.039, 0.458, 0.055, metal)


def folded_bay(f, u, y, w, h, pane, frame):
    """Chamfered oriel windows with a projecting lintel and mullions."""
    path = [(-0.5, -0.123), (-0.377, 0.406), (0.377, 0.406), (0.5, -0.123)]
    for i, (height, depth, color) in enumerate(
        ((y, 0.0, pane), (y - h * 0.49, 0.061, frame), (y + h * 0.49, 0.041, frame))
    ):
        tall = h if i == 0 else 0.168
        profile = [(u + p * w, q + depth) for p, q in path]
        pts = [f.at(x, height + tall * side, d) for x, d in profile for side in (-0.5, 0.5)]
        g.emit(pts, [(j, j + 2, j + 3, j + 1) for j in (0, 2, 4)], color)
        if i > 0:
            g.emit(pts, [(6, 4, 2, 0), (1, 3, 5, 7)], color)
    for k in (-1, 0, 1):
        f.tile(u + w * 0.377 * k, y, 0.407, 0.075, h, 0.093, frame)
    f.ink(u, y + 0.17 * h, 0.421, w * 0.745, 0.068, frame)


def ribbon(f, y, w, h, pane, metal, shade, emblem, style, level):
    span = w - 0.65
    f.ink(0, y, -0.102, span, h, pane)
    f.ink(0, y + h * 0.45, -0.083, span, h * 0.089, metal)
    f.lip(0, y - h * 0.493, -0.04, w - 0.43, 0.124, 0.245, shade)
    columns = max(2, round(span / 2.13))
    for i in range(columns + 1):
        u = (i / columns - 0.5) * span
        if i in (0, columns):
            f.lip(u, y, -0.033, 0.13, h + 0.16, 0.213, shade)
        else:
            f.ink(u, y, -0.039, 0.072, h, metal)
    if (level + style) % 3 == 0:
        f.lip(0, y - h * 0.5 - 0.187, 0.059, w - 0.24, 0.233, 0.40, emblem)


def elevation(f, zone, w, h, wall, pane, accent, seed, showcase=True, first=4.04):
    """Street-facing windows with distinct fenestration by construction type."""
    floors = max(1, round((h - first) / 3.0))
    dy = (h - first) / floors
    style = seed % 6
    narrow = w < 5.2
    modern = zone == 'millennium'
    classic = zone in ('abydos', 'trinity')
    metal = SLATE if zone == 'trinity' else (IVORY if zone == 'abydos' else IRON)
    frame = PORCELAIN if zone in ('sunny', 'millennium', 'trinity') else (IVORY if classic else STEEL)
    # The facade piers are offset on return faces, avoiding double-coplanar
    # faces along party walls when the upper stories meet at a corner.
    for s in (-1, 1):
        u = s * (w * 0.5 - 0.231)
        f.lip(u, (first + h) * 0.5, -0.07, 0.225, h - first + 0.02, 0.314, wall)
        if modern or zone == 'eridu':
            f.ink(u, (first + h) * 0.5, 0.104, 0.061, h - first - 0.34, accent)
    for j in range(floors):
        y = first + dy * (j + 0.5)
        strip_color = accent if j % 3 == 0 and zone != 'trinity' else wall
        ph = dy * 0.716
        if modern or narrow or (zone == 'sunny' and style in (0, 4)) or (not showcase and not classic):
            ribbon(f, y, w, dy * 0.81, pane, metal, frame, strip_color, style, j)
            if modern and style % 2 and j % 4 == 1 and w > 7:
                balcony(f, -0.15 * w, y - dy * 0.37, w * 0.54, frame, metal, '6dc4da', True)
            if zone == 'eridu':
                for i in (-1, 1):
                    u = w * 0.22 * i
                    if (j + seed + i) % 4 == 1:
                        f.lip(u, y, 0.05, w * 0.36, dy * 0.76, 0.39, metal)
                        for k in (-1, 0, 1):
                            f.ink(u, y + k * 0.48, 0.25, w * 0.29, 0.19, STEEL)
            continue
        if zone == 'gehenna':
            count = max(2, round(w / 3.95))
        else:
            count = max(2, round(w / 2.78))
        pitch = (w - 0.65) / count
        oriel = style in (2, 5) and zone in ('sunny', 'abydos')
        patio = not oriel and style % 3 == 1 and (j + seed) % 3 != 0
        for k in range(count):
            u = (k + 0.5 - count / 2) * pitch
            width = pitch * (0.68 if classic else 0.83)
            if oriel and (k + seed) % 2 == 0:
                folded_bay(f, u, y, width, ph, pane, frame)
            elif (classic and (j == floors - 1 or (style == 0 and j == 0))) or (zone == 'gehenna' and j == 0):
                arched(f, u, y, width, ph, pane, frame, OCHRE)
            else:
                reveal(f, u, y, width, ph, pane, frame if classic else metal)
                f.ink(u, y + 0.10 * ph, -0.035, width - 0.29, 0.069, metal)
                f.ink(u, y, -0.032, 0.063, ph - 0.26, metal)
                if zone == 'gehenna':
                    for side in (-1, 1):
                        f.ink(u + side * width * 0.226, y, -0.039, 0.054, ph - 0.3, metal)
                if classic:
                    f.lip(u, y - ph * 0.51, 0.013, width + 0.18, 0.15, 0.337, frame)
                    if style in (0, 3):
                        for s in (-1, 1):
                            f.lip(u + s * (width * 0.5 + 0.192), y, 0.022, 0.31, ph * 0.96, 0.32, accent)
                            for l in (0, 1, 2):
                                f.ink(
                                    u + s * (width * 0.5 + 0.192),
                                    y + ph * (l - 1) * 0.24,
                                    0.194,
                                    0.236,
                                    0.074,
                                    metal,
                                )
            if zone == 'eridu' and (k * 7 + j + seed) % 4 == 1:
                f.lip(u, y, 0.164, width - 0.19, ph - 0.17, 0.185, '497769')
                f.stroke(u - width * 0.36, y - 0.74, u + width * 0.36, y + 0.74, 0.272, 0.11, pane)
        if patio:
            balcony(f, 0, y - ph * 0.5 - 0.05, w - 0.58, frame, metal, accent, not classic)
        if zone == 'gehenna' or classic or j % 2 == 0:
            f.lip(0, y - dy * 0.484, -0.011, w - 0.26, 0.138, 0.316, strip_color if not classic else IVORY)
    if modern:
        # An independent elevator spine visually ties the ribbons into a tower.
        u = (-1 if style % 2 == 0 else 1) * w * 0.316
        f.lip(u, (h + first) * 0.5, 0.14, 0.79, h - first, 0.558, metal)
        f.ink(u, (h + first) * 0.5, 0.435, 0.29, h - first, TURQUOISE if style in (0, 4) else accent)
        for k in range(floors // 3):
            f.lip(u, h - 2.2 - dy * 3 * k, 0.447, 0.95, 0.36, 0.148, frame)
    if zone == 'gehenna' and showcase:
        for k in (-1, 1):
            u = k * (w / 2 - 0.27)
            f.tube((u, 3.12, 0.26), (u, h + 0.19, 0.26), 0.13, IRON)
            for j in range(floors):
                f.tile(u, first + (j + 0.27) * dy, 0.253, 0.304, 0.17, 0.323, OCHRE)


def party_wall(f, w, h, zone, wall, pane, accent, seed):
    """Fire walls become visible above neighbours when crossing the rooftops."""
    metal = STEEL if zone != 'gehenna' else IRON
    sign = -1 if seed % 2 else 1
    f.ink(0, 2, -0.34, w - 0.15, 3.8, wall)
    f.ink(0.29 * w * sign, (h + 4) * 0.5, -0.08, 0.23, h - 4, metal)
    f.ink(0.32 * w * sign, (h + 4) * 0.5, -0.075, 0.118, h - 4, accent)
    floors = int((h - 4) / 3.0)
    for k in range(floors):
        y = h - 1.38 - 3 * k
        f.ink(-w * 0.14 * sign, y, -0.089, w * 0.35, 1.17, pane)
        f.ink(-w * 0.14 * sign, y, -0.056, w * 0.35, 0.09, metal)
        if k % 2 == 0:
            f.ink(-w * 0.14 * sign, y - 0.71, -0.053, w * 0.41, 0.111, metal)
    f.ink(0, h - 0.49, -0.079, w - 0.34, 0.21, metal)


def service_wall(f, w, h, zone, wall, pane, accent, seed):
    """Sea side or ends of a terrace. Recessed stairs, roll-up door and ventilation."""
    f.lip(0, 1.98, -0.173, w - 0.183, 3.92, 0.42, wall)
    f.ink(-w * 0.14, 1.5, 0.047, w * 0.48, 2.7, IRON)
    f.ink(-w * 0.14, 1.5, 0.063, w * 0.46, 2.51, pane)
    if zone in ('gehenna', 'eridu'):
        for i in range(10):
            f.ink(-w * 0.14, 0.46 + i * 0.217, 0.087, w * 0.455, 0.063, STEEL)
    else:
        for i in (-1, 1):
            f.ink(-w * 0.14 + w * i * 0.091, 1.5, 0.092, 0.075, 2.51, SILVER)
    f.ink(w * 0.25, 1.36, 0.055, 1.27, 2.47, accent)
    f.ink(w * 0.25, 1.73, 0.071, 0.82, 0.57, INK)
    f.lip(w * 0.213, 1.09, 0.082, 0.33, 0.072, 0.11, SILVER)
    f.lip(0, 3.04, 0.27, w * 0.83, 0.157, 0.574, metal_roof(zone))
    f.ink(0, 3.028, 0.566, w * 0.81, 0.061, LAMP)
    f.lip(0, 3.83, -0.008, w - 0.11, 0.22, 0.41, accent)
    elevation(f, zone, w, h, wall, pane, accent, seed, False)
    for j in range(1, int(h / 4.6), 2):
        u = w * 0.31
        y = j * 4.2
        f.lip(u, y, 0.179, 1.24, 0.78, 0.57, SILVER)
        f.disc(u + 0.168, y, 0.47, 0.293, IRON, 10)
        f.disc(u + 0.168, y, 0.49, 0.088, PALE, 8)
        for l in (-1, 0, 1):
            f.ink(u - 0.349, y + l * 0.149, 0.481, 0.297, 0.07, SHADE)


def metal_roof(zone):
    return SILHOUETTES[zone][3]


def hip(x, y, z, w, d, h, a, b, color):
    """Cropped roof hip or a faceted sheet-metal setback."""
    pts = [
        (x + sx * sw * 0.5, yy, z + sz * sd * 0.5)
        for sw, sd, yy in ((w, d, y), (a, b, y + h))
        for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))
    ]
    g.emit(pts, [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], color)


def roof_unit(x, y, z, tint):
    # One service unit with a real top grille and crossed fan arms.
    g.box(x, y + 0.52, z, 1.67, 1.06, 1.54, tint)
    g.cylinder(x, y + 1.045, z, 0.64, 0.037, INK, 12)
    g.cylinder(x, y + 1.078, z, 0.51, 0.035, STEEL, 12)
    for k in (0, 1, 2):
        g.box(x, y + 1.126, z, 0.89, 0.034, 0.107, SILVER, a=k * pi / 3)
    for side in (-1, 1):
        f = Face(x, z + 0.776 * side, 0 if side == 1 else pi)
        for j in (-1, 0, 1):
            f.ink(0, y + 0.5 + j * 0.178, 0.013, 1.28, 0.069, STEEL)


def mast(x, y, z, h):
    g.cylinder(x, y, z, 0.073, h, STEEL, 8, 0.038)
    for level in (0.72, 0.93):
        g.box(x, y + h * level, z, 1.46, 0.043, 0.061, SILVER)
        g.box(x + 0.51, y + h * level, z, 0.057, 0.045, 0.56, STEEL)
    g.cylinder(x, y + h, z, 0.085, 0.16, PINK, 8)


def rooftop(zone, x, z, w, d, h, wall, pane, accent, seed, front):
    """Create a roofscape that reads in raking and top-down light."""
    cap = metal_roof(zone)
    style = seed % 5
    side = 1 if seed % 2 else -1
    g.box(x, h - 0.136, z, w - 0.092, 0.275, d - 0.092, cap)
    g.box(x, h + 0.019, z, w - 0.033, 0.061, d - 0.033, IVORY if zone == 'trinity' else SILVER)
    face = Face.on(x, z, w, d, front)
    span = w if front % 2 == 0 else d
    if min(w, d) < 5.06:
        g.box(x, h + 0.267, z, w * 0.72, 0.459, d * 0.68, cap)
        g.box(x, h + 0.54, z, w * 0.56, 0.135, d * 0.49, accent)
        g.air_block(x, h + 0.44, z, w * 0.72, 1.27, d * 0.68)
        roof_unit(x, h + 0.61, z, SILVER)
        return
    if zone == 'trinity':
        # Four slate hips, copper cap, a glazed dormer and a stone chimney.
        rise = 1.87 + 0.33 * (seed % 3)
        g.air_block(x, h + 0.44, z, w - 0.55, rise - 0.06, d - 0.55)
        tiles = SLATE if seed % 4 else '43828a'
        hip(x, h + 0.044, z, w - 0.028, d - 0.028, rise, w - 2.66, d - 2.66, tiles)
        for sx in (-1, 1):
            for sz in (-1, 1):
                g.beam(
                    (x + sx * (w / 2 - 0.033), h + 0.09, z + sz * (d / 2 - 0.033)),
                    (x + sx * (w / 2 - 1.33), h + rise + 0.11, z + sz * (d / 2 - 1.33)),
                    0.067,
                    OCHRE,
                    6,
                )
        for i in (-1, 0, 1):
            face.tube(
                (i * span * 0.146, h + 0.064, -0.019), (i * span * 0.146, h + rise + 0.08, -1.287), 0.037, IRON
            )
        if seed % 3 == 0:
            g.box(x - 0.58 * side, h + rise + 0.55, z, 2.273, 0.188, 3.237, IVORY)
            g.box(x - 0.58 * side, h + rise + 0.67, z, 2.105, 0.088, 3.074, SEA)
            for i in (-1, 0, 1):
                g.box(x - 0.58 * side, h + rise + 0.711, z + i * 0.84, 2.161, 0.094, 0.083, IVORY)
        hip(x, h + rise + 0.027, z, w - 2.51, d - 2.51, 0.39, w - 3.64, d - 3.64, '465b8c')
        g.box(x, h + rise + 0.462, z, w - 3.61, 0.13, d - 3.61, OCHRE)
        for j in (-1, 1):
            u = j * span * 0.246
            face.tile(u, h + 0.76, -0.84, 1.51, 1.405, 1.45, wall)
            face.ink(u, h + 0.77, -0.098, 1.06, 1.07, pane)
            face.ink(u, h + 0.77, -0.064, 0.069, 1.06, IVORY)
            face.ink(u, h + 0.77, -0.063, 1.03, 0.069, IVORY)
            face.tile(u, h + 1.45, -0.804, 1.77, 0.125, 1.655, IVORY)
            xx, yy, zz = face.at(u, h + 1.51, -0.796)
            hip(xx, yy, zz, 1.695, 1.695, 0.792, 0.28, 0.28, cap)
        cx = x + w * 0.21 * side
        g.air_block(cx, h + rise + 0.4, z, 1.39, 2.26, 1.39)
        g.box(cx, h + rise + 1.21, z, 1.092, 1.72, 1.092, wall)
        g.box(cx, h + rise + 2.05, z, 1.38, 0.232, 1.38, cap)
        for k in (-0.28, 0.28):
            g.cylinder(cx + k, h + rise + 2.14, z, 0.194, 0.63, COPPER, 8)
        if style == 2:
            g.air_block(x - w * 0.17 * side, h + rise + 0.4, z, 2.91, 4.37, 2.91)
            g.cylinder(x - w * 0.17 * side, h + rise + 0.49, z, 1.42, 1.53, IVORY, 10)
            g.cylinder(x - w * 0.17 * side, h + rise + 2, z, 1.62, 3.64, '465b8c', 10, 0.083)
            g.cylinder(x - w * 0.17 * side, h + rise + 5.58, z, 0.078, 1, OCHRE, 8)
        return
    # Parapets leave a service walk around the closed rooftop equipment.
    for s in (-1, 1):
        g.box(x + s * (w / 2 - 0.146), h + 0.274, z, 0.193, 0.48, d - 0.068, wall)
        g.box(x, h + 0.274, z + s * (d / 2 - 0.171), w - 0.412, 0.481, 0.182, wall)
    if zone == 'millennium':
        g.box(x, h + 0.65, z, w * 0.825, 1.21, d * 0.788, wall)
        g.box(x, h + 1.28, z, w * 0.862, 0.098, d * 0.841, TURQUOISE)
        g.air_block(x, h + 0.44, z, w * 0.84, 0.93, d * 0.81)
        levels = 1 if style < 2 else 2
        for j in range(levels):
            u = x + w * side * (0.069 + j * 0.087)
            base = h + 1.32 + 2.78 * j
            ww = w * (0.62 - 0.23 * j)
            dd = d * (0.59 - 0.19 * j)
            g.air_block(u, base, z, ww + 0.24, 2.8, dd + 0.14)
            g.box(u, base + 1.34, z, ww, 2.71, dd, pane)
            for s in (-1, 1):
                g.box(u + s * (ww * 0.5 - 0.20), base + 1.32, z, 0.377, 2.65, dd + 0.142, PORCELAIN)
            g.box(u, base + 2.694, z, ww + 0.262, 0.16, dd + 0.137, wall)
        y = h + 1.32 + 2.78 * levels
        if style % 2:
            for s in (-1, 1):
                mast(u + s * 0.62, y, z, 4.5 + s * 1.14)
        else:
            g.air_block(u, y, z, ww * 0.66, 0.82, dd * 0.42)
            g.box(u, y + 0.35, z, ww * 0.65, 0.71, dd * 0.39, accent)
            g.box(u, y + 0.73, z, ww * 0.67, 0.077, dd * 0.43, TURQUOISE)
        if style == 0:
            g.ring(u, y + 2.64, z, 1.94, 0.077, TURQUOISE, False, 16)
        return
    if zone == 'gehenna' and style == 1:
        # A brass railway water tank, framed by four cross-braced shoes.
        g.air_block(x, h + 0.44, z, 3.67, 4.58, 3.67)
        for a in range(4):
            side = Face.on(x, z, 2.12, 2.12, a)
            side.tile(1.061, h + 1.269, 0, 0.207, 2.51, 0.206, IRON)
            side.tube((-1.051, h + 0.255, 0), (1.053, h + 2.281, 0), 0.079, OCHRE, 5)
            side.tube((1.051, h + 0.255, 0), (-1.053, h + 2.281, 0), 0.069, IRON, 5)
            side.tile(0, h + 2.223, 0, 2.494, 0.225, 0.204, IRON)
        g.cylinder(x, h + 2.239, z, 1.731, 2.109, COPPER, 16)
        for level in (2.313, 3.359, 4.246):
            g.cylinder(x, h + level, z, 1.813, 0.157, OCHRE, 16)
        g.cylinder(x, h + 4.39, z, 1.928, 0.746, IRON, 16, 0.128)
        g.cylinder(x, h + 5.129, z, 0.133, 0.362, OCHRE, 8)
        return
    if zone == 'gehenna' and style in (0, 4):
        # Daylight sawteeth over the workshop, with glazed north clerestories.
        g.air_block(x, h + 0.44, z, w * 0.72, 1.39, d * 0.73)
        ww, step = w * 0.689, d * 0.234
        for j in (-1, 0, 1):
            f = Face(x, z + step * (j - 0.5), 0)
            f.tile(0, h + 0.892, 0.076, ww, 1.759, 0.158, IRON)
            f.tile(0, h + 0.994, -0.023, ww - 0.364, 1.278, 0.051, pane)
            for k in range(-2, 3):
                f.tile(k * ww * 0.161, h + 0.91, -0.064, 0.104, 1.613, 0.061, OCHRE)
            f.slope(0, h + 1.797, 0.0, ww, 1.693, step - 0.089, cap)
            for k in (-1, 1):
                x0 = ww * 0.496 * k
                g.emit(
                    [f.at(x0, h + 0.05, 0.05), f.at(x0, h + 1.762, 0.05), f.at(x0, h + 0.05, step - 0.059)],
                    [(0, 1, 2) if k > 0 else (0, 2, 1)],
                    wall,
                )
        return
    if zone == 'gehenna':
        for s in (-1, 1):
            bx, bz = x + w * 0.22 * s, z + d * 0.09
            g.air_block(bx, h + 0.44, bz, 2.63, 2.71, 2.63)
            g.cylinder(bx, h, bz, 1.25, 2.65, 'aa6457', 14)
            for k in (0.19, 1.63, 2.66):
                g.cylinder(bx, h + k, bz, 1.34, 0.107, cap, 14)
            g.cylinder(bx, h + 2.75, bz, 0.864, 0.32, IRON, 12)
            if style % 2 == 0:
                g.cylinder(bx, h + 3, bz, 0.35, 1.0 + style * 0.36, ROSE, 12)
                g.cylinder(bx, h + 3.98 + style * 0.36, bz, 0.394, 0.21, IVORY, 12)
        g.beam((x - w * 0.24, h + 2.29, z), (x + w * 0.24, h + 2.29, z), 0.23, OCHRE)
        roof_unit(x, h + 0.05, z - d * 0.273, SILVER)
        return
    if zone == 'sunny' and style == 0:
        # A glasshouse in a white steel frame, open service yard on the other half.
        u = x - w * 0.169
        g.air_block(u, h + 0.436, z, w * 0.398, 2.279, d * 0.622)
        g.box(u, h + 0.968, z, w * 0.348, 1.812, d * 0.579, pane)
        g.box(u, h + 0.237, z, w * 0.372, 0.398, d * 0.596, cap)
        g.box(u, h + 1.832, z, w * 0.387, 0.132, d * 0.601, IVORY)
        hip(u, h + 1.883, z, w * 0.375, d * 0.592, 0.873, 0.186, d * 0.557, pane)
        for i in range(-2, 3):
            v = z + i * 0.138 * d
            for sign in (-1, 1):
                q = u + sign * w * 0.177
                g.box(q, h + 1.091, v, 0.089, 1.617, 0.099, IVORY)
                g.beam((q, h + 1.924, v), (u, h + 2.776, v), 0.063, IVORY, 4)
        g.box(u, h + 2.749, z, 0.22, 0.118, d * 0.576, cap)
        roof_unit(x + w * 0.219, h + 0.059, z + 0.166 * d, IVORY)
        mast(x + w * 0.255, h + 0.106, z - 0.259 * d, 4.09)
        g.air_block(x + w * 0.219, h + 0.441, z + 0.166 * d, 1.703, 0.797, 1.588)
        return
    g.air_block(x - w * 0.17, h + 0.44, z, w * 0.39, 1.54, d * 0.53)
    g.box(x - w * 0.17, h + 0.90, z, w * 0.36, 1.72, d * 0.49, wall)
    g.box(x - w * 0.17, h + 1.81, z, w * 0.39, 0.166, d * 0.53, cap)
    g.box(x - w * 0.17, h + 1.924, z, w * 0.38, 0.091, d * 0.52, accent)
    for s in (-1, 1):
        g.box(x - w * 0.17, h + 0.97, z + s * (d * 0.245 + 0.016), w * 0.21, 0.714, 0.072, pane)
        g.box(x - w * 0.17, h + 0.609, z + s * (d * 0.245 + 0.041), w * 0.237, 0.089, 0.126, cap)
        g.box(x - w * 0.17, h + 0.961, z + s * (d * 0.245 + 0.066), 0.059, 0.735, 0.045, IVORY)
    if zone in ('sunny', 'abydos'):
        service = Face(x + w * 0.019, z - 0.068 * d, pi / 2)
        service.lip(0, h + 0.925, -w * 0.008, 0.921, 1.701, w * 0.012, cap)
        service.ink(0, h + 1.413, 0.009, 0.686, 0.381, pane)
        service.ink(-0.216, h + 0.865, 0.019, 0.178, 0.055, IVORY)
        g.box(x + w * 0.117, h + 0.124, z - 0.068 * d, 1.631, 0.11, 1.121, SILVER)
        v = z + d * 0.226 * side
        if style == 4:
            for k in range(3):
                panel = Face(x - 0.168 * w, z + (k - 1.5) * d * 0.132, 0)
                panel.tile(0, h + 2.087, 0.076, w * 0.295, 0.286, 0.071, STEEL)
                panel.slope(0, h + 2.316, 0, w * 0.307, 0.317, d * 0.129, '4a91b2')
                for j in (-1, 0, 1):
                    panel.tube(
                        (w * 0.122 * j, h + 2.338, 0), (w * 0.122 * j, h + 2.027, d * 0.126), 0.026, SILVER, 4
                    )
        elif style == 2:
            for s in (-1, 1):
                g.box(x + w * 0.211, h + 0.324, z + s * 1.137, 1.358, 0.454, 0.388, WOOD)
                g.box(x + w * 0.211, h + 0.55, z + s * 1.137, 1.412, 0.094, 0.457, IVORY)
        elif style == 1:
            g.cylinder(x - w * 0.186, h + 1.919, v, 0.115, 0.936, STEEL, 7)
            g.cylinder(x - w * 0.186, h + 2.809, v, 0.163, 0.089, cap, 7)
    if zone == 'eridu':
        u = x + w * 0.229
        if style == 0:
            # Hexagonal archive silo under the lost relay.
            g.air_block(u, h + 0.44, z, 2.879, 4.031, 2.879)
            g.cylinder(u, h + 0.03, z, 1.519, 3.811, cap, 8, 1.273)
            for level in range(4):
                g.cylinder(u, h + 0.36 + level * 0.948, z, 1.56 - level * 0.068, 0.149, STEEL, 8)
            g.cylinder(u, h + 3.748, z, 1.419, 0.476, wall, 8)
            g.cylinder(u, h + 4.205, z, 1.441, 0.123, TURQUOISE, 8)
            g.cylinder(u, h + 4.328, z, 0.829, 0.364, cap, 8)
        elif style in (1, 2):
            g.air_block(u, h + 0.441, z, w * 0.214, 1.29, d * 0.651)
            for i in range(3):
                g.box(u, h + 0.75, z + d * (i - 1) * 0.23, w * 0.209, 1.41, d * 0.201, cap)
                g.box(
                    u,
                    h + 1.52,
                    z + d * (i - 1) * 0.23,
                    w * 0.214,
                    0.16,
                    d * 0.21,
                    PINK if i == style else TURQUOISE,
                )
            mast(x - w * 0.173, h + 1.961, z, 3.48 + style)
        else:
            # Back-to-back cooling fans; a rescue light still works on the roof.
            g.air_block(u, h + 0.441, z, 1.774, 1.051, d * 0.594)
            for k in (-1, 1):
                roof_unit(u, h + 0.1, z + k * d * 0.144, STEEL)
            g.cylinder(x - w * 0.172, h + 1.955, z, 0.438, 0.442, cap, 8)
            g.cylinder(x - w * 0.172, h + 2.381, z, 0.272, 0.299, PINK, 8)
    elif style == 1 or zone == 'abydos' and style < 3:
        tx = x + w * 0.19
        g.air_block(tx, h + 0.44, z, 2.29, 2.26, 2.29)
        g.cylinder(tx, h, z, 1.05, 1.61, WOOD, 14)
        for level in (0.13, 1.1, 1.58):
            g.cylinder(tx, h + level, z, 1.103, 0.098, STEEL, 14)
        g.cylinder(tx, h + 1.671, z, 1.24, 1.04, cap, 14, 0.14)
        mast(tx, h + 2.65, z, 1.86)
    elif style in (0, 4):
        g.air_block(x + w * 0.242, h + 0.44, z, 1.709, 0.79, d * 0.28 + 1.6)
        roof_unit(x + w * 0.242, h + 0.05, z + d * 0.147, IVORY)
        roof_unit(x + w * 0.242, h + 0.05, z - d * 0.132, IVORY)
        if style == 0:
            mast(x - w * 0.14, h + 1.92, z, 2.95)
    else:
        g.air_block(x + w * 0.21, h + 2.45, z, w * 0.345, 0.154, d * 0.58)
        for s in (-1, 1):
            for k in (-1, 1):
                g.cylinder(x + w * (0.208 + 0.125 * s), h, z + d * 0.245 * k, 0.07, 2.57, STEEL, 7)
        for k in range(-3, 4):
            g.box(
                x + w * 0.21,
                h + 2.53,
                z + d * 0.083 * k,
                w * 0.341,
                0.118,
                d * 0.073,
                accent if k % 2 else IVORY,
            )
        g.box(x + w * 0.21, h + 0.524, z, 1.73, 0.132, 1.6, IVORY)
        g.cylinder(x + w * 0.21, h, z, 0.19, 0.51, STEEL, 8)
    if seed % 6 == 2 and span > 7:
        # A roof-edge enamel roundel, readable from the neighbouring blocks.
        g.air_block(
            *face.at(0, h + 0.85, -0.336),
            3.98 if front % 2 == 0 else 0.33,
            1.71,
            0.33 if front % 2 == 0 else 3.98,
        )
        face.tile(0, h + 1.711, -0.336, 3.98, 1.662, 0.281, IRON)
        face.ink(0, h + 1.711, -0.181, 3.79, 1.53, accent)
        logo(face, 0, h + 1.711, -0.159, 1.38, BRANDS[zone][seed % len(BRANDS[zone])][2], WARM)
        for side in (-1, 1):
            face.tile(1.51 * side, h + 0.696, -0.355, 0.105, 1.29, 0.106, STEEL)


def rail_gate(x, z, w, d, h, wall, pane, accent, seed):
    """Above the podium, maintain a continuous 4 m wide train bore at y=12.5."""
    # The track enters through the east and west walls of this building.
    g.box(x, 7.15, z, w - 0.25, 6.5, d - 0.25, wall)
    g.box(x, 14.65 + (h - 14.65) / 2, z, w - 0.25, h - 14.65, d - 0.25, wall)
    for sign in (-1, 1):
        # Two stair cores and yellow warning strips on both platform edges.
        run = (d - 0.25 - 4) * 0.5
        g.box(x, 12.5, z + sign * (2 + run * 0.5), w - 0.25, 4.31, run, SILVER)
        g.box(x, 11.13, z + sign * 1.83, w, 0.51, 0.88, STEEL)
        g.box(x, 11.401, z + sign * 1.49, w, 0.045, 0.116, LAMP)
        g.box(x, 14.582, z + sign * 1.39, w, 0.154, 0.169, TURQUOISE)
    for side in (1, 3):
        f = Face.on(x, z, w, d, side)
        for j in (0, 1):
            ribbon(f, 5.64 + j * 3.1, d, 2.51, pane, INK, wall, accent, 1, j)
        elevation(f, 'millennium', d, h, wall, pane, accent, seed, True, 14.83)
        for sign in (-1, 1):
            f.lip(sign * 2.29, 12.55, 0.18, 0.49, 4.05, 0.62, IVORY)
            f.lip(sign * 2.218, 12.55, 0.46, 0.18, 4.05, 0.188, TURQUOISE)
            f.ink(sign * 4.23, 12.66, -0.11, 2.635, 3.68, pane)
            for j in range(3):
                f.ink(sign * 4.23, 11.45 + j * 1.27, -0.077, 2.64, 0.113, accent)
        f.lip(0, 14.97, 0.211, 5.64, 0.802, 0.72, INK)
        f.type(0, 15, 0.61, 'M / TRANSIT', 0.622, WARM)
        f.lip(0, 10.22, 0.074, d - 0.24, 0.58, 0.53, accent)


def corner_wing(zone, x, z, w, d):
    """The two perpendicular reservations overlap at a harbour corner.

    Physically join their roofs; avoid two facades occupying the same wall.
    Collision remains the two original reservations.
    """
    if abs(x) + abs(z) != 123:
        return x, z, w, d
    east = x > 0
    north = z < 0
    crossed = (
        (zone not in ('abydos', 'gehenna') and north)
        or (zone not in ('abydos', 'gehenna') and east and zone != 'eridu')
        or (not east and not north and zone != 'eridu')
    )
    if not crossed or (zone == 'eridu' and not east):
        return x, z, w, d
    if abs(x) == 63:
        return x, (56.25 if z > 0 else -56.25), w, 4.40
    return (60.77 if x > 0 else -60.77), z, 13.46, d


def street_ends(zone, x, z, front):
    """Return the exposed walls on a quay, corner wing or disconnected ruin."""
    sides = {(front + 2) % 4}
    gap = min(abs(x), abs(z))
    if abs(gap - (10.2 if zone == 'sunny' else 12)) < 0.15:
        toward = (2 if z > 0 else 0) if abs(x) > abs(z) else (3 if x > 0 else 1)
        sides.add(toward)
    if zone in ('abydos', 'gehenna'):
        if x == 60:
            sides.add(1)
        if z == -60:
            sides.add(2)
    if zone == 'eridu':
        if x == -63 or z == 63:
            sides.update(((front + 1) % 4, (front - 1) % 4))
        if z == -63 and x == -60:
            sides.add(3)
        if x == 63 and z == 60:
            sides.add(0)
    return sides


def build(zone, x, z, w, d, h, faces, seed, name=None, solid=True):
    """One complete tenement, including every elevation and its roof silhouette."""
    arcade = solid and promenade.storefront(zone, x, z)
    if solid and not arcade:
        g.block(x, h * 0.5, z, w, h, d)
    x, z, w, d = corner_wing(zone, x, z, w, d)
    walls, lit, blue, cap, _ = SILHOUETTES[zone]
    r = Random(seed * 11 + 17)
    brand = BRANDS[zone][seed % len(BRANDS[zone])]
    if name:
        brand = (name, *brand[1:])
    accent = brand[3]
    wall = r.choice(walls)
    pane = lit if r.random() < 0.6 else blue
    if arcade:
        promenade.gallery(zone, x, z, w, d, h, faces, wall, pane, accent, seed)
        rooftop(zone, x, z, w, d, h, wall, pane, accent, seed, faces[0])
        return
    station = zone == 'millennium' and abs(x) == 63 and abs(z) == 36
    g.box(x, 1.96, z, w - 0.74, 3.92, d - 0.74, wall)
    g.box(x, 0.253, z, w - 0.095, 0.45, d - 0.095, cap)
    if station:
        g.air_block(x, 0, z, w + 0.54, 10.41, d + 0.54)
        g.air_block(x, 14.43, z, w + 0.54, h - 13.99, d + 0.54)
        for sign in (-1, 1):
            g.air_block(x, 10.4, z + sign * (d / 4 + 1), w + 0.54, 4.04, d / 2 - 2)
    else:
        g.air_block(x, 0, z, w + 0.53, h + 0.44, d + 0.53)
        g.box(x, (h + 3.88) * 0.5, z, w - 0.249, h - 3.88, d - 0.249, wall)
    for sx in (-1, 1):
        for sz in (-1, 1):
            g.box(x + sx * (w / 2 - 0.235), 1.95, z + sz * (d / 2 - 0.235), 0.448, 3.9, 0.448, wall)
    primary = faces[0]
    ends = street_ends(zone, x, z, primary) if len(faces) == 1 else set()
    for bearing in range(4):
        f = Face.on(x, z, w, d, bearing)
        span = d if bearing % 2 else w
        choice = seed * 5 + 3 * bearing
        if bearing in faces:
            shop(f, zone, span, brand, choice, bearing != primary, wall, True)
            if not station:
                elevation(f, zone, span, h, wall, pane, accent, choice)
        elif station and bearing % 2:
            f.lip(0, 1.91, -0.124, span - 0.13, 3.79, 0.53, STEEL)
            f.ink(0, 2, 0.155, span - 0.88, 2.11, pane)
            f.ink(0, 1.92, 0.177, span - 0.88, 0.13, MINT)
        elif bearing in ends:
            service_wall(f, span, h, zone, wall, pane, accent, choice)
        else:
            party_wall(f, span, h, zone, wall, pane, accent, choice)
    if station:
        rail_gate(x, z, w, d, h, wall, pane, accent, seed)
    rooftop(zone, x, z, w, d, h, wall, pane, accent, seed, primary)
