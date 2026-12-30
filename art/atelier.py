"""Batched facade construction in metre units, for the six towns and their outskirts.

A frontage is drawn left-to-right in (u, height, out). Positive out is towards
the street, and bearing 0 faces south (+Z). Shapes are baked into the actual
3D mesh, including returns, soffits and roof equipment.
"""

from math import cos, sin, pi, tau, hypot
from random import Random

import geometry as g

IVORY = 'fff9da'
SHADE = '435976'
INK = '233251'
SILVER = 'adcfec'
BRASS = 'e7a749'
CREAM = 'fff7df'
PALE = 'd7edff'
TURQUOISE = '+80fff3'
LAMP = '+ffe998'
# Each district has a small and stable material set. Pane colours are also the
# keys that route glass to the day/night window material in Godot.
SILHOUETTES = {
    'sunny': (('e9f6fc', 'fff1d6', 'e8e5fc'), '4a91b2', '82c9de', '305476', 'ed647b'),
    'millennium': (('e3fafc', 'd7edff', 'f4faff'), '4785b2', '6dc4da', '5481ac', '1382db'),
    'abydos': (('fffaf0', 'ffe1ae', 'fffde5'), '1b627b', '42b1b8', 'e7795d', '229dba'),
    'gehenna': (('cc785b', 'd8805f', '9e6272'), '203457', '54395b', '513947', 'e16b37'),
    'trinity': (('fff4db', 'ffe5d4', 'fff6e6'), '5f99c8', 'a1c9e8', '6d6f89', '44838c'),
    'eridu': (('7b939b', '7f9b9f', '6a7889'), '203457', '3b4564', '374759', '497769'),
}


class Face:
    """Right-handed front view of any exterior wall, with a fixed horizontal origin."""

    def __init__(self, x, z, direction):
        self.x, self.z = x, z
        self.a = direction
        self.c, self.s = cos(direction), sin(direction)

    @classmethod
    def on(cls, x, z, w, d, bearing):
        angle = bearing * pi / 2
        deep = d if bearing % 2 == 0 else w
        return cls(x + sin(angle) * deep / 2, z + cos(angle) * deep / 2, angle)

    def at(self, u, y, out):
        return self.x + self.c * u + self.s * out, y, self.z - self.s * u + self.c * out

    def tile(self, u, v, out, w, h, depth, tint):
        g.box(*self.at(u, v, out), w, h, depth, tint, a=self.a)

    def ink(self, u, v, out, w, h, tint):
        """A painted detail on a solid backing. Never used as a freestanding cutout."""
        p = self.at
        l, r, b, t = u - w * 0.5, u + w * 0.5, v - h * 0.5, v + h * 0.5
        g.emit((p(l, b, out), p(r, b, out), p(r, t, out), p(l, t, out)), [(0, 1, 2, 3)], tint)

    def lip(self, u, v, out, w, h, depth, tint):
        """A five-sided extrusion. Omit its permanently hidden rear cap."""
        p = self.at
        l, r, b, t = u - w * 0.5, u + w * 0.5, v - h * 0.5, v + h * 0.5
        a, z = out - depth * 0.5, out + depth * 0.5
        g.emit(
            [(p(i, j, k)) for k in (a, z) for i, j in ((l, b), (r, b), (r, t), (l, t))],
            [(4, 5, 6, 7), (0, 1, 5, 4), (7, 6, 2, 3), (4, 7, 3, 0), (1, 2, 6, 5)],
            tint,
        )

    def slope(self, u, v, out, w, h, depth, tint):
        p = self.at
        a, b = u - w * 0.5, u + w * 0.5
        # Sewn lining and edge binding, visible from the pavement below.
        pts = [p(a, v, out), p(a, v - h, out + depth), p(b, v - h, out + depth), p(b, v, out)]
        layers = pts + [(x, y - 0.033, z) for x, y, z in pts]
        g.emit(layers, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3)], tint)

    def stroke(self, u, v, a, b, out, width, tint):
        length = hypot(a - u, b - v)
        if length < 0.0001:
            return
        p = self.at
        h, k = (v - b) * width / (2 * length), (a - u) * width / (2 * length)
        g.emit(
            (p(u - h, v - k, out), p(a - h, b - k, out), p(a + h, b + k, out), p(u + h, v + k, out)),
            [(0, 1, 2, 3)],
            tint,
        )

    def disc(self, u, v, out, radius, tint, n=12, aspect=1.0):
        g.emit(
            [
                self.at(u + radius * cos(i * tau / n), v + radius * aspect * sin(i * tau / n), out)
                for i in range(n)
            ],
            [tuple(range(n))],
            tint,
        )

    def tube(self, start, end, radius, tint, n=6):
        g.beam(self.at(*start), self.at(*end), radius, tint, n)

    def type(self, u, v, out, label, height, tint):
        g.text(*self.at(u, v, out), label, height, tint, self.a)
        # Signs stand proud of their frames. Flat paint needs no side triangles.
        g.signs[-1].data.extrude = 0
        g.signs[-1].data.resolution_u = 2


def satellite(zone, x, y, z, w, d, h, seed):
    """Compact four-sided building for mountain and harbour infill.

    Append to the caller's open geometry batch. Base altitude is y. The
    parapet is at y+h, with a further 0.9–3 m for service structures.
    """
    r = Random(seed)
    walls, coast, clear, cap, accent = SILHOUETTES[zone]
    wall, glass = r.choice(walls), r.choice([coast, clear])
    feet = min(h * 0.21, 3.7)
    top = y + h
    # Recess the continuous glass skin behind real sill, lintel and four piers.
    g.box(x, y + feet * 0.5, z, w * 0.995, feet, d * 0.995, cap)
    g.box(x, y + (h + feet) * 0.5, z, w - 0.27, h - feet, d - 0.27, glass)
    g.box(x, y + feet, z, w + 0.16, 0.39, d + 0.16, wall)
    g.box(x, top - 0.29, z, w, 0.58, d, wall)
    g.box(x, top + 0.04, z, w + 0.23, 0.10, d + 0.23, cap)
    for sx in (-1, 1):
        for sz in (-1, 1):
            g.box(
                x + sx * (w * 0.5 - 0.33),
                y + (h + feet) * 0.5,
                z + sz * (d * 0.5 - 0.35),
                0.66,
                h - feet - 0.22,
                0.70,
                wall,
            )
    style = r.randrange(4)
    if style == 0:
        g.box(x, top + 0.70, z, w * 0.76, 1.32, d * 0.69, wall)
        g.box(x, top + 1.39, z, w * 0.79, 0.16, d * 0.72, accent)
        g.box(x, top + 1.98, z, w * 0.27, 1.13, d * 0.4, cap)
    elif style == 1:
        g.box(x, top + 0.62, z, w * 0.37, 1.12, d * 0.53, wall)
        g.box(x, top + 1.14, z, w * 0.4, 0.16, d * 0.56, cap)
        g.box(x + w * 0.3, top + 0.38, z - 0.19 * d, w * 0.15, 0.63, d * 0.28, accent)
    elif style == 2:
        g.box(x, top + 0.53, z, w * 0.53, 0.97, d * 0.73, glass)
        g.box(x, top + 1.05, z, w * 0.55, 0.14, d * 0.75, wall)
        g.box(x - 0.37 * w, y + h * 0.5, z, 0.42, h + 0.44, d + 0.16, accent)
    else:
        g.box(x - 0.15 * w, top + 0.65, z, 0.34 * w, 1.21, d * 0.4, wall)
        g.cylinder(x + 0.22 * w, top + 0.04, z, 0.14 * min(w, d), 1.6, cap, 8)
    for side in range(4):
        face = Face.on(x, z, w, d, side)
        span = (w if side % 2 == 0 else d) - 1.6
        if span <= 0:
            continue
        face.ink(0, y + feet * 0.46, 0, span, 0.62 * feet, glass)
        face.ink(0, y + feet * 0.87, 0.035, span, 0.13, accent)
        if style != 2 and h > 9:
            face.ink(0, y + feet + (h - feet) * 0.52, -0.111, span, 0.32, wall)
