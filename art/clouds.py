"""Bake the four linear fields of the bay's summer sky (Python 3 / NumPy).

cumulus: cylindrical coverage, two slopes and local modelling of the crests.
loft: depth, two vapour washes and self-occlusion on the scale of a tower.
trade: free-moving lower deck, in the same metre grid as its cast shadows.
wind: flow vectors, high cirrus and fine grain.

There are no daylight colours baked in. The shaders light the exposed slopes
and valleys for each solar angle, including when seen in the water below.
"""
from math import cos, floor, sin, tau
from pathlib import Path
import random
import struct
import zlib

import numpy as np

OUT = Path(__file__).resolve().parents[1] / "game/assets/sky"


def save_channels(stem, *planes):
    """Store the data as linear RGBA8 with no colour or gamma metadata."""
    height, width = planes[0].shape
    if len(planes) != 4 or not all(p.shape == (height,width) and np.isfinite(p).all() for p in planes):
        raise ValueError(f"Invalid RGBA field {stem}")
    packed = np.stack([np.rint(np.clip(p, 0, 1) * 255).astype('u1') for p in planes], axis=2)
    blocks = b"".join(b"\0" + row.tobytes() for row in packed)

    def chunk(name, data):
        return struct.pack(">I", len(data)) + name + data + struct.pack(">I", zlib.crc32(name + data))

    output = (b"\x89PNG\r\n\x1a\n" +
              chunk(b'IHDR', struct.pack('>2I5B', width, height, 8, 6, 0, 0, 0)) +
              chunk(b'IDAT', zlib.compress(blocks, 8)) + chunk(b'IEND', b''))
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / f"{stem}.png").write_bytes(output)
    print(stem, width, height, f"{len(output)/1048576:.2f} MiB")


def lerp(a, b, u):
    return a + (b - a) * u


def smooth(x):
    t = np.clip(x, 0, 1)
    return t * t * (3 - t * 2)


def sample(grid, u, v, eased=False):
    """Bilinear interpolation on a torus. Coordinates are normalized."""
    h, w = grid.shape
    fx, fy = u*w, v*h
    x, y = np.floor(fx).astype('i4'), np.floor(fy).astype('i4')
    ax, ay = (fx-x).astype('f'), (fy-y).astype('f')
    if eased:
        ax, ay = smooth(ax), smooth(ay)
    x1, y1 = (x+1)%w, (y+1)%h
    x, y = x%w, y%h
    return lerp(lerp(grid[y, x], grid[y, x1], ax), lerp(grid[y1, x], grid[y1, x1], ax), ay)


def noise(rng, u, v, sx, sy, layers, persistence=.56):
    out = 0
    for n in range(layers):
        lattice = rng.uniform(-1, 1, (sy << n, sx << n)).astype('f')
        out += sample(lattice, u, v, True) * persistence**n
    return out


def diffusion(values, radius):
    def line_filter(v):
        # The upper and lower field edges have empty margins.
        w = v.shape[1]
        c = np.cumsum(np.concatenate([v[:, -radius-1:], v, v[:, :radius]], axis=1), axis=1,
                      dtype=np.float64)
        return ((c[:, radius*2+1:] - c[:, :w]) / (radius*2 + 1)).astype("f")
    return line_filter(line_filter(values).T).T


class Cumulus:
    """Local +z points toward the viewer. Coordinates are angular degrees."""
    def __init__(self):
        self.rng = random.Random(34027)
        self.width, self.height = 8192, 1536
        self.scale = self.width / 360
        self.relief = np.full((self.height, self.width), -12, dtype="f")
        self.opacity = np.zeros_like(self.relief)

    def dab(self, x, y, z, w, h, d):
        u, v = x*self.scale, (60-y)*self.scale
        a, b = int(u-w*self.scale)-1, int(u+w*self.scale)+2
        low, high = max(0, int(v-h*self.scale)-1), min(self.height, int(v+h*self.scale)+2)
        if low >= high:
            return
        # Split only at the back seam of the cylinder.
        for tile in range(floor(a/self.width), floor(b/self.width)+1):
            offset = tile*self.width
            left, right = max(a, offset), min(b, offset+self.width)
            if right <= left:
                continue
            index = np.s_[low:high, left-offset:right-offset]
            delta_x = (np.arange(left, right, dtype='f')+.5-u)/(w*self.scale)
            delta_y = (np.arange(low, high, dtype='f')+.5-v)/(h*self.scale)
            radial = 1 - delta_x**2 - delta_y[:, None]**2
            depth = np.sqrt(np.clip(radial, 0, 1))
            # Smooth unions leave broad areas to shade while preserving sharp
            # overlap at a projecting lip on the front of each billow.
            old = self.relief[index]
            top = z + d*depth
            k = min(max(.025, d*.19), .75)
            join = np.maximum(k - np.abs(top-old), 0)**2/(4*k)
            self.relief[index] = np.where(radial > 0, np.maximum(top, old) + join, old)
            self.opacity[index] = np.maximum(self.opacity[index], depth*min(1., d*1.2+.34))

    def turret(self, x, y, z, w, h, d, turn=0, count=3):
        """A warm rising cell, a curled lip and successively finer curls."""
        rng = self.rng.uniform
        self.dab(x, y, z, w, h, d)
        if not count:
            return
        pieces = (0, 4, 7, 11)[count]
        start = rng(-.25, .21)
        for i in range(pieces):
            angle = start + tau*(i+rng(-.31, .31))/pieces
            lift = sin(angle)
            reach = rng(.61, 1.02)
            u = cos(angle)*reach
            v = lift*reach
            # More space between the scallops at the cap. The evaporating
            # edge below the condensation line tears away in narrower strokes.
            size = rng(.21,.46) * (.75+.31*lift if lift < 0 else 1)
            small = min(w, h)*size
            if small < .046:
                continue
            roll = max(0, 1-u*u-v*v)**.5
            cx = x + w*(u+turn*max(v,0))
            cy = y + h*v*(1. if lift>0 else .84)
            cz = z + d*(roll*rng(.76,1.12)+.06)
            lean = turn*.5 + rng(-.15,.15)
            self.turret(cx,cy,cz,w*size*rng(.85,1.25),h*size*rng(.78,1.19),
                        d*size*rng(.85,1.2),lean,count-1)

    def shelf(self, x, y, z, width, height, lean):
        """A flat base with sunlit shoulders. Stitch it to the adjacent bank."""
        rng = self.rng.uniform
        self.turret(x,y,z,width*.89,height*.59,height*.84,lean,2)
        for i in range(9):
            t = -1+(i+rng(-.43,.43))*.25
            w = width*rng(.12,.33)
            h = height*rng(.62,1.41)*(1-.56*abs(t))
            self.turret(x+t*width,y+h*.62,z+rng(-1.,1.3),
                        w,h,h*rng(.63,1.13),lean,2)

    def compose(self):
        # Bearings are measured from the morning sun, in degrees. Preserve
        # clear openings at the two crossings of the horizon and through
        # the centre of the rings. The large turrets have individual profiles.
        for form in [
            (17, 4, -1, 14, 5, -.21), (47, 4, 1, 25, 7.1, .3),
            (65, 6, -.3, 17, 5, -.26), (96, 2, -4, 21, 3.2, -.33),
            (126, 4, .2, 23, 5.4, .06), (152, 4.6, 1, 14, 6.1, .36),
            (198, 4, -1, 12, 4.4, .25), (210, 5, .2, 17, 5.6, .19),
            (232, 4, -3, 14, 4, -.08), (248, 4, .1, 17, 6.2, -.4),
            (300, 4.3, .1, 11, 3.7, -.38), (315, 5, 1, 25, 8.2, .38),
            (338, 4, -1.5, 16, 4, .22)
        ]:
            self.shelf(*form)
        # From right above the strait, round via the industrial headland
        # to the tallest thunderhead above the north-east mountains.
        for form in [
            (40, 15, .6, 9.3, 10, 8, -.29), (37.2, 24.2, .5, 6.6, 5, 5, -.23),
            (50, 13.6, 1, 7.7, 5.8, 5.8, .41), (44, 16, 4, 5.8, 5.6, 5.5, -.28),
            (34, 12, 4, 4.5, 4.1, 5.2, .14), (58, 10, 4, 6.2, 6.1, 4.6, .23),
            (68, 13.4, -.4, 6.7, 4.8, 5.1, -.43), (71.7, 10.6, 3, 4.1, 4.4, 4.2, -.22),
            (125, 14, -.8, 8.3, 7.9, 7.7, .27), (131, 20, -.6, 6.3, 9.3, 6.1, -.13),
            (136, 21, 2.3, 3.8, 4, 3.7, .19), (130, 16, 4, 6.9, 5.6, 6.6, .22),
            (143, 12, 1.1, 8, 5.7, 5.4, -.15), (157, 12, -.1, 6.3, 4.3, 5, -.16),
            (206, 20, .5, 8.3, 10.1, 7.9, -.24), (203.5, 26.1, -.3, 6.7, 6.1, 6, -.25),
            (200, 23, .8, 4.9, 6.5, 5, .08), (194, 11, .1, 4, 2.6, 3.4, .19),
            (210.5, 18, 3.1, 7.6, 6.1, 6.1, -.19), (202, 15.2, 4, 6.1, 6, 6, .32),
            (217.6, 14, 2.3, 5.1, 4.4, 5, .34), (210, 10.1, 7.7, 7.3, 4.5, 4.3, .29),
            (222, 11, 4.4, 4.7, 3.2, 3.4, .21),
            (238, 14, -2, 8, 6.3, 6.9, -.21), (248.8, 19, -1.4, 6.3, 6.2, 6.3, .25),
            (250, 15, .4, 6.1, 6.9, 6, .31), (243.5, 12, 4.7, 8.3, 5, 5.1, -.22),
            (258.2, 11.5, -.1, 5.1, 5.7, 4.9, .32),
            (300, 12.1, .5, 6.1, 4.4, 4.7, .33), (311, 22, -.1, 11.8, 12.6, 9.8, .11),
            (312.3, 32.1, 1.1, 10.8, 9.7, 8, -.31), (309, 38.9, -.3, 7.8, 4.9, 5, -.25),
            (305.8, 24.1, 3.8, 6.3, 6.8, 6.7, -.31), (314, 18, 4, 8.1, 6.3, 8, .29),
            (321, 21.1, -.4, 7, 8, 7, .27), (326, 15, 2.3, 7.2, 6.7, 6.7, .12),
            (333, 12, 3.1, 7.6, 4.6, 4.7, -.31)
        ]:
            self.turret(*form)
        # Foreground shelves curl across the body of a tower. The thin
        # bevels take light even when the tower is in silhouette.
        for form in [
            (38,12,8.5,7.2,1.45,.13),(46,8.5,10.1,9.9,2.9,-.19),
            (133,10.4,9.5,10.8,2.3,.17),(204,12.2,9.1,10,1.9,-.22),
            (209,19.4,8.6,5.4,1.55,.18),(242,9.1,8.4,7.3,2.3,-.11),
            (312,9.5,10.6,9.8,3.1,.32),(307,21.1,10.1,6.1,1.8,-.22),
            (319,15.1,9.6,7.9,2.3,.32)
        ]:
            self.shelf(*form)
        # Wisps and detached scud. Leave irregular gaps of clear sky
        # between groups rather than filling the circle with small flecks.
        rng = self.rng.uniform
        for x in range(0,360,4):
            self.turret(x+rng(-1,1),rng(.5,2.7),-5,rng(2.3,5.1),rng(.6,2.7),rng(1,3),0.,2)
        for x0,y0,w0 in [
            (13,15,5),(29,20,4),(60,17,2.1),(84,12,4),
            (112,14,5),(146,18,6),(163,19,4),(198,15,7),
            (211,24,2.4),(235,8,6.1),(256,16,4),(277,12,3.1),
            (300,21,3.9),(315,30,5.8),(332,20,3.2),(350,13,3.3)
        ]:
            for i in range(7):
                x = x0 + rng(-w0,w0)*1.2
                y = y0 + rng(-2,4)
                width = w0*(.93 if not i else rng(.05,.48))
                self.turret(x,y,12+rng(-.1,1.9),width,rng(.048,.19)*width,
                            .31*width,rng(-.21,.29),2 if width>1 else 1)

    def paint(self):
        self.compose()
        rng = np.random.default_rng(885)
        h, w = self.relief.shape
        u, v = (np.arange(w,dtype='f')+.5)/w, (np.arange(h,dtype='f')[:,None]+.5)/h
        # Stretch the pigment into soft curls at full scale, then break
        # the boundary with shorter, drier strokes. Preserve the back seam.
        a = u + noise(rng,u,v,62,19,5,.48)*.00151
        b = v + noise(rng,u,v,54,24,5,.49)*.00513
        x = a + noise(rng,a,b,246,78,4,.47)*.00049 - .5/w
        y = b + noise(rng,a,b,144,132,4,.50)*.00216 - .5/h
        c = sample(self.opacity,x,y)
        mass = sample(self.relief,x,y)
        coverage = smooth(c*3.9)
        opacity = coverage*(.56+.44*smooth(c*1.56))
        del x, y, a, b, c
        mass = diffusion(mass,1)
        b1 = diffusion(mass,3)
        b2 = diffusion(mass,9)
        b3 = diffusion(mass,20)
        b4 = diffusion(mass,46)
        slope = mass*.14+b1*.30+b2*.31+b3*.25
        # Differentiate across the back seam as well. Latitude, unlike
        # longitude, is bounded and has two clear margins.
        down = np.gradient(slope,axis=0)
        right = .5*(np.roll(slope,-1,axis=1)-np.roll(slope,1,axis=1))
        inv = 1./np.sqrt(right*right+down*down+(1.38/self.scale)**2)
        light = .51 + .18*np.tanh((mass-b2)*1.8) + .19*np.tanh((b1-b3)*.88) + .11*np.tanh((b2-b4)*.33)
        light = np.where(coverage>.001,light,.51)
        save_channels("cumulus",opacity,.5-.5*right*inv,.5+.5*down*inv,light)
        del slope, right, down, inv, light
        # At half resolution keep the large planes separate from the brush.
        # The loft is used to trace the changing solar angle, the two washes
        # impart a luminous edge to thin vapour and colour to deep recesses.
        loft = (b1+12)/33
        fine = diffusion(coverage,9)
        wide = diffusion(diffusion(coverage,37),48)
        pocket = .5+.5*np.tanh((b2-b4)*.58)
        def half(field):
            return .25*(field[::2,::2]+field[::2,1::2]+field[1::2,::2]+field[1::2,1::2])
        save_channels("loft",half(loft),half(fine),half(wide),half(pocket))


class TradeClouds:
    """Sculpt the low, moving layer in metres on a doubly periodic slab.

    The long axis of each island lies across the wind. A plumeless lane
    over the Sanctum divides the banks, with much finer slots for shafts
    along the edges. The four channels carry extinction, depth, brush
    modelling on the underside and light admitted through local breaks.
    """
    extent = 3072
    size = 2560

    def __init__(self):
        self.rng = random.Random(71216)
        self.volume = np.zeros((self.size, self.size), dtype='f')
        self.lanes = np.zeros_like(self.volume)

    def lobe(self, x, z, width, span, height, angle, cut=False):
        scale = self.size/self.extent
        a, b = cos(angle), sin(angle)
        rx = int(np.hypot(width*a, span*b)*scale+2)
        rz = int(np.hypot(width*b, span*a)*scale+2)
        u, v = x*scale+self.size*.5, z*scale+self.size*.5
        cols = int(u)+np.arange(-rx, rx+1)
        rows = int(v)+np.arange(-rz, rz+1)
        ix = np.ix_(rows % self.size, cols % self.size)
        x = ((cols+.5-u)/scale).astype('f')
        z = ((rows+.5-v)/scale).astype('f')[:, None]
        r = ((x*a+z*b)/width)**2 + ((z*a-x*b)/span)**2
        value = np.sqrt(np.maximum(1-r, 0))*height
        target = self.lanes if cut else self.volume
        # Don't weld the fine relief into an undifferentiated blob.
        old = target[ix]
        feather = min(14., height*.43)
        join = np.maximum(feather-np.abs(old-value), 0)**2/(4*feather)
        target[ix] = np.maximum(value, old)+np.minimum(join, old*value*.01)

    def raft(self, x, z, width, span, slope):
        rng = self.rng.uniform
        a, b = cos(slope), sin(slope)
        h = min(115., (width*span)**.5*.64+9.)
        # Leave a ragged margin of independent turrets around a bank,
        # strongest at the upwind end and torn into scraps at the lee.
        side = random.Random(int(x*123.1+z*7.3))
        width *= .87
        span *= .81
        for i in range(9):
            u, v = rng(-.8,.8), rng(-.46,.46)
            w = width*rng(.18,.45)
            d = span*rng(.47,.82)
            if i==0:
                u, v, w, d = 0., 0., width*.66, span*.56
            cx = x+u*width*a-v*span*b
            cz = z+u*width*b+v*span*a
            depth = h*rng(.67,1.24)*(1.-abs(u)*.37)
            turn = slope+rng(-.2,.2)
            self.lobe(cx,cz,w,d,depth,turn)
            for j in range(14):
                t = (j+rng(-.4,.4))*tau/14.
                q = w*rng(.61,1.16)*cos(t)
                r = d*rng(.69,1.11)*sin(t)
                size = rng(.13,.48)
                self.lobe(cx+q*a-r*b,cz+q*b+r*a,w*size,d*size*rng(.71,1.1),
                          depth*size*rng(.61,1.44),turn+rng(-.43,.43))
        for k in range(9):
            u = side.uniform(-1.19, 1.19)*width
            v = side.uniform(-1.2,1.2)*span
            if abs(v)<span*.45:
                u *= 1.26
            cx = x+u*a-v*b
            cz = z+u*b+v*a
            w = side.uniform(.086,.31)*width
            d = side.uniform(.09,.32)*span
            for j in range(12):
                f = side.uniform(.21,.83)
                px = cx+w*side.uniform(-.94,.94)
                pz = cz+d*side.uniform(-.94,.94)
                self.lobe(px,pz,w*f,d*f,(w+d)*.57*f,slope+.25)
        for _ in range(12):
            u, v = rng(-1.26,1.26)*width, rng(-1.53,1.29)*span
            size = rng(4.,14.)
            self.lobe(x+u*a-v*b,z+u*b+v*a,size*rng(1.,3.),size*.5,size*rng(.51,1.7),slope)

    def paint(self):
        # The northerly chain runs past the midday sun, with open water
        # behind the airship and a succession of sun breaks above the quays.
        for form in [
            (-1414,-557,248,112,-.52),(-1010,-330,211,162,.2),
            (-661,-543,265,152,-.24),(-385,-446,131,89,-.44),
            (-225,-271,260,112,.48),(-104,-575,118,209,.38),
            (229,-487,194,92,-.38),(455,-318,193,142,-.46),
            (794,-558,317,142,.38),(1168,-324,200,67,.21),
            (-1224,-966,224,184,-.21),(-686,-1145,328,118,-.04),
            (-334,-978,129,52,.17),(201,-1129,184,118,-.19),
            (709,-993,239,109,-.04),(1283,-1187,434,155,-.22),
            (-833,-55,173,62,.15),(-454,105,247,114,.6),
            (75,79,165,65,-.31),(665,79,201,124,.17),
            (1121,141,328,131,-.35),(-1353,203,145,73,.26),
            (-890,464,303,161,-.49),(-156,643,402,193,.03),
            (418,406,226,83,-.62),(726,698,260,121,.11),
            (1352,511,192,134,.67),(-1333,916,218,146,-.66),
            (-858,1134,322,142,.29),(-523,1006,183,72,-.41),
            (196,1211,349,188,.37),(972,1047,279,108,-.54),
            (1442,1472,275,143,.19),(-260,1464,161,78,-.44)
        ]:
            self.raft(*form)
        for form in [
            (-132,-367,45,129,.35),(-197,-285,13,92,.77),
            (-116,-652,39,155,-.18),(-533,-508,28,118,.54),
            (294,-486,44,98,.97),(381,-351,19,111,.23),
            (782,-467,41,123,-.55),(841,-471,20,131,-.88),
            (-953,-270,29,151,-.34),(112,10,33,68,.29)
        ]:
            x,z,w,d,t = form
            self.lobe(x,z,w,d,1.41,t,True)
        r = np.random.default_rng(9931)
        u = (np.arange(self.size, dtype='f')+.5)/self.size
        v = u[:,None]
        # Coarse advection first, then individual wisps on the displaced
        # shape. Sampling wraps here as it will in all three render passes.
        twist = noise(r,u,v,27,29,5,.51)
        x = u + .0056*noise(r,u,v,37,36,6,.48)
        y = v + .0055*twist
        flick = noise(r,x,y,153,222,4,.56)
        x += .0017*flick-.5/self.size
        y += .0013*noise(r,x,y,174,217,4,.56)-.5/self.size
        depth = sample(self.volume,x,y)
        depth *= smooth(1.-sample(self.lanes,x*.68+u*.32,y*.68+v*.32))
        body = smooth((depth+.8+1.4*flick)/36.)
        body *= smooth(depth*.55)
        small = diffusion(depth,2)
        wash = diffusion(small,10)
        bed = diffusion(wash,22)
        light = .5+.14*np.tanh((depth-small)*.64)+.198*np.tanh((small-wash)*.14)
        light += .121*np.tanh((wash-bed)*.11)+.054*flick
        # Diluted light on the blue side. A gap between two large clouds
        # transmits more visible shafts than a fleck in the clear sky.
        edge = diffusion(body,7)
        local = diffusion(edge,33)
        surround = diffusion(diffusion(local,86),91)
        beam = (1.-body)*(.46*edge+.47*local+.91*surround)
        save_channels("trade",body,depth/141.,np.where(depth>.05,light,.5),beam)


def high_wind():
    rng = np.random.default_rng(7277)
    w = 1024
    u = (np.arange(w,dtype='f')+.5)/w
    v = u[:,None]
    a = noise(rng,u,v,5,5,6)
    b = noise(rng,u,v,5,5,6)
    x, y = u+.036*a,v+.031*b
    wisps = noise(rng,x,y+.014*a,5,49,4)
    high = noise(rng,x,y,6,9,5)
    save_channels("wind",a*.24+.5,b*.24+.5,wisps*.22+.5,high*.22+.5)


if __name__ == '__main__':
    Cumulus().paint()
    high_wind()
    TradeClouds().paint()
