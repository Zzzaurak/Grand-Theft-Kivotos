"""Vehicle art. Source mesh, scale and longitudinal center in the Z-up bind pose."""
from math import cos, pi, sin, tau

import bpy

import geometry as g
from geometry import ball, beam, box, cylinder, text
from vehicle_parts import Model

FLEET = {
    'light':    ('Hifumi (Swimsuit)', 'Tank_Crusader_01',     1.36, -.222),
    'heavy':    ('Iroha',            'CH0156_Tank',          1.32, -.234),
    'sweeper':  ('Rana',             'SM032201_Mesh',        1.53, -.274),
    'enforcer': ('Cherino (Hot Spring)', 'CH0164_Tank_Outline', 1.10, -.235),
    'heli':     ('Ayane (Swimsuit)', 'SM017601_Outline',     1.00,  .054),
    'van':      ('Akari (New Year)', 'CH0196_Truck_Outline', 1.92, 0.),
    'patrol':   ('Sena',             'SM008101_Body',        1.92, 0.),
    'convoy':   ('Sena',             'SM008101_Body',        1.92, 0.),
    'car':      ('Seia (Swimsuit)',  'CH0295_Car_Outline',   1.60, 0.),
    'taxi':     ('Seia (Swimsuit)',  'CH0295_Car_Outline',   1.52, 0.),
}

INK, WHITE, BLUE, GOLD = '243854', 'fffdf3', '2863c9', 'ffbf24'


def marker(name, point, parent=None):
    node = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(node)
    node.location = g.convert(point)
    if parent:
        attach(node, parent)


def attach(node, parent):
    node.parent = bpy.data.objects[parent]
    node.location -= node.parent.location


def mascot():
    # Keep the little dashboard mascot from the original toy tank, on the hatch.
    cylinder(0, 1.625, -.27, .217, .19, GOLD)
    ball(0, 2.04, -.27, .304, .288, .30, WHITE)
    for s in (-1, 1):
        ball(.104*s, 2.1, .002, .033, .065, .034, INK)
        ball(.074*s, 2.3, -.27, .058, .099, .043, 'f96199')
        ball(.18*s, 2., -.047, .048, .029, .033, 'ff9d96')
    ball(0, 2.017, .037, .102, .054, .072, GOLD)
    g.batch('Mascot')
    attach(bpy.data.objects['Mascot'], 'Crown')


def light_bar(y, z, width):
    box(0, y-.085, z, width, .084, .243, INK)
    box(0, y, z, width*.26, .118, .208, WHITE)
    for s in (-1, 1):
        box(s*width*.303, y, z, width*.37, .128, .218, '+ff3558' if s==1 else '+1498ff')


def ambulance(patrol):
    # The two center tyres are side-mounted spares, not an extra axle.
    for s in (-1, 1):
        a = s*pi/2
        box(s*.879, 1.237, -.38, .074, .225, 2.78, BLUE if patrol else GOLD)
        box(s*.89, 1.10, -.38, .063, .03, 2.78, '48cfe5' if patrol else INK)
        box(s*.905, 1.677, -.417, .11, .378, 1.624, BLUE if patrol else INK)
        text(s*.963, 1.678, -.41, 'VALKYRIE' if patrol else 'K  /  01', .285, WHITE if patrol else GOLD, a)
        box(s*.756, .782, -2.119, .15, .14, .04, '+fb465a')
    if patrol:
        light_bar(2.383, .665, 1.48)
        box(0, .958, -2.138, 1.369, .333, .06, BLUE)
        text(0, .974, -2.18, 'POLICE', .28, WHITE, pi)
        beam((.71, 2.2, -1.29), (.71, 2.785, -1.33), .016, INK)
    else:
        # Armored roof rails and a safe door visible to the escort driver.
        box(0, 2.335, -.693, 1.657, .135, 2.024, INK)
        for s in (-1, 1):
            box(.676*s, 2.426, -.693, .114, .083, 1.995, GOLD)
        box(0, 1.391, -2.081, 1.44, 1.542, .171, INK)
        box(0, 1.391, -2.19, 1.31, 1.405, .067, BLUE)
        for i in range(6):
            box(-.55+i*.22, .793, -2.247, .118, .099, .046, GOLD)
        beam((0, 1.522, -2.226), (0, 1.522, -2.276), .45, INK, 18)
        text(0, 1.522, -2.286, 'K', .758, GOLD, pi)


def lockers():
    plum, violet = '514179', '9373d8'
    box(0, 1.857, -1.01, 1.748, .896, 2.116, plum)
    box(0, 2.345, -1.01, 1.861, .114, 2.23, 'ffb72e')
    box(0, 1.432, -1.01, 1.864, .074, 2.185, plum)
    box(0, 2.406, -1.01, .115, .018, 2.21, WHITE)
    for s in (-1, 1):
        for i in range(4):
            z = -.247-i*.51
            box(.894*s, 1.864, z, .077, .801, .475, violet if i%2 else 'b195ef')
            box(.941*s, 1.822, z+.143, .036, .138, .04, WHITE)
            for j in range(3):
                box(.934*s, 2.05+.05*j, z, .012, .019, .212, plum)
        box(.447*s, 1.872, -2.091, .853, .781, .053, violet)
        box(.111*s, 1.872, -2.135, .063, .225, .052, WHITE)
        box(.731*s, 2.237, -2.132, .239, .053, .059, '+ff7373')
    text(0, 2.158, -2.132, 'U Z    /    04', .205, WHITE, pi)


def taxi():
    # A canvas cab, checker bands and a roof beacon on the roadster.
    for s in (-1, 1):
        beam((s*.71, 1., -.862), (s*.676, 1.46, -.752), .052, GOLD)
        beam((s*.699, 1.021, .293), (s*.675, 1.451, .19), .035, INK)
        box(.958*s, .79, -.278, .019, .166, .801, INK)
        for i in range(10):
            box(.971*s, .751+(i%2)*.078, -.64+i*.08, .012, .078, .08, WHITE)
    box(0, 1.445, -.292, 1.493, .092, 1.064, WHITE)
    box(0, 1.396, -.292, 1.497, .045, 1.076, INK)
    box(0, 1.502, -.277, .859, .063, .319, INK)
    box(0, 1.646, -.277, .783, .246, .273, '+ffcb39')
    for s in (-1, 1):
        text(0, 1.65, -.277+s*.145, 'TAXI', .226, INK, pi if s<0 else 0)
    cylinder(0, 1.197, -1.087, .141, .121, INK)
    cylinder(0, 1.318, -1.087, .116, .054, '+4affdf')


def brushes():
    # An autonomous street sweeper. Keep the racing plough between the
    # two rotating brush heads, clear of the guide wheels on the tracks.
    for s in (-1, 1):
        x, z = s*.95, 1.996
        cylinder(x, .168, z, .267, .058, GOLD, 16)
        cylinder(x, .225, z, .162, .071, INK, 12)
        for i in range(18):
            angle = tau*i/18
            u, v = cos(angle), sin(angle)
            beam((x+.19*u,.17,z+.19*v), (x+.328*u,.012,z+.328*v),
                 .046, '447fa2' if i%3 else '82dce3', 6)
        g.batch('BrushL' if s>0 else 'BrushR', (x,.198,z))
    for s in (-1, 1):
        beam((s*.691,.527,1.53), (s*.95,.337,1.996), .046, INK)
        cylinder(s*.95, .269, 1.996, .084, .129, GOLD)


def detail(style):
    if style == 'light':
        mascot()
        marker('Muzzle', (0, 1.255, 1.77), 'Crown')
    elif style == 'heavy':
        marker('Muzzle', (0, 1.637, 3.235), 'Crown')
    elif style == 'enforcer':
        marker('Muzzle', (0, 1.10, 2.38), 'Crown')
    elif style == 'sweeper':
        brushes()
        marker('Muzzle', (.164, 1.25, 1.52))
    elif style == 'heli':
        light_bar(2.382, 1.216, 1.056)
        cylinder(0, .405, 2.47, .196, .308, INK)
        cylinder(0, .386, 2.47, .16, .029, '+ffe99b')
        marker('Searchlight', (0, .377, 2.47))
        for s in (-1, 1):
            box(.913*s, 1.251, .295, .038, .315, 1.3, BLUE)
            text(.944*s, 1.253, .295, 'V   /   AIR', .225, WHITE, s*pi/2)
    elif style == 'van':
        lockers()
        marker('DriverSeat', (-.346, 1.09, .602))
        marker('LeftGrip', (-.16, 1.45, .865))
        marker('RightGrip', (-.532, 1.45, .865))
    elif style in ('patrol', 'convoy'):
        ambulance(style == 'patrol')
    elif style == 'car':
        marker('DriverSeat', (-.421, .867, -.315))
        marker('LeftGrip', (-.287, 1.131, -.082))
        marker('RightGrip', (-.555, 1.131, -.082))
    elif style == 'taxi':
        taxi()


def build_fleet(extract=False, styles=None):
    for style in styles or FLEET:
        g.begin()
        if extract:
            actor, mesh, scale, center = FLEET[style]
            Model(actor, mesh).extract(style, scale, center)
            detail(style)
        else:
            # The self-contained Blender scenes are sufficient on a clean clone.
            with bpy.data.libraries.load(str(g.BLENDS/(style+'.blend'))) as (source, dest):
                dest.objects = source.objects
            for obj in dest.objects:
                bpy.context.collection.objects.link(obj)
        g.finish(style, save=extract)
