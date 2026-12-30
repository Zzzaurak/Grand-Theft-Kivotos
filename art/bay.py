"""One physical road atlas, exported as both GLB and sampled Godot collision data."""
import json
import random
from headlands import Headland, STOPS
from quays import bay_life
from sandbank import shore
import seafront
import boroughs
import promenade
import wharves
from math import atan2, cos, sin, pi, hypot

import geometry as g
from geometry import box, beam, cylinder, text, ball

SEA = -7.35
# X, deck altitude, Z, distance from origin to quay
TOWNS = {
    'sunny': (0, 0, 0, 56),
    'millennium': (0, 15, -252, 70),
    'abydos': (0, -6, 252, 70),
    'gehenna': (-252, -5, 0, 70),
    'trinity': (252, 5, 0, 70),
    'eridu': (252, 10, -252, 70)
}
LABELS = {'sunny':'SUNNY', 'abydos':'ABYDOS', 'millennium':'MILLENNIUM',
          'trinity':'TRINITY', 'gehenna':'GEHENNA', 'eridu':'ERIDU'}
# Raised spans on the ring keep shipping channels clear. Bends connect the
# port and high street to the outer waterfront without a trip through Sunny.
LINKS = [
    ('sunny','millennium',0), ('sunny','abydos',1.1),
    ('sunny','gehenna',2.5), ('sunny','trinity',3.5),
    ('millennium','eridu',4.5), ('trinity','eridu',5.4),
    ('gehenna','millennium',7.0), ('gehenna','abydos',10.0),
    ('trinity','abydos',8.0)
]
ASPHALT, METAL, WHITE, YELLOW = '506884','657d99','fffae8','ffbe48'
LAMP = '+ffefa4'
ACCENTS = ['+76eeff','+ff975a','+ff5d63','+ff91cf','+44f8f4','+b498ff','+8fbdff','+ffd77c','+ff91b0']


def profile(start, end, lift):
    x,y,z,r = TOWNS[start]
    a,b,c,s = TOWNS[end]
    bent = x!=a and z!=c
    # Travel always starts at a horizontal tangent. The normal and width
    # exported here are also the exact left/right rims used by physics.
    count = 64 if bent else 32
    result = []
    for i in range(count+1):
        t = i/count
        if bent:
            radius = abs(x-a)-r
            assert radius==abs(z-c)-s
            dx,dz = (1 if a>x else -1),(1 if c>z else -1)
            theta = t*pi/2
            u = x+dx*radius*(1-cos(theta))
            v = z+dz*(r+radius*sin(theta))
            tx,tz = dx*sin(theta),dz*cos(theta)
        else:
            tx,tz = (a-x)/hypot(a-x,c-z),(c-z)/hypot(a-x,c-z)
            u = (x+r*tx)*(1-t)+(a-s*tx)*t
            v = (z+r*tz)*(1-t)+(c-s*tz)*t
        h = y+(b-y)*t*t*(3-2*t)+lift*sin(pi*t)**2
        w = 5.58+1.42*sin(pi*t)**2
        result.append([round(n,5) for n in (u,h,v,tz,-tx,w)])
    return result


def at(row, offset=0, up=0, ahead=0):
    x,y,z,nx,nz,_ = row
    return x+nx*offset-nz*ahead,y+up,z+nz*offset+nx*ahead


def strip(p,q,l1,r1,l2,r2,y,color):
    g.emit([at(p,l1,y),at(q,l2,y),at(q,r2,y),at(p,r1,y)],[(0,1,2,3)],color)


def sign(row, way, title, number):
    angle = atan2(row[4],-row[3]) + (pi if way<0 else 0)
    if way>0:
        for side in (-1,1):
            offset = side*(row[5]+.24)
            beam(at(row,offset,-.4),at(row,offset,6.17),.15,METAL)
        beam(at(row,-row[5]-.4,6),at(row,row[5]+.4,6),.14,METAL)
        box(*at(row,0,5.68),8.7,1.12,.19,'efffe8',a=angle)
        box(*at(row,0,5.68),8.53,.99,.22,'08657d',a=angle)
    box(*at(row,-3.55*way,5.68,-.12*way),1.19,.95,.025,'2d4576',a=angle)
    text(*at(row,0,5.68,-.14*way),title,.77,'+dafcf2',angle)
    text(*at(row,-3.55*way,5.68,-.14*way),f'{number:02}',.58,WHITE,angle)
    for k in (-1,1):
        beam(at(row,3.5*way,5.97,-.14*way),at(row,(3.5+k*.3)*way,5.66,-.14*way),.053,WHITE)
    beam(at(row,3.5*way,5.92,-.14*way),at(row,3.5*way,5.36,-.14*way),.053,WHITE)


def cable(rows, accent):
    for side in (-1,1):
        for i in (9,23):
            row = rows[i]
            edge = side*(row[5]+.45)
            top = at(row,side*4.8,19.5)
            beam(at(row,edge,-1),top,.43,WHITE,8,camera=True)
            beam(at(row,edge+side*.38,-1),at(row,side*5.18,19.5),.065,accent)
            for k in (-7,-5,-3,3,5,7):
                other = rows[i+k]
                beam(at(row,side*4.8,19-abs(k)*.4),at(other,side*(other[5]+.1),.5),.051,'def6ff',5,camera=True)
            if side>0:
                beam(top,at(row,-4.8,19.5),.35,WHITE,camera=True)
                beam(at(row,4.8,19.9),at(row,-4.8,19.9),.103,accent)


def roadway(n, start, end, rows):
    accent = ACCENTS[n]
    for i,(p,q) in enumerate(zip(rows,rows[1:])):
        w,v = p[5],q[5]
        strip(p,q,-w,w,-v,v,0,ASPHALT)
        for side in (-1,1):
            for center,width,c in [(.11,.085,YELLOW),(4.64,.14,WHITE)]:
                offset = side*center
                strip(p,q,offset-width/2,offset+width/2,offset-width/2,offset+width/2,.014,c)
            if i%2==0:
                strip(p,q,side*2.52-.055,side*2.52+.055,side*2.52-.055,side*2.52+.055,.016,WHITE)
            strip(p,q,*sorted((side*4.94,side*w)),*sorted((side*4.94,side*v)),.045,'bacbd4')
            edge = side*(w+.08)
            other = side*(v+.08)
            for up,r,c in [(-.43,.64,METAL),(.13,.19,WHITE),(.94,.086,WHITE),(.68,.055,accent)]:
                beam(at(p,edge,up),at(q,other,up),r,c,6)
            beam(at(p,edge,0),at(p,edge,1.04),.069,METAL,6)
            if i%6==3:
                beam(at(p,edge,0),at(p,edge,5.47),.074,METAL)
                beam(at(p,edge,5.47),at(p,edge-side*1.6,5.88),.076,METAL)
                beam(at(p,edge-side*.67,5.55),at(p,edge-side*1.6,5.79),.1,LAMP)
            if i%5==2:
                x,y,z = at(p,side*3.76)
                cylinder(x,SEA-.65,z,.89,y-SEA+.36,'7b91b0',10,.62)
                # The pier cap, splash line and paired inspection lamps
                # remain readable from a deck passing underneath the bridge.
                gap=y-SEA
                if gap>3.74:
                    cylinder(x,SEA+.082,z,1.146,.731,'325478',14,.985)
                    cylinder(x,SEA+.79,z,.976,.119,accent,14)
                    cylinder(x,y-2.15,z,.712,.821,'385475',12,1.147)
                    cylinder(x,y-1.412,z,1.163,.143,LAMP,12)
                    cylinder(x,y-1.313,z,1.237,.574,'516887',12)
                    beam(at(p,side*4.37,-1.944),at(p,edge,-.76),.229,'acbdd7')
                    beam(at(p,side*4.46,-2.087),at(p,edge,-.941),.047,accent,6)
                if side==1:
                    beam(at(p,-w,-.73),at(p,w,-.73),.67,'657d99',6)
        strip(p,q,w,-w,v,-v,-.51,METAL)
        for side in [-1,1]:
            g.emit([at(p,side*w),at(q,side*v),at(q,side*v,-.51),at(p,side*w,-.51)],
                   [(0,1,2,3) if side<0 else (3,2,1,0)],METAL)
    if n in (0,3,4,5):
        cable(rows,accent)
    # Two faces per gantry. The outbound side gives the route number,
    # the inbound side announces the district before the last bend.
    for row in (rows[3],rows[-4]):
        sign(row,1,LABELS[end],n+1)
        sign(row,-1,LABELS[start],n+1)
    g.batch('Causeway_%02d'%n)


def quay(name, openings, rng):
    x,y,z,r = TOWNS[name]
    # The lower promenade wraps the island and hides the sides of the street
    # slab. Shoreline setbacks vary along the coast, beyond the guardrail.
    sand = name=='abydos'
    base = 'f1cf8c' if sand else '91abbe'
    bottom = SEA-1.3
    box(x,(bottom+y)/2-.29,z,r*2,y-bottom-.3,r*2,base)
    for dx,dz in ((0,1),(1,0),(-1,0),(0,-1)):
        def pos(t,h,out):
            return x+dx*(r+out)+dz*t,y+h,z+dz*(r+out)-dx*t
        angle = atan2(dx,dz)
        gap = 5.58 if (dx,dz) in openings else 0
        mouths = [(dz-dx)*k for k in promenade.portals(name,dx,dz)]
        for s in (-1,1):
            middle = s*(r+gap)*.5
            lower = gap
            for cut in sorted(t*s for t in mouths if t*s>0)+[r+promenade.HALF]:
                upper = cut-promenade.HALF
                center = s*(lower+upper)*.5
                box(*pos(center,.44,.1),upper-lower,.94,.37,'d6e9ed',a=angle)
                box(*pos(center,.83,-.11),upper-lower,.089,.11,'567494',a=angle)
                lower = cut+promenade.HALF
            box(*pos(middle,-.81,.34),r-gap,1.22,1.3,base,a=angle)
            if sand:
                box(*pos(middle,-.49,3.43),r-gap,.43,6.7,'f1cf8c',a=angle)
                box(*pos(middle,-.3,2.25),r-gap,.21,3.74,'d99861',a=angle)
            else:
                box(*pos(middle,-1.46,.34),r-gap,.45,1.16,'657f97',a=angle)
                box(*pos(middle,-1.20,.72),r-gap,.09,1.25,'+85e4ee',a=angle)
            for t in range(10,r,9):
                if not sand:
                    cylinder(*pos(t*s,-(y-SEA)-1,.31),.62,y-SEA+.71,'71839f',8)
                elif all(abs(t*s-m)>promenade.HALF+.5 for m in mouths):
                    cylinder(*pos(t*s,-1.3,3.83),.18,1.8,'99694c',7)
                # Small rocks at the foot of the sea wall leave the roadway clear.
                for _ in range(2):
                    u = t*s+rng.uniform(-1.4,1.4)
                    ball(*pos(u,SEA-y-.4,rng.uniform(6.2,8.55)),rng.uniform(1.44,3.6),
                         rng.uniform(.61,1.7),rng.uniform(1.17,3.12),base if sand else '678790')
    g.batch('Quay_'+name,smooth=True)


def build_bay():
    g.begin()
    rng = random.Random(503)
    links = []
    mouths = {zone:set() for zone in TOWNS}
    for n,(start,end,lift) in enumerate(LINKS):
        rows = profile(start,end,lift)
        links.append({'a':start,'b':end,'samples':rows})
        for key,row in [(start,rows[0]),(end,rows[-1])]:
            x,_,z,r = TOWNS[key]
            mouth = (round((row[0]-x)/r),round((row[2]-z)/r))
            assert mouth not in mouths[key]
            mouths[key].add(mouth)
        roadway(n,start,end,rows)
    sites = {}
    landmarks = []
    for code,(area,axis,*_) in STOPS.items():
        assert axis not in mouths[area]
        mouths[area].add(axis)
        spur = Headland(code,TOWNS,SEA)
        spur.build(at,strip,ASPHALT,YELLOW)
        sites[code] = spur.data
        landmarks.extend(spur.airspace)
    for name in TOWNS:
        assert len(mouths[name])==4, f'Unfinished road at {name}'
        quay(name,mouths[name],rng)
    ramps = []
    for area,center in TOWNS.items():
        for ramp in promenade.survey(area,center):
            promenade.ramp(ramp)
            ramps.append(ramp)
    g.batch("Riverside lanes")
    wharves.lower_town()
    coastal=bay_life(TOWNS,links,sites)
    coastal['ramps']=ramps
    coastal['camera_rails']=g.camera_rails
    g.finish('bay')
    coastal['parcels'].extend(landmarks)
    coastal['banks'].append(['sandbar',-4.55,shore()])
    coastal.update(seafront.build(TOWNS,links,sites,coastal['parcels']))
    wards=boroughs.build(TOWNS,links,sites,coastal['parcels'])
    for field,entries in wards.items():
        coastal.setdefault(field,[]).extend(entries)
    data = {'centers':TOWNS,'sea':SEA,'links':links,'sites':sites,**coastal}
    (g.OUTPUT/'bay.json').write_text(json.dumps(data,ensure_ascii=False,separators=(',',':'))+'\n')
