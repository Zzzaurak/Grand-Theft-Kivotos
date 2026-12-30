"""The inter-district waterfront. Physical terraces, closed quay walls, towers and streets.

The player route belongs to bay.py. Scenic parcels are generated from smaller
independent rows hugging the same datum; no billboards or skyline cards. Keep
material count low by storing a linear paint swatch per triangle corner.
"""
from math import sin, cos, pi, tau, hypot, ceil
from random import Random

import bpy
import numpy as np
import geometry as g
from planting import PALM, crownlet
from mathutils import Vector
import balconies
from geometry import box, cylinder, beam
from estuary import SEA, WHEEL, BANKS, OUTER, rounded, rim, pairs, quay, edge_normal
from atelier import satellite, Face

GLASS = {'4785b2','5f99c8','6dc4da','203457','3b4564','54395b','42b1b8','1b627b',
         '4a91b2','82c9de','a5dcee','70b0d0','a1c9e8','87bada','39659e','357696'}
LEAVES = {'428371','408581','559a84','72b675','a8c971','b9dc75','5a988d','eb9fad','ffb6c6'}
DEEP='3b5671'
IVORY='f3f3e6'
BLUE='449ee8'
DARK='273e60'
GOLD='f3b763'
MINT='+74f9fb'
ROSE='+ff7795'
LAMP='+ffdd9d'
TREES=[]
PLOTS=[]
OFFICES=[]
PAINTS={}


def paint(kind):
    if kind not in PAINTS or 'Harbour_'+kind not in bpy.data.materials:
        mat=bpy.data.materials.new('Harbour_'+kind)
        mat.use_nodes=True
        nt=mat.node_tree
        node=nt.nodes.new('ShaderNodeVertexColor')
        node.layer_name='Swatch'
        bsdf=nt.nodes.get('Principled BSDF')
        nt.links.new(node.outputs['Color'],bsdf.inputs['Base Color'])
        if kind=='Lantern':
            nt.links.new(node.outputs['Color'],bsdf.inputs['Emission Color'])
            bsdf.inputs['Emission Strength'].default_value=.58
        PAINTS[kind]=mat
    return PAINTS[kind]


def close_page(name, grade='Stone', smooth=False):
    if not g.verts:
        return
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(g.verts,[],g.polygons)
    mesh.update()
    table={}
    slots={}
    for tint in dict.fromkeys(g.colors):
        if grade=='Prism':
            kind='Prism'
        elif tint.startswith('+'):
            kind='Lantern'
        elif grade=='Enamel' and tint in ('225265','285063','1a4550'):
            kind='CanopyGlass'
        elif tint in GLASS:
            kind='Pane'
        elif tint in LEAVES or tint in PALM:
            kind='Tree'
        elif tint in ('5c7288','687d97'):
            kind='Asphalt'
        else:
            kind=grade
        val=tint.lstrip('+')
        if kind not in slots:
            slots[kind]=len(slots)
            mesh.materials.append(paint(kind))
        table[tint]=(slots[kind],tuple((int(val[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1.,))
    indices=[table[t][0] for t in g.colors]
    mesh.polygons.foreach_set('material_index',indices)
    if smooth:
        mesh.polygons.foreach_set('use_smooth', [len(p)==3 for p in g.polygons])
    colors=mesh.color_attributes.new(name='Swatch',type='FLOAT_COLOR',domain='CORNER')
    count=np.fromiter(map(len,g.polygons),dtype=np.int32,count=len(g.polygons))
    tints=np.array([table[t][1] for t in g.colors],dtype=np.float32)
    colors.data.foreach_set('color',np.repeat(tints,count,axis=0).ravel())
    ob=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(ob)
    g.verts.clear()
    g.polygons.clear()
    g.colors.clear()


def loop(points,y):
    return [(x,y,z) for x,z in points]


def skirt(high,low,tint):
    n=len(low)
    g.emit(high+low,[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],tint)


def platform(pts,y,base,c,side):
    roof=loop(pts,y)
    g.emit(roof,[tuple(reversed(range(len(roof))))],c)
    skirt(roof,loop(pts,base),side)


def patch(points):
    # Test against the unfilleted control polygon with a setback. A regular grid
    # across each block gives a clear secondary street graph in aerial views.
    def inside(x,z,margin=0):
        odd=False
        for (a,b),(u,v) in pairs(points):
            if (b>z)!=(v>z) and x<(u-a)*(z-b)/(v-b)+a:
                odd=not odd
            if margin:
                t=min(1.,max(0.,((x-a)*(u-a)+(z-b)*(v-b))/((u-a)**2+(v-b)**2)))
                if (x-a-(u-a)*t)**2+(z-b-(v-b)*t)**2<margin**2:
                    return False
        return odd
    return inside


def infield(x,z,pad,towns,rows):
    if any(max(abs(x-a),abs(z-b))<radius+pad+1.3 for a,_,b,radius in towns.values()):
        return False
    if any((x-a)**2+(z-b)**2<(pad+w+2.2)**2 for a,b,w in rows):
        return False
    # Monorail's two bends, the observatory camber and the cargo terminal.
    if abs(x)<128+pad and abs(z+252)<53+pad:
        return False
    if -35-pad<x<35+pad and (abs(z)>340-pad):
        return False
    if (x-64)**2+(z+360)**2<(33+pad)**2:
        return False
    if abs(x)>340-pad and (abs(z)<33+pad or abs(z+252)<33+pad):
        return False
    if abs(z+407)<50+pad and abs(x-252)<38+pad:
        return False
    if abs(x-WHEEL[0])<34+pad and abs(z-WHEEL[2])<22+pad:
        return False
    return True


def coast(name,level,rad,pts,rng):
    shell=rounded(pts,rad)
    sand=name=='abydos'
    hard=quay(name)
    ground={'sunny':'bad4d8','abydos':'ffe1ac','observation':'77a696','millennium':'a1c0d3',
            'trinity':'ead3ba','gehenna':'8b93a3','eridu':'788899','foundry':'7d8a96'}.get(name,'7fa496')
    platform(shell,level,SEA-2,ground,'577691' if hard else 'abb8af')
    close_page('Pavement '+name, 'Sand' if sand else ('Quarry' if hard else 'Highland'))
    if not hard:
        bank=[(-.04,0),(.68,1.1),(1.2,3.3),(1.72,5.3),(6,9)] if sand else [(-.03,0),(.5,1.5),(1.6,5),(5,8.6)]
        tints=['fff0bb','fbdaa4','fbd197','d7c18c'] if sand else ['8ebb86','9baca1','607e8c']
        for i,((dy,m),(dh,k)) in enumerate(zip(bank,bank[1:])):
            skirt(loop(rim(shell,m),level-dy),loop(rim(shell,k),level-dh),tints[i])
    else:
        for width,h,d,c in [(.19,0,-.53,'c0ccd4'),(.36,-.53,-.76,'738eaa'),
                            (.38,-.76,-.94,'435b80'),(.39,-.94,SEA-level-1,'8091a5')]:
            edge=rim(shell,width)
            skirt(loop(edge,level+h),loop(edge,level+d),c)
        # Wet dark plinth, guide line, sea-facing white edging.
        skirt(loop(rim(shell,.43),SEA+.34),loop(rim(shell,.43),SEA-.44),'47708a')
        skirt(loop(rim(shell,.40),level-.32),loop(rim(shell,.40),level-.45),LAMP)
        for offset,wd,color in [(.45,1.05,'f4f0de'),(-.65,.8,'99aaba'),(-2.4,.38,'e3b15f')]:
            skirt(loop(rim(shell,offset-wd),level+.022),loop(rim(shell,offset),level+.022),color)
        close_page('Sea defences '+name,'Riprap')
        # Round the corners with a continuous steel pipe & post railing.
        distance=0
        for p,q in pairs(shell):
            a,b=p
            u,v=q
            gap=hypot(u-a,v-b)
            count=max(1,ceil(gap/3.5))
            # Give the exit ramps their full verges, also at tidal level.
            if name=='gehenna' and abs(a+182)<.6 and abs(u+182)<.6 and min(b,v)<7 and max(b,v)>-7:
                for lower,upper in [(min(b,v),-6.11),(6.11,max(b,v))]:
                    if upper>lower:
                        for height,radius,tint in [(1.04,.057,'405775'),(.55,.03,'738ba4')]:
                            beam((a,level+height,lower),(a,level+height,upper),radius,tint,6)
                        for j in range(ceil((upper-lower)/3.5)):
                            box(a,level+.52,lower+j*3.5,.094,1.04,.094,DEEP)
                continue
            if name=='sunny' and (b>80 or v>80) and min(a,u)<7 and max(a,u)>-7:
                continue
            nx,nz=edge_normal(p,q)
            for height,radius,tint in [(1.04,.057,'405775'),(.55,.03,'738ba4')]:
                beam((a,level+height,b),(u,level+height,v),radius,tint,6)
            for j in range(count):
                t=j/count
                x,z=a+(u-a)*t,b+(v-b)*t
                if distance<=0:
                    box(x,level+.52,z,.094,1.04,.094,DEEP)
                    distance=2.1
                distance-=gap/count
                if j%4==1 and level<SEA+3.5:
                    box(x+nx*.29,(level+SEA)/2-.5,z+nz*.29,.84,level-SEA+.25,.84,'637b97')
                    cylinder(x-nx*.8,level,z-nz*.8,.125,.73,'344865',7)
                    cylinder(x-nx*.8,level+.68,z-nz*.8,.139,.22,LAMP,7)
    close_page('Bank '+name)


def boardwalk(x,y,z,w,d,rng,cold=False):
    box(x,y+.08,z,w,.16,d,'b99176' if not cold else 'a3b5c4')
    for i in range(int(d/.62)):
        box(x,y+.17,z-d*.5+.23+i*.62,w,.023,.04,'826451')
    for side in (-1,1):
        for i in range(ceil(d/6)+1):
            px=x+side*(w*.5-.17)
            pz=z+(i/ceil(d/6)-.5)*d
            cylinder(px,SEA-.9,pz,.18,y-SEA+1.67,DARK,10)
            cylinder(px,y+.69,pz,.2,.13,LAMP,10)
            if i:
                beam((px,y+.59,pz),(px,y+.59,pz-d/ceil(d/6)),.045,DEEP,6)


def landscape(rng):
    # Distant sea cliffs and ridges are real continuous geometry. Offset two
    # mountain chains to make silhouettes overlap even when the camera rises.
    for j in range(2):
        count,radial=(308,48) if j==0 else (240,39)
        vertices=[]
        faces=[]
        cols=[]
        for i in range(count+1):
            f=i/count
            a=-2.56+5.11*f
            c,s=cos(a),sin(a)
            shoreline=max(672/max(abs(c),abs(s)),691)+j*382
            phase=sin(a*9+.9)+.39*sin(a*21-1)+.22*sin(29*a+1.15)
            shoulder=shoreline+phase*17+73*j+9
            for v in range(radial+1):
                t=v/radial
                bend=.023*sin(a*13+t*9)
                r=shoulder+682*t
                x,z=r*sin(a+bend),-r*cos(a+bend)
                wave=(sin(x*.028+1.2*sin(z*.014))+.78*cos(z*.034-x*.013)+.6*sin(x*.047+z*.06)
                      +.23*sin(z*.15-x*.08))
                spine=sin(pi*t)**.86*(.78+.23*sin(8*a-2*t)+.36*sin(14*a+9*t)+.049*wave)
                apron=min(1.0,t*8)*min(1.,(1-t)*6)*max(.15,min(1.,f*20,(1-f)*20))
                h=(33+spine*(139+128*j)+5.4*wave)*apron
                vertices.append((x,SEA-5+h,z))
        for i in range(count):
            for v in range(radial):
                ix=i*(radial+1)+v
                # Along the arc then out towards the horizon.
                k=ix+radial+1
                for face in [(ix,k,k+1),(ix,k+1,ix+1)]:
                    faces.append(face)
                    elevation=sum(vertices[u][1] for u in face)/3
                    if j: color='7995bc' if elevation<185 else '96b6d1'
                    elif elevation<14: color='76949b'
                    elif elevation<74: color='5f9892'
                    elif elevation<139: color='62909b'
                    elif elevation<201: color='6f8aa3'
                    else: color='9ab5bd'
                    cols.append(color)
        g.emit(vertices,faces,'6d95ac')
        g.colors[-len(cols):]=cols
        close_page('Inland ranges '+str(j),'Highland',smooth=True)

def terraces(zone,rng,x,y,z,w,d,h):
    """Skylines with stepped cornices, shadow line at each loggia and inhabited crowns."""
    n=rng.randint(2,4)
    face=rng.choice(['4785b2','5f99c8','4a91b2','39659e','357696','6dc4da'])
    pale=rng.choice(['fff5d9','d2e3ed','a4bcdf','e9f6fc']) if zone!='eridu' else rng.choice(['809aae','6388b0','405275'])
    tint=rng.choice(['+54f6ff','+ff729b','+94ecc9','+f3b763'])
    box(x,y+2,z,w,4,d,DEEP)
    for angle in range(4):
        side=Face.on(x,z,w,d,angle)
        span=(w,d)[angle%2]
        side.ink(0,y+2.1,.015,span*.75,2.95,face)
        side.tile(0,y+3.74,.49,span,.19,1.25,pale)
        side.ink(0,y+3.8,1.122,span*.9,.081,tint)
        for k in (-2,-1,0,1,2):
            side.tile(k*span*.19,y+1.94,.06,.26,3.83,.36,pale)
    if h<16:
        h=16
    style=rng.randrange(4)
    for i in range(n):
        level=y+4+(h-4)*i/n
        stage=(h-4)/n
        box(x,level+stage*.5,z,w-.36,stage,d-.36,face)
        box(x,level+stage-.24,z,w,.55,d,pale)
        for sx in (-1,1):
            for sz in (-1,1):
                box(x+sx*(w-.64)*.5,level+stage*.5,z+sz*(d-.64)*.5,.74,stage,.74,pale)
        for j in range(4):
            span=(w,d)[j%2]
            pier=Face.on(x,z,w,d,j)
            if style in (0,3):
                for k in (-2,-1,0,1,2):
                    pier.tile(k*span*.125,level+stage*.5,-.068,.22,stage-.2,.35,DEEP if style else pale)
            if style==1:
                for t in range(3,int(stage),3):
                    pier.tile(0,level+t,.01,span,.19,.48,pale)
            if style==2:
                pier.tile(.21*span,level+stage*.5,.18,span*.18,stage+.02,.86,pale)
                pier.ink(.21*span,level+stage*.5,.62,span*.035,stage,tint)
            if i==n-1 or style==3:
                pier.ink(0,level+stage-.67,-.144,span-1.3,.13,tint)
        w*=.925 if style!=3 else .98
        d*=.91 if style!=3 else .96
    box(x,y+h+.43,z,w*.8,.9,d*.76,DEEP)
    for i in (-1,0,1):
        box(x+w*.2*i,y+h+1.55,z,.15*w,1.95,d*.41,pale)
    if rng.random()<.68:
        cylinder(x,y+h,z,.115,5.7,IVORY,6)
        cylinder(x,y+h+5.7,z,.14,.48,ROSE,6)


def villas(zone,rng,x,y,z,w,d):
    h=rng.choice([6.48,9.48,12.36])
    # Stable variation for all four sides of a lot and the pitched roof.
    seed=100*rng.randrange(4)+10*rng.randrange(3 if zone=='abydos' else 4)+rng.randrange(3)
    detailed=zone=='abydos' or (-369<x<389 and z>-158)
    return balconies.paint(zone,x,y,z,w,d,h,detailed,seed)


def block_life(zone,rng,x,y,z,w,d,h,terraced=False):
    face=Face.on(x,z,w,d,0)
    if zone in ('sunny','abydos','trinity'):
        color=rng.choice(['eb627c','248fa3','4579c4','ba6854'])
        if not terraced:
            for k in range(10):
                face.tile((k-4.5)*w/11.,y+2.64,.54,w/11.,.33,1.17,IVORY if k%2 else color)
        face.tile(-.38*w,y+3.91,1.056,.54,1.74,.58,'38495d')
        face.ink(-.38*w,y+3.91,1.36,.38,1.36,LAMP)
    else:
        face.tile(-.31*w,y+h*.57,.05,1.76,h*.58,.69,DEEP)
        face.ink(-.31*w,y+h*.57,.42,1.11,h*.55,rng.choice([MINT,LAMP,ROSE]))
    for sign in (-1,1):
        xx,zz=x+sign*(w*.5+.17),z+d*.5+1.37
        cylinder(xx,y,zz,.085,3.87,'435a74',6)
        box(xx,y+3.84,zz+.29,.31,.23,.95,IVORY)
        box(xx,y+3.7,zz+.37,.29,.096,.68,LAMP)


def frontage(name,x,y,z,w,d,seed,accent):
    """Tiny lots fit between the eight original street mouths and new quays."""
    rng=Random(seed)
    roof=y+rng.uniform(6.6,11.3)
    glass=rng.choice(['4785b2','6dc4da','4a91b2'])
    cream=rng.choice(['fff7df','fdeed9','e3f3fa'])
    box(x,(y+roof)*.5,z,w,roof-y,d,cream)
    box(x,roof,z,w+.4,.25,d+.4,accent)
    box(x,roof+.44,z,w*.48,.79,d*.5,DEEP)
    for side in range(4):
        face=Face.on(x,z,w,d,side)
        span=(w,d)[side%2]
        face.ink(0,(y+roof)*.5,.021,span-.86,roof-y-1.17,glass)
        face.tile(0,y+3.2,.28,span+.22,.78,.75,accent)
        face.ink(0,y+3.14,.678,span*.7,.12,LAMP)
        for k in range(-1,2):
            face.tile(k*(span-1.2)/3,(y+roof)*.5,.03,.13,roof-y-.99,.14,IVORY)
        face.tile(0,y+2.67,.65,span,.25,1.44,IVORY)
        for i in (-1,1):
            face.tile(i*(span-.84)/2,y+1.38,.92,.14,2.73,.14,DEEP)
        face.tile(0,roof-.39,.212,span,.15,.7,cream)
    PLOTS.append([x,y,z,w+.8,roof-y+1.1,d+.8])


def plot_grid(name,y,pts,zone,pitch,density,towns,rows,rng):
    inside=patch(pts)
    (lo,hi)=(min(i for i,j in pts),max(i for i,j in pts))
    (top,bot)=(min(j for i,j in pts),max(j for i,j in pts))
    cell=0
    for x in range(max(-670,round(lo))+12,min(hi,655),pitch):
        for z in range(max(-687,round(top))+12,min(bot,556),pitch):
            # Keep public space along the most scenic part of the sea wall.
            if not inside(x,z,pitch*.64) or not infield(x,z,pitch*.57,towns,rows):
                continue
            if not all(inside(x+a*pitch*.49,z+b*pitch*.49,1.1) for a in [-1,1] for b in [-1,1]):
                continue
            if any(abs(x-a)<(pitch+w)*.5+1.2 and abs(z-b)<(pitch+d)*.5+1.2 for a,_,b,w,h,d in PLOTS):
                continue
            if name in ('east','north') and (z<-571 or abs(x)>559 or z>295 or z<-430 and -195<x<364):
                continue
            if name=='observation' and hypot(x+287,z+297)<87:
                continue
            if name=='millennium' and z<-457:
                continue
            cell+=1
            w=rng.uniform(.43,.72)*pitch
            d=rng.uniform(.46,.69)*pitch
            h=rng.uniform(8,23)
            if zone=='millennium':
                h+=rng.uniform(4,31) if z<-235 else 3
            elif zone=='trinity':
                h*=.64 if abs(x)<360 else 1.34
            elif zone=='eridu':
                h*=1.38
            elif zone=='abydos':
                h*=.53
            # Tall clusters bookend the shipping lane, with stepped infill.
            peak=max(max(0,1-hypot(x-a,z-b)/r) for a,b,r in [
                (324,-187,82),(-285,-296,103),(-88,-364,140),
                (365,-49,80),(535,-286,174),(-512,92,148),(-216,-116,64)])
            h+=peak*rng.uniform(32,99)
            road='687d97' if zone=='trinity' else '5c7288'
            box(x,y+.02,z,pitch-.06,.04,pitch-.06,road)
            box(x,y+.107,z,pitch-4.3,.16,pitch-4.3,'ccd3cf')
            if cell%2:
                for i in (-1,1):
                    box(x+i*pitch*.47,y+.046,z,.082,.011,3.2,IVORY)
                    box(x,y+.046,z+i*pitch*.47,3.2,.011,.082,IVORY)
            if rng.random()>density:
                box(x,y+.24,z,pitch-5.3,.18,pitch-5.3,'84b282')
                for j in range(rng.randint(3,6)):
                    TREES.append([x+rng.uniform(-.29,.29)*pitch,y+.31,z+rng.uniform(-.29,.29)*pitch,
                                  rng.uniform(.76,1.44),zone])
                if cell%3==1:
                    cylinder(x,y+.31,z,2.9,.58,IVORY,18)
                    cylinder(x,y+.90,z,2.55,.08,'64d6da',18)
                continue
            level=y+.18
            seed=rng.randrange(100000)
            dormers=False
            if h>31 or rng.random()<.13:
                h=max(h,16)
                terraces(zone,rng,x,level,z,w,d,h)
                h+=1.5
            elif zone in ('trinity','abydos') or name=='observation':
                dormers=True
                h=villas(zone,rng,x,level,z,w,d)
            else:
                satellite(zone,x,level,z,w,d,h,seed)
                OFFICES.append((zone,x,level,z,w,d,h))
            if name not in ('east','north'):
                block_life(zone,rng,x,level,z,w,d,h,dormers)
                if cell%3!=2:
                    TREES.append([x+(.26 if cell%2 else -.29)*pitch,level,z+d*.5+1.5,rng.uniform(.72,1.08),zone])
            PLOTS.append([x,level,z,w+.5,h+1.65,d+.5])
        # Split batches across the large northern and eastern building groups.
        if len(g.verts)>25500:
            close_page('Blocks '+name+' '+str(x))
    close_page('Ward '+name)


def trees():
    rng=Random(103)
    leaf=Random(88)
    for i,(x,y,z,size,zone) in enumerate(TREES):
        branch=zone=='trinity' and i%3==1
        cylinder(x,y,z,.157*size,3.37*size,'765a49',7,.078*size)
        a=rng.random()*tau
        for j in range(5):
            dx,dz=cos(a)*1.03*size,sin(a)*1.03*size
            if j==4:
                dx,dz=0,0
            sy=y+(3.1+.18*j+(.79 if j==4 else 0))*size
            if j<3: beam((x,y+1.4*size,z),(x+dx,sy,z+dz),.091*size,'765a49',6)
            tint=('ffb6c6' if j>2 else 'eb9fad') if branch else (
                '408581','559a84','72b675','72b675','a8c971')[j]
            # Broken offsets give each clump a separate silhouette from
            # above. Keep the trunk and the flight clearance underneath.
            tilt=leaf.uniform(-.15,.21)
            tip=Vector((x+dx,sy+tilt*size,z+dz))
            width=size*leaf.uniform(1.31,1.69)
            crownlet(tip,width,1.37*size,1.43*size,tint,leaf)
            if j<4:
                twig=tip+Vector((.468*dx,-.19*size,.468*dz))
                crownlet(twig,.912*size,.751*size,.936*size,tint,leaf)
            a+=tau*.25
        if i%75==74: close_page('Terrace canopy '+str(i),smooth=True)
    close_page('Terrace canopy',smooth=True)


def sanctum():
    """The spire carried through the cloud layer. Four outriggers and open orbits."""
    x,z=64,-360
    for y,r,h,color in [(3.59,29,1.5,DEEP),(5,28.3,.36,IVORY),(5.34,25,4,IVORY),
                        (9.34,25.36,.83,'4785b2'),(10.15,26,.87,IVORY),
                        (11,21,7,'4a91b2'),(18,21.42,.64,IVORY),(18.63,19,.68,MINT)]:
        cylinder(x,y,z,r,h,color,56)
    for i in range(40):
        a=i*tau/40
        cylinder(x+21*cos(a),10.57,z+21*sin(a),.28,7.93,IVORY,7)
    for y,w,h,top,color in [(18.7,15,32,11,'e4f3f9'),(50.7,11,18,9,'39659e'),
                            (68.7,9,55,7,'4a91b2'),(123.7,8,3,9,IVORY),
                            (126.7,10.4,5.2,9.8,'39659e'),(131.9,9.85,.6,9.84,GOLD),
                            (132.5,9.7,8,6,'5181af'),(140.5,5.6,31,2.1,IVORY),
                            (171.5,2.1,34.5,.37,'bddde5')]:
        cylinder(x,y,z,w,h,color,24,top,pi/24)
    for j in range(24):
        a=j*pi/12
        c,s=cos(a),sin(a)
        for lo,hi in [(51,68),(69,123)]:
            r1,r2=(11,9) if lo==51 else (9,7)
            beam((x+c*r1,lo,z+s*r1),(x+c*r2,hi,z+s*r2),.21,IVORY,6)
        beam((x+c*10.52,127,z+s*10.52),(x+c*9.99,132,z+s*9.99),.10,'a7dde7',6)
    for j in range(12):
        a=(j+.5)*pi/6
        for i in range(6):
            length=4 if i%3==0 else 2
            theta=a+i*pi/36
            k,l=cos(theta),sin(theta)
            beam((x+k*32,112,z+l*32),(x+k*(32+length),112,z+l*(32+length)),.11,IVORY,7,camera=True)
    for lo,r,thick,color in [(45,21,.46,GOLD),(46,21.32,.18,LAMP),
                             (111,32,.42,IVORY),(112,32,.18,MINT),(109,28,.15,GOLD),
                             (135,18,.21,IVORY),(170,11.2,.21,LAMP),(174,8.6,.13,GOLD)]:
        g.ring(x,lo,z,r,thick,color,n=84,camera=True)
    for i in range(4):
        theta=pi*.25+i*pi*.5
        c,s=cos(theta),sin(theta)
        def loc(r,h,w=0):
            return x+c*r-w*s,h,z+s*r+w*c
        for lo,a,high,b,r,col in [(6,26,42,19,2.1,DEEP),(42,19,70,17,2,IVORY),
                                  (70,17,111,24,1.75,IVORY),(111,24,162,6,1.48,IVORY),
                                  (162,6,192,1,.61,GOLD)]:
            beam(loc(a,lo),loc(b,high),r,col,camera=True)
            beam(loc(a+r,lo),loc(b+r,high),r*.21,MINT)
            for side in (-1,1):
                beam(loc(a,lo,r*.97*side),loc(b,high,r*.97*side),r*.13,'39749c')
        for j in range(4):
            beam(loc(8.1,102+j*2.7),loc(31.7-j*1.3,111.73),.23,IVORY,camera=True)
        beam(loc(7,105),loc(24,111),1.1,'98d7f3',camera=True)
        g.camera_rail(loc(24,111),loc(24,114.33),2.52)
        cylinder(*loc(24,111),2.46,3.33,'325188')
        cylinder(*loc(24,113.23),2.52,.45,LAMP)
    for i in range(25):
        r=11.13-min(i/7,2.37) if i<8 else 8.96-(i-7)*.108
        cylinder(x,51+i*2.97,z,r,.15,IVORY,24)
    for k in (174,185,191,195,202,205):
        cylinder(x,k,z,1.53-(k-174)*.022,.62,LAMP,20)
    g.ball(x,206,z,1.73,2.2,1.73,MINT)
    close_page('Sanctum')
    PLOTS.append([x,3.5,z,35,141,35])


def ferris():
    # Cabin origins and rail schedules are exported in the same coordinate system.
    x,y,z,r=WHEEL
    box(x,-5.85,z,57,1.28,19.4,'ecddc0')
    box(x,-5.08,z,52.1,.34,17.6,IVORY)
    for s in (-1,1):
        for k in (-1,1):
            p=(x+s*15,-5,z+k*7.5)
            cylinder(*p,1.54,1.21,BLUE)
            beam(p,(x,y,z+k*3.73),.68,IVORY,12,camera=True)
            beam((p[0],p[1],p[2]+k*.66),(x,y,z+k*4.34),.11,MINT)
        for j in range(9):
            box(x+s*(17+j*.86),-5+j*.13,z+7,.86,.27,3.6,'faecda')
        box(x+s*21.5,-2.3,z,8,5.16,6,'53b4c1')
        box(x+s*21.5,-2.35,z,8.42,2.24,6.23,'4785b2')
        box(x+s*21.5,.49,z,9.5,.72,7.2,IVORY)
        box(x+s*21.5,.92,z,8.73,.26,6.61,ROSE)
    beam((x,y,z-4.91),(x,y,z+4.91),1.09,DEEP,16)
    for i in (-1,1):
        beam((x,y,z+i*4.91),(x,y,z+i*5.34),3.45,IVORY,32)
        beam((x,y,z+i*5.33),(x,y,z+i*5.45),3.06,'43b8cf',32)
        g.ring(x,y,z+i*5.46,2.6,.13,LAMP,True,40)
        badge=Face(x,z+i*5.51,0 if i>0 else pi)
        for k in range(4):
            t=k*pi*.5
            def point(u,v):
                return badge.at(u*cos(t)-v*sin(t),y+u*sin(t)+v*cos(t),.01)
            g.emit([point(0.,0.),point(.59,-.5),point(2.29,0.),point(.59,.5)],[(0,1,2,3)],LAMP)
            badge.disc(1.38*cos(t+.77),y+1.38*sin(t+.77),.03,.156,IVORY,10)
        badge.disc(0,y,.02,.83,LAMP,24)
        badge.disc(0,y,.04,.42,'39a7be',16)
    close_page('Pier entrance')
    for side in (-1,1):
        for radius,thick,color in [(r,.19,'e9f6fc'),(r-1.8,.16,'56afc7'),(r+.18,.077,LAMP),(10,.095,MINT)]:
            g.ring(x,y,z+side*1.87,radius,thick,color,True,n=72)
        for i in range(48):
            a=i*pi/24
            for j in ((-1,1) if i%2==0 else [0]):
                b=a+j*pi/24
                p=(x+cos(a)*(r-1.8),y+sin(a)*(r-1.8),z+side*1.87)
                beam(p,(x+cos(b)*r,y+sin(b)*r,p[2]),.073,IVORY,6)
            if i%2==0:
                beam((x,y,z+side*1.41),p,.055,'b7d4df',6)
                beam((x,y,z+side*1.55),p,.027,ROSE if i%6==0 else LAMP,5)
                beam((x+cos(a)*r,y+sin(a)*r,z-1.91),
                     (x+cos(a)*r,y+sin(a)*r,z+1.91),.136,'f79573',7)
    close_page('Ferris')
    for j in range(24):
        a=j*pi/12
        u,v=x+r*cos(a),y+r*sin(a)
        tint=['ff665e','f3a633','ffbf45','62ceb1','3ebdd9','8490df','ff7395','b79aeb'][j%8]
        box(u,v-1.47,z,1.81,.8,2.28,tint)
        box(u,v-.81,z,1.72,.86,2.17,'4785b2')
        box(u,v-.38,z,1.93,.19,2.47,IVORY)
        box(u,v-.242,z,1.61,.13,1.97,tint)
        for s in (-1,1):
            for k in [-1,1]:
                box(u+s*.823,v-.84,z+1.09*k,.14,.95,.16,IVORY)
            box(u,v-.26,z+s*1.15,.16,.6,.17,DEEP)
            box(u,v-1.33,z+s*1.16,1.5,.085,.08,LAMP)
        close_page('Gondola_%02d'%j)
    PLOTS.append([x,-6.46,z,57,1.56,19.42])
    for s in (-1,1):
        PLOTS.append([x+s*21.5,-4.9,z,8.71,6.,6.3])


def transit():
    """Two 36m-radius reversing loops join the rails over the old campus."""
    y=26.38
    for sign in (-1,1):
        for j in range(32):
            def at(index,delta,up):
                a=pi*index/32
                return sign*(76+(36+delta)*sin(a)),y+up,-252+sign*(36+delta)*cos(a)
            def slab(left,right,up,color):
                g.emit([at(j,left,up),at(j,right,up),at(j+1,right,up),at(j+1,left,up)],[(0,1,2,3)],color)
            slab(-1.19,1.19,0,IVORY)
            slab(1.19,-1.19,-.81,DEEP)
            for side in [-1,1]:
                lo=1.18*side
                beam(at(j,.716*side,.04),at(j+1,.716*side,.04),.064,DEEP,8)
                beam(at(j,lo,-.36),at(j+1,lo,-.36),.41,'637890',8)
                beam(at(j,1.56*side,-.27),at(j+1,1.56*side,-.27),.074,MINT,6)
            if j%4==2:
                cylinder(*at(j,0,SEA-y-.26),.49,y-SEA,'a3b6c9',10)
                cylinder(*at(j,0,-2.5),.51,1.71,IVORY,10,1.13)
        for j in (sign,):
            for k in [-1,1]:
                beam((-76,y+.04,-252+36*j+k*.71),(76,y+.04,-252+36*j+k*.71),.063,DEEP)
            for i in range(-75,76,6):
                box(i,y-.1,-252+36*j,1.62,.14,2.55,'d7edff')
            # The station floats clear of street traffic below the viaduct.
            if j==sign:
                xx=sign*43
                zz=-252+j*36
                box(xx,y-.41,zz,21.72,.73,8.45,IVORY)
                box(xx,y,zz+sign*2.73,21,.14,2.6,'f8da72')
                for i in range(-9,10,3):
                    beam((xx+i,y,zz+sign*3.55),(xx+i,y+4.46,zz+sign*3.24),.103,DARK)
                    beam((xx+i,y+4.46,zz+sign*3.24),(xx+i,y+3.97,zz-sign*.73),.082,DARK)
                box(xx,y+4.52,zz+sign*1.22,21.4,.13,5.78,'6dc4da')
                box(xx,y+4.36,zz-sign*1.71,21.48,.22,.21,MINT)
    close_page('Campus loop')


def edge_lane(city,zone,rng):
    x,y,z,r=city
    level=next(k for n,k,_,_ in BANKS if n==zone)
    for side in (-1,1):
        for t in (-1,1):
            if zone=='sunny':
                # Sunny's corner cafes face out over the ferry jetties.
                a,b=x+side*49,z+t*67
                frontage(zone,a,level,b,10.9,8.31,41+side+t,'14a1bb' if side*t==1 else 'ec806c')
                a,b=x+side*67,z+t*44
                frontage(zone,a,level,b,8.91,12.1,37+side+t,'8158bb' if side>0 else 'dd7655')
                for pos in [18,25,38,48,56]:
                    TREES.append([x+t*pos,level,z+side*(58.54+pos*.035),rng.uniform(.7,.95),zone])
                for pos in [17,25,38,52]:
                    TREES.append([x+side*61.7,level,z+t*pos,rng.uniform(.7,1.),zone])
            if zone=='millennium':
                # Buttresses at the foot of the high campus.
                for i in range(4):
                    a=x+side*71
                    b=z+t*(11+i*14)
                    box(a,level+5.19,b,3.25,11.5,2,IVORY)
                    box(a+side*1.7,level+5.53,b,.28,10.72,1.29,MINT)
    close_page('Forecourt '+zone)


def bay_life(towns,links,sites):
    PLOTS.clear()
    OFFICES.clear()
    TREES.clear()
    PAINTS.clear()
    rng=Random(85429)
    sections=[(x,z,w) for link in links+list(sites.values()) for x,_,z,_,_,w in link['samples']]
    roles={'observation':('millennium',23,.77),'north':('millennium',31,.74),
           'east':('trinity',32,.86),'foundry':('gehenna',19,.68)}
    for zone,city in towns.items():
        edge_lane(city,zone,rng)
    for name,level,r,pts in BANKS+OUTER:
        coast(name,level,r,pts,rng)
        if name=='islet':
            x,z=pts[1]
            tower_x,tower_z=(330,327) if x>0 else (-285,357)
            for i in range(6):
                cylinder(tower_x,level+i*2,tower_z,2-i*.18,2.01,'e46b5c' if i%2==0 else IVORY,14)
            cylinder(tower_x,level+12,tower_z,1.55,1.23,LAMP,14)
            for j in range(14):
                a=j*2.39
                dist=8+sin(j*65)*5
                TREES.append([tower_x+cos(a)*dist,level,tower_z+sin(a)*dist,rng.uniform(.83,1.83),'sunny'])
            close_page('Channel markers')
            continue
        if name=='sunny': continue
        zone,pitch,fill=roles.get(name,(name,20 if name in ('abydos','trinity') else 24,.86))
        plot_grid(name,level,pts,zone,pitch,fill,towns,sections,rng)
    for name,level,r,pts in BANKS:
        if name in towns: walkout(towns[name],level,rng)
        zone=roles.get(name,(name,))[0]
        alleys(name,level,pts,zone,towns,sections,rng)
    for x,z,w,d in [(-178.5,-41,5.7,50),(-178.5,39,5.7,50),(-50,171.4,66,4.8)]:
        box(x,-7.12,z,w,1.43,d,'73889a')
        for t in range(6):
            u=(t/5.-.5)*.88
            cylinder(x+w*u,-6.83,z+d*u,.29,1.13,DEEP,10)
    boardwalk(-49,-6.33,170,67,4,rng)
    for k in [-1,1]:
        boardwalk(10*k,-6.17,373,3.2,71,rng)
    close_page('Moorings')
    landscape(rng)
    trees()
    sanctum()
    ferris()
    transit()
    print('Quay buildings',len(PLOTS),'trees',len(TREES))
    return {'parcels':[[round(v,3) for v in p] for p in PLOTS],
            'banks':[[name,y,rounded(pts,r,2)] for name,y,r,pts in BANKS+OUTER],
            'groves':[[round(x,2),round(y,2),round(z,2),round(size,2)] for x,y,z,size,_ in TREES
                      if max(abs(x),abs(z))<550],
            'wheel':WHEEL, 'sanctum':[64,206,-360]}


def crown_light(x,z,h,y,r,rng):
    """One of the chamfered glass spires on the eastern strand."""
    n=8
    angle=pi/8
    cylinder(x,y,z,r*1.05,3.8,DEEP,n,a=angle)
    cylinder(x,y+3.8,z,r*1.1,.36,IVORY,n,a=angle)
    cylinder(x,y+4.16,z,r,h-7,'39659e',n,a=angle)
    tint=rng.choice([ROSE,MINT,'+f7b863','+8888ff'])
    for i in range(n):
        a=i*tau/n+angle
        u,v=x+cos(a)*r,z+sin(a)*r
        lift=.5*(1+sin(a))*8
        beam((u,y+3.9,v),(u,y+h+lift,v),.3,IVORY,6)
        if i%2==0:
            cylinder(u,y+h+lift,v,.23,2.47,tint,7)
        u,v=x+cos(a)*(r+.28),z+sin(a)*(r+.28)
        beam((u,y+4.6,v),(u,y+h+lift-.21,v),.078,tint,6)
    for k in range(4,int(h-1),11):
        cylinder(x,y+k,z,r+.2,.66,'2f526a',n,a=angle)
        cylinder(x,y+k+.67,z,r+.23,.19,tint,n,a=angle)
    cylinder(x,y+h-3,z,r*1.037,2.97,IVORY,n,a=angle)
    cylinder(x,y+h-.33,z,r*1.04,.56,tint,n,a=angle)
    cylinder(x,y+h+.19,z,r*.8,2.31,DEEP,n,a=angle)
    cylinder(x,y+h+2.5,z,r*.7,2.1,'6dc4da',n,.36*r,a=angle)
    cylinder(x,y+h+4.51,z,.32,8.1,IVORY,8,.16)
    cylinder(x,y+h+12.61,z,.19,.47,ROSE,8)
    PLOTS.append([x,y,z,r*1.98,h+3.2,r*1.98])


def alleys(name,y,pts,zone,towns,rows,rng):
    """A much smaller plot rhythm along the river than in the upper city."""
    inside=patch(pts)
    if name in ('sunny','north','east','foundry','islet'):
        return
    count=0
    step=15 if name in ('eridu','observation','millennium') else 13
    x0=min(a for a,b in pts)
    z0=min(b for a,b in pts)
    x1=max(a for a,b in pts)
    z1=max(b for a,b in pts)
    for column in range(x0+8,x1-6,step):
        for b in range(z0+8,z1-6,step):
            a=column
            if any(max(abs(a-t[0]),abs(b-t[2]))<t[-1]+6.4 for t in towns.values()):
                continue
            if not inside(a,b,8.62):
                continue
            if not infield(a,b,6.05,towns,rows):
                continue
            if any(abs(a-u)<w*.5+7.93 and abs(b-v)<d*.5+7.93 for u,_,v,w,h,d in PLOTS):
                continue
            # Keep a continuous public seafront along the beach.
            if zone=='abydos' and b>279: continue
            # Recess the service wall beside the west campus descent.
            if name=='millennium' and (a,b)==(-44,-371):
                a-=2.8
            # Extension lots are at right angles to the promenade across the
            # water, where shop façades and lit penthouses are most visible.
            gap=min(abs(v-abs(b)) for v in (94,161,180))
            rimhouse=gap<44 and abs(a)<395
            scale=max(0.,1.-hypot(a-279,b+173)/143.)
            scale=max(scale,max(0.,1.-hypot(a+77,b+154)/97.))
            if not rimhouse and rng.random()>.58:
                TREES.append([a,y,b,rng.uniform(.87,1.86),zone])
                continue
            count+=1
            w,d=rng.uniform(7.3,10.11),rng.uniform(7.11,10.73)
            # Set back three ground lots to leave a continuous vehicle
            # lane between the Trinity rose garden and the outer parapet.
            if name=='trinity' and (a,b) in [(309,92),(296,79),(270,79)]:
                d-=2.2
                b+=.64 if b==92 else -.75
            if name=='trinity' and (a,b)==(374,-51):
                w-=2.5
                a-=1
            h=rng.uniform(6,19)
            if zone=='eridu' or zone=='millennium': h+=rng.uniform(4.,23.)+scale*rng.uniform(33.,85.)
            if zone=='trinity': h+=rng.uniform(1.,11.)
            box(a,y+.078,b,w+2.53,.14,d+2.51,'d6e0dd')
            if (scale>.05 or zone=='eridu') and h>31 and count%3==0:
                crown_light(a,b,h,y+.12,5.01,rng)
            else:
                if zone in ('trinity','abydos') and count%3==2:
                    h=villas(zone,rng,a,y+.12,b,w,d)
                else:
                    satellite(zone,a,y+.12,b,w,d,h,count*31+7)
                    OFFICES.append((zone,a,y+.12,b,w,d,h))
                    if h>=14:
                        panel=Face.on(a,b,w,d,0)
                        accent=rng.choice([LAMP,ROSE,MINT,'+808aff'])
                        panel.tile(w*.28,h*.49+y,.08,.35,h-.64,.59,'456085')
                        panel.ink(w*.28,h*.49+y,.39,.15,h-.82,accent)
                        for fraction in [0,.78,.95]:
                            offset=fraction*(h-3.91)
                            box(a,y+3.83+offset,b,w+.48,.092,d+.47,accent)
                PLOTS.append([a,y+.12,b,w+.7,h+2,d+.7])
            if count%2:
                TREES.append([a-4.49,y,b+d*.5+1.23,.75,zone])
            if len(g.verts)>28672:
                close_page('Arcade '+name+' '+str(count))
    close_page('Arcade '+name)
    print('Arcade',name,count)


def walkout(zone,y,rng):
    # The level ramp landings clear these existing podiums before descending.
    x,level,z,r=zone
    if level-y<.4: return
    for axis in range(4):
        a=axis*pi/2
        width=r-10
        for side in (-1,1):
            f=Face(x+sin(a)*(r+.8),z+cos(a)*(r+.8),a)
            u=(r+6.28)*.5*side
            if level-y<1.83:
                for i in range(5):
                    f.tile(u,level-.21-(level-y-.2)*i*.23,i*.53,width-.23,.35,.84,'d7e2df')
            else:
                # An occupied podium, serviced from the lower quay. Stagger
                # the glazing, parapets and planted decks by height.
                high=level-y
                seed=Random(136+axis*139+int(x+z)+side)
                stone,trim=('deedef','5b7393') if high>6 else ('e9daca','8b6763')
                tiers=max(1,int((high-.35)/3.17))
                pitch=(high-.47)/tiers
                for tier in range(tiers):
                    bottom=y+tier*pitch
                    offset=1.31+(tiers-tier-1)*.91
                    f.tile(u,bottom+pitch*.5,offset-1.71,width+5.77,pitch+.115,3.35,trim)
                    f.tile(u,bottom+pitch-.27,offset+.16,width+5.96,.427,1.28,stone)
                    f.tile(u,bottom+pitch-.452,offset+.819,width+5.26,.073,.12,MINT)
                    f.tile(u,bottom+.2,offset+.045,width+5.84,.49,.55,stone)
                    for i in range(8):
                        v=u+(i-3.5)*(width+5.2)/8
                        color='203457' if (i+tier+axis)%4==0 else '39659e'
                        f.ink(v,bottom+pitch*.5,offset+.023,(width+4.71)/8-.62,pitch-.87,color)
                        f.lip(v+3.63,bottom+pitch*.5,offset+.13,.467,pitch-.29,.65,stone)
                        f.lip(v,bottom+pitch*.5,offset+.11,.11,pitch-.7,.23,IVORY)
                        if tier>0 and (i+tier)%3!=0:
                            f.tile(v,bottom+.399,offset+.838,5.2,.43,.628,DEEP)
                            for k in range(6):
                                radius=seed.uniform(.53,.93)
                                g.ball(*f.at(v-2.23+k*.89,bottom+.71,offset+.86),
                                       radius,seed.uniform(.39,.72),.61,seed.choice(['559a84','428371','72b675']))
                            if i%3==1:
                                f.ink(v,bottom+.36,offset+1.168,4.83,.089,LAMP)
                        if not tier and i%2==1:
                            f.tile(v,bottom+pitch-.484,offset+.639,4.13,.16,1.28,trim)
                            f.ink(v,bottom+pitch-.48,offset+1.294,3.86,.067,LAMP)
                    f.tile(u,bottom+pitch-.07,offset+.251,width+5.63,.12,1.18,IVORY)
                f.tile(u,level-.297,.387,width+5.75,.66,2.603,stone)
                f.tile(u,level-.161,1.69,width+5.8,.088,.17,DEEP)
    close_page('Steps '+str(x)+' '+str(z))
