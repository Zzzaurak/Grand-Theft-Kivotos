"""The streets below the shopping arcades. Metres, Y up, north is -Z.

Both the structural openings and the ramps use this survey. Offsets are
measured in the local positive X or Z direction along the district wall.
"""
from math import atan2, ceil, hypot, pi
from estuary import BANKS

DIRECTION = {"N": (0, -1), "E": (1, 0), "S": (0, 1), "W": (-1, 0)}
LEVEL = {area: y for area, y, *_ in BANKS}
# Edge, lot centre along the edge, length including the level landing.
ROUTES = {
    "sunny": [("N", -30.6, 11), ("N", 30.6, 11), ("W", -30.6, 11), ("W", 30.6, 11),
              ("E", -30.6, 11), ("E", 30.6, 11), ("S", -10.2, 11), ("S", 10.2, 11)],
    "abydos": [("E", -42, 12), ("E", 12, 12), ("W", 48, 12), ("W", -12, 12)],
    "gehenna": [("W", -36, 10), ("W", 36, 10), ("N", -54, 10), ("S", 12, 10), ("N", 12, 10)],
    "trinity": [("E", 12, 23), ("E", -12, 23)],
    "millennium": [("N", -36, 66), ("N", 24, 66)],
    "eridu": [("E", -24, 29), ("E", 24, 29), ("N", -24, 29), ("N", 12, 29)]
}
LABEL = {"sunny": "RIVERSIDE", "abydos": "LIDO", "gehenna": "WEST DOCK",
         "trinity": "GARDENS", "millennium": "CAMPUS", "eridu": "NORTH YARD"}
HALF = 3.38
CLEARANCE = 5.18


def portals(area, dx, dz):
    return [v for key, v, _ in ROUTES[area] if DIRECTION[key] == (dx, dz)]


def storefront(area, x, z):
    """Only cut a gallery at the foot of an actual perimeter building."""
    edge = 51 if area == "sunny" else 63
    for face, across, _ in ROUTES[area]:
        dx, dz = DIRECTION[face]
        if abs(x - dx*edge - abs(dz)*across) < .01 and abs(z - dz*edge - abs(dx)*across) < .01:
            return True
    return False


def survey(area, center):
    x, y, z, radius = center
    for face, across, length in ROUTES[area]:
        dx, dz = DIRECTION[face]
        start = 8 if area == "abydos" else (5 if area in ("gehenna", "millennium") else 3.5)
        base = LEVEL[area] + .06
        steps = ceil((length-start)/1.52)
        rows = []
        for i in range(-1, steps + 1):
            t = max(0, i/steps)
            # Ease the first/last eighth, with a constant central grade.
            f = (4*t*t if t < .125 else 0.875-4*(1-t)**2 if t > .875 else t-.0625)/.875
            run = start + t*(length-start) if i >= 0 else 0
            u = x + dx*(radius+run) + abs(dz)*across
            v = z + dz*(radius+run) + abs(dx)*across
            h = y + (base-y)*f
            rows.append([round(n, 5) for n in (u, h, v)])
        yield dict(area=area, axis=[dx,dz], half=HALF, samples=rows)


def gallery(area, x, z, w, d, h, faces, wall, pane, accent, seed):
    """A drive-through shop arcade with a real ceiling and two open ends."""
    import geometry as g
    from atelier import Face, INK, IVORY, SHADE, LAMP, TURQUOISE
    from elevations import elevation
    deep, span = (w,d) if faces[0]%2 else (d,w)
    frame = Face(x,z,faces[0]*pi/2)
    lintel = CLEARANCE
    g.box(x, (h+lintel)*.5, z, w-.25, h-lintel, d-.25, wall)
    g.air_block(x, lintel, z, w+.32, h-lintel+.44, d+.32)
    g.camera_block(x, (h+lintel)*.5, z, w, h-lintel, d)
    # The two jambs, unlike the roof, must block ground-level navigation.
    for side in (-1,1):
        size = span*.5-HALF
        mid = side*(HALF+size*.5)
        px,_,pz = frame.at(mid,0,0)
        bw,bd = (deep, size) if faces[0]%2 else (size,deep)
        g.block(px,lintel*.5,pz,bw,lintel,bd)
        g.air_block(px,0,pz,bw,lintel,bd)
        frame.tile(mid,lintel*.5,0,size,lintel,deep-.03,wall)
        frame.tile(mid,.23,0,size+.07,.46,deep+.05,SHADE)
        frame.tile(side*(HALF+.028),.89,0,.09,.14,deep,TURQUOISE)
        for k in range(-2,3):
            frame.tile(side*(HALF+.012),2.41,k*1.74,.084,2.67,1.59,INK)
            frame.tile(side*(HALF-.035),2.41,k*1.74,.02,2.23,1.43,pane)
            frame.tile(side*(HALF-.052),2.12,k*1.74,.028,.085,1.42,IVORY)
        frame.tile(side*2.89,lintel-.12,0,.27,.21,deep,INK)
        frame.tile(side*2.89,lintel-.24,0,.17,.05,deep-.36,LAMP)
    for j in range(-2,3):
        frame.tile(0,lintel-.047,2.*j,6.15,.07,.22,SHADE)
    for bearing in (faces[0],(faces[0]+2)%4):
        f=Face.on(x,z,w,d,bearing)
        elevation(f,area,span,h,wall,pane,accent,seed+bearing,True,lintel+.15)
        f.tile(0,lintel-.28,.14,span-.22,.93,.5,INK)
        f.ink(0,lintel+.123,.416,span-.29,.096,TURQUOISE)
        f.type(0,lintel-.295,.417,LABEL[area] if bearing==faces[0] else "CITY  CENTRE",.71,IVORY)
        for s in (-1,1):
            f.tile(s*(HALF+.23),2.23,.07,.39,4.52,.38,SHADE)
            for j in range(4):
                f.ink(s*(HALF+.23),.4+.31*j,.27,.38,.14,LAMP)
            f.ink(s*(HALF+.23),3.38,.27,.14,1.79,TURQUOISE)
            for i in (-1,1):
                f.tube((s*2.75+i*.224,lintel-.183,.432),(s*2.75,lintel-.464,.432),.062,TURQUOISE)
    # Do not leave the back of a lit display case open to a side view.
    for bearing in ((faces[0]+1)%4,(faces[0]+3)%4):
        f=Face.on(x,z,w,d,bearing)
        f.ink(0,h-.43,-.094,deep-.29,.21,SHADE)


def ramp(item):
    """A solid stone retaining wall and safety lights on the descending deck."""
    import geometry as g
    from atelier import Face, SHADE, IVORY, TURQUOISE, LAMP
    dx,dz = item["axis"]
    area = item["area"]
    rows = item["samples"]
    half = item["half"]
    x,y,z = rows[0]
    axis = Face(x,z,atan2(dx,dz))
    # Lead-in, recessed drains, short tactile stripes and road chevrons.
    reach = 13 if area == "sunny" else 16
    axis.tile(0,y+.04,-reach*.5,half*2,.025,reach,"506884")
    for side in (-1,1):
        axis.tile(side*3.04,y+.061,-reach*.5,.116,.014,reach,IVORY)
        for k in range(4):
            axis.tile(side*1.18,y+.064,-reach+2.7+k*2.53,.108,.011,1.22,"ffbd4d")
        for i in range(3):
            axis.tube((side*1.13,y+.075,-reach+.03+i*1.11),
                      (0,y+.075,-reach+.64+i*1.11),.085,TURQUOISE)
    for i,(a,b) in enumerate(zip(rows,rows[1:])):
        def at(row, lateral, height):
            return row[0]+dz*lateral,row[1]+height,row[2]-dx*lateral
        def strip(l,r,h,c):
            g.emit([at(a,l,h),at(b,l,h),at(b,r,h),at(a,r,h)],[(0,1,2,3)],c)
        strip(-half,half,.052,"506884")
        strip(-.06,.06,.062,"ffbe48")
        for s in (-1,1):
            side = half*s
            strip(side-.53,side+.53,.073,"ccd3cf")
            strip(side-s*.49-.052,side-s*.49+.052,.087,IVORY)
            lo,hi = at(a,side,.05),at(b,side,.05)
            g.emit([lo,hi,(hi[0],LEVEL[area]-.31,hi[2]),(lo[0],LEVEL[area]-.31,lo[2])],
                   [(0,1,2,3) if s>0 else (3,2,1,0)],SHADE)
            # Tall retaining walls have illuminated reveals and coping. The
            # opening at the lower end stays as wide as the gallery above.
            base = LEVEL[area]
            tile_height = min(a[1],b[1])-base-.34
            if tile_height>1.45:
                width = hypot(a[0]-b[0],a[2]-b[2])
                x0,_,z0=at(a,side,0)
                f=Face(x0+dx*width*.5,z0+dz*width*.5,atan2(dz*s,-dx*s))
                f.tile(0,base+tile_height*.5,.042,width-.026,tile_height,.099,"345272")
                f.tile(0,base+tile_height*.5+.036,.11,width-.22,tile_height-.53,.087,"4785b2")
                f.tile(-width*.5,base+tile_height*.5,.18,.123,tile_height+.22,.45,IVORY)
                f.ink(0,base+.85,.166,width-.27,.053,TURQUOISE)
            g.beam(at(a,side,.13),at(b,side,.13),.164,IVORY,6)
            g.beam(at(a,side,.75),at(b,side,.75),.061,TURQUOISE,6)
            g.beam(at(a,side,1.),at(b,side,1.),.088,SHADE,6)
            if not i or i%2 or i==len(rows)-2:
                g.beam(at(a,side,.03),at(a,side,1.),.092,SHADE,6)
            if i==len(rows)-2:
                g.beam(at(b,side,.02),at(b,side,1.07),.12,SHADE,6)
                g.beam(at(b,side,.91),at(b,side,1.1),.131,LAMP,6)
    # Keep the head of an ungated beach road easy to spot after sunset.
    if area in ("abydos","gehenna") and (dx==1 or dz==-1):
        for s in (-1,1):
            axis.tile(s*3.26,y+1.43,-1.4,.238,2.85,.31,SHADE)
            axis.tile(s*3.26,y+2.64,-1.4,.255,.34,.328,TURQUOISE)
