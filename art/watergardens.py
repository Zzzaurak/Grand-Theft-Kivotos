"""Waterside gardens between the established streets.

The crescent beds and brass inlay follow the same radii as the central dial.
Leave the old centres, the cable landings and the ferry channels clear. This
layer is part of the physical uptown set, including the flight camera hulls.
"""
from math import ceil, cos, hypot, pi, sin, tau
from random import Random

from mathutils import Vector

import geometry as g
from atelier import Face
from estuary import BANKS, pairs, rim, rounded
from lido import parasol
from planting import crownlet
from quays import close_page, DEEP, LAMP, MINT, IVORY, DARK

BASE = {name:y for name,y,_,_ in BANKS}
CEDAR = 'b16b4b'
BRASS = 'e9ae61'
PEAT = '44796b'
PETAL = ('ff8966','ffe28a','fff0d7','f8acd1')
VERDANT = ('428371','559a84','72b675','a8c971')
BANK_TREES = []
BANK_HULLS = []


def ring(x,y,z,inside,outside,a,b,tint,steps=32):
    points = [(x+sin(a+(b-a)*i/steps)*r,y,z+cos(a+(b-a)*i/steps)*r)
              for i in range(steps+1) for r in (inside,outside)]
    g.emit(points,[(j,j+1,j+3,j+2) for j in range(0,2*steps,2)],tint)


def curb(x,y,z,r,h,a,b,tint,steps=32):
    points = [(x+r*sin(a+(b-a)*i/steps),y+v,z+r*cos(a+(b-a)*i/steps))
              for i in range(steps+1) for v in (0,h)]
    g.emit(points,[(j,j+2,j+3,j+1) for j in range(0,2*steps,2)],tint)


def bench(x,y,z,angle):
    f = Face(x,z,angle)
    for s in (-1,1):
        f.tile(s*.926,y+.294,0,.114,.566,.637,DARK)
        f.tile(s*.926,y+.72,-.293,.118,.797,.119,DEEP)
        f.tile(s*.926,y+.19,0,.126,.056,.644,BRASS)
    for i in range(4):
        f.tile(0,y+.563,.143*i-.219,2.456,.073,.127,CEDAR)
    for i in range(2):
        f.tile(0,y+.86+.18*i,-.252,2.414,.15,.073,'ce8961')
    f.ink(0,y+1.023,-.209,1.92,.024,BRASS)
    BANK_HULLS.append([x,y,z,2.45,1.13,.67,angle])


def hedgerow(x,y,z,w,angle,rng):
    f=Face(x,z,angle)
    f.tile(0,y+.18,0,w,.36,1.375,DEEP)
    f.tile(0,y+.339,0,w+.09,.296,1.404,IVORY)
    f.tile(0,y+.491,0,w-.173,.033,1.266,PEAT)
    for s in (-1,1):
        f.tile(0,y+.256,.71*s,w-.081,.058,.032,LAMP)
    count=max(3,round(w/.69))
    for i in range(count):
        a=(i+.5-count/2)*(w-.28)/count
        center=Vector(f.at(a,y+.557,rng.uniform(-.16,.16)))
        crownlet(center,.541,rng.uniform(.36,.59),.56,VERDANT[(i%3)+1],rng)
        if i%3!=2:
            for j in range(4):
                p=center+Vector((rng.uniform(-.29,.28),.26+.22*rng.random(),rng.uniform(-.32,.36)))
                crownlet(p,.108,.094,.105,PETAL[(j+i)%4],rng)
    BANK_HULLS.append([x,y,z,w,1.05,1.42,angle])


def bollard(x,y,z):
    g.cylinder(x,y,z,.152,.147,DEEP,8)
    g.cylinder(x,y+.14,z,.118,.461,DARK,8,.092)
    g.cylinder(x,y+.6,z,.09,.249,LAMP,8)
    g.cylinder(x,y+.841,z,.141,.053,BRASS,8,.128)


def garden(x,y,z,r,angle,rng,pink=False):
    """Discontinuous half-moons leave a wide, shaded cross aisle."""
    def where(a,radius):
        return x+sin(a)*radius,z+cos(a)*radius
    g.cylinder(x,y+.004,z,r,.067,'92aaaf',48)
    g.cylinder(x,y+.067,z,r-.19,.017,'ecddc2',48)
    ring(x,y+.093,z,.58*r,.59*r,0,tau,BRASS,48)
    ring(x,y+.095,z,.53*r,.543*r,0,tau,IVORY,48)
    ring(x,y+.091,z,r-.41,r-.368,0,tau,'dc964f',48)
    for i in range(12):
        a=angle+i*pi/6
        ring(x,y+.095,z,r-.714,r-.506,a-.009,a+.009,DEEP,1)
    for k in (0,1):
        mid=angle+k*pi
        a=mid-1.21
        b=mid+1.21
        inner,outer=.636*r,.842*r
        ring(x,y+.431,z,inner,outer,a,b,IVORY,20)
        ring(x,y+.438,z,inner+.12,outer-.12,a+.018,b-.018,PEAT,20)
        for radius,start,end in ((outer,a,b),(inner,b,a)):
            curb(x,y+.078,z,radius,.355,start,end,'628ba4',20)
            curb(x,y+.28,z,radius+.008*(1 if radius==outer else -1),.064,start,end,MINT if k else LAMP,20)
        for theta,edge in ((a,-1),(b,1)):
            f=Face(x,z,theta)
            f.tile(0,y+.26,.739*r,.115,.364,outer-inner,'61819b')
            bollard(*f.at(.306*edge,y+.09,.741*r))
        for j in range(17):
            theta=mid+(j-8)*.142
            u,v=where(theta,.74*r)
            tint=VERDANT[rng.randint(0,3)]
            crownlet(Vector((u,y+.59,v)),.59,.361+rng.uniform(-.1,.146),.57,tint,rng)
            if j in (3,10,15) and (j!=15 or r>7.3):
                size = rng.uniform(.79,1.32)
                BANK_TREES.append((u,y+.44,v,size,pink and k==1))
                BANK_HULLS.append([u,y+.37,v,.39,3.63*size,.39,0])
        for delta in (-.532,.531):
            u,v=where(mid+delta,.462*r)
            bench(u,y+.084,v,mid+delta+pi)
    # Sun compass in porcelain and brass.
    for j in range(8):
        t=angle+j*pi/4
        a,b=where(t-.202,.147*r),where(t+.202,.147*r)
        tip=where(t,(.34 if j%2==0 else .246)*r)
        g.emit([(u,y+.102,v) for u,v in (a,tip,b)],[(0,1,2)],'74acc1' if j%2 else 'dc9862')
    g.cylinder(x,y+.103,z,r*.124,.016,IVORY,24)
    g.cylinder(x,y+.118,z,r*.099,.008,BRASS,24)


def terrace(x,y,z,angle,accent):
    """Stitched parasol, a shaded round table, three chairs and a glass carafe."""
    g.cylinder(x,y+.008,z,2.201,.118,'ba7a54',24)
    g.cylinder(x,y+.12,z,2.098,.011,'e8ac74',24)
    ring(x,y+.137,z,1.95,2.043,0,tau,LAMP,32)
    parasol(x,y+.137,z,1.978,accent,angle)
    g.cylinder(x,y+.802,z,.79,.088,'804754',32)
    g.cylinder(x,y+.885,z,.82,.043,IVORY,32)
    for i in range(3):
        t=angle+i*tau/3
        f=Face(x,z,t)
        for s in (-1,1):
            for e in (-1,1):
                f.tile(s*.23,y+.364,1.33+e*.19,.062,.493,.05,DEEP)
            f.tile(s*.23,y+.778,1.57,.052,.462,.071,DEEP)
        f.tile(0,y+.617,1.343,.599,.077,.525,CEDAR)
        f.tile(0,y+.95,1.588,.587,.247,.077,accent)
        g.cylinder(*f.at(.09,y+.931,.49),.066,.172,'ffdf99',10,.072)
        f.tube((.087,y+1.01,.49),(.151,y+1.203,.51),.009,DEEP)
    BANK_HULLS.append([x,y+.08,z,1.78,.92,1.78,0])
    BANK_HULLS.append([x,y+2.317,z,3.29,.96,3.29,angle])


def path(name,y,polygon,towns,lanes,trees,rng):
    """Keep the path tangent to the revetment, interrupted by active ramps."""
    # Positive distances are landward. The seams are shared by adjacent curves.
    breaks=(2.829,3.004,3.12,4.43,4.54,5.173,5.28,5.441)
    tones=('809eae',IVORY,'bc8870',IVORY,'559f9a',IVORY,'7d9ea5')
    rims=[rim(polygon,-d) for d in breaks]
    def off(x,z,radius):
        return (any(max(abs(a-x),abs(b-z))<r+radius+1.6 for a,_,b,r in towns.values())
                or any((a-x)**2+(b-z)**2<(w+radius+.65)**2 for a,b,w in lanes))
    along=0
    next_lamp=5.
    for i,(p,q) in enumerate(pairs(polygon)):
        length=hypot(q[0]-p[0],q[1]-p[1])
        if length<.01:
            continue
        samples=ceil(length/2.35)
        for j in range(samples):
            def point(row,t):
                a,b=row[i],row[(i+1)%len(polygon)]
                return (a[0]+t*(b[0]-a[0]),y+.031,a[1]+t*(b[1]-a[1]))
            start,end=j/samples,(j+1)/samples
            x,_,z=point(rims[3],(start+end)*.5)
            if off(x,z,1.62):
                continue
            for a,b,color in zip(rims,rims[1:],tones):
                g.emit((point(a,start),point(a,end),point(b,end),point(b,start)),[(3,2,1,0)],color)
        while along+length>=next_lamp:
            t=(next_lamp-along)/length
            x,_,z=point(rims[0],t)
            next_lamp+=rng.uniform(13.77,15.98)
            if off(x,z,1.2) or any((x-a)**2+(z-b)**2<2.31**2 for a,_,b,*_ in trees):
                continue
            bollard(x,y,z)
        along+=length
    close_page('Waterside trail '+name)


def build(towns,roads,trees,volumes):
    BANK_TREES.clear()
    BANK_HULLS.clear()
    rng=Random(6255)
    lanes=[(p[0],p[2],p[5]) for route in roads for p in route['samples']]
    for name,x,z,r,swing in (
        ('sunny',72,-18,8.12,.17), ('sunny',-69,-18.8,7.22,-.31),
        ('sunny',69,18,7.63,.44), ('sunny',-59,82,7.48,-.31),
        ('sunny',44,-145,7.2,.57), ('sunny',-46,-103,7.04,.94),
        ('trinity',342,-28,10.08,-.67), ('trinity',168,-50,8.24,.12),
        ('trinity',282.5,88.4,6.08,.22), ('trinity',309,-86,9.52,.53),
        ('trinity',199,-82,5.93,.0), ('trinity',354,32,11.3,-.8),
    ):
        garden(x,BASE[name],z,r,swing,rng,name=='trinity' or x<0)
    close_page('Compass gardens',smooth=True)
    for x,z,w,a in [(64,-53,9,.42),(56,-64,8,1.57),(66,48,8.5,1.57),(-65,51,12.4,1.57),
                    (-81,-52,14,.46),(-106,-11,12.66,.0),(83,59,6,.0),(76,-10,8,.0),
                    (-16,-158,7,.0),(26,-94,8,.0),(-70,21,12,1.57),(-46,-75,12,1.57),
                    (39,89,6,1.61),(125,56,12,.0),(117,-17,8,.0)]:
        hedgerow(x,BASE['sunny'],z,w,a,rng)
    close_page('Botanical edging',smooth=True)
    for x,z,a,color in [
        (-103,-47,.17,'37bfac'),(-109,-48,.186,'eda559'),(-112,21,-.44,'e57965'),
        (-100,57,.17,'6091d4'),(-92,55,.174,'f5a859'),(15,-72,-.48,'c47680'),
        (97,48,.109,'4588ba'),(102,54,.213,'f67851'),(84,-51,.411,'ef7d61'),
        (64,61,.118,'46b1af'),(71,57,.173,'e47675'),(74,63,.455,'e2b362'),
        (34,105,.394,'c65a68'),(26,112,-.436,'ed8452'),(21,109,.216,'359cae')
    ]:
        terrace(x,BASE['sunny'],z,a,color)
    close_page('Waterside tables')
    trees.extend(BANK_TREES)
    volumes.extend(BANK_HULLS)
    for name,y,r,pts in BANKS:
        if name in ('trinity','sunny','millennium','observation'):
            path(name,y,rounded(pts,r),towns,lanes,trees,rng)
