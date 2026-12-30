"""Street kits, overhead lines, shop lights and seasonal trees used by each district."""

from math import pi
import random as rng

import geometry as g
import promenade
from planting import canopy, palm, understory
from geometry import box, cylinder, beam, block
from atelier import Face
from avenues import road_details, paint as stripe, streetlight, seat, feeders, network_signs

WHITE = 'fff9da'
DARK = '233251'
YELLOW = 'ffcb4b'
NEON = '+80fff3'
ZONE_PALETTES = {
    # paving, curb, asphalt
    'millennium': ('c1d9e8', 'f5ffff', '537296'),
    'abydos': ('f5e1b4', 'fff1cd', 'a19286'),
    'gehenna': ('afa6b4', 'cd9a76', '514e64'),
    'trinity': ('ebddcf', 'fffbe7', 'ae9f9e'),
    'eridu': ('81a6a6', '9ec6c3', '3d5966'),
}


def road(zone):
    walk, curb, asphalt = ZONE_PALETTES[zone]
    box(0, -0.165, 0, 140, 0.30, 140, asphalt)
    if zone == 'abydos':
        box(0, -0.45, 0, 156, 0.72, 146, 'f7d693')
    if zone == 'gehenna':
        box(0, -0.42, 0, 154, 0.72, 148, '82808a')
    for swap in [False, True]:

        def mark(x, z, w, d, c, y=0.011):
            if swap:
                x, z, w, d = z, x, d, w
            stripe(x, z, w, d, c, y)

        for street in [-46, 0, 46]:
            for sign in (-1, 1):
                mark(street + sign * 6.28, 0, 0.16, 136, WHITE)
                for pos in range(-65, 67, 4):
                    if min(abs(pos - k) for k in (-46, 0, 46)) > 8:
                        mark(street + sign * 4.5, pos, 0.11, 1.8, WHITE)
            for k in [-23, 23]:
                for sign in (-1, 1):
                    mark(street + sign * 0.11, k, 0.09, 27, YELLOW if zone != 'millennium' else NEON)
                    for i in range(-7, 8):
                        mark(street + i * 0.77, k + sign * 15, 0.46, 1.54, WHITE, 0.014)
                    mark(street + sign * 3, k + sign * 13.8, 5.75, 0.22, WHITE)
    for x in [-23, 23]:
        for z in [-23, 23]:
            box(x, -0.06, z, 32, 0.18, 32, walk)
            for sign in [-1, 1]:
                box(x + sign * 15.8, 0.025, z, 0.4, 0.06, 32, curb)
                box(x, 0.025, z + sign * 15.8, 32, 0.06, 0.4, curb)
            for i in range(-15, 16, 2):
                stripe(x + i, z, 0.022, 31.7, curb, 0.032)
                stripe(x, z + i, 31.7, 0.022, curb, 0.032)
            for sign in [-1, 1]:
                stripe(x + sign * 11.92, z, 0.20, 25.9, YELLOW, 0.038)
                stripe(x, z + sign * 11.92, 25.9, 0.20, YELLOW, 0.038)
    for sign in [-1, 1]:
        # Keep the main avenues open right through to the viaduct joints.
        for side in [-1, 1]:
            box(side * 38, -0.05, sign * 61.5, 64, 0.16, 17, walk)
            box(sign * 61.5, -0.056, side * 29.5, 17, 0.16, 47, walk)
            stripe(side * 0.11, sign * 61, 0.09, 15, YELLOW)
            stripe(sign * 61, side * 0.11, 15, 0.09, YELLOW)
    road_details()
    g.batch('Paving')


def planter(x, z, kind, scale=1.0, base=True):
    if base:
        box(x, 0.098, z, 1.622 * scale, 0.147, 1.622 * scale, '435976')
        box(x, 0.232, z, 1.54 * scale, 0.34, 1.54 * scale, '657d99')
        box(x, 0.242, z, 1.59 * scale, 0.247, 1.59 * scale, WHITE)
        box(x, 0.433, z, 1.65 * scale, 0.112, 1.65 * scale, 'd7edff')
        box(x, 0.477, z, 1.36 * scale, 0.068, 1.36 * scale, '26775c')
        understory(x, z, scale, kind)
        block(x, 0.42, z, 1.45 * scale, 0.87, 1.45 * scale)
    if kind == 'palm':
        g.camera_block(x + 0.23 * scale, 2.5 * scale, z, 0.71 * scale, 4.95 * scale, 0.44 * scale)
        g.camera_block(x + 0.45 * scale, 5.05 * scale, z, 3.15 * scale, 0.82 * scale, 3.15 * scale)
        palm(x, z, scale)
        return
    g.camera_block(x + 0.07 * scale, 1.86 * scale, z, 0.48 * scale, 3.66 * scale, 0.34 * scale)
    g.camera_block(x, 3.9 * scale, z, 2.83 * scale, 2.75 * scale, 2.83 * scale)
    if kind == 'plum':
        g.blossoms.append([round(n, 4) for n in (x, z, scale)])
    canopy(x, z, kind, scale)


def lamp(x, z, style, axis, arm):
    color = 'c86a90' if style == 'trinity' else rng.choice(['fb5c86', '2fcbaa', '197bcf', 'ffa44b'])
    streetlight(x, z, style, color, axis, arm)
    block(x, 1.9, z, 0.34, 3.8, 0.34)


def street_life(zone):
    trees = []
    for x in [-23, 23]:
        for z in [-23, 23]:
            for a in [-1, 1]:
                for b in [-1, 1]:
                    kind = {
                        'abydos': 'palm',
                        'millennium': 'green',
                        'trinity': 'plum',
                        'gehenna': 'copper',
                        'eridu': 'marsh',
                    }[zone]
                    trees.append((x + a * 14.15, z + b * 8.15, kind, rng.uniform(0.84, 1.08)))
                    trees.append((x + a * 8.15, z + b * 14.15, kind, rng.uniform(0.82, 1.05)))
                    lamp(x + a * 14.35, z + b * 13.32, zone, 0, a)
                    seat(x + a * 13.87, z + b * 5.25, a * pi / 2)
                    block(x + a * 13.87, 0.32, z + b * 5.25, 0.78, 0.55, 2.77)
    for i in range(-5, 6):
        for sign in [-1, 1]:
            if abs(i) not in [0, 4]:
                for dx,dz in [(0,sign),(sign,0)]:
                    v = i*11
                    for door in promenade.portals(zone,dx,dz):
                        if abs(v-door)<4:
                            v = door+(6.1 if v>door else -6.1)
                    x,z=55*dx+abs(dz)*v,55*dz+abs(dx)*v
                    if zone=='gehenna' and (x,z)==(-55,-55):
                        x=-49.5
                    lamp(x,z,zone,pi/2 if dz else 0,sign)
    network_signs(zone)
    g.batch('Promenade')
    for x, z, kind, scale in trees:
        planter(x, z, kind, scale)
    g.batch('Canopy', smooth=True)
    utility_lines(zone)


def utility_lines(zone):
    """Batched insulators, twin sagging feeders and blade signs on the high street."""
    pitch = 18 if zone == 'sunny' else 23
    accent = {'eridu': '+e648a8', 'gehenna': '+ff7844', 'trinity': '+ffdda1'}.get(zone, NEON)
    wire = '344662'
    for s in (-1, 1):
        x = s * (8.35 if zone == 'sunny' else 10.4)
        stops = [k * pitch for k in (-1.53, -0.47, 0.47, 1.53)]
        for z in stops:
            g.camera_block(x, 4.15, z, 0.24, 8.3, 0.24)
            g.camera_block(x - s * 0.54, 3.53, z, 0.88, 1.68, 0.31)
            cylinder(x, 0, z, 0.112, 8.38, '67758a', 9, 0.068)
            box(x, 7.83, z, 1.64, 0.095, 0.14, wire)
            box(x, 6.75, z, 0.44, 0.89, 0.47, '9faeb9')
            for i in (-1, 0, 1):
                cylinder(x + i * 0.67, 7.85, z, 0.083, 0.28, 'eeeeef', 6)
                cylinder(x, 1 + i * 0.17, z, 0.12, 0.088, YELLOW if i else DARK, 8)
            # Double-sided illuminated bus stop sign facing oncoming traffic.
            box(x - s * 0.54, 3.53, z, 0.88, 1.68, 0.28, wire)
            box(x - s * 0.54, 3.53, z, 0.76, 1.54, 0.31, accent)
            feeders(Face(x, z, 0), s)
        for z0, z1 in zip(stops, stops[1:]):
            for side in (-1, 0, 1):

                def at(t):
                    return (x + side * 0.67, 8.14 - (0.88 + 0.24 * side) * 4 * t * (1 - t), z0 + (z1 - z0) * t)

                for i in range(10):
                    beam(at(i * 0.1), at((i + 1) * 0.1), 0.025, wire, 5)
    g.batch('Power lines')
