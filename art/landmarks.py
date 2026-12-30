"""Six real neighbourhoods sharing the original route and landmark reservations."""

import random as rng

import geometry as g
import promenade
from geometry import block
from streets import planter
from elevations import LOTS, build as building, corner_wing
from civic import audit, broadcast, clock_campus, fountain
from abydos import bank, resort, parasol
from berths import liner, freighter
from ironworks import crane, factory, port
from eridu import glitch, swamp, overgrowth


def populate(zone):
    landmark, second = {
        'millennium': (audit, broadcast),
        'trinity': (clock_campus, fountain),
        'abydos': (bank, resort),
        'gehenna': (factory, port),
        'eridu': (glitch, swamp),
    }[zone]
    landmark(-23, -23)
    second(23, 23)
    g.batch('Landmarks', smooth=True)
    schedule = iter(enumerate(LOTS[zone]))

    def store(x, z, w, d, faces):
        n, h = next(schedule)
        building(zone, x, z, w, d, h, faces, n * 7 + 5)
        if zone == 'eridu' and not promenade.storefront(zone, x, z):
            x, z, w, d = corner_wing(zone, x, z, w, d)
            if min(w, d) > 5.4:
                overgrowth(x, z, w, d, h, faces, n + 3)

    for sign in [-1, 1]:
        for k in [-1, 1]:
            for j in [-1, 1]:
                store(
                    23 * sign + k * 5.6,
                    -23 * sign + j * 5.6,
                    10.89,
                    10.89,
                    [1 if k == 1 else 3, 0 if j == 1 else 2],
                )
    for i in range(-5, 6):
        if i == 0:
            continue
        x = i * 12
        if zone not in ['abydos', 'gehenna']:
            store(x, -63, 11.92, 9, [0])
            store(63, x, 9, 11.92, [3])
        if zone != 'eridu' or i % 2 == 0:
            store(x, 63, 11.92, 9, [2])
            store(-63, x, 9, 11.92, [1])
        if zone == 'abydos':
            planter(x, -62, 'palm', 1.21)
            cloth = rng.choice(['ed759a', '61cccb', 'efaa5c'])
            if all(abs(x-u)>5.5 for u in promenade.portals(zone,1,0)):
                parasol(58, x, 2.47, 2.2, cloth)
                block(58, 1.5, x, 0.32, 3, 0.32)
        if zone == 'gehenna' and i % 3 == 0:
            crane(61, x)
    if zone == 'abydos':
        liner(-50, -96)
    if zone == 'gehenna':
        for side in (-1, 1):
            freighter(86, 37 * side, side)
    g.batch('City blocks', smooth=True)
