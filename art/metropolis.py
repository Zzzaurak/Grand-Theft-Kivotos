"""Tall crowns at the mouth of the river, first hills and civic infrastructure."""
from collections import defaultdict
from math import hypot, floor, pi, tau, cos, sin
from random import Random
import geometry as g
from geometry import box, beam, cylinder
from atelier import Face, satellite
from estuary import BANKS, OUTER, SEA, rounded
from quays import close_page, patch, DEEP, IVORY, ROSE, LAMP, MINT

MARINE='318ab8'
CONCRETE='b1bed0'
LIME='84ae83'
CREAM='f2ede0'
SNOW='eef4ff'
INK='293e65'
SLATE='597291'
CLOUD='d3e4ed'
SHORE='85b397'


def atrium(x,y,z,side,out):
    """The glass roofs of the engineering school step under the turning rail."""
    w=12.4
    d=23.7
    f=Face(x,z,0.)
    base=y+7.53
    box(x,y+.17,z,w+3.62,.39,d+4.13,IVORY)
    box(x,y+3.87,z,w,7.51,d,'4a91b2')
    for v in [.92,4.23,7.17]:
        box(x,y+v,z,w+.473,.44,d+.57,SNOW)
        box(x,y+v+.26,z,w+.513,.115,d+.61,MINT if v>7 else SLATE)
    for i in range(-5,6):
        a=i*d/10
        for s in [-1,1]:
            box(x+s*(w*.5+.08),y+3.93,z+a,.23,7.28,.29,CREAM)
        def arch(k,t):
            return x+cos(k*pi/14)*w*.5, base+4.12*sin(k*pi/14), z+t
        for k in range(14):
            p,r=arch(k,a),arch(k+1,a)
            beam(p,r,.109 if i%5==0 else .061,IVORY,6)
            if i<5:
                b=a+d/10
                g.emit([p,r,arch(k+1,b),arch(k,b)],[(0,1,2,3)],'6dc4da' if k%3 else '39659e')
                if k%2==0: beam(p,arch(k,b),.06,SNOW,6)
            if i in [-5,5]:
                g.emit([p,r,(x,base,z+a)],[(0,1,2) if i==5 else (2,1,0)],'4785b2')
    for s in (-1,1):
        f=Face.on(x,z,w,d,0 if s>0 else 2)
        for j in range(-3,4):
            f.lip(j*1.97,y+3.79,.14,.166,7.41,.39,SNOW)
        f.tile(0,y+3.39,.85,11.71,.31,2.19,IVORY)
        f.tile(0,y+3.06,1.85,11.58,.48,.29,SLATE)
        f.type(0,y+3.081,2.045,'MILLENNIUM    /    HALL  '+str(side),.462,MINT)
        for i in [-1,1]:
            f.tile(3.86*i,y+1.89,1.72,.26,3.31,.27,DEEP)
        f.lip(0,y+1.62,.515,3.46,2.53,.19,INK)
        f.ink(0,y+1.688,.631,3.17,2.418,'4a91b2')
        f.ink(0,y+1.688,.642,.089,2.45,IVORY)
    out.append((x,y,z,w+.21,11.48,d+.41))


def campus(out,trees):
    # Preserve the straight, level rail passage and its two stations.
    for side in [-1,1]:
        atrium(-88,3.7,-252+side*32,1 if side<0 else 2,out)
        for i in range(5):
            x=-102.21
            z=-252.+side*(18.42+i*6.08)
            box(x,3.89,z,5.28,.38,5.18,IVORY)
            box(x,4.11,z,4.87,.1,4.77,LIME)
            trees.append((x,4.16,z,1.+.128*i,side>0))
        for k in range(3):
            box(-78.517+k*.924,3.814,-252+side*32,.72,.234,34.2,CLOUD)
        # Clean counterweights and upper gantry lighting for the two bends.
        for j in range(2,31,4):
            a=pi*j/32
            u=side*(76+36*sin(a))
            v=-252+side*36*cos(a)
            cylinder(u,20.11,v,.53,3.98,SLATE,10,.71)
            cylinder(u,22.31,v,.623,1.92,IVORY,10,.91)
            cylinder(u,22.34,v,.67,.133,MINT,10)
            cylinder(u,24.17,v,.89,.133,MARINE,10)
            out.append((u,SEA,v,1.1,26.26-SEA,1.1))
    close_page('Glasshouse concourse')


def arc_sail(x,y,z,h,seed,plots):
    """A split prow, two arched outriggers, raised machine deck and heliport."""
    r=Random(seed)
    radius=r.uniform(8.,11.6)
    n=14
    glass=r.choice(['4785b2','6dc4da','39659e','357696'])
    lamps=r.choice([MINT,LAMP,ROSE,'+8aadff'])
    trim=r.choice([CREAM,CLOUD,SLATE])
    cylinder(x,y,z,radius+3.2,3.7,DEEP,n)
    cylinder(x,y+3.67,z,radius+3.78,.46,trim,n)
    cylinder(x,y+4.08,z,radius+3.45,.14,lamps,n)
    def at(i,t,out=0.):
        a=tau*i/n+.22*sin(t*pi)
        bow=1.-.363*t**4+.083*sin(pi*t*2)
        return (x+(radius*bow+out)*cos(a)+t*t*4.,y+4.19+t*(h-4.19),z+(radius*bow+out)*sin(a))
    for k in range(10):
        a=k*.1
        b=(k+1)*.1
        for i in range(n):
            p,t=at(i,a),at(i,b)
            g.emit([p,t,at(i+1,b),at(i+1,a)],[(0,1,2),(0,2,3)],glass if i%7 else DEEP)
            if i%7 in (0,1,3,5):
                beam(p,t,.27,trim,6)
            if i%7 in (0,3):
                beam(at(i,a,.31),at(i,b,.31),.132,lamps,5)
            if k%3==0 or k==7:
                beam(t,at(i+1,b),.21,trim,6)
        if k>=2:
            for i in (0,7):
                p=at(i,a,3.7*sin(pi*a))
                t=at(i,b,3.7*sin(pi*b))
                beam(p,t,.5,trim,7)
                beam(p,at(i+1,b),.13,lamps,6)
    cylinder(x+4,y+h-.02,z,radius*.71,1.76,trim,n)
    cylinder(x+4,y+h+1.71,z,radius*.68,.77,glass,n)
    cylinder(x+4,y+h+2.31,z,radius*.69,.28,lamps,n)
    cylinder(x+4,y+h+2.68,z,.29,9.88,IVORY,8,.144)
    cylinder(x+4,y+h+12.54,z,.17,.49,ROSE,8)
    plots.append((x+1.,y,z,radius*2.26,h+2.71,radius*2.24))


def lighthouse_turbine(x,y,z,k,spindles,out):
    """Blade groups have a local pivot and three differently weighted paint bands."""
    height=24.+(k%3)*5.1
    cylinder(x,y,z,3.72,1.23,SLATE,24,3.21)
    cylinder(x,y+1.22,z,3.14,.47,IVORY,24)
    cylinder(x,y+1.57,z,1.,height-1.,CLOUD,24,.49)
    for y0 in (1.92,height*.72,height*.88):
        cylinder(x,y+y0,z,1.01-.46*y0/height,.52,MARINE,24)
    bearing=.22+k*.18
    f=Face(x,z,bearing)
    f.tile(0,y+height,0,2.16,1.91,4.87,IVORY)
    f.tile(0,y+height,-1.29,2.28,1.98,.42,MARINE)
    f.tile(0,y+height+1.,-1.91,.26,.23,.26,ROSE)
    f.tube((0,y+height,2.18),(0,y+height,3.16),.881,DEEP,14)
    f.tube((0,y+height,3.01),(0,y+height,3.58),.92,SNOW,14)
    close_page('Turbine '+str(k))
    for i in range(3):
        a=i*tau/3+k
        for low,high,w1,w2,u1,u2,tint in [(.29,2.86,.211,.89,0,.16,SNOW),
                  (2.86,9.66,.89,.49,.16,.26,IVORY),(9.66,10.98,.49,.381,.26,.373,MARINE),
                  (10.98,13.1,.381,.228,.373,.61,SNOW),(13.1,13.64,.228,.069,.61,.64,'e9765a')]:
            def point(w,h,v):
                return w*cos(a)+h*sin(a),h*cos(a)-w*sin(a),v
            pts=[point(u+s*w,height,v) for v in (-.17,.17)
                 for u,w,height,s in [(u1,w1,low,-1),(u1,w1,low,1),(u2,w2,high,1),(u2,w2,high,-1)]]
            g.emit(pts,[(4,5,6,7),(0,3,2,1),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],tint)
    pivot=f.at(0,y+height,2.94)
    close_page('Generator_%02d'%k)
    # Position the wheel in Blender too. The main camera will turn only the local Z axis.
    import bpy
    ob=bpy.data.objects['Generator_%02d'%k]
    ob.location=g.convert(pivot)
    ob.rotation_euler.z=bearing
    spindles.append([*pivot,bearing,.69+k*.055])
    out.append((x,y,z,2.31,height+1.2,2.31))


def capes(out,rotors):
    # Wind catchers on the two outer breakwaters.
    coords=[(-304,-6.25,344),(-279,-6.25,383),(309,-6.15,310),(333,-6.15,349),(380,-6.15,377)]
    for i,(x,y,z) in enumerate(coords):
        lighthouse_turbine(x,y,z,i,rotors,out)
    for gx,gz in [(-276,354),(332,333)]:
        for x in range(-18,19,3):
            z=gz+3*sin(x*.2)
            box(gx+x,-5.977,z,3.3,.481,2.17,'ac896d',a=-.54*cos(x*.2))
    close_page('Birdwatch walk')


def retrofit(records,rng):
    """Printed fascia, roof cooling cabinets, balcony access and pipe runs on compact offices."""
    for number,(zone,x,y,z,w,d,h) in enumerate(records):
        if max(abs(x),abs(z))>490: continue
        color=rng.choice([SNOW,CONCRETE,CREAM])
        trim=rng.choice([SLATE,MARINE,INK])
        signal=rng.choice([ROSE,MINT,LAMP])
        for i in [1,3,2,0]:
            f=Face.on(x,z,w,d,i)
            span=(w,d)[i%2]
            if span<4.1: continue
            if i in [0,3]:
                f.lip(0,y+2.76,.26,span+.12,.18,.921,color)
                f.ink(0,y+2.73,.73,span*.786,.059,signal)
                f.lip(0,y+1.24,.11,1.55,2.42,.31,trim)
                f.ink(0,y+1.28,.29,1.37,2.13,'39659e')
                f.ink(0,y+1.25,.319,.063,2.18,IVORY)
                for k in (-1,1):
                    f.lip(k*span*.412,y+1.46,.26,.182,2.81,.33,trim)
                    f.lip(k*span*.412,y+1.62,.426,.084,1.21,.12,LAMP)
                if i==3 and number%3!=0:
                    f.lip(span*.328,y+4.71,.431,1.57,3.41,.42,trim)
                    f.ink(span*.328,y+4.71,.66,1.204,2.91,signal)
                    for a in range(3):
                        f.ink(span*.328,y+3.72+a*.48,.69,.78,.21,trim)
                    f.disc(span*.328,y+5.62,.69,.39,trim,8)
            else:
                f.tile(span*.37,y+h*.51,.04,.134,h,.174,trim)
            if number%3==2 and h>=9:
                for j in range(6,int(h)-1,5):
                    f.lip(0,y+j,-.089,span-.28,.14,.26,color)
            elif i==1 and h>8:
                for j in range(5,int(h),4):
                    f.lip(-span*.236,y+j,.134,1.62,.92,.694,color)
                    f.disc(-span*.236-.31,y+j,.495,.361,INK,12)
                    for k in range(5):
                        f.ink(-span*.236+.42,y+j-.25+k*.127,.49,.47,.045,SLATE)
        if number%4==0:
            cylinder(x+w*.27,y+h,z-d*.32,.08,4.51,trim,6)
            for j in (3.51,4.23):
                box(x+w*.27,y+h+j,z-d*.32,1.86,.062,.067,IVORY)
            cylinder(x+w*.27,y+h+4.51,z-d*.32,.09,.19,ROSE,8)
        if len(g.verts)>30000: close_page('Office returns '+str(number))
    close_page('Office returns')


class Ridge:
    def __init__(self,towns,roads,plots):
        self.occupied = defaultdict(list)
        self.towns=towns
        self.floor=[(name,y,patch(rounded(poly,r,2)),patch(poly))
                    for name,y,r,poly in sorted(BANKS+OUTER,key=lambda v:-v[1])]
        for x,y,z,w,h,d in plots:
            self.book(x,z,w,d)
        for link in roads:
            for x,y,z,_,_,w in link['samples'][::3]:
                self.book(x,z,w*2+4,w*2+4)
        for x,y,z,r in towns.values():
            self.book(x,z,2*r+3,2*r+3)
        self.book(64,-360,66,66)
        self.book(0,-424,56,47)

    def book(self,x,z,w,d):
        for u in range(floor((x-w*.5-12)/32),floor((x+w*.5+12)/32)+1):
            for v in range(floor((z-d*.5-12)/32),floor((z+d*.5+12)/32)+1):
                self.occupied[u,v].append((x,z,w*.5,d*.5))

    def available(self,x,z,margin):
        if any(abs(x-a)<margin+hw and abs(z-b)<margin+hd for a,b,hw,hd in self.occupied[x//32,z//32]):
            return None
        for name,level,ring,margin_test in self.floor:
            if ring(x,z):
                return (name,level) if margin_test(x,z,margin) else None
        return None


def hinterland(towns,roads,plots,out,green):
    rng=Random(42168)
    bounds=Ridge(towns,roads,plots+out)
    count=0
    # A second, less regular cadence to break up the regular grids above
    # the first terraces. Towers bunch in pockets; the ridges stay visible.
    for x0 in range(-607,641,23):
        for z0 in range(-616,321,22):
            if (abs(x0)<407 and z0>-386) or (x0<134 and z0>244): continue
            if x0<0 and z0<-602: continue
            x=x0+rng.randrange(-3,4)
            z=z0+rng.randrange(-3,4)
            chosen=bounds.available(x,z,11.4)
            if not chosen: continue
            name,y=chosen
            d=min(hypot(x-a,z-b) for a,b in [(533,57),(571,-141),(-484,-198),
                    (207,-503),(-343,-421),(-543,83),(435,-395),(-58,-563)])
            if d>129 and (abs(x)>560 or z<-540 or rng.random()<.41): continue
            if name in ('islet','trinity','foundry'): continue
            scale=max(0.,1-d/135.)
            h=13.+rng.random()*21+scale*rng.uniform(14,83)
            w=rng.uniform(11.91,15.4)
            depth=rng.uniform(10.8,14.39)
            # A few distinctive towers provide bearings from across the water.
            if h>54 and scale>.4 and count%4==1 and bounds.available(x,z,15.5):
                arc_sail(x,y,z,h,count,out)
                bounds.book(x,z,29,29)
            else:
                pad=rng.uniform(.04,.18)
                box(x,y+pad*.5,z,w+3.1,pad,depth+3.18,'a9bac9')
                satellite('millennium' if count%3 else 'trinity',x,y+pad,z,w,depth,h,rng.randrange(8400))
                for j in range(4,int(h)-1,8):
                    box(x,y+j,z,w+.034,.176,depth+.04,CLOUD)
                out.append((x,y,z,w+.34,h+1.51,depth+.3))
                bounds.book(x,z,w+2.4,depth+2.4)
                if count%4==0:
                    g.cylinder(x,y+h,z,.14,5.71,CREAM,6)
                    g.cylinder(x,y+h+5.68,z,.18,.34,ROSE,6)
            count+=1
        if len(g.verts)>31800: close_page('Metropolitan fringe '+str(x0))
    close_page('Metropolitan fringe')
    print('Hillside buildings',count)
    # A dense forest belt and pockets of trees inside the waterfronts. A
    # calibrated footprint also reserves the central lines of the uphill roads.
    for x0 in range(-685,702,8):
        for z0 in range(-687,409,8):
            if abs(x0)<355 and -356<z0<246: continue
            x,z=x0+rng.uniform(-3.9,3.9),z0+rng.uniform(-3.9,3.9)
            if abs(x)>649 and z>349: continue
            chosen=bounds.available(x,z,2.61)
            if not chosen: continue
            name,y=chosen
            if name not in ('east','north','observation','eridu','islet','trinity','millennium','gehenna'): continue
            coast=name not in ('east','north')
            factor=(.73+.4*sin(x*.061+sin(z*.04)*2.1)+.2*cos(z*.085-x*.029))
            if rng.random()>(.21 if coast and name!='islet' else .79)*max(.16,factor): continue
            size=rng.uniform(.82,1.41) if coast else rng.uniform(1.19,2.48)
            green.append([round(x,2),y,round(z,2),round(size,2)])
    # Small waterfront groups share a renderer with the mountain forests.
    # Keep the free-standing trunks off the new loading bays and ramps.
    import promenade
    ramps=[r for name,home in towns.items() for r in promenade.survey(name,home)]
    def clear(row):
        x,y,z,_=row
        if -408<x<-327 and 24<abs(z)<45: return False
        for r in ramps:
            x0,_,z0=r["samples"][0]
            x1,_,z1=r["samples"][-1]
            if min(x0,x1)-5<x<max(x0,x1)+5 and min(z0,z1)-5<z<max(z0,z1)+5:
                return False
        return True
    green[:]=[row for row in green if clear(row)]
    print('Outer trees',len(green))
