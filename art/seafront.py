"""Lower harbour streets. The quays are built from arc length, including
every rounded corner. Coordinates are taken from the same chart as the
white water, pillars and the collision strips of a free flying lens."""
from bisect import bisect_right
from math import atan2, ceil, cos, hypot, pi, sin
from random import Random
import geometry as g
import lido
from estuary import BANKS, SEA, rounded, rim, pairs
from atelier import Face
from quays import close_page, PAINTS, IVORY, DEEP, DARK, LAMP, GOLD

# White signal lamps and amber glazing sit behind slate-blue mullions.
PORCELAIN='eef2ed'
TEAL='259aa6'
CARMINE='df5874'
NAVY='264869'
CHROME='a0c3d0'
LARCH='b37058'
JADE='428371'
PARSLEY='a8c971'
SEA_BLUE='346696'
ACCENTS=(TEAL,CARMINE,'e4a454','5099de','db785b','66518d')
PALETTES={
    'sunny':('f9dec1','b36b64','4a91b2','+55e4ff'),
    'trinity':('f9eace','d79a6c','357696','+ffc78a'),
    'eridu':('b9c4cd','447291','3b4564','+ec87c1'),
    'millennium':('d7ecf2','6497bc','4785b2','+49e2fc'),
    'observation':('e0d6bf','859092','39659e','+8ef9cc')
}
BOXES=[]


class Quay:
    """A closed, bevel-joined ribbon with a rail that follows the original fillets."""
    def __init__(self,points):
        self.points = points
        self.d = [0.]
        self.offsets = {0:points}
        for (a,b),(x,z) in pairs(points):
            self.d.append(self.d[-1]+hypot(x-a,z-b))
        self.length = self.d[-1]

    def at(self,s,out,y):
        if out not in self.offsets:
            self.offsets[out]=rim(self.points,out)
        offset=self.offsets[out]
        s%=self.length
        i=bisect_right(self.d,s)-1
        f=(s-self.d[i])/(self.d[i+1]-self.d[i])
        x,z=offset[i]
        a,b=offset[(i+1)%len(offset)]
        return x+(a-x)*f,y,z+(b-z)*f

    def beam(self,low,high,back,front,color):
        # Closed top, bottom and outer face; the back is embedded in the dyke.
        p=[]
        for s in self.d[:-1]:
            p.extend((self.at(s,back,high),self.at(s,front,high),
                      self.at(s,front,low),self.at(s,back,low)))
        faces=[]
        for n in range(0,len(p),4):
            nxt=(n+4)%len(p)
            for i in (0,1,2):
                faces.append((n+i,nxt+i,nxt+i+1,n+i+1))
        g.emit(p,faces,color)

    def elevation(self,s0,s1,out=0):
        p=self.at(s0,out,0)
        q=self.at(s1,out,0)
        x,z=q[0]-p[0],q[2]-p[2]
        return Face((p[0]+q[0])*.5,(p[2]+q[2])*.5,atan2(z,-x)),hypot(x,z)


def parcel(face,u,base,out,w,h,d):
    x,_,z=face.at(u,base,out)
    BOXES.append([round(k,4) for k in (x,base,z,w,h,d,face.a)])


def arcade(face,w,base,cap,colors,seed,west):
    """Brick vault in front of inset fanlights, stones and projecting keystones."""
    light,wall,glass,accent=colors
    arch_y=min(base+3.04,cap-1.39)
    r=min(1.96,w*.398)
    h=min(cap-arch_y-.16,1.68)
    if h<.45: return
    face.lip(0,(base+cap)*.5,.64,w+.05,cap-base,.63,wall)
    face.lip(0,arch_y-.35,1.05,r*2+.13,.84,.36,NAVY)
    face.ink(0,(base+arch_y)*.5,1.027,r*2,arch_y-base,glass)
    face.lip(0,base+.23,1.089,r*2.3,.43,.3,light)
    for i in (-1,0,1):
        face.lip(i*.48*r,(base+arch_y)*.5,1.072,.068,arch_y-base,.11,IVORY)
    if seed%3==2:
        for q in (-1,1):
            face.ink(.153*q,base+1.2,1.09,.036,.34,LAMP)
    pts=[face.at(0,arch_y,1.041)]
    for i in range(11):
        t=i*pi/10
        pts.append(face.at(r*cos(t),arch_y+h*sin(t),1.041))
    g.emit(pts,[tuple(range(len(pts)))],glass)
    for i in (2,4,6,8):
        t=pi*i/10
        face.stroke(0,arch_y,r*cos(t),arch_y+h*sin(t),1.057,.067,CHROME)
    for i in range(10):
        p=i*pi/10
        q=(i+1)*pi/10
        dh=.33 if i in (4,5) else .21
        g.emit([face.at((r+d)*cos(t),arch_y+(h+d)*sin(t),1.128)
                for t,d in [(p,0),(p,dh),(q,dh),(q,0)]],[(0,1,2,3)],
               IVORY if i%2==1 else light)
    for k in (-1,1):
        face.lip(k*(r+.132),(arch_y+base)*.5,1.108,.26,arch_y-base+.12,.36,light)
        face.lip(k*(r+.113),arch_y,1.136,.43,.28,.49,PORCELAIN)
    face.lip(0,arch_y-.03,1.21,r*2+.38,.13,.28,light)
    if seed%3!=0:
        for i in range(9):
            c=ACCENTS[seed%len(ACCENTS)] if i%2==0 else 'fef8d9'
            face.slope((i-4)*2.1*r/9,arch_y,1.28,2.1*r/9,.46,.93,c)
            face.ink((i-4)*2.1*r/9,arch_y-.53,2.21,2.1*r/9,.15,c)
    else:
        face.lip(0,arch_y-.32,1.309,r*1.46,.65,.18,NAVY)
        face.ink(0,arch_y-.65,1.41,r*1.39,.042,accent)
        if west:
            face.type(0,arch_y-.28,1.421,('PIER','CAFE','MARINA','HARBOR','LEMON')[seed%5],.42,LAMP)


def balustrade(face,w,floor,out,idx):
    for h,r,color in ((.87,.062,DEEP),(.51,.028,'88aab8')):
        face.tile(0,floor+h,out,w+.21,r*2,r*2,color)
    for i in (-1,1):
        face.lip(i*w*.251,floor+.448,out,.082,.9,.11,DEEP)
    if idx%3==0:
        face.tile(0,floor+.55,out,.27,1.04,.29,NAVY)
        face.tile(0,floor+1.08,out,.29,.23,.32,LAMP)
        face.tile(0,floor+1.23,out,.31,.09,.34,DEEP)
    if idx%7==0:
        face.disc(0,floor+.56,out+.13,.32,IVORY,16)
        face.disc(0,floor+.56,out+.14,.225,'ee624f',16)
        face.disc(0,floor+.56,out+.155,.135,NAVY,12)


def lightbox(face,u,top,out,w,accent):
    face.tile(u,top-.32,out,w+.17,.81,.26,NAVY)
    face.ink(u,top-.32,out+.137,w,.65,accent)
    for row in range(3):
        face.ink(u-w*.11,top-.19-row*.13,out+.154,w*(.49-.10*row),.049,NAVY)
    face.disc(u+w*.25,top-.31,out+.155,.18,IVORY,9)


def platform(name,y,r,p,roads,rng):
    # A low bank gets a timber fascia. On the high banks, there is a real
    # second pedestrian street between the tide and the old town.
    q=Quay(rounded(p,r))
    colors=PALETTES[name]
    stone,clay,glass,accent=colors
    street=SEA+.97
    cap=min(street+4.97,y-.56)
    below=y-SEA>5.
    upper=y>1.0
    balcony=4.21 if below else 2.28
    q.beam(street-.51,street-.06,.12,balcony,'5c6f82')
    q.beam(street-.07,street,.29,balcony-.059,'e6c5a1' if below else 'be986d')
    q.beam(street-.5,street-.41,balcony-.12,balcony+.045,accent)
    q.beam(y-.48,y-.13,.16,1.43,stone)
    q.beam(y-.502,y-.468,1.18,1.46,accent)
    if below:
        q.beam(cap-.25,cap,.09,1.71,stone)
        q.beam(cap-.36,cap-.251,.22,1.56,clay)
        q.beam(cap-.08,cap-.026,1.68,1.75,accent)
        if upper:
            q.beam(cap+.3,cap+.48,.19,1.11,stone)
            q.beam(cap+.25,cap+.3,.34,1.06,DEEP)
    count=ceil(q.length/5.46)
    span=q.length/count
    phase=rng.randrange(11)
    for i in range(count):
        j=(i+phase)%19
        a,b=span*i,span*(i+1)
        f,w=q.elevation(a,b)
        # The curve sub-chords may lie behind the wall on tight bends.
        # Use a corrected offset instead of burying the doors in the stone.
        m=q.at((a+b)*.5,0,0)
        curve=(m[0]-f.x)*f.s+(m[2]-f.z)*f.c
        f.x+=max(0,curve)*f.s
        f.z+=max(0,curve)*f.c
        x,_,z=f.at(0,0,2.)
        remote=abs(x)>345 or z<-330 or name=='observation'
        crossing=any(abs(x-u)<11 and abs(z-v)<11 for u,v in roads)
        fancy=not remote and not crossing and j%7 not in (0,1)
        f.tile(-w*.5,(y+SEA)*.5,1.08,.53,y-SEA+.14,.72,clay if upper else stone)
        f.tile(-w*.5,street+.38,1.18,.79,.84,.85,DEEP)
        f.tile(-w*.5,y-.45,1.08,.82,.58,.89,stone)
        if below and not crossing:
            if fancy:
                arcade(f,w,street,cap,colors,j,i%6==1)
            elif j%4!=1:
                f.lip(0,cap-1.67,.63,w-.94,2.41,.47,DEEP)
                f.ink(0,cap-1.66,.88,w-1.24,2.13,glass)
                f.tile(0,cap-2.819,1.12,w-.81,.18,.74,stone)
                for k in (-1,0,1):
                    f.ink(k*.79,cap-1.72,.89,.097,2.29,stone)
            if upper and cap<y-2.63 and j%3!=0:
                v=(cap+y-.12)*.5
                h=y-cap-1.33
                f.lip(0,v,.84,w-.71,h,.28,'435776')
                f.ink(0,v,1.003,w-1.,h-.28,glass)
                f.lip(0,v-h*.5,1.12,w-.6,.19,.58,stone)
                for k in [-1,0,1]:
                    f.lip(.89*k,v,1.031,.089,h,.29,stone)
                if h>3:
                    f.lip(0,v,1.031,w-.84,.085,.31,stone)
            if j%4==2:
                f.lip(-w*.5,cap-.63,1.35,.13,.79,.9,DEEP)
                f.lip(-w*.5,cap-1.27,1.67,.26,.61,.29,LAMP)
            if j%6==0 and not remote:
                lightbox(f,.21,cap+.17,1.92,2.3,accent)
        # Deck lights, ladders, waterside seating, flower boxes.
        rail,width=q.elevation(a,b,balcony)
        balustrade(rail,width,street,-.09,i)
        rail.lip(-width*.5,SEA+.08,.05,.255,1.92,.32,DARK)
        if i%9==4:
            for s in [-1,1]:
                rail.tile(s*.29,SEA+.79,.38,.078,2.18,.11,IVORY)
            for k in range(7):
                rail.tile(0,SEA-.08+k*.29,.361,.655,.064,.082,GOLD)
        elif i%6==3 and not remote and not crossing:
            for k in range(3):
                rail.tile(0,street+.42,-.61-k*.18,1.88,.095,.149,'ae745a')
            for s in [-1,1]:
                rail.tile(.74*s,street+.22,-.81,.11,.408,.43,DARK)
        elif i%4==2 and not crossing:
            rail.tile(0,street+.29,-.81,2.35,.65,.78,'f1e9d4')
            for k in (-1,0,1):
                g.ball(*rail.at(k*.65,street+.68,-.81),.66,.4,.51,JADE if (k+j)%2 else PARSLEY)
        if i%3==0 and not crossing:
            f.tile(0,y+.065,-1.4,2.11,.19,1.38,DEEP)
            f.tile(0,y+.34,-1.4,1.91,.49,1.14,stone)
            for k in (-1,0,1):
                g.ball(*f.at(.48*k,y+.66,-1.45),.88,.65,.769,'559a84' if k else '72b675')
        parcel(f,0,SEA,.82,w+.12,y-SEA+.08,1.81)
        parcel(rail,0,SEA,-balcony*.33,width+.16,1.02,balcony*.83)
        if len(g.verts)>39000:
            close_page('Arcades '+name+' '+str(i))
    close_page('Arcades '+name)


def build(towns,links,sites,parcels):
    """Export a separate mesh archive for the lower town's dense small geometry."""
    g.begin()
    PAINTS.clear()
    BOXES.clear()
    rng=Random(278207)
    roads=[(r[0],r[2]) for link in links+list(sites.values()) for r in link['samples'][::2]]
    for name,y,r,poly in BANKS:
        if name in PALETTES:
            platform(name,y,r,poly,roads,rng)
    lido.build(parcel)
    g.finish('esplanade')
    print('Promenade hulls',len(BOXES))
    return {'arcades': BOXES}
