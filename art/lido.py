"""Abydos beach, fairground and ticket pavilion on the old promenade."""
from math import cos, sin, tau
from random import Random

import geometry as g
import planting
from atelier import Face
from estuary import WHEEL
from quays import close_page, IVORY, GOLD, BLUE, LAMP, MINT, ROSE

SAND=-6.39
KIOSK='ee705b'
CHALK='fffae8'
NAVY='194a68'
JADE='248b9f'
WOOD='9a644e'
SHELL='eba97a'
COAST='f2cf9f'


def parasol(x,y,z,r,accent,angle):
    h=r*1.52
    g.cylinder(x,y,z,.065,h+.1,'a37753',7)
    g.cylinder(x,y,z,.31,.17,CHALK,12,.22)
    # Sewn gores with bowed canvas and a scalloped, piped apron.
    for j in range(12):
        def p(k,s,v):
            a=angle+(j+k)*tau/12
            return x+r*s*cos(a),y+h+r*v,z+r*s*sin(a)
        fabric=accent if j%2 else CHALK
        pts=[p(0,0,0),p(0,.52,-.061),p(.5,.54,-.032),p(1,.52,-.061),
             p(0,1,-.235),p(.5,1,-.199),p(1,1,-.235),p(1,1,-.289),p(.5,1,-.356),p(0,1,-.289)]
        faces=[(0,1,2),(0,2,3),(1,4,5,2),(2,5,6,3),(4,9,8,5),(5,8,7,6)]
        # A separate cotton lining closes the scalloped hem. Duplicate
        # faces sharing the outer vertices are dropped by the glTF exporter.
        lining=[(x+.992*(a-x),b-.018,z+.992*(c-z)) for a,b,c in pts]
        g.emit(pts,[face[::-1] for face in faces],fabric)
        g.emit(lining,faces,'ffe4bb' if j%2 else accent)
        g.emit(pts+lining,[(9,8,18,19),(8,7,17,18)],'e9ae61')
        g.beam(p(0,0,-.17),p(0,.96,-.246),.017,'c5906a',5)
    g.cylinder(x,y+h,z,.108,.15,CHALK,10,.07)


def lounge(f,x,y,accent):
    f.tile(x,y+.35,0,.78,.109,1.53,WOOD)
    for side in [-1,1]:
        for end in [-1,1]:
            f.tile(x+.34*side,y+.161,end*.605,.075,.34,.095,WOOD)
        f.tube((x+.346*side,y+.38,-.72),(x+.346*side,y+.92,-1.19),.041,WOOD)
    for i in range(5):
        u=x+(i-2)*.14
        color=CHALK if i%2 else accent
        f.tile(u,y+.427,0,.14,.079,1.42,color)
        f.slope(u,y+.963,-1.19,.14,.564,.55,color)
    f.tile(x,y+.497,.24,.69,.088,.41,CHALK)


def palm(x,z,scale,y=SAND):
    start=len(g.verts)
    planting.palm(x,z,scale)
    for i in range(start,len(g.verts)):
        a,b,c=g.verts[i]
        g.verts[i]=(a,b,c+y)


def beach(rng):
    # Leave a swath for the descending ramp. Compact groups of two chairs
    # are oriented toward open water, not the grid of the upper city.
    for row in [(-154,286,-.31,3),(-110,292,-.29,4),(-79,227,-1.7,3),
                (87,291,.38,5),(176,261,1.17,3),(103,222,3.1,4),(-149,228,2.97,2)]:
        x,z,heading,n=row
        base=Face(x,z,heading)
        for i in range(n):
            p,_,q=base.at((i-(n-1)*.5)*6.37,0,rng.uniform(-1.,1.))
            a=heading+rng.uniform(-.31,.31)
            f=Face(p,q,a)
            fabric=rng.choice((KIOSK,'50c5e2','289fab','f0a03a','eb6c89'))
            parasol(p,SAND,q,1.78,fabric,a)
            for side in [-1,1]:
                u,_,v=f.at(side*.82,0,1.06)
                lounge(Face(u,v,a-.14*side),0,SAND,fabric)
            if i%2:
                t,_,b=f.at(.07,0,1.23)
                g.cylinder(t,SAND,b,.09,.54,WOOD,6)
                g.cylinder(t,SAND+.53,b,.37,.11,CHALK,16)
                g.cylinder(t+.14,SAND+.64,b,.079,.23,KIOSK,9)
    close_page('Beach linen')
    for i,(x,z) in enumerate([(-176,265),(-163,268),(-145,283),(-120,282),(-93,286),(-77,266),
        (-153,219),(-146,205),(-129,203),(-80,180),(-119,181),(-90,211),
        (106,275),(102,269),(93,277),(88,282),(120,281),(126,278),(154,278),(172,276),
        (181,245),(175,233),(166,238),(155,220),(130,213),(79,217),(74,193),(125,185)]):
        palm(x,z,rng.uniform(.83,1.62))
        if i%9==8:
            close_page('Date palms '+str(i))
    close_page('Date palms')
    # The spray and shell stripe are in the material. The individual rocks,
    # old timber groynes and driftwood at the edges are real silhouettes.
    for i in range(6):
        x=-179+i*2.78
        for k in range(4):
            z=284.2+k*.64+i*.55
            g.ball(x+rng.uniform(-1,1),-6.48,z,rng.uniform(.6,2.6),rng.uniform(.35,1.88),
                   rng.uniform(.88,1.82),rng.choice(('bf9c81','f1c691','d59a70','d9af8a')))
    for i in range(18):
        g.cylinder(97+sin(i*.27)*.48,-7.75,302+i*.912,.165,rng.uniform(1.03,1.82),WOOD,9)
    close_page('Shoals',smooth=True)


def cabana(x,z,a,tint,title,register):
    f=Face(x,z,a)
    y=SAND+.17
    f.tile(0,SAND+.08,.49,7.26,.185,6.11,'af8766')
    f.tile(0,y+1.67,0,5.75,3.36,3.88,tint)
    f.tile(0,y+1.89,0,5.82,1.68,3.99,'1b627b')
    for i in range(19):
        f.tile((i-9)*.283,y+.52,1.959,.24,1.04,.11,'ecc18f')
    for s in (-1,1):
        for v in (-1,1):
            f.tile(s*2.766,y+1.66,v*1.931,.194,3.47,.192,CHALK)
        f.tile(s*1.18,y+1.68,2,.081,2.2,.114,CHALK)
        f.tile(s*2.925,y+.66,2.88,.122,1.38,.142,NAVY)
        f.tube((s*2.93,y+1.33,2.84),(s*2.82,y+2.98,2.14),.043,CHALK)
    f.tile(0,y+1.097,2.203,5.96,.146,.7,CHALK)
    f.tile(0,y+3.03,2.021,5.94,.75,.16,NAVY)
    f.type(0,y+3.024,2.128,title,.589,LAMP)
    f.tile(0,y+3.435,0,6.38,.22,4.61,CHALK)
    for i in range(13):
        c=tint if i%2==0 else 'fff7e5'
        f.slope(.466*(i-6),y+2.678,2.073,.466,.44,1.04,c)
        f.ink(.466*(i-6),y+2.162,3.113,.466,.169,c)
    for i in range(8):
        p,_,q=f.at((i-3.5)*.22-1.15,0,2.262)
        g.cylinder(p,y+1.17,q,.085,.27,'fff4cb' if i%3 else KIOSK,7,.103)
    for i in range(3):
        p,_,q=f.at((i-1)*1.74,0,2.94)
        g.cylinder(p,y,q,.061,.611,NAVY,8)
        g.cylinder(p,y+.607,q,.26,.094,tint,12)
    register(f,0,SAND,0,6.11,3.74,4.14)


def pavilion(register):
    x,_,z,_=WHEEL
    y=-4.91
    # Ticket booths, marquee bulbs and a handrail around the loading bay.
    for s in [-1,1]:
        f=Face(x+21.5*s,z+3.13,0)
        f.tile(0,y+4.32,.21,7.83,1.32,.62,NAVY)
        f.type(0,y+4.34,.56,'TICKETS' if s>0 else 'ABYDOS',.93,LAMP)
        for j in range(-6,7):
            for side in [-1,1]:
                f.disc(j*.551,y+4.348+side*.516,.535,.081,LAMP if j%2 else ROSE,8)
        for i in (-1,0,1):
            f.tile(i*2.29,y+1.61,.23,1.94,3.33,.17,JADE)
            f.ink(i*2.29,y+2.04,.33,1.71,2.38,'4a91b2')
            f.tile(i*2.29,y+1.04,.53,1.82,.12,.48,CHALK)
            f.tile(i*2.29,y+2.73,.39,1.94,.41,.14,'ea7456')
            f.disc(i*2.29,y+1.38,.348,.2,NAVY,12)
            f.tile(i*2.29,y+.47,.38,.94,.66,.14,'55b6bf')
        for i in range(-4,5):
            f.slope(i*.976,y+3.712,.44,.977,.43,1.27,CHALK if i%2 else KIOSK)
        # Stepped queue and flags.
        for i in range(5):
            a=x+s*(7.47+i*1.34)
            g.cylinder(a,y,z+5.72,.08,1.03,JADE,8)
            g.ball(a,y+1.03,z+5.72,.125,.125,.125,GOLD)
            if i:
                g.beam((a,y+.82,z+5.72),(a-.67*s,y+.65,z+5.72),.039,KIOSK,6)
                g.beam((a-.67*s,y+.65,z+5.72),(a-1.34*s,y+.82,z+5.72),.039,KIOSK,6)
        for k in [-1,1]:
            a=x+s*26
            b=z+k*3.6
            g.cylinder(a,y,b,.076,9.41,CHALK,8)
            for j in range(4):
                def at(u,v):
                    return a+.23+u*.51,y+v,b+.31*sin(u*1.76+k*12)
                pts=[at(j,9),at(j+1,9),at(j+1,7.728),at(j,7.728)]
                # Offset the reverse face at each fold. The hoist is tied
                # around the pole at both corners, visible from the wheel.
                back=[(xx,yy,zz-.018) for xx,yy,zz in pts]
                seam=[(0,1,2,3),(7,6,5,4),(4,5,1,0),(3,2,6,7)]
                if not j: seam.append((0,3,7,4))
                if j==3: seam.append((1,5,6,2))
                g.emit(pts+back,seam,KIOSK if j%2 else CHALK)
                if not j:
                    for height in (8.98,7.75):
                        g.beam((a,y+height,b),at(0,height),.029,NAVY,6)
    f=Face(x,z+8,0)
    for s in [-1,1]:
        f.tile(s*6.74,y+2.6,0,.52,5.3,.64,BLUE)
        f.tile(s*6.74,y+.56,0,.86,1.12,.99,NAVY)
        for d in (1.7,3.88):
            f.tile(s*6.74,y+d,0,.676,.19,.79,CHALK)
    f.tile(0,y+4.991,0,15.7,1.6,.728,IVORY)
    f.tile(0,y+5.037,.39,15.43,1.23,.091,'b54e62')
    f.type(0,y+5.035,.46,'STARRY   WHEEL',1.24,'+ffe8ab')
    for i in range(24):
        f.disc((i-11.5)*.62,y+4.311,.473,.101,LAMP,8)
    # Two nested curves over the sign; the capsules swing clear behind it.
    for i in range(36):
        def at(j,s):
            t=(j-18)*.0555556
            return (t*7.28,y+5.88+2.21*(1-t*t)+s,.021)
        f.tube(at(i,0),at(i+1,0),.148,JADE)
        f.tube(at(i,.21),at(i+1,.21),.061,LAMP)
        if i%2==0:
            f.tube(at(i,0),at(i,-.29),.036,NAVY)
            g.ball(*f.at(*at(i,-.34)),.114,.176,.114,ROSE if i%4 else MINT)
    for i in range(9):
        f.tile(0,y-.172*i-.088,1.83+.61*i,21.83,.21,.66,'dbb591')
        f.tile(0,y-.172*i+.018,2.09+.61*i,21.84,.046,.06,CHALK)
    for i in range(12):
        f.tile((i-5.5)*.94,y+.47,-2.99,.51,.91,.84,'429bb7')
        f.tile((i-5.5)*.94,y+1,-2.99,.57,.18,.92,MINT)
    register(f,0,y+4.11,0,15.7,1.78,.86)
    close_page('Starry Wheel pavilion')


def build(register):
    beach(Random(1707))
    for x,z,a,tint,text in [
        (176,247,-1.81,'e1665b','SURF'),(149,196,2.39,'68b9ca','BLUE ICE'),
        (101,264,-.54,'ffa553','SUMMER'),(-166,226,.12,KIOSK,'ORANGE'),
        (-99,283,-.27,JADE,'MINT TEA'),(-80,289,-.09,'f3a141','FROZEN')]:
        cabana(x,z,a,tint,text,register)
    close_page('Beach market')
    pavilion(register)
