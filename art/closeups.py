"""Small shop sets using the same vertex-colour swatches as the waterfront.

Measurements are in metres. Author through a local Face so an arrangement can
be viewed through a doorway, across the road, or from over the canopy.
"""
from contextlib import contextmanager
from math import cos, sin, tau, pi
from random import Random

from mathutils import Vector

import geometry as g
from quays import close_page

PINE = '16475a'
GREEN = '128573'
GLAZE = '409b90'
SEA = '73d9b5'
MILK = 'fff1cf'
GOLD = 'ffbf52'
TILE = 'de8565'
GRAIN = 'bf744e'
PLANK = '815153'
HONEY = '+ffeaa7'
PALE = '+c8ffde'
LEAF = ('146b5c','369f65','82c854','bcd96a')
SUN = ('f78919','ffb413','ffe055','fff4a3')
CORAL = ('e04468','ff7588','ffa7ac','ffddcb')
LILAC = ('5352b7','757be5','acacff','f1dafe')
MILKY = ('8abfd5','d5faff','fff8d3','fffff4')
UP = Vector((0,1,0))


@contextmanager
def detail(label, grade='Enamel'):
    """Isolate a shop from the open city block without splitting that batch."""
    previous = g.verts, g.polygons, g.colors
    g.verts, g.polygons, g.colors = [], [], []
    try:
        yield
        close_page(label,grade)
    finally:
        g.verts, g.polygons, g.colors = previous


def blade(p, tip, across, lift, a, b):
    """Two graded facets and a rolled lip. The underside has real thickness."""
    spine = tip-p
    mid = p + .63*spine
    ridge = mid+lift
    points = (p, mid-across, tip, mid+across, ridge, mid-lift*.36)
    g.emit(points,[(0,1,4),(1,2,4)],a)
    g.emit(points,[(2,3,4),(3,0,4)],b)
    g.emit(points,[(1,0,5),(2,1,5),(3,2,5),(0,3,5)],a)


def leaf(origin, axis, w, tone):
    side = Vector((-axis.z,.035*axis.length,axis.x)).normalized()*w
    blade(origin,origin+axis,side,UP*w*.42,LEAF[tone],LEAF[tone+1])


def daisy(p, face, size, palette, rng, petals=13):
    """A tilted corolla with a cupped disk, two tones per petal and stamens."""
    normal = face.normalized()
    side = UP.cross(normal).normalized()
    tilt = normal.cross(side)
    seed = rng.random()*tau
    for i in range(petals):
        a = i*tau/petals+seed
        u = side*cos(a)+tilt*sin(a)
        v = tilt*cos(a)-side*sin(a)
        length = size*rng.uniform(.84,1.07)
        petal = p+u*(size*.22)
        tip = p+u*length+normal*size*rng.uniform(-.05,.31)
        blade(petal,tip,v*size*(2.38/petals),normal*size*.078,palette[i%2],palette[i%2+1])
    disk = p+normal*(size*.161)
    g.beam(p-normal*(size*.08),disk,size*.394,'804028' if palette is SUN else GOLD,14)
    g.beam(disk,disk+normal*(size*.044),size*.264,'502d37' if palette is SUN else MILK,12)
    if size>.105:
        for i in range(9):
            a = tau*i/9.
            pt = disk + size*.32*(side*cos(a)+tilt*sin(a))
            g.beam(pt,pt+normal*size*.026,size*.042,palette[1],5)


def spray(f, u, v, d, width, height, palette, rng, count):
    foot = Vector(f.at(u,v,d))
    outer = Vector((f.s,0,f.c))
    along = Vector((f.c,0,-f.s))
    pitch = rng.uniform(.01,tau)
    for k in range(count):
        a = k*2.40 + pitch
        span = (k/max(1,count-1))**.5
        top = foot + width*span*(along*cos(a)+outer*.54*sin(a))
        top += UP*(height-height*(.28*span**2+rng.uniform(-.08,.083)))
        bud = foot.lerp(top,.57)+along*.021
        g.beam(foot,bud,.009,'367d45',5)
        g.beam(bud,top,.007,'46944c',5)
        direction = outer + UP*rng.uniform(.23,.79)+along*(.8*cos(a))
        for j in range(3):
            start = foot.lerp(top,.17+j*.215)
            t = a+2.85*j
            axis = (along*cos(t)+outer*sin(t)*.74+UP*rng.uniform(-.28,.91))*width*.83
            leaf(start,axis,width*.235,(k+j)%3)
        size = width*rng.uniform(.403,.547) if palette is SUN else width*rng.uniform(.268,.402)
        daisy(top,direction,size,palette,rng,13 if palette is SUN else 8)


def leaves(f, u, v, d, radius, rng):
    center = Vector(f.at(u,v,d))
    for j in range(16):
        a = 2.39*j
        axis = Vector((cos(a),rng.uniform(-.52,1.25),sin(a)))
        leaf(center,axis*radius*rng.uniform(.48,1.03),radius*rng.uniform(.16,.28),j%3)


def crock(f, x, y, d, r, color, rng, flowers=None, height=.6):
    def lathe(offset,w,h,paint,top):
        g.cylinder(*f.at(x,y+offset*r,d),r*w,h*r,paint,16,r*top)
    lathe(0,.69,.16,PLANK,.78)
    lathe(.14,.76,1.17,color,1.)
    lathe(1.21,1.07,.22,color,1.07)
    lathe(1.27,1.077,.048,GOLD,1.077)
    lathe(1.42,.969,.017,'3f3548',.969)
    tip = y+r*1.441
    leaves(f,x,tip,d,r*1.52,rng)
    if flowers:
        spray(f,x,tip,d,r*1.29,height,flowers,rng,5 if flowers is SUN else 8)


def trailing(f,x,h,d,span,rng):
    p = Vector(f.at(x,h,d))
    for k in range(12):
        m = (k+1)/12
        u = x+.066*sin(m*6+.2)
        q = Vector(f.at(u,h-m*span,d+sin(m*7)*.067))
        g.beam(p,q,.006,'327765',4)
        s = (1 if k%2 else -1)
        axis = Vector((f.c*s,-.62,-f.s*s))*(.071+.046*(1-m))
        leaf(q,axis,.054-m*.026,k%3)
        p = q


def lattice(f,x,y,d,w,h):
    """Low stackable fruit crates with carrying slots and separate feet."""
    for s in (-1,1):
        for end in (-1,1):
            f.tile(x+s*(w*.5-.044),y+h*.5,d+end*.213,.072,h,.053,PLANK)
        f.tile(x+s*(w*.5-.03),y+h*.41,d,.05,h*.758,.44,GRAIN)
    f.tile(x,y+h-.029,d,w,.05,.49,GRAIN)
    for j in range(3):
        f.tile(x,y+h*(j+.5)/3.,d+.236,w,.24*h,.026,GRAIN if j!=1 else TILE)
        for s in (-1,1):
            f.disc(x+s*(w*.5-.048),y+h*(j+.5)/3.,d+.252,.009,'533e3d',6)
    f.ink(x,y+h*.49,d+.257,w*.31,.076,MILK)
    f.ink(x,y+h*.49,d+.26,w*.25,.043,PLANK)


def marque(f):
    for x in (-3.73,-.02,2.159,3.735):
        f.lip(x,1.52,.031,.139,3.05,.25,PINE)
        f.lip(x,1.54,.134,.09,3.06,.053,GREEN)
    f.tile(0,3.477,.061,7.926,.935,.62,PINE)
    f.lip(0,3.476,.398,7.81,.804,.077,GREEN)
    for y in (3.145,3.814):
        f.ink(0,y,.445,7.67,.019,'ffe08d')
    f.type(.21,3.475,.454,'MINT',.83,MILK)
    f.type(-2.37,3.47,.451,'FLOWER',.265,HONEY)
    f.type(2.437,3.47,.451,'STUDIO',.265,HONEY)
    for i in range(8):
        f.disc(-1.02+.134*cos(i*pi*.25),3.48+.134*sin(i*pi*.25),.45,.091,MILK,9)
    f.disc(-1.02,3.48,.46,.105,GOLD,12)
    for k in range(25):
        u = (k-12)*.307
        c = '399997' if k%2==0 else MILK
        f.slope(u,3.11,.15,.307,.432,1.08,c)
        f.tile(u,2.594,1.218,.307,.153,.029,c)
        f.disc(u,2.514,1.234,.153,c,14,.69)
        f.ink(u,2.565,1.239,.307,.015,'eab56b')
    f.tile(0,2.56,1.155,7.69,.038,.057,PINE)
    for i in (-3.52,-.04,2.16,3.542):
        f.tube((i,2.137,.093),(i,2.646,1.135),.022,PLANK)
    g.air_block(*f.at(0,2.42,.70),7.71,.65,1.13)


def showroom(f,rng):
    """The two quiet green doors frame the girls. Flowers sit to either side."""
    f.lip(0,1.516,-.29,7.65,2.91,.153,'104653')
    for x,w in [(-1.882,3.55),(2.926,1.402)]:
        f.ink(x,1.54,-.206,w,2.55,'225265')
        f.lip(x,.361,-.03,w,.627,.624,GLAZE)
        f.lip(x,.698,.02,w+.048,.08,.638,MILK)
        for j in range(round(w/.181)):
            f.ink(x-w*.5+.106+j*.181,.343,.286,.012,.564,GREEN)
        for s in (-1,1):
            f.ink(x,.617+s*.018,.286,w,.012,SEA)
        f.lip(x,2.533,.028,w,.05,.39,HONEY)
        f.lip(x,1.578,-.116,.051,1.794,.112,GRAIN)
    for x in (.566,1.612):
        f.lip(x,1.463,-.107,.999,2.673,.094,GREEN)
        f.ink(x,1.697,-.052,.862,1.898,'285063')
        f.ink(x,1.18,-.049,.866,.858,'1a4550')
        f.ink(x,.504,-.049,.842,.294,'166562')
        for a in (-1,1):
            f.ink(x+.426*a,1.663,-.035,.022,1.926,GLAZE)
        for y in (.284,.71,2.02):
            f.lip(x,y,-.028,.917,.039,.038,GLAZE)
        f.ink(x,2.31,-.037,.033,.531,GREEN)
        f.lip(x,2.338,-.012,.887,.039,.05,GREEN)
    for x in (.978,1.207):
        f.tube((x,.88,.04),(x,1.27,.04),.016,GOLD,10)
        for h in (.904,1.242):
            f.tube((x,h,-.045),(x,h,.047),.027,GRAIN)
    f.lip(1.086,.084,.049,2.104,.095,.374,GRAIN)
    f.tile(1.086,.042,.42,1.663,.012,.449,PLANK)
    # A small hanging sign left of the eye line.
    for side in (-1,1):
        f.tube((-1.84,2.48,.282),(-1.84+.312*side,2.194,.287),.006,'c9995a',5)
    f.tile(-1.84,2.061,.287,.732,.302,.035,PLANK)
    f.ink(-1.84,2.061,.308,.684,.255,'115c5b')
    f.type(-1.84,2.069,.317,'OPEN',.234,MILK)
    for x in (-3.33,-.46,2.601,3.36):
        for i in (-1,1):
            f.tube((x,2.813,.398),(x+i*.161,2.163,.396),.008,PLANK)
        crock(f,x,1.984,.397,.142,GLAZE,rng)
        for i in (-1,1):
            trailing(f,x+.09*i,2.168,.524,rng.uniform(.444,.934),rng)


def florist(f):
    rng = Random(6824)
    # The northern window occupies one 7.98 m bay. The sidewalk remains
    # open between the stock and the long bench.
    with detail('Mint flower shop'):
        marque(f)
        showroom(f,rng)
        for i,x in enumerate((-3.28,-2.69,-2.098,-1.548,-.987,-.426,2.535,3.213)):
            colors = (LILAC,MILKY,CORAL,SUN,MILKY,SUN,LILAC,CORAL)
            crock(f,x,.74,.013,.161,MILK if i%2==0 else GRAIN,rng,colors[i],rng.uniform(.464,.891))
        for x,w,h in [(-3.17,.88,.37),(-2.11,1.096,.242),(3.04,1.19,.348)]:
            lattice(f,x,.041,.496,w,h)
            crock(f,x-.232,.041+h,.525,.162,'cb7546',rng,SUN,.783)
            crock(f,x+.197,.041+h,.499,.175,'eee7c5',rng,CORAL,.493)
        crock(f,-.414,.035,.404,.234,GREEN,rng,SUN,.813)
        crock(f,-.987,.035,.428,.236,'216079',rng,LILAC,.62)
        crock(f,2.419,.035,.384,.231,'27626c',rng,MILKY,.628)
        for x,w in ((-1.91,3.61),(2.97,1.667)):
            g.block(*f.at(x,.385,.37),w,.703,.681)
            g.air_block(*f.at(x,.024,.349),w,1.41,.762)
        # A pair of petals on the step breaks the symmetry of the joinery.
        for _ in range(18):
            x = rng.choice((-.57,2.52))+rng.uniform(-.526,.411)
            p = Vector(f.at(x,.039,rng.uniform(.65,1.03)))
            a = rng.random()*tau
            blade(p,p+Vector((.067*cos(a),.003,.067*sin(a))),Vector((-.018*sin(a),0,.018*cos(a))),UP*.006,GOLD,MILK)


def palm_tub(f,x,rng):
    """Fan palms at the threshold, outside the footprint of the vault door."""
    crock(f,x,.052,1.05,.32,'167c86',rng)
    for k in range(14):
        root = Vector(f.at(x,.46,1.04))
        a = k*2.39996
        h = rng.uniform(.38,1.125)
        travel = Vector((cos(a),0,sin(a)))
        cross = travel.cross(UP)
        tip = root+UP*h+travel*rng.uniform(.222,.538)
        pivot = root.lerp(tip,.6)+UP*.13
        g.beam(root,pivot,.012,LEAF[0],5)
        for j in range(-4,5):
            b = j*.221
            vector = (UP*cos(b)+cross*sin(b)+travel*(.37+.021*j*j)).normalized()
            blade(pivot, pivot+vector*.39, cross*.047, travel*.015,
                  LEAF[(j+1)%3],LEAF[k%3+1])


def exchange(f, quay):
    """Cast-brass fanlight, polished door pulls, a cut-metal dune frieze."""
    with detail('Dune bank south' if quay else 'Dune bank north'):
        rng = Random(104)
        bronze,patina = 'c2793e','8a4633'
        for s in (-1,1):
            f.lip(s*2.39,2.04,.607,.156,3.81,.251,bronze)
            f.lip(s*2.34,2.04,.74,.031,3.83,.064,GOLD)
            f.lip(s*2.222,2.04,.754,.062,3.83,.106,GRAIN)
            f.tile(s*1.112,1.616,.706,2.199,2.827,.053,PINE)
            f.ink(s*1.101,1.752,.744,2.119,2.461,'285063')
            for j in range(4):
                f.ink(s*(.743+.347*j),2.307,.751,.012,1.303,'f8b365')
            f.ink(s*1.107,.826,.754,2.119,.118,'a6d7d2')
            f.ink(s*1.107,.931,.754,2.119,.018,MILK)
            f.ink(s*1.107,.508,.754,2.119,.351,'214258')
            f.ink(s*1.107,.27,.754,2.119,.132,bronze)
            f.ink(s*1.107,.335,.759,2.119,.012,'ffdb8a')
            for i in range(5):
                x = s*(.27+i*.418)
                f.stroke(x-.196,.464,x,.624,.759,.013,GOLD)
                f.stroke(x,.624,x+.196,.464,.759,.013,GOLD)
                f.disc(x,.481,.766,.027,'d4934d',7)
            for j in range(3):
                f.lip(s*.201,1.387+(j-1)*.294,.801,.067,.053,.13,patina)
            f.tube((s*.201,1.014,.888),(s*.201,1.756,.888),.034,GOLD,12)
            for y in (1.04,1.719):
                f.tube((s*.201,y-.033,.888),(s*.201,y+.033,.888),.041,MILK,12)
            # The gold of the seal carries across the entrance at night.
            f.lip(s*.036,1.59,.747,.041,2.782,.054,GRAIN)
            if s<0:
                # Attach the hours to the left column, away from the entrance.
                f.tile(-3.665,2.296,2.061,.698,.949,.149,PINE)
                f.lip(-3.665,2.296,2.155,.769,.967,.067,patina)
                f.ink(-3.665,2.296,2.194,.724,.914,GOLD)
                f.ink(-3.665,2.296,2.197,.696,.884,PINE)
                f.disc(-3.665,2.462,2.204,.171,GOLD,24)
                f.type(-3.665,2.462,2.208,'B',.326,PINE)
                f.type(-3.665,2.177,2.209,'ABYDOS',.151,MILK)
                f.ink(-3.665,2.099,2.211,.42,.009,SEA)
                f.type(-3.665,2.001,2.214,'09:00 - 15:00',.11,MILK)
            if quay:
                palm_tub(f,2.82*s,rng)
        f.ink(0,3.421,.718,4.309,.876,'17405d')
        for i in range(21):
            theta = pi*(i+.5)/21
            f.stroke(1.12*cos(theta),3.04+.324*sin(theta),
                     2.066*cos(theta),3.04+.733*sin(theta),.729,.026,'f0c67f')
        f.lip(0,2.981,.744,4.42,.091,.157,bronze)
        f.lip(0,2.957,.804,4.13,.017,.091,HONEY)
        f.lip(0,3.093,.805,2.91,.442,.09,PINE)
        f.type(0,3.115,.865,'ABYDOS BANK',.397,HONEY)
        f.tile(0,.092,.916,4.316,.09,.499,'f5c884')
        f.tile(0,.059,1.353,3.81,.037,.378,'d28f57')
        f.tile(0,.045,1.827,2.411,.013,.762,'273f5b')
        f.tile(0,.053,2.147,2.326,.006,.022,'ce8c51')
        for s in (-1,1):
            f.tile(1.131*s,.053,1.828,.025,.006,.646,'ce8c51')
