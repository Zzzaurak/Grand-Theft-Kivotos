"""Three moored vessels. Hull stations are in units of design waterline length
and half-beam. The flight camera can get below the rail or look down onto deck.
"""

from math import cos, sin, pi

import geometry as g
from atelier import Face, IVORY, INK, PALE, SILVER, BRASS, LAMP, TURQUOISE
from civic import emblem

WATERLINE = (
    (-1, 0.61),
    (-0.94, 0.88),
    (-0.84, 1),
    (0.59, 1),
    (0.76, 0.86),
    (0.90, 0.54),
    (0.97, 0.22),
    (1, 0.028),
)
CABIN = ((-1, 0.72), (-0.971, 0.922), (-0.86, 1), (0.788, 1), (0.955, 0.898), (1, 0.622))
FOAM = 'edf8ed'
MARINE = '204e75'
GLASS = '578f9d'
GOLD = 'ffa048'
TEAK = 'f1ba84'
TOMATO = 'ec6044'
MAGENTA = '+ff587d'
FIR = '21617a'
LIGHT = '+fff3c6'


class Vessel(Face):
    def __init__(self, x, z, angle, datum, length, beam):
        super().__init__(x, z, angle)
        self.datum = datum
        self.length = length
        self.beam = beam

    def at(self, u, y, v):
        return super().at(u, y + self.datum, v)

    def side(self, u, y, v, direction):
        x, h, z = self.at(u, y, v)
        return Face(x, z, self.a + direction * pi / 2), h

    def pipe(self, u, y, v, r, h, tint, n=10, top=None):
        g.cylinder(*self.at(u, y, v), r, h, tint, n, top)

    def volume(self, u, y, v, w, h, d):
        if abs(self.s) > 0.5:
            w, d = d, w
        g.air_block(*self.at(u, y, v), w, h, d)

    def ring(self, u, y, v, r, thickness, tint):
        g.ring(*self.at(u, y, v), r, thickness, tint, False, 24)

    def shell(self, center, v, profile, courses):
        """Loft chine, boot stripe, flared gunwale, deck cap and cabin returns."""
        path = list(profile) + [(a, -b) for a, b in reversed(profile)]
        n = len(path)
        # Clockwise in XZ, viewed from below. Reverse the cap at the top.
        path.reverse()
        prev = []
        for y, xradius, zradius, tint in courses:
            ring = [self.at(center + u * xradius, y, v + k * zradius) for u, k in path]
            if not prev:
                g.emit(ring, [tuple(range(n))], tint)
            else:
                g.emit(prev + ring, [(i, i + n, n + (i + 1) % n, (i + 1) % n) for i in range(n)], tint)
            prev = ring
        g.emit(ring, [tuple(reversed(range(n)))], tint)

    def fence(self, a, b, count, light=False):
        for j in range(count + 1):
            t = j / count
            u, y, v = (c * (1 - t) + d * t for c, d in zip(a, b))
            self.tile(u, y + 0.45, v, 0.053, 0.937, 0.053, IVORY)
        for h in (0.43, 0.912):
            self.tube(
                (a[0], a[1] + h, a[2]), (b[0], b[1] + h, b[2]), 0.046, LIGHT if light and h > 0.5 else IVORY, 5
            )

    def hull(self, color, accent, deck):
        l, w = self.length, self.beam
        self.shell(
            0,
            0,
            WATERLINE,
            [
                (-2.8, l * 0.83, w * 0.52, INK),
                (-1.7, l * 0.94, w * 0.87, '8d5256'),
                (0, l, w, TOMATO),
                (0.148, l * 1.002, w * 1.004, TOMATO),
                (0.35, l * 1.004, w * 1.006, accent),
                (deck - 0.288, l * 1.034, w * 1.032, color),
                (deck - 0.201, l * 1.039, w * 1.039, accent),
                (deck - 0.047, l * 1.038, w * 1.036, IVORY),
                (deck, l * 1.031, w * 1.032, TEAK),
            ],
        )
        for s in (-1, 1):
            path = [(l * 1.022 * r, deck, w * s * 0.981 * q) for r, q in WATERLINE]
            for a, b in zip(path, path[1:]):
                self.fence(a, b, max(1, int((b[0] - a[0]) / 2.25)))
            for pos in (-0.86, -0.62, -0.21, 0.12, 0.512):
                u = pos * l
                self.pipe(u, deck, 5.3 * s, 0.162, 0.476, INK)
                self.pipe(u, deck + 0.437, 5.3 * s, 0.241, 0.084, SILVER)
            # Mooring-chain eyes and flush stem lights.
            self.tube((0.851 * l, deck, 0.437 * w * s), (0.92 * l, deck + 0.063, 0.397 * w * s), 0.269, INK)
            self.pipe(0.864 * l, deck, 0.427 * w * s, 0.228, 0.789, IVORY)
            self.pipe(0.864 * l, deck + 0.772, 0.427 * w * s, 0.246, 0.209, MAGENTA if s > 0 else TURQUOISE)
        self.fence((-1.022 * l, deck, -0.598 * w), (-1.022 * l, deck, 0.598 * w), 4)
        self.volume(-l * 0.12, -1.48, 0, l * 1.76, deck + 1.58, w * 2.069)
        self.volume(l * 0.872, -0.691, 0, l * 0.287, deck + 0.74, w * 1.171)

    def pier(self, side, floor, deck, dist, u):
        """The berth is on the south face of the hotel ship and west of each workboat."""
        rim = dist * side
        # Bollard leads slacken over the water, clear of the gangway.
        for sign in (-1, 1):
            land = sign * self.length * 0.713
            self.pipe(land, floor - 0.21, rim, 0.18, 0.963, INK)
            self.pipe(land, floor + 0.716, rim, 0.249, 0.126, BRASS)
            for offset in (-0.151, 0.151):

                def at(t):
                    reach = (self.beam * 0.814) * (1 - t) + dist * t
                    return (
                        land + sign * (t - 1) * 3.87 + offset,
                        deck + 0.31 + (floor + 0.32 - deck) * t - 2.26 * t * (1 - t),
                        side * reach,
                    )

                for j in range(9):
                    self.tube(at(j / 9), at((j + 1) / 9), 0.033, IVORY, 5)
        width = 2.06
        length = dist - self.beam
        count = round(length / 0.434)
        for i in range(count):
            t = (i + 0.5) / count
            self.tile(
                u,
                deck - 0.068 + (floor + 0.31 - deck) * t,
                side * (self.beam + length * t),
                width,
                0.132,
                length / count + 0.022,
                'db985a' if i % 2 else TEAK,
            )
        for sign in (-1, 1):
            a = (u + sign * (width * 0.5 - 0.08), deck, side * self.beam)
            b = (a[0], floor + 0.301, rim)
            self.tube(a, b, 0.124, MARINE)
            self.fence(a, b, round(length / 1.6))

    def bridge(self, u, floor, length, width, accent):
        # Raked wheelhouse with wraparound glazing.
        w, d = length * 0.5, width * 0.5
        self.shell(
            u,
            0,
            CABIN,
            [
                (floor, w, d, IVORY),
                (floor + 0.77, w, d, FOAM),
                (floor + 2.13, w + 0.315, d + 0.281, GLASS),
                (floor + 2.164, w + 0.472, d + 0.442, accent),
                (floor + 2.411, w + 0.471, d + 0.442, IVORY),
            ],
        )
        self.volume(u, floor, 0, length + 0.528, 2.47, width + 0.493)
        for s in (-1, 1):
            for j in range(-3, 4):
                x = u + j * w * 0.253
                self.tube((x, floor + 0.665, s * d), (x, floor + 2.18, s * (d + 0.301)), 0.066, IVORY)
            for j in range(-2, 3):
                v = j * d * 0.288
                self.tube((u + s * w, floor + 0.665, v), (u + s * (w + 0.335), floor + 2.165, v), 0.073, IVORY)
            self.tile(
                u, floor + 2.565, s * (d + 0.069), w * 0.372, 0.151, 0.36, MAGENTA if s > 0 else TURQUOISE
            )

    def mast(self, u, deck, height):
        self.pipe(u, deck, 0, 0.163, height, IVORY, 10, 0.069)
        for level, span in ((0.37, 3.58), (0.61, 2.266), (0.833, 1.624)):
            y = deck + level * height
            self.tile(u, y, 0, 0.127, 0.129, span, IVORY)
            for s in (-1, 1):
                self.tube((u, y - 0.53, 0), (u, y, s * span * 0.417), 0.048, IVORY)
                self.pipe(u, y, s * span * 0.481, 0.094, 0.288, TURQUOISE if s < 0 else LAMP, 6)
        self.pipe(u, deck + height, 0, 0.12, 0.21, LAMP, 8)
        self.tile(u - 0.447, deck + height - 0.621, 0, 0.841, 0.491, 0.042, TOMATO)
        self.tile(u - 0.215, deck + height - 0.621, 0, 0.179, 0.495, 0.058, IVORY)

    def buoy(self, u, deck, v):
        # A tape-wrapped lifering on each open railing.
        for i in range(16):

            def point(j):
                angle = j * pi / 8
                return u + 0.344 * cos(angle), deck + 0.49 + 0.344 * sin(angle), v

            self.tube(point(i), point(i + 1), 0.094, IVORY if i % 4 == 0 else TOMATO, 5)

    def raft(self, u, v, deck):
        self.shell(
            u,
            v,
            CABIN,
            [
                (deck, 1.748, 0.421, TOMATO),
                (deck + 0.62, 1.918, 0.681, TOMATO),
                (deck + 0.781, 1.886, 0.691, IVORY),
                (deck + 1.212, 1.393, 0.516, TOMATO),
            ],
        )
        for x in (u - 1.216, u + 1.216):
            base = v - 0.869 * (1 if v > 0 else -1)
            self.tube((x, deck - 0.572, base), (x, deck + 2.164, base), 0.09, MARINE)
            self.tube((x, deck + 1.37, base), (x, deck + 2.164, v), 0.066, IVORY)
            self.tube((x, deck + 2.164, base), (x, deck + 2.164, v), 0.097, IVORY)
            self.tube((x, deck + 2.181, v), (x, deck + 1.18, v), 0.042, INK)
        for k in (-1, 0, 1):
            self.tile(u + 0.786 * k, deck + 0.883, v, 0.477, 0.26, 1.308, INK)


def liner(x, z):
    s = Vessel(x, z, 0, -1.35, 31.4, 6.9)
    s.hull(MARINE, GOLD, 4.576)
    s.pier(1, 1.35, 4.576, 27.4, -16.7)
    for side in (-1, 1):
        f, h = s.side(-1.4, 2.547, 7.196 * side, 0 if side == 1 else 2)
        f.tile(0, h, 0, 23.18, 2.152, 0.324, FIR)
        f.ink(0, h, 0.178, 22.87, 1.988, MARINE)
        for j in (-1, 1):
            f.ink(0, h + 0.911 * j, 0.19, 22.68, 0.062, GOLD)
            emblem(f, 10.225 * j, h, 0.204, 0.686, TURQUOISE)
        f.type(0, h, 0.246, 'E M E R A L D   S T A R', 1.799, LIGHT)
        for u in (-19.2, -6.54, 6.54, 15.1):
            s.buoy(u, 4.576, 6.878 * side)
        for j in range(-14, 13):
            if -8 <= j <= 7:
                continue
            u = j * 1.56
            if u > 17:
                continue
            # Recessed brass portholes just above the boot stripe.
            s.tube((u, 2.38, 6.86 * side), (u, 2.38, 7.18 * side), 0.342, BRASS, 12)
            s.tube((u, 2.38, 7.167 * side), (u, 2.38, 7.225 * side), 0.246, GLASS, 12)
    for j in range(3):
        y = 4.578 + j * 2.65
        l, d = (21.99 - 1.46 * j), (5.61 - 0.31 * j)
        q = -1.604 + 0.46 * j
        s.shell(
            q,
            0,
            CABIN,
            [
                (y, l, d, IVORY),
                (y + 0.601, l, d, FOAM),
                (y + 1.949, l, d, GLASS),
                (y + 2.316, l, d, FOAM),
                (y + 2.331, l + 0.84, d + 0.867, FIR),
                (y + 2.498, l + 0.832, d + 0.85, IVORY),
                (y + 2.602, l + 0.829, d + 0.842, GOLD),
                (y + 2.65, l + 0.722, d + 0.786, TEAK),
            ],
        )
        s.volume(q, y, 0, 2 * l + 0.27, 2.66, 2 * d + 0.47)
        for side in (-1, 1):
            for n in range(-8, 8):
                u = q + n * l * 0.104
                s.tile(u, y + 1.31, side * d, 0.124, 1.544, 0.195, IVORY)
                if n % 3 == 1:
                    s.tile(u + 0.455, y + 1.627, side * (d + 0.036), 0.596, 0.409, 0.163, LIGHT)
            for k in range(-3, 4):
                s.tile(q + side * l, y + 1.31, k * d * 0.141, 0.183, 1.513, 0.124, IVORY)
            if j == 1:
                for k in (-2, -1, 0, 1, 2):
                    s.raft(k * 5.675, side * (d + 0.937), y + 0.389)
            if j > 0:
                s.fence(
                    (q - l * 0.85, y + 2.656, side * (d + 0.72)),
                    (q + l * 0.818, y + 2.656, side * (d + 0.72)),
                    19,
                    True,
                )
            aft = q - l - 2.919
            for level in range(10):
                s.tile(aft + level * 0.256, y + 0.177 + level * 0.265, side * 1.92, 0.277, 0.15, 1.284, IVORY)
            for v in (1.393, 2.461):
                a, b = (aft - 0.08, y, side * v), (aft + 2.386, y + 2.513, side * v)
                s.tube(a, b, 0.102, MARINE)
                if v > 2:
                    s.fence(a, b, 3)
            if j > 0:
                # Short landings outside the raked stern, backed by their stringers.
                s.tile(aft, y - 0.104, side * 1.922, 1.229, 0.167, 1.319, TEAK)
    s.bridge(12.92, 12.528, 8.628, 8.88, FIR)
    s.mast(12.42, 14.932, 6.123)
    for k in (-1, 1):
        u = -3.733 + k * 3.39
        s.pipe(u, 12.528, 0, 1.504, 4.551, TOMATO, 24, 1.276)
        s.pipe(u, 15.58, 0, 1.411, 0.883, IVORY, 24)
        s.pipe(u, 17.011, 0, 1.389, 0.436, MARINE, 24)
        s.pipe(u, 17.442, 0, 1.085, 0.053, INK, 24)
        for side in (-1, 1):
            f, h = s.side(u, 14.326, side * 1.451, 0 if side == 1 else 2)
            emblem(f, 0, h, 0, 0.628, LIGHT)
        s.volume(u, 12.53, 0, 2.84, 4.97, 2.84)
        s.pipe(5.84, 12.52, 2.919 * k, 0.313, 1.349, IVORY)
        g.ball(*s.at(5.84, 14.1, 2.919 * k), 0.924, 0.882, 0.924, FOAM)
    # An inlaid lap pool, sun loungers, sailcloth and chaises on the aft deck.
    s.tile(-13.283, 12.614, 0, 7.028, 0.189, 5.39, IVORY)
    s.tile(-13.283, 12.681, 0, 6.681, 0.109, 5.16, '55c9da')
    for i in (-1, 0, 1):
        for side in (-1, 1):
            u, v = -13.32 + i * 2.06, side * 3.749
            s.tile(u, 12.785, v, 1.686, 0.22, 0.771, IVORY)
            s.tile(u - 0.497, 12.941, v, 0.614, 0.103, 0.638, TOMATO)
            s.pipe(u + 0.312, 12.57, v + 0.481, 0.055, 2.109, INK, 6)
            s.pipe(u + 0.312, 14.393, v + 0.481, 1.025, 0.372, FIR if i == 0 else TOMATO, 12, 0.07)
    # Pool ladder, scalloped pennants and the windlass pairs on the foredeck.
    for k in (-1, 1):
        s.tube((-15.331 + k * 0.28, 12.689, -2.49), (-15.331 + k * 0.28, 13.332, -2.49), 0.053, IVORY)
        s.tube((-15.331 + k * 0.28, 13.331, -2.49), (-15.331 + k * 0.28, 13.271, -2.967), 0.053, IVORY)
        for j in range(2):
            u = 22.227 + j * 2.466
            s.pipe(u, 4.557, k * 2.18, 0.528, 0.288, INK)
            s.pipe(u, 4.824, k * 2.18, 0.316, 0.43, MARINE)
            s.pipe(u, 5.215, k * 2.18, 0.497, 0.091, GOLD)
            s.pipe(u, 5.291, k * 2.18, 0.184, 0.067, IVORY)
        s.tube((23.032, 4.638, k * 2.149), (27.023, 4.638, k * 2.932), 0.121, INK)
    for j in range(5):
        s.tile(-13.283, 12.748, (j - 2) * 0.877, 6.432, 0.022, 0.037, 'b1faff')
    s.mast(-24.16, 4.584, 5.22)
    for k in (-1, 1):
        s.tube((-24.16, 8.64, 0), (-29.44, 4.63, 3.522 * k), 0.033, IVORY)
        for j in range(7):
            t = j / 6
            s.tile(
                -24.16 - 5.28 * t,
                8.441 - 4.01 * t,
                3.522 * k * t,
                0.047,
                0.393,
                0.28,
                (TOMATO, FOAM, GOLD, FIR)[j % 4],
            )


def freighter(x, z, side):
    s = Vessel(x, z, -side * pi / 2, -2.35, 21.82, 7.31)
    relief = side < 0
    paint = FIR if relief else 'a54942'
    band = 'ffba49' if not relief else '+80fff3'
    s.hull(paint, band, 3.314)
    s.pier(side, 2.35, 3.314, 17.32, 10.62)
    for a in (-1, 1):
        f, h = s.side(0, 1.72, 7.579 * a, 0 if a == 1 else 2)
        f.tile(0, h, 0, 10.42, 1.571, 0.244, INK)
        f.type(0, h, 0.16, 'P O R T   /   68' if not relief else 'R E S C U E   04', 1.197, LIGHT)
        for u in (-11, 6.1):
            s.buoy(u, 3.314, a * 7.238)
        for j in (-3, -2, 2, 3):
            q = j * 3.86
            s.tube((q, 1.91, 7.21 * a), (q, 1.91, 7.6 * a), 0.386, IVORY, 10)
            s.tube((q, 1.91, 7.579 * a), (q, 1.91, 7.628 * a), 0.28, GLASS, 10)
    for j in range(3):
        y = 3.32 + 2.263 * j
        d = 5.87 - 0.481 * j
        s.shell(
            -13.328,
            0,
            CABIN,
            [
                (y, 4.37, d, FOAM),
                (y + 0.727, 4.37, d, IVORY),
                (y + 1.78, 4.37, d, GLASS),
                (y + 2.126, 4.37, d, FOAM),
                (y + 2.232, 4.64, d + 0.41, paint),
                (y + 2.262, 4.627, d + 0.39, IVORY),
            ],
        )
        for a in (-1, 1):
            for u in (-1, 0, 1):
                s.tile(-13.328 + u * 1.75, y + 1.21, d * a, 0.153, 1.277, 0.258, IVORY)
            s.fence((-16.8, y + 2.266, a * (d + 0.343)), (-9.811, y + 2.266, a * (d + 0.343)), 5)
    s.volume(-13.328, 3.32, 0, 9.39, 7.07, 11.221)
    s.bridge(-13.37, 10.115, 6.681, 8.72, paint)
    s.mast(-12.411, 12.519, 5.08)
    s.mast(15.035, 3.32, 3.838)
    if relief:
        s.pipe(0.871, 3.305, 0, 6.14, 0.318, IVORY, 36)
        s.pipe(0.871, 3.614, 0, 5.895, 0.062, FIR, 36)
        s.ring(0.871, 3.683, 0, 4.524, 0.061, LAMP)
        s.tile(0.871, 3.703, 0, 3.855, 0.05, 0.591, PALE)
        for a in (-1, 1):
            s.tile(0.871 + a * 1.71, 3.704, 0, 0.61, 0.05, 5.24, PALE)
            s.raft(10.527, 3.04 * a, 3.883)
            s.pipe(-6.873, 3.317, a * 4.34, 0.952, 3.993, TOMATO, 16)
            s.pipe(-6.873, 7.186, a * 4.34, 1.031, 0.576, INK, 16)
            s.pipe(-6.873, 7.745, a * 4.34, 0.778, 0.045, MARINE, 16)
    else:
        for i in (-1, 0, 1):
            for j in (-1, 0, 1):
                count = (1, 2, 3)[(i + j) % 3]
                u, v = 1.172 + i * 6.765, j * 3.773
                for level in range(count):
                    y = 4.676 + level * 2.59
                    color = ('ca4448', '31779c', '8d5256', 'e5a545')[(i + j * 2 + level) % 4]
                    s.tile(u, y, v, 6.533, 2.557, 3.621, color)
                    for a in (-1, 1):
                        for k in range(-5, 6):
                            s.tile(u + k * 0.568, y, v + a * 1.801, 0.089, 2.314, 0.112, INK)
                        for k in (-1, 1):
                            s.tile(u + a * 3.267, y, v + k * 0.678, 0.11, 2.239, 0.119, SILVER)
                s.volume(u, 3.315, v, 6.536, count * 2.59, 3.661)
