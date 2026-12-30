"""Sunny Quarter. Four corner arcades and the shopping street along the quay."""

from math import pi
import random as r

import geometry as g
import promenade
from geometry import box
from planting import roadside_flowers
from streets import planter, utility_lines
from elevations import LOTS, build as building
from avenues import road_details, streetlight, network_signs, paint as line, footbridge

white = 'fffdf3'
blue = '305476'
wood = 'b4724c'
road = '657993'
paint = 'ffdc7f'


def lamp(x, z, axis, arm):
    streetlight(x, z, 'sunny', r.choice(['f96c87', '379ad5', '20b8ad']), axis, arm)
    g.hits.append([x, 2, z, 0.24, 4, 0.24])


def build():
    r.seed(231)
    trees = []
    # Streets, painted crossings and tiled paths
    box(0, -0.165, 0, 112, 0.30, 112, road)
    for swap in [0, 1]:

        def stripe(x, z, w, d, c, y=0.004):
            if swap:
                x, z, w, d = z, x, d, w
            line(x, z, w, d, c, y + 0.004)

        for street in [-36, 0, 36]:
            for side in (-1, 1):
                stripe(street + side * 5.58, 0, 0.12, 100, white)
                for i in range(-48, 49, 3):
                    if min(abs(i - k) for k in (-36, 0, 36)) > 7:
                        stripe(street + side * 4.65, i, 0.105, 1.42, white)
            for k in [-18, 18]:
                for side in (-1, 1):
                    stripe(street + side * 0.095, k, 0.065, 19, paint)
                for side in (-1, 1):
                    for i in range(-7, 8):
                        stripe(street + i * 0.70, k + side * 11, 0.38, 1.65, white, 0.009)
                    stripe(street + side * 2.7, k + side * 9.5, 5, 0.20, white)
    for x, w in [(-49, 14), (-18, 24), (18, 24), (49, 14)]:
        for z, d in [(-49, 14), (-18, 24), (18, 24), (49, 14)]:
            box(x, -0.06, z, w, 0.18, d, 'd9dce1')
            for side in [-1, 1]:
                box(x + side * (w / 2 - 0.17), 0.026, z, 0.34, 0.034, d, 'f8f2e5')
                box(x, 0.026, z + side * (d / 2 - 0.17), w, 0.034, 0.34, 'f8f2e5')
            if w < 24 or d < 24:
                continue
            for i in range(-11, 12, 2):
                line(x + i, z, 0.022, 24, 'bec8d1', 0.035)
                line(x, z + i, 24, 0.022, 'bec8d1', 0.035)
            for side in [-1, 1]:
                box(x + side * 10.4, 0.036, z, 0.22, 0.006, 21, 'f1c375')
                box(x, 0.036, z + side * 10.4, 21, 0.006, 0.22, 'f1c375')
    for side in [-1, 1]:
        for k in [-1, 1]:
            line(side * 49, k * 0.11, 14, 0.09, paint)
            line(k * 0.11, side * 49, 0.09, 14, paint)
    road_details(sunny=True)
    g.batch('Paving')
    schedule = iter(enumerate(LOTS['sunny']))

    def store(x, z, w, d, sides):
        n, floors = next(schedule)
        building('sunny', x, z, w, d, 3.90 + floors * 2.83, sides, n * 7 + 3)

    for sx in [-1, 1]:
        for sz in [-1, 1]:
            for ax in [-1, 1]:
                for az in [-1, 1]:
                    x = 18 * sx + ax * 4
                    z = 18 * sz + az * 4
                    store(x, z, 7.98, 7.98, [1 if ax > 0 else 3, 0 if az > 0 else 2])
    for s in [-1, 1]:
        for i in range(-4, 5):
            if i == 0:
                continue
            store(s * 51, i * 10.2, 10, 9.98, [3 if s > 0 else 1])
            store(i * 10.2, s * 51, 9.98, 10, [2 if s > 0 else 0])
    footbridge()
    g.batch('City blocks')
    for x in [-18, 18]:
        for z in [-18, 18]:
            for s in [-1, 1]:
                for t in [-1, 1]:
                    trees.append((x + 11 * s, z + 5.4 * t, t == s))
                    trees.append((x + 5.4 * t, z + 11 * s, t != s))
                    lamp(x + 10.96 * s, z + 9.4 * t, 0, s)
                    lamp(x + 9.4 * t, z + 10.96 * s, pi / 2, -s)
                box(x + 11 * s, 0.32, z, 1.18, 0.64, 3.65, white, True)
                box(x + 11 * s, 0.115, z, 1.214, 0.143, 3.728, blue)
                box(x + 11 * s, 0.617, z, 1.284, 0.103, 3.791, 'adcfec')
                box(x + 11 * s, 0.711, z, 1.101, 0.129, 3.583, '26775c')
                roadside_flowers(x + 11 * s, z)
                for t in [-1, 1]:
                    box(x + t * 0.69, 0.28, z + 11 * s, 0.12, 0.58, 0.64, blue)
                for j in range(4):
                    box(x, 0.59, z + 11 * s + 0.2 * j - 0.3, 2.01, 0.1, 0.16, wood)
                box(x, 0.82, z + 11.36 * s, 2.01, 0.36, 0.1, wood)
                g.hits.append([x, 0.5, z + 11 * s, 2, 1, 0.8])
                # Matching full-detail vending machines are instanced by District.
                g.block(x + 8.64 * s, 1.05, z + s * 3, 1.03, 2.1, 1.48)
    network_signs('sunny')
    g.batch('Promenade')
    for s in [-1, 1]:
        for k in range(-4, 5):
            if k:
                for dx,dz in [(s,0),(0,s)]:
                    v = k*9.4
                    for door in promenade.portals('sunny',dx,dz):
                        if abs(door-v)<5:
                            v = door+(5.2 if v>door else -5.2)
                    trees.append((43*dx+v*abs(dz),43*dz+v*abs(dx),k%2 if dx else k%2==0))
    for x, z, pink in trees:
        planter(x, z, 'plum' if pink else 'green', 0.91)
    g.batch('Canopy', smooth=True)
    utility_lines('sunny')
