"""The spine linking the centre to the mainland and the inlet's outer neighbourhoods.

This file owns the small scale below the flyovers. Lanes are drawn from
both kerbs, so a descending shot finds crossings, planted verges, covers and
lamp brackets between the shopfronts and the elevated carriageway.
"""
from math import cos, sin, pi, tau, atan2, ceil, hypot
from random import Random

import geometry as g
from geometry import box, cylinder
import promenade
import balconies
import ironworks
import metropolis
import watergardens
from atelier import Face
from estuary import SUNPORT_ROADS
import quays as q
from quays import close_page, DARK, DEEP, IVORY, ROSE, BLUE, GOLD, LAMP, MINT, PAINTS

PAVING='d6d6cc'
TILE='f9ead4'
RAIL='8b9eb4'
INK='1c3559'
CEDAR='a46750'
GARNET='cf5752'
CYAN='21b4ba'
PEACH='ed8578'
GREEN='428371'
LIGHT='a8c971'
LILAC='9073bd'
SIGNAL='+ffc452'
HOMES=[]
TREES=[]
SPINDLES=[]
DENSE=[]
GREENBELT=[]


def column(f,u,y,size,tint):
    f.tile(u,y+size*.5,.16,.32,size,.4,tint)
    f.tile(u,y+.44,.23,.43,.91,.48,DEEP)
    f.tile(u,y+size-.12,.33,.59,.28,.62,IVORY)


def poster(f,u,v,out,w,h,ink,paint,icon):
    """Four original light-box marks, outlined as inlaid enamel geometry."""
    f.lip(u,v,out,w+.24,h+.24,.34,ink)
    f.ink(u,v,out+.18,w,h,paint)
    d=out+.205
    r=min(w,h)*.31
    if icon%4==0:
        # Rising sun and two waves over a harbour.
        f.disc(u,v+.18*r,d,.74*r,LAMP,19)
        f.ink(u,v-.44*r,d+.01,r*2.2,.58*r,paint)
        for j in range(2):
            for k in range(9):
                a=k*.69-.44
                def wave(t):
                    return u+r*(t-.34)*.42-r,v+r*(sin(t*1.63)*.11-.311-j*.35)
                f.stroke(*wave(a),*wave(a+.71),d+.029,.105*r,IVORY)
    elif icon%4==1:
        # Camera.
        f.ink(u,v,d,2.18*r,1.32*r,IVORY)
        f.ink(u-r*.45,v+r*.68,d,.88*r,.484*r,IVORY)
        f.disc(u,v,d+.024,.568*r,paint,16)
        f.disc(u,v,d+.039,.337*r,MINT,16)
        f.disc(u+.72*r,v+r*.359,d+.029,.1*r,ink,8)
    elif icon%4==2:
        # Flight-school monogram.
        for s in (-1,1):
            f.stroke(u,v-r*.86,u+s*r*1.14,v+.83*r,d,.192*r,IVORY)
            f.stroke(u+s*r*.33,v-.32*r,u+s*r*1.08,v-.16*r,d,.169*r,IVORY)
        f.disc(u,v+r*.497,d,.242*r,LAMP,12)
    else:
        # Lunar transit line.
        f.disc(u,v,d,r,IVORY,21)
        f.disc(u+.21*r,v+.26*r,d+.019,.78*r,paint,19)
        f.stroke(u-.13*r,v+.125*r,u+1.26*r,v+.635*r,d+.021,.141*r,LAMP)
        f.disc(u+.827*r,v+.463*r,d+.033,.228*r,LAMP,12)


def lantern(f,u,y,high,shade):
    x,_,z=f.at(u,0,0)
    cylinder(x,y,z,.115,high,INK,8,.068)
    cylinder(x,y,z,.22,.411,shade,9,.168)
    cylinder(x,y+high-.64,z,.141,.09,GOLD,9)
    f.tube((u,y+high-.84,0),(u,y+high,.97),.059,INK,6)
    f.tile(u,y+high,.66,.177,.141,1.66,INK)
    f.tile(u,y+high-.17,1.14,.33,.23,.7,LAMP)
    f.tile(u,y+high-.033,1.14,.39,.134,.8,shade)


def boulevard(x,z,a,b,y,width,style=0):
    f=Face((x+a)*.5,(z+b)*.5,atan2(z-b,a-x))
    length=hypot(a-x,b-z)
    f.tile(0,y+.038,0,length,.071,width,'5c7288')
    n=ceil(length/11)
    for i in range(n):
        f.tile(((i+.5)/n-.5)*length,y+.081,0,3.7,.013,.085,IVORY)
    for s in [-1,1]:
        u=(width*.5+.93)*s
        f.tile(0,y+.086,u,length,.189,1.84,PAVING)
        f.tile(0,y+.141,s*width*.5,length,.163,.135,IVORY)
        f.tile(0,y+.083,s*(width*.5-.28),length,.015,.061,GOLD)
        f.tile(0,y+.188,u,length,.017,.19,'f5cc6f')
        for k in range(ceil(length/1.68)):
            f.tile(-length*.5+.86+k*1.68,y+.184,u,.04,.009,1.74,'9595a3')
        for k in range(ceil(length/15)):
            center=(k+.5-.5*ceil(length/15))*14.9
            px,_,pz=f.at(center,0,u)
            if min(abs(px),abs(pz))<9.21:
                continue
            through = any(abs(px*dz+pz*dx-v*(dx+dz))<5.3 and 54<px*dx+pz*dz<73
                          for edge,v,_ in promenade.ROUTES['sunny']
                          for dx,dz in [promenade.DIRECTION[edge]])
            if through:
                continue
            if (k+(1 if s==1 else 0))%2:
                p,_,qz=f.at(center,0,u+s*.21)
                lantern(Face(p,qz,f.a+(pi if s>0 else 0)),0,y+.18,4.38,BLUE if style else CYAN)
            else:
                p,_,qz=f.at(center,0,u)
                f.tile(center,y+.274,u,3.64,.24,1.32,IVORY)
                f.tile(center,y+.4,u,3.45,.039,1.16,'539876')
                TREES.append((p,y+.4,qz,.81+.18*sin(k),k%3==1))
        if length>26:
            for i in range(8):
                f.tile(s*(length*.5-3.74),y+.085,width*(i-3.5)*.105,2.72,.022,width*.053,IVORY)


def mansion(zone,x,y,z,w,d,h,seed,facing=0):
    """A larger block with a shaded gallery and stairs, set among lower dwellings."""
    rng=Random(seed)
    ivory=rng.choice(['f9ecdb','ffeed7','e3e7f4','b9dbed'])
    sign=rng.choice([CYAN,LILAC,PEACH,'4583be','f3ab55'])
    glass=rng.choice(['39659e','4a91b2','6dc4da','4785b2'])
    box(x,y+h*.5,z,w,h,d,ivory)
    box(x,y+.28,z,w+.21,.56,d+.22,DEEP)
    box(x,y+h-.31,z,w+.34,.63,d+.34,sign)
    box(x,y+h+.164,z,w+.42,.36,d+.42,IVORY)
    box(x,y+h+.435,z,w-.75,.22,d-.78,'779aae')
    box(x-w*.216,y+h+1.18,z,.43*w,1.49,d*.363,ivory)
    box(x-w*.216,y+h+1.95,z,.442*w,.174,d*.407,sign)
    for i in range(3):
        box(x+w*.241,y+h+.935,z+(i-1)*1.49,2.19,.87,1.24,DEEP)
        box(x+w*.241,y+h+1.43,z+(i-1)*1.49,2.34,.154,1.28,ivory)
    for i in range(4):
        f=Face.on(x,z,w,d,i)
        span=w if i%2==0 else d
        if i==facing or (i+facing)%2==1:
            balconies.store(f,y,span,glass,sign,rng.choice(balconies.SIGN),i==facing)
        else:
            f.ink(0,y+1.99,.024,span-1,2.75,glass)
        floors=max(1,round((h-3.67)/3.17))
        step=(h-3.82)/floors
        for k in range(floors):
            v=y+3.61+step*(k+.5)
            f.lip(0,v,.05,span-.85,step*.718,.22,INK)
            f.ink(0,v,.172,span-1.06,step*.646,glass)
            for j in range(1,ceil(span/2.66)):
                u=span*(j/ceil(span/2.66)-.5)
                f.lip(u,v,.191,.13,step*.722,.16,ivory)
            if i==facing or k%2==0:
                f.lip(0,v-step*.39,.227,span-.17,.19,.72,ivory)
                f.ink(0,v-step*.39,.603,span-.21,.056,sign)
        if i==facing:
            poster(f,span*.27,y+h-1.41,.784,2.94,2.77,INK,sign,seed%4)
            for s in (-1,1):
                column(f,s*(span*.5-.225),y,h,DEEP)
            f.tile(-.32*span,y+h+1.91,0,4.36,2.21,.35,INK)
            f.type(-.32*span,y+h+1.92,.225,'K-0'+str(seed%9+1),1.37,MINT)
    HOMES.append((x,y,z,w+.75,h+2.26,d+.81))


def kiosk(x,y,z,dir,rng):
    f=Face(x,z,dir)
    tone=rng.choice([CYAN,LILAC,PEACH,'de505d'])
    f.tile(0,y+.24,0,8.21,.48,5.66,'d8cbb3')
    f.tile(0,y+1.99,0,7.27,3.45,5.12,tone)
    f.tile(0,y+2.412,0,7.32,2.26,5.17,'42b1b8')
    f.tile(0,y+3.92,0,8.97,.48,6.16,IVORY)
    f.tile(0,y+4.19,0,8.876,.112,6.04,tone)
    for i in [-1,1]:
        f.tile(i*3.99,y+2.19,2.76,.21,3.87,.21,INK)
        f.tile(i*3.99,y+2.19,-2.76,.21,3.87,.21,INK)
        f.lip(i*2.113,y+2.15,2.76,.23,3.14,.24,IVORY)
    f.lip(0,y+1.243,2.84,7.32,.19,.61,TILE)
    f.lip(0,y+3.53,2.78,7.43,.815,.48,INK)
    f.type(0,y+3.57,3.057,rng.choice(['GELATO','BUBBLE','FLORA','ICE TEA']),.783,IVORY)
    for j in range(14):
        c=IVORY if j%2 else tone
        f.slope((j-6.5)*.557,y+3.177,2.91,.556,.34,1.07,c)
        f.ink((j-6.5)*.557,y+2.739,3.977,.556,.24,c)
    for j in range(3):
        a,_,b=f.at((j-1)*1.88,y,3.84)
        cylinder(a,y,b,.068,.69,DEEP,7)
        cylinder(a,y+.67,b,.32,.12,IVORY,14)
    # Give the roof and the back of each booth the same scale as its
    # counter. Slatted condensers, roof kerbs and a side hatch read from
    # above, while the small goods stay in the shade of the awning.
    for side in (-1,1):
        f.tile(side*4.287,y+4.32,0,.108,.17,5.921,IVORY)
        f.tile(0,y+4.32,side*2.938,8.68,.17,.126,IVORY)
        f.tile(side*3.691,y+2.11,0,.131,2.89,.169,DEEP)
        for k in [-1,0,1]:
            f.tile(side*3.72,y+1.316,k*1.57,.394,.143,1.279,IVORY)
    for i in range(2):
        u=1.142+i*1.51
        f.tile(u,y+4.603,-1.109,1.393,.68,1.04,DEEP)
        f.tile(u,y+4.936,-1.109,1.427,.104,1.109,IVORY)
        for j in range(5):
            f.tile(u,y+4.43+j*.079,-.565,1.239,.032,.049,'a0b7c0')
    f.tile(-1.829,y+4.431,.029,3.873,.357,3.084,DEEP)
    for i in range(5):
        f.tile(-3.342+i*.751,y+4.636,.029,.706,.081,2.95,'337399')
    for i in range(3):
        f.tile(-1.84,y+4.688,i-.981,3.686,.032,.044,'bddee6')
    for i in range(5):
        f.tile((i-2)*1.322,y+2.119,-2.616,.088,2.296,.146,INK)
    f.tile(0,y+2.11,-2.698,2.01,3.12,.117,IVORY)
    f.tile(0,y+2.07,-2.761,1.855,2.879,.086,DEEP)
    f.tile(0,y+2.338,-2.819,1.51,1.718,.09,'39659e')
    f.tile(.65,y+1.77,-2.93,.061,.435,.15,GOLD)
    for i in range(6):
        u=-2.798+i*.434
        g.cylinder(*f.at(u,y+1.34,2.811),.125,.327,'ffb745' if i%2 else CYAN,10,.145)
        g.cylinder(*f.at(u,y+1.66,2.811),.151,.044,IVORY,12)
        f.tube((u,y+1.69,2.811),(u-.084,y+1.878,2.8),.014,PEACH,5)
    DENSE.append([x,y,z,8,4.29,5.87,dir])


def plaza(x,y,z,diam,seed):
    rng=Random(seed)
    for r,h,c in [(1,.124,'e7d4bd'),(.914,.137,'f8f5d9'),(.77,.153,'dda984'),(.71,.162,'f8ebd1'),
                  (.44,.29,IVORY),(.379,.41,CYAN),(.347,.57,'7bdee6')]:
        cylinder(x,y,z,r*diam*.5,h,c,32)
    cylinder(x,y+.42,z,diam*.069,1.17,IVORY,16,.49)
    g.ball(x,y+2.61,z,.91,.91,.91,MINT)
    for k in range(4):
        a=k*pi*.5
        f=Face(x,z,a)
        for v in range(9):
            def p(t):
                t=t/9
                return (0,y+2.38+sin(t*pi)*1.06-1.8*t*t,diam*t*.133)
            f.tube(p(v),p(v+1),.074,'9af7fe',5)
    for i in range(12):
        t=i*tau/12
        f=Face(x+sin(t)*diam*.417,z+cos(t)*diam*.417,t)
        if i%3==2:
            TREES.append((f.x,y+.14,f.z,.89,seed%3==0))
            cylinder(f.x,y+.12,f.z,1.13,.39,IVORY,12)
        elif i%3==1:
            for k in [-1,0,1]:
                f.tile(0,y+.63,.14*k,2.47,.074,.114,CEDAR)
            for k in [-1,1]:
                f.tile(.95*k,y+.39,0,.13,.47,.39,INK)
            f.tile(0,y+.98,.274,2.52,.39,.079,CEDAR)
    HOMES.append((x,y,z,diam*.36,3.54,diam*.36))


def sunport(rng):
    y=-1.04
    # Beneath the two decks, a lower pedestrian lane leads out to the river.
    for x,z,a,b,width in SUNPORT_ROADS:
        boulevard(x,z,a,b,y,width)
    for x in [-19,17]:
        for i,z in enumerate([-146,-125,-103]):
            mansion('sunny',x,y,z,10.74,13.35,(13 if x<0 else 15)+rng.randrange(10),i+(25 if x<0 else 11),3 if x<0 else 1)
    for x,z,h,i in [(-48,-142,17,1),(-48,-119,22,1),(43,-129,19,3),(-103,-20,15,2),
                   (-85,-20,12,2),(-98,23,11,0),(-79,23,15,0),(95,17,12,0),
                   (92,-25,17,2),(111,48,14,2),(131,46,11,2),(-116,47,9,2)]:
        mansion('sunny',x,y,z,11.25,10.29,h,rng.randrange(1000),i)
    for x,z,a in [(-101,47,pi),(-82,48,pi),(79,-54,0),(103,-54,0),(86,47,pi),
                  (-35,63,0),(-20,63,0),(20,64,0),(34,64,0),(-18,-68,pi),(20,-72,pi)]:
        kiosk(x,y,z,a,rng)
    for x,z,r in [(23,96,19),(113,-25,13),(-122,-25,12)]:
        plaza(x,y,z,r,rng.randrange(544))
    for x,z in [(-34,-103),(34,-147),(36,-117),(-99,59),(-82,61),(-98,-51),(74,-39),
                (92,-55),(122,51),(66,54),(-28,85),(-17,85),(34,85),(14,-142),(55,72)]:
        TREES.append((x,y,z,rng.uniform(.98,1.35),rng.random()<.37))
    close_page('Sunny backstreets')


def shipyards(rng):
    # Third-hand containers, rail-mounted hoists and a marine dry dock at
    # the foot of the foundry, far enough back from the fairway for a launch.
    y=-5.96
    for x,z in [(-325,186),(-395,195)]:
        entry=len(g.verts)
        start=len(g.airspace)
        ironworks.crane(x,z)
        for i in range(entry,len(g.verts)):
            a,b,c=g.verts[i]
            g.verts[i]=(a,b,c+y)
        for a,b,c,w,h,d in g.airspace[start:]:
            HOMES.append((a,b+y,c,w,h,d))
        for u in (-1,1):
            box(x+5*u,y+.07,z-7,.37,.14,25,DEEP)
            box(x+6*u,y+.035,z-7,.1,.07,25,GOLD)
    for x,z,count in [(-320,159,4),(-333,161,2),(-444,142,4),(-411,165,5),(-428,127,2),(-367,159,2)]:
        for i in range(count):
            n=rng.randint(1,3)
            pos=x+4.04*(i-(count-1)*.5)
            for j in range(n):
                tint=rng.choice(['ad4951','37a08c','e95b37','536080','31779c','ee8e43'])
                ironworks.crate(pos,y+1.276+j*2.58,z,tint,i*17+j)
            HOMES.append((pos,y,z,3.7,2.58*n,7.21))
    for x,z in [(-436,169),(-421,171),(-405,184),(-367,151)]:
        r=rng.uniform(4.9,6.28)
        h=rng.uniform(9.47,15.1)
        cylinder(x,y,z,r,h,'babfcb',24)
        for k in range(6):
            cylinder(x,y+h*(k/6),z,r+.11,.132,RAIL,24)
        cylinder(x,y+h*.74,z,r+.134,.73,'b05642',24)
        cylinder(x,y+h,z,r+.12,1.34,'b0ceda',24,.48)
        cylinder(x,y+h+1.31,z,.69,.64,DARK,16)
        cylinder(x,y+h+1.89,z,.59,.22,ROSE,16)
        for i in [-1,1]:
            box(x+i*.32,y+h*.5,z+r+.14,.079,h+.06,.072,DARK)
        for i in range(ceil(h/.43)):
            box(x,y+.21+i*.43,z+r+.137,.78,.084,.13,DEEP)
        HOMES.append((x,y,z,2*r,h+2.12,2*r))
    close_page('Third dock')


def build(towns,links,sites,plots):
    g.begin()
    PAINTS.clear()
    HOMES.clear()
    TREES.clear()
    DENSE.clear()
    SPINDLES.clear()
    GREENBELT.clear()
    rng=Random(34553)
    sunport(rng)
    shipyards(rng)
    metropolis.campus(HOMES,TREES)
    metropolis.capes(HOMES,SPINDLES)
    metropolis.retrofit(q.OFFICES,rng)
    metropolis.hinterland(towns,links+list(sites.values()),plots,HOMES,GREENBELT)
    watergardens.build(towns,links+list(sites.values()),TREES,DENSE)
    q.TREES.clear()
    for x,y,z,size,pink in TREES:
        q.TREES.append([x,y,z,size,'trinity' if pink else 'sunny'])
    q.trees()
    g.finish('uptown')
    return dict(parcels=[[round(v,3) for v in p] for p in HOMES],arcades=DENSE,spindles=SPINDLES,greenbelt=GREENBELT,
                groves=[[round(x,2),round(y,2),round(z,2),round(size,2)] for x,y,z,size,_ in TREES])
