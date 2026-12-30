"""Hand-set coastal inns, apartments and covered storefronts.

Use shallow recesses, projecting sills and actual hipped tile roofs. The street
and the upper rooms use separate modules so there are balconies and service
stairs facing the water, including on the side away from the campaign.
"""
from math import floor
from random import Random
import geometry as g
from atelier import Face

INK='233b54'
LINEN='fff6df'
SPAR='435471'
GOLD='efbd5a'
TEA='bd794e'
MARINE='29a29f'
GLASS=('4785b2','6dc4da','39659e','357696','42b1b8')
WHITE='eff2ed'
CREAM='ffedc3'
NEON='+ffdd9d'
OPEN='+58ffdd'
FOIL='+f38797'
STONE='63809a'
SIGN=('SODA','TIDE','PORTO','KITE','ATELIER','BAGEL','PIER','SURF','ORANGE','LEMON','TULIP')
SHOP=('e86152','1989a5','4cbb98','c85e77','e58f36','6f68a4')


def hip(x,y,z,w,d,h,roof,tint,detail):
    # Continue each return to the ridge. The metal flashing is picked out
    # by a narrow, slightly warmer facing edge.
    w,d=w+.83,d+.83
    def frame(t,side):
        u=(w*(1-.74*t))*.5
        v=d*(1-t)*.5
        return [(x+u*s,y+h*t,z+side*v) for s in (-1,1)]
    for s in (-1,1):
        a,b=frame(0,s)
        u,v=frame(1,s)
        g.emit([a,b,v,u],[(0,1,2,3) if s>0 else (3,2,1,0)],roof)
        g.emit([(x+s*w*.5,y,z+s*d*.5),(x+s*w*.5,y,z-s*d*.5),(x+s*w*.13,y+h,z)],[(0,1,2)],roof)
        g.beam((x+s*w*.5,y,z+d*.5),(x+s*w*.13,y+h,z),.075,tint,5)
        g.beam((x+s*w*.5,y,z-d*.5),(x+s*w*.13,y+h,z),.075,tint,5)
        if detail:
            for j in range(1,7):
                t=j/7
                g.beam(*frame(t,s),.043,tint,5)
                g.beam(frame(t,1)[0 if s<0 else 1],frame(t,-1)[0 if s<0 else 1],.044,tint,5)
    g.box(x,y+h,z,w*.29,.19,.27,tint)
    g.box(x,y-.163,z,w,.33,d,tint)
    g.box(x,y-.426,z,w-.21,.19,d-.19,LINEN)


def shutter(f,u,v,width,height,tint):
    f.lip(u,v,.103,width,height,.169,tint)
    f.ink(u,v,.199,width*.8,height*.92,SPAR)
    for i in range(-3,4):
        f.ink(u,v+i*height*.123,.215,width*.81,height*.092,tint)


def room(f,u,v,width,height,frame,pane,tint,variant,detail):
    w,h=width*.608,height*.568
    f.lip(u,v,.021,w+.24,h+.23,.145,frame)
    f.ink(u,v,.118,w,h,pane)
    f.ink(u,v,.139,.079,h,LINEN)
    f.ink(u,v+h*.22,.142,w,.078,frame)
    f.lip(u,v-h*.5-.086,.167,w+.42,.18,.34,LINEN)
    if not detail: return
    if variant==1:
        for s in [-1,1]:
            shutter(f,u+s*(w*.5+.24),v,.278,h+.072,tint)
    if variant in (0,2):
        # Return walls keep the box projecting in front of the window.
        lower=v-h*.5
        f.lip(u,lower,.434,w+.45,.19,.83,LINEN)
        f.lip(u,lower+.71,.815,w+.43,.078,.096,tint)
        for s in (-1,1):
            f.lip(u+s*(w*.5+.179),lower+.372,.483,.073,.69,.74,tint)
        for i in range(-3,4):
            f.ink(u+w*i*.14,lower+.36,.876,.041,.61,tint)
        if variant==2:
            f.lip(u,lower+.21,.911,w*.83,.29,.29,TEA)
            for j in [-1,0,1]:
                f.disc(u+j*w*.243,lower+.39,1.056,.26,'428371',8,.74)
                f.disc(u+j*w*.243+.016,lower+.44,1.073,.109,'ffb6c6',8,.84)
    else:
        f.lip(u,v+h*.516,.143,w+.37,.16,.41,LINEN)


def store(f,y,w,pane,tint,name,detail,seaside=False):
    f.lip(0,y+.24,.04,w,.49,.47,STONE)
    f.lip(0,y+1.59,.076,w-.42,2.99,.23,INK)
    n=max(2,round((w-.72)/2.3))
    spacing=(w-.72)/n
    for i in range(n):
        u=(i+.5-n*.5)*spacing
        front=i==(n-1)//2
        f.ink(u,y+1.49,.21,spacing-.14,2.53,pane)
        f.lip(u+spacing*.5,y+1.49,.227,.16,2.98,.25,LINEN)
        f.ink(u,y+2.28,.233,spacing,.083,LINEN)
        if not detail: continue
        if front:
            f.lip(u,y+1.15,.275,.062,2.23,.076,WHITE)
            f.lip(u,y+.08,.52,spacing,.16,1.,CREAM)
            f.ink(u+.14,y+1.17,.297,.052,.32,GOLD)
            f.ink(u-.14,y+1.17,.297,.052,.32,GOLD)
            f.ink(u,y+1.82,.304,.59,.295,INK)
            f.ink(u,y+1.82,.319,.437,.067,OPEN)
        else:
            f.lip(u,y+.46,.32,spacing-.21,.49,.3,tint)
            f.lip(u,y+.74,.39,spacing-.12,.1,.45,LINEN)
            if seaside and i%2:
                for j in range(5):
                    f.lip(u+(j-2)*.228,y+.916,.38,.198,.28,.19,[WHITE,GOLD,TEA,SPAR,MINERAL][j])
    f.lip(0,y+3.145,.19,w+.28,.83,.58,tint)
    f.ink(0,y+3.526,.49,w-.13,.059,NEON)
    if detail:
        f.type(0,y+3.151,.503,name,min(.685,w/10.),LINEN)
        for s in (-1,1):
            f.disc(s*(w*.5-.442),y+3.146,.51,.151,NEON,10)
        stripes=max(7,floor(w/.62))
        for j in range(stripes):
            c=tint if j%2 else LINEN
            a=w/stripes
            f.slope((j+.5-stripes*.5)*a,y+2.806,.426,a,.36,.84,c)
            f.ink((j+.5-stripes*.5)*a,y+2.36,1.263,a,.212,c)
        for k in [-1,1]:
            f.tube((k*(w*.5-.261),y+1.97,.24),(k*(w*.5-.261),y+2.403,1.17),.046,INK)
    else:
        f.slope(0,y+2.766,.35,w,.32,.77,LINEN)
        f.ink(0,y+3.117,.498,w*.41,.08,NEON)


MINERAL='56adcc'


def paint(zone,x,y,z,w,d,h,detail,seed):
    pick=Random(seed)
    coast=zone=='abydos'
    frame=pick.choice(['815048','536084','438b95','a76c5c'])
    body=pick.choice(['fde5c2','ffeed8','fcf4e2','e5e5ef','ffecb1'] if coast else ['eac9c2','f9ecde','ffeeca','dddfe6'])
    roof=pick.choice(['da665a','c76c4c','e08857'] if coast else ['445b82','595179','863e5d','95515e'])
    lip=pick.choice(['a14840','e6a073','e98a52'] if coast else ['364c69','543f61','7d433d'])
    pane=pick.choice(GLASS)
    tint=pick.choice(SHOP)
    shutter_ink=pick.choice([MARINE,'bb605a','366ba6','785069'] if coast else [SPAR,'549190','ae6b61'])
    g.box(x,y+h*.5,z,w,h,d,body)
    roof_height=min(2.56,max(1.84,.16*d))
    hip(x,y+h+.19,z,w,d,roof_height,roof,lip,detail)
    g.box(x,y+3.681,z,w+.41,.297,d+.44,LINEN)
    for i in (-1,1):
        for j in (-1,1):
            g.box(x+(w-.22)*.5*i,y+h*.5,z+(d-.22)*.5*j,.33,h,.33,LINEN)
    levels=max(1,round((h-3.72)/2.96))
    pitch=(h-3.74)/levels
    for i in range(4):
        f=Face.on(x,z,w,d,i)
        length=(w,d)[i%2]
        retail=i==0 or (coast and i==2 and pick.random()>.25) or (i==1 and seed%2)
        if retail:
            store(f,y,length,pane,tint,pick.choice(SIGN),detail,coast)
        else:
            f.lip(0,y+.28,.045,length,.52,.158,STONE)
            if detail:
                f.lip(0,y+1.365,.13,1.558,2.72,.25,LINEN)
                f.ink(0,y+1.297,.274,1.298,2.576,shutter_ink)
                f.ink(0,y+1.654,.287,.973,1.36,pane)
                f.lip(0,y+2.763,.441,2.02,.16,.921,roof)
                f.lip(0,y+.096,.401,1.99,.194,.948,CREAM)
                f.lip(.964,y+1.851,.189,.105,.682,.157,NEON)
            for u in [-.29,.29]:
                room(f,u*length,y+1.79,2.54,2.74,frame,pane,shutter_ink,1,False)
        n=max(2,round(length/3.27))
        for k in range(levels):
            v=y+3.66+(k+.5)*pitch
            for j in range(n):
                variant=(j+seed+k//2+2*i)%4
                room(f,(j+.5-n*.5)*length/n,v,length/n,pitch,frame,pane,shutter_ink,variant,detail)
        if detail:
            f.lip(length*.5-.16,y+h*.5,.127,.091,h,.168,STONE)
            for k in range(1,levels):
                f.lip(length*.5-.16,y+3.96+k*pitch,.166,.177,.115,.161,INK)
    if seed%3!=0:
        g.box(x-w*.303,y+h+.813,z-d*.21,.87,3.031,.88,body)
        g.box(x-w*.303,y+h+2.32,z-d*.21,1.02,.217,1.04,lip)
    if seed%5==1:
        g.cylinder(x+w*.2,y+h+.52,z,.063,5.3,STONE,7)
        for k in (-1,0,1):
            g.box(x+w*.2,y+h+5.17+k*.198,z,1.3+abs(k)*.786,.049,.054,INK)
    return h+max(roof_height+.32,2.52)
