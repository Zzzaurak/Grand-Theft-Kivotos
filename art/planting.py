"""Street trees built from tapered scaffold branches and folded fans of foliage.

Leaf material colours are kept separate from the bark. They drive the shared
summer wind in Godot. The meshes also have a complete silhouette from below.
"""

from math import sin, cos, tau, pi
from random import Random

import geometry as g
from mathutils import Vector

LEAVES = {
    'plum': ('db6d98', 'f78da6', 'ffb1c4', 'ffe0df'),
    'green': ('147973', '28ac87', '66c679', 'b6e772'),
    'copper': ('98444b', 'cf6247', 'f49751', 'ffd267'),
    'marsh': ('1a484d', '216363', '499279', '81c48f'),
}
PALM = ('229b78', '4cc478', '70c955')
BARK = '805445'
HONEY = 'b4724c'
SHADOW = '654465'
UP = Vector((0, 1, 0))


def radial(angle):
    return Vector((cos(angle), 0, sin(angle)))


def stem(a, b, r1, r2, color, n=6):
    axis = (b - a).normalized()
    u = axis.orthogonal().normalized()
    v = u.cross(axis)
    ring = [u * cos(tau * i / n) + v * sin(tau * i / n) for i in range(n)]
    g.emit(
        [a + r1 * d for d in ring] + [b + r2 * d for d in ring],
        [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)],
        color,
    )


def crownlet(center, rx, ry, rz, color, r):
    """Give the lobes an irregular fan-shaped silhouette and broad grazing light."""
    points = []
    for dx, dy, dz in g.ICO[0]:
        radius = r.uniform(0.86, 1.13)
        fan = radius * (1.0 + 0.18 * dy)
        points.append(center + Vector((dx * rx * fan, dy * ry * radius, dz * rz * fan)))
    g.emit(points, g.ICO[1], color)


def spray(at, angle, length, droop, tint):
    """Folded leaf sprays; a sawtooth silhouette even in ground-level backlight."""
    out = radial(angle) * length
    along = radial(angle + pi / 2) * length
    tip = at + out + UP * droop
    hub = at + 0.45 * out + UP * (0.65 * droop + 0.15 * length)
    points = [at, hub, tip]
    faces = []
    for s in (-1, 1):
        start = len(points)
        points.extend(
            [
                at + out * 0.16 + along * 0.29 * s,
                hub + out * 0.26 + along * 0.49 * s,
                hub + along * 0.21 * s,
                tip + along * 0.25 * s - UP * 0.11 * length,
            ]
        )
        faces.extend(
            [
                (0, start, 1),
                (1, start, start + 1),
                (1, start + 1, start + 2),
                (1, start + 2, start + 3),
                (1, start + 3, 2),
            ]
        )
    # Reverse the winding on the opposite side of the fold.
    faces[:5] = [tuple(reversed(f)) for f in faces[:5]]
    g.emit(points, faces, tint)


def branch(points, radii, color, n=7):
    """Tapered, continuously joined tangents around each fork."""
    verts = []
    faces = []
    prev = None
    for j, (p, radius) in enumerate(zip(points, radii)):
        axis = (points[min(j + 1, len(points) - 1)] - points[max(0, j - 1)]).normalized()
        u = axis.orthogonal().normalized() if prev is None else (prev - axis.dot(prev) * axis).normalized()
        v = u.cross(axis)
        prev = u
        verts.extend(p + radius * (u * cos(k * tau / n) + v * sin(k * tau / n)) for k in range(n))
        if j == 0:
            continue
        for i in range(n):
            a = (j - 1) * n + i
            b = (j - 1) * n + (i + 1) % n
            faces.extend(((a, a + n, b + n), (a, b + n, b)))
    g.emit(verts, faces, color)


def sprig(start, out, across, r, tint):
    """A mobile outer shoot with three tapered blades sharing one stem."""
    pts = [start]
    faces = []
    for i in (-1, 0, 1):
        mid = out * (0.61 if not i else 0.468) + across * 0.258 * i
        tip = out * (0.925 if not i else 0.688) + across * 0.451 * i - UP * out.length * r.uniform(0.067, 0.211)
        a = len(pts)
        side = across * r.uniform(0.117, 0.177)
        if i:
            pts.extend([start + mid + side * i, start + tip])
            faces.append((0, a, a + 1) if i > 0 else (0, a + 1, a))
        else:
            pts.extend([start + mid - side, start + tip, start + mid + side])
            faces.extend(((0, a + 2, a + 1), (0, a + 1, a)))
    g.emit(pts, faces, tint)


def plume(center, scale, heading, r, palette, shade):
    """A tapering underside, scalloped rim and broken strokes around the silhouette.

    Colour separation follows overlapping flights of leaves. The outer leaves
    are placed on the silhouette, not embedded inside a geometric sphere.
    """

    def offset(a, radius, height):
        d = radial(a)
        return center + scale * (d * radius + UP * height)

    n = 10
    pts = [
        center + scale * (radial(heading + 0.583) * 0.131 + UP * 0.786),
        center + scale * (radial(heading - 0.232) * 0.085 - UP * 0.562),
    ]
    faces = []
    for i in range(n):
        a = heading + i * tau / n + r.uniform(-0.126, 0.126)
        width = r.uniform(0.878, 1.027) if i % 2 else r.uniform(1.014, 1.142)
        y = r.uniform(0.112, 0.196)
        pts.extend(
            (
                offset(a - 0.077, 0.652 * width, y + r.uniform(0.271, 0.465)),
                offset(a, width, y - r.uniform(0.07, 0.274)),
                offset(a + 0.139, r.uniform(0.694, 0.828) * width, y - r.uniform(0.506, 0.658)),
            )
        )
        d = 2 + 3 * i
        e = 2 + 3 * ((i + 1) % n)
        faces.extend(
            (
                (0, e, d),
                (d, e, d + 1),
                (d + 1, e, e + 1),
                (d + 1, e + 1, d + 2),
                (d + 2, e + 1, e + 2),
                (1, d + 2, e + 2),
            )
        )
        if i % 2 == 0:
            # Tuck the base beneath the contour. Shoots droop below the
            # scalloped underside, then smaller warm leaves crown the ridge.
            across = radial(a + pi * 0.5)
            start = pts[d + 1]
            out = scale * (radial(a + 0.29) * r.uniform(0.209, 0.378) - UP * r.uniform(0.244, 0.417))
            sprig(start, out, across * scale * 0.276, r, palette[shade])
            start = pts[d + 2]
            out = scale * (radial(a - 0.19) * r.uniform(0.132, 0.361) - UP * r.uniform(0.146, 0.273))
            sprig(start, out, across * scale * 0.274, r, palette[shade])
        else:
            across = radial(a + pi * 0.5)
            start = pts[d]
            out = scale * (radial(a - 0.156) * r.uniform(0.284, 0.632) + UP * r.uniform(-0.231, 0.12))
            sprig(start, out, across * scale * 0.336, r, palette[min(3, shade + 1)])
    g.emit(pts, faces, palette[shade])


def canopy(x, z, kind, scale):
    palette = LEAVES[kind]
    r = Random(f'{kind}/{x:.3f}/{z:.3f}')
    base = Vector((x, 0.408, z))
    origin = Vector((x, 0, z))
    spin = r.uniform(0, tau)
    knee = origin + scale * (radial(spin) * 0.119 + UP * r.uniform(1.56, 1.98))
    fork = origin + scale * (UP * 2.51 + radial(spin + 0.9) * 0.24)
    peak = origin + scale * (UP * r.uniform(4.34, 4.87) + radial(spin - 0.32) * 0.28)
    branch(
        [base, (base + knee) * 0.5 + radial(spin + 0.32) * 0.072, knee, fork, peak],
        [v * scale for v in (0.196, 0.133, 0.117, 0.092, 0.032)],
        BARK,
        9,
    )
    for i in range(5):
        flare = radial(spin + i * tau / 5)
        branch(
            [
                base + UP * 0.038 + flare * 0.42 * scale,
                base + UP * 0.163 + flare * 0.218 * scale,
                base + UP * 0.51 + flare * 0.071 * scale,
            ],
            [0.022 * scale, 0.061 * scale, 0.082 * scale],
            BARK,
            5,
        )
    for i in range(6):
        a = spin + i * tau / 6 + r.uniform(-0.19, 0.19)
        reach = r.uniform(1.03, 1.37) if i % 2 == 0 else r.uniform(0.84, 1.02)
        up = r.uniform(3.08, 3.51) + 0.52 * (i % 2)
        if kind == 'marsh':
            reach *= 0.83
            up += r.uniform(-0.27, 0.25)
        direction = radial(a)
        bough = origin + scale * (UP * (2.25 + 0.18 * (i % 2)) + radial(a - 0.242) * 0.685)
        spray_center = origin + scale * (UP * up + direction * reach)
        root = knee if i % 2 == 0 else (knee + fork) * 0.5
        bent = (root + bough) * 0.5 + scale * (radial(a + 0.73) * 0.122 + UP * 0.071)
        branch(
            [root, bent, bough, (bough + spray_center) * 0.5 + direction * 0.092, spray_center],
            [v * scale for v in (0.086, 0.071, 0.053, 0.038, 0.018)],
            BARK,
            6,
        )
        spur = spray_center - UP * 0.121 * scale + radial(a + 0.99) * 0.427 * scale
        stem(bough, spur, 0.041 * scale, 0.014 * scale, BARK, 5)
        plume(spray_center, scale * r.uniform(0.765, 1.035), a, r, palette, 0 if not i % 2 else 1)
        side = spray_center + scale * (radial(a + 0.827) * 0.273 + UP * 0.584)
        plume(side, scale * r.uniform(0.76, 0.979), a + 0.67, r, palette, 1 if i % 4 != 3 else 2)
    plume(peak, scale * 1.043, spin, r, palette, 2)


def understory(x, z, scale, kind):
    """Sedum and narrow leaves under the trees catch a few warm highlights."""
    r = Random(f'sedge/{x:.3f}/{z:.3f}')
    colors = LEAVES['marsh' if kind == 'marsh' else 'green']
    for i in range(8):
        a = i * tau / 8 + r.uniform(-0.14, 0.14)
        p = Vector((x, 0.491, z)) + radial(a) * r.uniform(0.308, 0.563) * scale
        height = r.uniform(0.166, 0.347) * scale
        for j in (-1, 1):
            out = radial(a + 0.96 * j) * height * 0.741 + UP * height
            sprig(p, out, radial(a + 0.96 * j + pi * 0.5) * 0.195 * scale, r, colors[(i + j) % 3])


def roadside_flowers(x, z):
    """An interwoven border of day lilies and tiny painted summer flowers."""
    r = Random(f'lilies/{x}/{z}')
    palette = ('fff9da', 'ff8c99', 'ffce57')
    for i in range(16):
        p = Vector((x + r.uniform(-0.285, 0.285), 0.754, z + (i - 7.5) * 0.193 + r.uniform(-0.098, 0.098)))
        h = r.uniform(0.29, 0.527)
        flower = p + UP * h
        stem(p, flower, 0.019, 0.012, '26775c', 4)
        for j in range(5):
            a = 0.873 * i + j * tau / 5
            sprig(
                p,
                radial(a) * 0.309 + UP * r.uniform(0.169, 0.336),
                radial(a + pi * 0.5) * 0.292,
                r,
                LEAVES['green'][1 + j % 2],
            )
        petals = r.choice(palette)
        for k in range(5):
            a = k * tau / 5
            tip = flower + radial(a) * 0.144 + UP * 0.062
            mid = flower + radial(a) * 0.079 + UP * 0.035
            width = radial(a + pi * 0.5) * 0.064
            petal = [flower, mid + width, tip, mid - width]
            g.emit(petal, [(0, 1, 2, 3)], petals)
            g.emit([point - UP * 0.009 for point in petal], [(3, 2, 1, 0)], petals)
        g.cylinder(*flower, 0.047, 0.079, 'ffce57', 6)


def palm(x, z, scale):
    r = Random(f'date/{x}/{z}')
    eye = Vector((x + 0.45 * scale, 4.9 * scale, z))
    previous = Vector((x, 0, z))
    for i in range(11):
        t = (i + 1) / 11
        center = Vector((x + 0.45 * scale * t * t, 4.9 * scale * t, z + 0.119 * sin(t * pi)))
        stem(previous, center, (0.227 - 0.057 * t) * scale, (0.208 - 0.057 * t) * scale, BARK, 9)
        stem(center - UP * 0.073, center + UP * 0.014, 0.233 * scale, 0.205 * scale, HONEY, 9)
        previous = center
    for i in range(12):
        a = i * tau / 12 + r.uniform(-0.18, 0.18)
        direction = radial(a)
        sideways = radial(a + pi / 2)
        upright = i % 2 == 0
        reach = r.uniform(2.66, 3.28) if not upright else r.uniform(1.81, 2.68)
        rise = r.uniform(2.38, 3.38) if upright else r.uniform(1.18, 2.19)
        fall = r.uniform(-1.55, -0.66) if not upright else r.uniform(0.22, 1.21)
        bend = r.uniform(-0.41, 0.41)
        shade = i % 2

        def at(t):
            h = rise * 2 * t * (1 - t) + fall * t * t
            return eye + scale * (direction * reach * t + sideways * bend * t * t + UP * h)

        for j in range(8):
            t = j / 8
            first, second = at(t), at(t + 0.125)
            w = (0.12 + 0.378 * sin(pi * (t + 0.035))) * scale
            rib_width = (0.041 + 0.056 * (1 - t)) * scale
            g.emit(
                [
                    first - sideways * rib_width,
                    second - sideways * rib_width,
                    second + sideways * rib_width,
                    first + sideways * rib_width,
                ],
                [(0, 1, 2, 3)],
                PALM[2],
            )
            for side in (-1, 1):
                c = PALM[shade + (1 if j > 2 and side == 1 else 0)]
                slip = at(t + 0.076)
                feathertip = at(min(1.072, t + 0.196)) + sideways * side * w - UP * w * 0.56
                middle = (slip + feathertip) * 0.5 + UP * w * 0.168
                heel = at(t + 0.15) + sideways * side * w * 0.93 - UP * w * 0.37
                leaf = [first, heel, feathertip, second, middle]
                faces = [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)]
                if side < 0:
                    faces = [tuple(reversed(face)) for face in faces]
                g.emit(leaf, faces, c)
    for i in range(4):
        point = eye + scale * (radial(0.72 + i * pi / 2) * 0.23 - UP * r.uniform(0.17, 0.43))
        g.ball(*point, 0.221 * scale, 0.288 * scale, 0.237 * scale, '974a23')
