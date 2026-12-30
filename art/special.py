"""The PLAY! basement, Emerald Star deck, rainbow viaduct and Eridu arena."""
from math import sin,cos,tau,pi
import random as rng
import geometry as g
from geometry import ball, beam, box, cylinder, text, block, ring, stripe
from streets import DARK, WHITE, NEON, YELLOW, planter


def clubhouse():
    # Open ceiling lets the hub camera orbit without hitting the scenery.
    box(0,-.18,0,20,.36,16,'b2bfde')
    for col in range(-9,10):
        for row in range(-7,8):
            c=['c5d5ef','ecf3f9'][(row+col)%2]
            box(col,.005,row,.99,.019,.99,c)
    box(0,2.7,-8,20,5.4,.4,'283c6b')
    box(0,2.6,-7.72,19.77,3.8,.26,'4863a2')
    box(0,4.76,-7.47,20,.15,.25,'+ffa0bc')
    box(0,.94,-7.51,20,.19,.28,'+65efff')
    for sign in [-1,1]:
        box(9.9*sign,2.3,0,.4,4.67,16,'344775')
        box(9.62*sign,.99,0,.26,.16,16,'+82ffed')
        for j in [-5,-1,3,7]:
            box(9.64*sign,2.56,j,.13,4.05,.31,'607eac')
            box(9.5*sign,2.56,j,.1,3.55,.09,'+fff4bd')
        for j in range(10):
            box(sign*(2.9+j*.63),4.24,-7.49,.33,.13,.15,'+ffc742' if j%2 else '+ff5881')
        for k in range(4):
            box(9.14*sign,2.43,k*3.4-5.3,.96,2.38,2.73,'1b2549')
            box(8.61*sign,2.51,k*3.4-5.3,.17,2,2.48,'344376')
    box(0,3.7,-7.35,5.5,1.81,.42,'121f41')
    text(0,3.8,-7.08,'P L A Y !',1.33,'+ffdf68')
    for sign in [-1,1]:
        for i in [-1,0,1]:
            box(sign*(7+i*.26),3.12,-7.22,.21,.61+.43*(1-abs(i)),.4,'+ff789c')
    box(0,.04,0,7.88,.059,5.13,'243b66')
    box(0,.075,0,7.6,.02,4.88,'3e61b7')
    ring(0,.1,0,1.88,.042,'7ac8ff')
    ring(0,.1,0,2.08,.031,'7ac8ff')
    for i in range(-3,4):
        box(i*2.5,.1,7.62,2.32,.19,.55,'37dbd6')
    for i in range(6):
        x=[-6.2,-6.2,-3.6,3.6,6.2,6.2][i]
        z=[-2.2,2.2,5.1,5.1,2.2,-2.2][i]
        box(x,.11,z,2.53,.21,2.53,'293a60')
        box(x,.23,z,2.44,.06,2.44,'bceafa')
        box(x,.12,z+1.285,1.11,.1,.036,'+ff697e')
        block(x,.55,z,2.54,1.11,2.54)
    for x,z,w,d in [(-6,-6.2,4.3,2.1),(0,-6.1,4,1.8),(6,-6.2,4.2,2.1),
                    (-8.4,4.2,1.7,3.1),(8.4,4.2,1.7,3.1)]:
        block(x,.98,z,w,1.95,d)


def liner():
    # The upper deck is a playable street-sized set, with the foredeck to the north.
    box(0,-2.11,0,42,4,94,'f8f2ed')
    box(0,-.06,0,42,.12,94,'f1ba84')
    for i in range(-39,40):
        stripe(i*.52,0,.017,94,'cb875b')
    for i in [-1,1]:
        stripe(i*6,0,.36,90,'ffdfaf')
        stripe(i*6.37,0,.15,90,WHITE)
        box(i*20.8,.42,0,.41,.83,94,WHITE)
        for k in range(-15,16):
            cylinder(i*20.7,.32,k*3,.067,1.05,'f2be58')
        box(i*20.72,1.32,0,.19,.14,94,'c17c58')
        box(0,.54,i*46.55,42,1.08,.55,WHITE)
        for k in [-32,32]:
            planter(i*16,k,'palm',.92)
        for end in [-1,1]:
            x,z=i*13, end*18
            box(x,2,z,12,4,17,'fff3d3',True)
            box(x,2.4,z,12.25,2.08,17.2,'42b1b8')
            box(x,3.9,z,13,.4,17.92,'f6fcf6')
            box(x,4.83,z,11,1.74,16,WHITE)
            for col in range(-3,4):
                box(x-i*6.12,2.6,z+col*2,.24,2.46,.21,'f6f7f4')
            cylinder(x,5.66,z,2.46,4.68,'ed5856',16)
            cylinder(x,9.36,z,2.53,.93,DARK,16)
        for j in range(-4,5):
            beam((i*16,3,j*9),(i*16,6.5,j*9),.064,'fdd67d')
    # One fascia with opposite faces. From the stern a second sign at the
    # same height used to project straight through the foreground lettering.
    box(0,5.16,-10.5,17,1.52,.82,'162846')
    for side in [-1,1]:
        face = -10.5+side*.43
        box(0,4.49,face,13.64,.055,.035,'+f7b646')
        box(0,5.83,face,13.64,.055,.035,NEON)
        text(0,5.14,face+side*.04,'EMERALD  STAR',1.28,NEON,0 if side==1 else pi)
        for s in [-1,1]:
            box(s*5.95,5.15,face,.46,.46,.048,'+ffd670',a=pi/4)
            box(s*5.29,5.15,face,.65,.055,.048,'+ffd670')
    for j in range(6):
        ring(0,.034,0,2+j*.45,.023,WHITE)
    for i in range(18):
        t=i*tau/18
        ball(132*cos(t),-4,132*sin(t),rng.uniform(14,32),rng.uniform(9,24),17,'88b4cc')


def bridge():
    length=405
    center=-length*.5+22
    box(0,-.52,center,26,1,length,'455171')
    for i in range(-124,7):
        for sign in [-1,1]:
            stripe(sign*4.44,3*i,.16,1.7,WHITE)
    palette=['ff5a96','ffc059','fffeb7','5affbd','3beaff','c486ff']
    for sign in [-1,1]:
        stripe(sign*10.4,center,.18,length,WHITE)
        stripe(sign*.15,center,.11,length,YELLOW)
        box(sign*12.44,.74,center,.7,1.47,length,'273755')
        box(sign*12.28,1.32,center,.99,.08,length,NEON)
        for i in range(-37,2):
            box(sign*12,2.17,i*10,.17,4.36,.17,'668da6')
            box(sign*11.54,4.36,i*10,1.1,.2,.3,'+fcffe6')
        for i in range(-4,1):
            z=i*78-18
            x=sign*11.9
            box(x,13,z,2.1,26,3.13,'e4f6fd')
            box(x,23,z,2.33,1.4,3.46,DARK)
            for j in range(1,11):
                for k in [-1,1]:
                    beam((x,25-j*.43,z),(x,1.41,z+k*j*3.49),.091,'+'+palette[j%6],6)
    for i in range(-4,1):
        z=i*78-18
        box(0,24,z,24,1.67,3,WHITE)
        for j in range(6):
            box(0,14+j*.8,z,22,.58,.55,'+'+palette[j])
        text(0,10.64,z+.54,'E R I D U   /   '+str(1-i),1.86,'+fff9d6')
    for i in range(23):
        x=rng.choice([-1,1])*rng.uniform(96,148)
        ball(x,-7,rng.uniform(-374,31),23,rng.uniform(17,35),29,'4a6fa0')
    for i in range(34):
        a=tau*i/34
        h=rng.uniform(17,66)
        box(54*cos(a),h*.5-6,-451+41*sin(a),14,h,16,DARK)
    for i in range(4):
        cylinder(0,23*i,-437,23-i*4,24,'33466c',8)
        ring(0,23*i+23,-437,23-i*4.0,.62,NEON)
    ball(0,113,-437,9,16,9,'+ff5eae')


def arena():
    cylinder(0,-4,0,61,3.99,DARK,32)
    for i in range(11):
        ring(0,.005,0,4+i*5,.029,'+57f0ee' if i%3==0 else '5268a5',72)
    for i in range(16):
        a=tau*i/16
        sign=1 if i%2 else -1
        color='+ff65cf' if i%2 else '+56f7ff'
        box(33*cos(a),.019,33*sin(a),53,.01,.09,'5f88ac',a=-a)
        x,z=60.5*cos(a),60.5*sin(a)
        box(x,2.91,z,3.15,5.82,5.07,'203050',a=-a)
        box(x,5.97,z,3.42,.24,5.27,color,a=-a)
        beam((x,4,z),(x+sign*5,25,z),.14,color)
        for j in range(6):
            px,pz=x*1.35+rng.uniform(-11,11),z*1.35+rng.uniform(-11,11)
            h=rng.uniform(5,70)
            box(px,h*.5-8,pz,7.17,h,7.17,'21274e')
            box(px,h-8,pz,7.25,.84,7.25,color)
    for i in range(4):
        ring(0,38+i*4,0,75-i*6,.19,'+bb80ff',64)
    for i in [-1,1]:
        for j in [-1,1]:
            x,z=19*i,19*j
            cylinder(x,0,z,2.42,3.3,'474a81',8)
            cylinder(x,2.64,z,2.48,.26,NEON,8)
            block(x,1.67,z,4.65,3.34,4.65)
            box(x,6.24,z,1.88,1.88,1.88,'+ff8be1',a=pi/4)


def build_sets(metadata, only=None):
    rng.seed(7335)
    for name,fn,bounds,spawn in [
        ('club',clubhouse,[-9.35,9.35,-7.36,7.35],[0,3.75]),
        ('liner',liner,[-20,20,-45,45],[0,34]),
        ('bridge',bridge,[-10.75,10.75,-376,20],[0,10]),
        ('arena',arena,[-42,42,-42,42],[0,32]),
    ]:
        if only and name!=only:
            continue
        g.begin()
        fn()
        x0,x1,z0,z1=bounds
        metadata(name,bounds,[],{"start":spawn},[[(x0+x1)/2,-.495,(z0+z1)/2,x1-x0+2,1,z1-z0+2]])
        g.finish(name)
