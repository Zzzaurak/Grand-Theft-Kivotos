"""Street-level wayfinding and the public edges of the high observation decks."""
from math import pi, sin, cos, atan2, hypot, ceil, tau
import geometry as g
from atelier import Face, SHADE, PALE, IVORY, SILVER, TURQUOISE, LAMP, INK
from promenade import LEVEL

FERRY = "4cb9bf"
CORAL = "ef6b62"
TEA = "ba7351"
DYE = "506884"
BRASS = "eeb958"
SKY = "4785b2"
PINK = "+ff91b0"


def strip(x,z,a,b,y,w,colour,edge,wood=False):
    """Tile on the road surface, with a wet sheen between the two kerbs."""
    span=hypot(a-x,b-z)
    f=Face((x+a)*.5,(z+b)*.5,atan2(a-x,b-z))
    f.tile(0,y+.037,0,w,.059,span,colour)
    for s in [-1,1]:
        f.tile(s*(w*.5-.27),y+.076,0,.098,.012,span,edge)
        f.tile(s*(w*.5-.058),y+.074,0,.116,.015,span,IVORY)
    if wood:
        count=ceil(span/.46)
        for j in range(count):
            f.tile(0,y+.072,span*((j+.5)/count-.5),w-.22,.006,.028,TEA)
    else:
        count=ceil(span/5.1)
        for k in range(count):
            f.tile(0,y+.076,span*((k+.5)/count-.5),.084,.012,1.96,IVORY)


def stop(x,y,z,angle,title,accent):
    """A double-sided enamel wayfinder, with the bay wave cut into the sign."""
    for side in [0,1]:
        face=Face(x,z,angle+side*pi)
        if side==0:
            face.tile(0,y+.127,0,1.18,.254,.66,IVORY)
            face.tile(0,y+1.52,0,1.02,2.88,.29,SHADE)
            face.tile(0,y+2.97,0,1.19,.12,.43,accent)
            face.tile(0,y+3.07,0,1.18,.082,.42,LAMP)
        face.ink(0,y+1.61,.15,.918,2.59,IVORY)
        face.ink(0,y+2.25,.153,.919,1.24,INK)
        face.disc(0,y+2.42,.163,.24,accent,18)
        for k in range(2):
            for i in range(9):
                def at(j):
                    u=(j-4.5)*.089
                    return (u,y+2.24-.128*k+.055*sin(u*7.),.182)
                face.tube(at(i),at(i+1),.028,IVORY)
        face.type(0,y+1.822,.158,"B A Y",.175,IVORY)
        face.type(0,y+1.39,.16,title,.159,INK)
        for i in range(5):
            face.ink(-.328+.056*(i%3),y+.55+i*.143,.157,.047,.111,FERRY)
            face.ink(.081,y+.55+i*.143,.157,.52,.049,SHADE)


def furniture(x,y,z,angle,palette):
    """Long planted timber seat with inset night lighting and a reading lamp."""
    f=Face(x,z,angle)
    f.tile(0,y+.21,0,4.52,.42,1.64,SHADE)
    f.tile(0,y+.44,0,4.63,.11,1.65,IVORY)
    f.tile(0,y+.31,.83,4.24,.055,.04,LAMP)
    for j in range(4):
        f.tile(0,y+.545,.16+.18*j,4.48,.108,.166,TEA)
    f.tile(0,y+.81,-.28,4.54,.65,.77,IVORY)
    for i in range(9):
        h=y+1.16+.13*cos(i*5.3)
        g.ball(*f.at((i-4)*.474,h,-.28),.39,.39,.406,("428371","559a84","84af73")[i%3])
        for j in range(3):
            g.ball(*f.at((i-4)*.47+.12*(j-1),h+.23-.04*j,-.02),.11,.093,.098,palette[j])
    f.tile(2.05,y+2.08,-.34,.11,4.16,.114,INK)
    f.tile(2.05,y+4.12,.19,.177,.16,1.25,SHADE)
    f.tile(2.05,y+4.025,.43,.167,.08,.72,LAMP)


def atrium():
    """Face the dark plinth of the observatory with a full-height concourse."""
    y=LEVEL["millennium"]
    f=Face(0,-409,0)
    for i in range(-6,7):
        u=4.12*i
        f.tile(u,y+4.92,.1,4.07,9.84,.44,INK)
        for j in range(3):
            c=SKY if (i+j)%3 else "6dc4da"
            f.tile(u,y+2.05+j*2.91,.37,3.86,2.712,.128,c)
            for s in (-1,1):
                f.lip(u+s*.82,y+2.05+j*2.91,.452,.047,2.714,.122,PALE)
        f.lip(u-2.02,y+4.91,.38,.237,9.86,.66,PALE)
        f.lip(u-1.99,y+5.49,.73,.063,7.33,.038,TURQUOISE if i%3==0 else SILVER)
    for sign in [-1.,1.]:
        for j in range(14):
            f.tile(sign*(8.6+j*1.33),y+10.25,.12,.47,1.74,.83,SHADE if j%3 else PALE)
    f.lip(0,y+5.42,1.02,52.93,.75,2.2,IVORY)
    f.lip(0,y+5.13,2.15,52.91,.108,.24,TURQUOISE)
    f.lip(0,y+6.03,1.76,22.8,1.81,.42,INK)
    f.type(0,y+6.11,2.01,"MILLENNIUM   /   PLANETARIUM",1.14,IVORY)
    for k in range(-5,6):
        f.lip(k*4.11,y+4.98,1.59,3.08,.12,.21,LAMP)
    for s in (-1,1):
        u=s*4.12
        f.tile(u,y+2.04,.85,7.3,4.03,1.17,SHADE)
        for j in range(-2,3):
            f.ink(u+j*1.41,y+1.94,1.45,1.32,3.63,"356988")
            f.ink(u+j*1.41,y+1.55,1.47,1.32,.138,TURQUOISE)
        f.tile(s*24,y+1.85,.6,.67,3.56,.27,INK)
        for k in range(14):
            f.ink(s*24,y+.438+.215*k,.744,.544,.121,LAMP if k%3 else PINK)
    for side in (-1,1):
        edge=Face(side*27,-423,side*pi/2)
        for i in range(-3,4):
            u=i*3.8
            edge.tile(u,y+4.97,.097,3.768,9.94,.373,PALE)
            edge.tile(u,y+3.17,.327,3.53,5.63,.14,SKY)
            edge.lip(u,y+9.21,.393,.42,2.31,.48,SHADE)
            edge.ink(u,y+2.07,.42,3.58,.067,TURQUOISE)
    # A scale drawing of the orbital ring on the plaza below the deck.
    for j in range(3):
        radius=(4.96,6.42,8.28)[j]
        for k in range(64):
            a=k*tau/64
            def point(i,r):
                return cos(i)*r,y+.052,-380+sin(i)*r
            g.emit([point(a,radius),point(a+tau/64,radius),point(a+tau/64,radius+.127),point(a,radius+.127)],
                   [(0,1,2,3)],(FERRY,IVORY,BRASS)[j])
            if k%8==0:
                g.cylinder(*point(a,radius),.187,.016,TURQUOISE,14)
    for s in (-1.,1.):
        furniture(13*s,y,-384,pi*.5 if s<0 else -pi*.5,(PINK,"ff9f79",IVORY))
        stop(8*s,y,-404.2,.0,"ORBIT",FERRY)
    strip(-36,-388,-36,-399,y,6.36,DYE,TURQUOISE)
    strip(24,-388,24,-399,y,6.36,DYE,TURQUOISE)
    strip(-50.,-396.,35.,-396.,y-.013,6.16,DYE,BRASS)


def docks():
    y=LEVEL["gehenna"]
    for side in (-1,1):
        strip(-331.6,side*36,-405,side*36,y,6.72,DYE,BRASS)
        for x in (-355,-381):
            f=Face(x,side*36,0)
            for k in range(-4,5):
                f.tile(0,y+.091,k*.58,2.11,.013,.248,IVORY)
        stop(-351,y,side*31,pi*.5,"DOCK",CORAL)
        for k in (0,1):
            furniture(-344.-18*k,y,side*29.,0 if side<0 else pi,("ffa85c","f15362",IVORY))
        for k in range(9):
            x=-399+k*6.33
            f=Face(x,side*43,0)
            f.tile(0,y+.03,0,5.5,.046,.097,IVORY)
            for s in (-1,1):
                f.tile(2.7*s,y+.04,-.43*side,.093,.046,1.63,BRASS)
    # A festoon outside the elevated food market. The stalls leave a clear
    # through lane along the front of the warehouses.
    for i in range(5):
        f=Face(-397+6.12*i,-30.8,pi)
        c=(CORAL,"bb564e","19456c","248984","c47547")[i]
        f.tile(0,y+.29,0,5.93,.58,2.8,TEA)
        f.tile(0,y+1.38,0,5.57,2.12,2.53,c)
        f.tile(0,y+1.92,1.29,5.42,1.33,.14,"21647a")
        f.tile(0,y+2.97,0,6.05,.42,3.41,INK)
        f.tile(0,y+1.22,1.5,5.46,.129,.69,IVORY)
        f.type(0,y+2.97,1.731,("KATSU","RAMEN","MELON","MATCHA","TAIYAKI")[i],.46,LAMP)
        for j in range(11):
            f.slope((j-5)*.524,y+2.67,1.26,.521,.31,.67,IVORY if j%2 else c)
        for side in (-1.,1.):
            f.tile(2.59*side,y+1.75,1.58,.11,2.87,.11,BRASS)
            g.cylinder(*f.at(2.38*side,y+2.02,1.94),.162,.384,LAMP,10)


def lower_town():
    atrium()
    docks()
    y=LEVEL["abydos"]
    strip(81.9,264,96,264,y,4.46,"d49963",IVORY,True)
    strip(96,264,96,279,y-.009,4.46,"d49963",IVORY,True)
    strip(96,279,116,279,y,4.37,"d49963",IVORY,True)
    stop(101,y,276.,-pi*.5,"LIDO",CORAL)
    stop(131,y,231.,pi,"LIDO",FERRY)
    for s in [-1,1]:
        y=LEVEL["trinity"]
        strip(345,12*s,353,17*s,y,4.9,"ebddcf",BRASS)
        stop(351,y,11*s,-pi*.5,"PARK",PINK)
        y=LEVEL["eridu"]
        x=252+s*(24 if s<0 else 12)
        strip(x,-350.9,x,-361,y,5.95,DYE,TURQUOISE)
        stop(x+4.54*s,y,-353.,0.,"VAULT",FERRY)
    stop(103,LEVEL["sunny"],38.1,-pi*.5,"BAY",FERRY)
    g.batch("Lower town")
