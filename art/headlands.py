"""The six seaward streets end in walkable destinations, not backdrop geometry.

The approach and plaza share their cross sections with Godot. All major scenery
sits outside the guardrails so the entire marked pavement is usable by a tank.
"""
from math import atan2, cos, pi, sin, tau
from random import Random

from mathutils import Vector

import geometry as g
import planting
from atelier import Face
from marquee import kana, logo
from sandbank import shore

# District, direction from its centre, elevation change, map name, sign, tint.
STOPS = {
    'orbit': ('millennium', (0, -1), 3.2, '星轨天文台', 'ORBIT  /  01', '+4fecff'),
    'dunes': ('abydos', (0, 1), 1.2, '落日沙洲', 'SUNSET  /  02', '+ff9e52'),
    'market': ('gehenna', (-1, 0), 1.8, '赤炉夜市', 'MARKET  /  03', '+ff644e'),
    'garden': ('trinity', (1, 0), -2.4, '风琴花园', 'GARDEN  /  04', '+ff9ed2'),
    'vault': ('eridu', (0, -1), -3.0, '零号机房', 'ARCHIVE  /  05', '+7affbd'),
    'relay': ('eridu', (1, 0), 2.8, '潮汐中继塔', 'RELAY  /  06', '+bb99ff'),
}
STEEL, DARK, WHITE = '657d99', '243553', 'fff6dd'
GOLD, COPPER, LAMP = 'f4c578', 'bd6a4a', '+ffe1a1'


def bridge(n, smooth=True, closed=True):
    """Connect two cross sections; keep curved strips smooth and lips crisp."""
    faces = []
    for i in range(n if closed else n-1):
        j = (i+1) % n
        if smooth:
            faces.extend([(i,i+n,j+n), (i,j+n,j)])
        else:
            faces.append((i,i+n,j+n,j))
    return faces


class Headland:
    def __init__(self, code, centers, sea):
        area, (dx, dz), rise, name, sign, tint = STOPS[code]
        x, y, z, radius = centers[area]
        self.code = code
        self.dx, self.dz = dx, dz
        self.angle = atan2(dx, dz)
        self.x, self.y, self.z = x+dx*radius, y+rise, z+dz*radius
        self.tint, self.sign = tint, sign
        self.sea = sea
        self.airspace = []
        rows = []
        for i in range(22):
            t = min(1., i/10.)
            height = y + rise * t*t*(3-2*t)
            half = 5.58+12*min(1., max(0., (i-8)/4))
            rows.append([self.x+dx*4*i, round(height, 5), self.z+dz*4*i, dz, -dx, round(half, 3)])
        self.data = dict(area=area, name=name, samples=rows, stop=16)

    def at(self, u, d, h):
        return self.x+self.dx*d+self.dz*u, self.y+h, self.z+self.dz*d-self.dx*u

    def hull(self, u, d, h, w, length, height):
        """Flight camera volumes; walking and driving use the original atlas."""
        x,y,z = self.at(u,d,h)
        width,depth = (w,length) if self.dz else (length,w)
        self.airspace.append([round(v,3) for v in (x,y,z,width,height,depth)])

    def box(self, u, d, h, w, length, height, color, turn=0.):
        g.box(*self.at(u,d,h), w,height,length,color,a=self.angle+turn)

    def bar(self, start, end, r, color, n=8):
        g.beam(self.at(*start),self.at(*end),r,color,n)

    def rod(self, start, end, r, color, top=None, n=5):
        """Tapered rib, embedded at both ends in the surrounding structure."""
        a,b = Vector(self.at(*start)),Vector(self.at(*end))
        axis = (b-a).normalized()
        x = axis.orthogonal().normalized()
        z = x.cross(axis)
        rim = [x*cos(tau*i/n)+z*sin(tau*i/n) for i in range(n)]
        final = r if top is None else top
        g.emit([a+v*r for v in rim]+[b+v*final for v in rim],bridge(n),color)

    def panel(self, pts, tint, double=False):
        # Two coincident polygons sharing all indices are collapsed on GLB
        # tessellation. A separate reverse side preserves the painted lining
        # of a canopy from below and the little pennants from either street.
        xyz = [self.at(*p) for p in pts]
        g.emit(xyz,[tuple(range(len(pts)))],tint)
        if double:
            g.emit(xyz[::-1],[tuple(range(len(pts)))],tint)

    def turn(self, u, d, profile, n=32, smooth=True):
        """Revolve a cut profile from foot to crown, with a colour per band.

        A horizontal return in the profile forms a physical top or soffit.
        """
        prev = None
        for h,r,*tint in profile:
            rim = [self.at(u+r*cos(tau*i/n),d+r*sin(tau*i/n),h) for i in range(n)]
            if prev is not None:
                g.emit(prev+rim,bridge(n,smooth),color)
            prev = rim
            if tint:
                color = tint[0]

    def pole(self, u, d, h, r, length, color, top=None, n=16):
        g.cylinder(*self.at(u,d,h),r,length,color,n,top)

    def face(self, u, d, h, word, size, color=WHITE):
        g.text(*self.at(u,d,h),word,size,color,self.angle+pi)

    def frontage(self, u, d, turn=pi):
        x,_,z = self.at(u,d,0)
        return Face(x,z,self.angle+turn)

    def plant(self, u, d, h, model, *opts):
        # Street plantings are made with their roots at Y=0. Shift only
        # their new vertices, keeping the whole promontory in one batch.
        x,y,z = self.at(u,d,h)
        first = len(g.verts)
        model(x,z,*opts)
        for j in range(first,len(g.verts)):
            a,b,c = g.verts[j]
            g.verts[j] = a,b,c+y

    def rails(self, rows, at, side):
        for h,r,c in [(.12,.14,WHITE),(.59,.04,self.tint),(.94,.082,DARK)]:
            # Continuous tube; every section shares the collision deck normal.
            rings,faces = [],[]
            for row in rows:
                if rings:
                    offset = len(rings)-6
                    faces += [tuple(v+offset for v in f) for f in bridge(6)]
                for j in range(6):
                    a = tau*j/6
                    rings.append(at(row,side*row[5]+r*cos(a),h-r*sin(a)))
            g.emit(rings,faces,c)
        for i,row in enumerate(rows[:-1]):
            y = row[1]-self.y
            self.rod((side*row[5],4*i,y),(side*row[5],4*i,y+.96),.074,DARK)

    def approach(self, at, strip, asphalt, yellow):
        rows = self.data['samples']
        for side in [-1,1]:
            self.rails(rows,at,side)
        for i,(a,b) in enumerate(zip(rows,rows[1:])):
            w,v = a[5], b[5]
            # Textured plaza with a turn-around apron and an open central lane.
            paint = {'orbit':'bacbd4','dunes':'f1cf8c','market':'657d99',
                     'garden':'e1cdb4','vault':'657d99','relay':'d99861'}[self.code]
            strip(a,b,-w,w,-v,v,0,asphalt if i<12 else paint)
            strip(a,b,w,-w,v,-v,-.58,STEEL)
            for side in (-1,1):
                edge, other = side*w, side*v
                strip(a,b,*sorted((edge,edge-.26*side)),*sorted((other,other-.26*side)),.017,WHITE)
                # A closed deck fascia, inset light and tubular steel handrail.
                for lo,hi,c in [(-.58,-.34,DARK),(-.34,.05,STEEL),(.05,.21,WHITE)]:
                    corners=[at(a,edge,lo),at(a,edge,hi),at(b,other,hi),at(b,other,lo)]
                    g.emit(corners[::side],[(0,1,2,3)],c)
                if i<12:
                    strip(a,b,side*.11-.044,side*.11+.044,side*.11-.044,side*.11+.044,.014,yellow)
                    strip(a,b,side*4.25-.089,side*4.25+.089,side*4.25-.089,side*4.25+.089,.014,WHITE)
                if i%4==2:
                    loc = at(a,edge+side*.27,0)
                    g.cylinder(loc[0], self.sea-.8, loc[2],.63, loc[1]-self.sea+.41,STEEL,9,.51)
                    g.cylinder(loc[0], loc[1]-.47, loc[2],.19,3.72,DARK,8,.11)
                    g.cylinder(loc[0], loc[1]+3.2, loc[2],.22,.67,self.tint,8)
                    g.cylinder(loc[0], loc[1]+3.87, loc[2],.25,.13,DARK,8,.19)
                    g.beam(at(a,edge,-.69),at(a,0,-.69),.44,DARK,6)
        # The final fence is aligned with the physical end cap.
        for u in range(-16,17,4):
            self.pole(u,84,0,.081,1.04,STEEL)
        for h,r,c in [(.16,.17,WHITE),(.62,.05,self.tint),(.97,.095,DARK)]:
            self.bar((-17.58,84,h),(17.58,84,h),r,c)
        base=.75*rows[6][1]+.25*rows[7][1]-self.y
        for side in (-1,1):
            self.box(5.92*side,25,3.1+base*.5,.57,.72,7-base,DARK)
            self.box(5.92*side,24.6,3.52+base*.5,.21,.14,4.8-base,self.tint)
            self.box(5.92*side,25,base+.48,.74,.84,1.81,STEEL)
            self.rod((5.92*side,25,4.4),(4.76*side,25,5.72),.133,STEEL)
            self.hull(5.92*side,25,base-.35,.67,.78,7.27-base)
            for i in range(5):
                self.box(13.6*side,52+i*6,.021,5.3,.124,.03,WHITE,.27*side)
        self.box(0,25,6.31,12.63,.72,1.54,DARK)
        self.box(0,24.6,5.65,12.64,.12,.13,self.tint)
        self.box(0,25,7.17,12.91,.97,.19,STEEL)
        self.hull(0,25,5.54,12.91,.97,1.73)
        self.face(0,24.61,6.48,self.sign,1.01)
        # Flat inlays leave the court clear and read from an aerial camera.
        for r,c in [(7.27,WHITE),(7.03,self.tint),(5.55,WHITE)]:
            self.turn(0,64,[(.029,r+.055,c),(.029,r-.055)],80)
        for i in range(48):
            a = i*tau/48
            w = .7 if i%6==0 else .23
            self.panel([(r*cos(a)-k*sin(a),64+r*sin(a)+k*cos(a),.029)
                        for r,k in [(6.29+w/2,-.062),(6.29-w/2,-.062),
                                    (6.29-w/2,.062),(6.29+w/2,.062)]],WHITE)
        if self.code=='dunes':
            g.batch('Approach_SUNSET',smooth=True)
            return
        self.shelf()
        g.batch('Approach_'+self.sign.split(' ')[0],smooth=True)

    def shelf(self):
        """Layered retaining wall and fenders, fully enclosed under the pier."""
        c = {'garden':'ebddcf','orbit':'bacbd4','market':'b4724c',
             'vault':'495e78','relay':'495e78'}[self.code]
        self.box(0,101,-1.01,61,34,2.02,STEEL)
        self.box(0,101,.039,60.34,33.87,.078,c)
        self.box(0,101,-1.84,61.16,34.15,.44,DARK)
        self.box(0,101,-.32,61.29,34.24,.36,WHITE)
        self.box(0,101,-2+(self.sea-self.y)*.5,54,28,self.y-self.sea+.42,DARK)
        self.hull(0,101,-2.04,61,34,2.13)
        self.hull(0,101,self.sea-self.y,54,28,self.y-self.sea)
        for side in [-1,1]:
            self.box(side*21.4,65.77,-.68,7.28,36.46,1.36,c)
            self.hull(side*21.4,65.77,-1.36,7.28,36.46,1.36)
            self.box(side*25.01,65.78,-.66,.26,36.44,.24,WHITE)
            self.box(side*29.68,101,.22,.48,33.8,.41,WHITE)
            for d in [52,64,77]:
                self.pole(20*side,d,self.sea-self.y-1,.87,self.y-self.sea+.77,DARK)
                self.rod((20*side,d,-4),(24.2*side,d,-.92),.24,STEEL)
            for d in [88,95,102,109,116]:
                self.box(side*30.37,d,-1.22,.71,1,2.62,DARK)
                self.box(side*30.37,d,-.27,.83,1.04,.52,GOLD)
            for i in range(7):
                self.box(8.63*(i-3),101+side*16.93,-1.14,1.04,.82,2.35,DARK)
                self.box(8.63*(i-3),101+side*16.93,-.15,1.07,.84,.28,GOLD)
        self.box(0,117.54,.22,59.13,.48,.41,WHITE)

    def orbit(self):
        # The shallow drum overhangs the north edge of the deck. Buttresses
        # descend to the campus hillside instead of leaving the drum afloat.
        frost,mint = 'd7edff','5dc4dc'
        self.hull(0,104,-2.1,32.1,32.1,8.91)
        self.hull(0,104,6.7,26.48,26.48,6.62)
        self.hull(0,104,13.2,20.22,20.22,4.87)
        self.hull(0,104,17.84,11,11,1.36)
        self.turn(0,104,[(-15.1,15.72,STEEL),(-2.6,15.72,STEEL),(-.79,17.89,DARK),
                         (.11,18.12,WHITE),(.54,18.12,frost),(.54,17.83,'4785b2'),
                         (2.54,17.83,DARK),(2.54,18.16,STEEL),(2.91,18.16,WHITE),
                         (2.91,17.12,WHITE),(3.51,17.12,DARK),(3.51,16.68,'4785b2'),
                         (5.67,16.68,DARK),(5.78,16.94,self.tint),(5.96,16.94,STEEL),
                         (6.38,17.23,WHITE),(6.38,15.27,DARK),(6.77,15.12,mint),
                         (6.97,15.12,STEEL),(6.97,13.82)],56,False)
        for j in range(32):
            a = tau*j/32
            self.box(17.97*sin(a),104+17.97*cos(a),1.51,.36,.53,2.48,WHITE,a)
            self.box(16.69*sin(a),104+16.69*cos(a),4.53,.136,.25,2.37,frost,a)
            if j%2==0:
                self.box(17.73*sin(a),104+17.73*cos(a),-.75,.97,1.52,1.82,STEEL,a)
        self.box(0,86.02,2.86,16.12,1.42,1.69,DARK)
        self.box(0,86.04,3.78,16.64,1.79,.23,frost)
        self.face(0,85.21,2.95,'MILLENNIUM   SCIENCE   CLUB',.88,'+45dae5')
        self.hull(0,86.67,0,16.63,3.61,3.91)
        self.box(0,85.87,1.08,5.55,1.02,2.18,'356988')
        for s in [-1,1]:
            self.box(s*7.46,86.91,1.87,.43,3.77,3.74,WHITE)
            self.box(s*6.27,86.91,1.87,.17,3.73,3.74,mint)
            self.box(s*2.73,85.83,1.04,.36,1.23,2.08,WHITE)
            self.box(s*.153,85.31,1.04,.11,.16,2.08,DARK)
        self.observatory()
        self.meridian()
        for s in [-1,1]:
            for i,d in enumerate([54,64,74]):
                u=21.13*s
                self.hull(u,d,0,3.03,3.38,4.53)
                self.pole(u,d,0,1.77,.32,STEEL)
                self.pole(u,d,.32,1.64,.19,WHITE)
                for j in range(3):
                    a = j*tau/3
                    self.rod((u+1.12*cos(a),d+1.12*sin(a),.46),(u,d,2.34),.135,DARK,.09)
                self.pole(u,d,2.15,.46,.4,mint)
                self.pole(u,d,2.55,.26,.57,STEEL)
                def scope(t):
                    return u-s*t*.64,d-t*.59,3.16+t*(.42+i*.06)
                for start,end,r,c in [(-1.29,-.76,.18,DARK),(-.76,1.26,.45,WHITE),
                                      (-.06,.31,.48,DARK),(1.25,1.88,.56,DARK),
                                      (1.81,1.93,.59,mint),(1.92,1.96,.43,self.tint)]:
                    self.bar(scope(start),scope(end),r,c,10)
            # Sun trackers flanking the instrument building.
            for j in range(3):
                x,d = s*26.1,90.9+j*10
                self.hull(x,d,0,6.98,8.48,3.71)
                self.pole(x,d,0,.51,1.94,STEEL,n=8)
                def panel(a,b,h=0):
                    return x+a,d+b,2.13+b*.365+h
                for i in range(4):
                    for k in range(4):
                        a,b=-3.4+1.7*i,-4.22+2.11*k
                        self.panel([panel(a,b),panel(a,b+2.07),panel(a+1.67,b+2.07),
                                    panel(a+1.67,b)],'203457',True)
                        self.rod(panel(a,b,.021),panel(a,b+2.1,.021),.032,mint)
                for end in [-3.4,3.4]:
                    self.rod(panel(end,-4.23),panel(end,4.23),.112,WHITE)
                for end in [-4.23,0.,4.23]:
                    self.rod(panel(-3.41,end),panel(3.41,end),.096,WHITE)

    def observatory(self):
        # Equatorial rails and open wind shutters are swept over the same
        # ellipsoid. At the zenith the cable channel closes over the tube.
        def point(x,z,h):
            return (.874*x-.486*z,104.-.486*x-.874*z,h)
        def dome(a,t,r=14.59):
            return point(r*sin(a),r*cos(a)*cos(t),6.81+.815*r*cos(a)*sin(t))
        slit = .167
        def shell(a,b,s,e,tint,r=14.59):
            n = max(1,round(22*(e-s)/pi))
            # Traverse the meridian from back to front for outward normals.
            def meridian(k):
                return [self.at(*dome(k,e-(e-s)*i/n,r)) for i in range(n+1)]
            if abs(cos(a))<1.e-6:
                # All longitudes share one vertex at a pole.
                g.emit([self.at(*dome(a,s,r))]+meridian(b),[(0,i+1,i+2) for i in range(n)],tint)
            elif abs(cos(b))<1.e-6:
                g.emit(meridian(a)+[self.at(*dome(b,s,r))],[(i,n+1,i+1) for i in range(n)],tint)
            else:
                g.emit(meridian(a)+meridian(b),bridge(n+1,True,False),tint)
        for side in [-1,1]:
            for j in range(10):
                a = slit+(pi*.5-slit)*j/10
                b = slit+(pi*.5-slit)*(j+1)/10
                shell(*sorted((a*side,b*side)),0,pi,'d7edff' if j%3 else 'ccdfec')
                for k in range(19):
                    t = k*pi/19
                    self.rod(dome(a*side,t),dome(a*side,t+pi/19),.142 if j==0 else .061,
                             DARK if j==0 else '94b2cb')
            for k in range(16):
                t,end = k*.118,(k+1)*.118
                self.rod(dome(side*.205,t,14.76),dome(side*.205,end,14.76),.27,STEEL)
                self.rod(dome(side*.205,t,15.02),dome(side*.205,end,15.02),.073,self.tint)
                self.panel([dome(side*slit,t),dome(side*slit,end),dome(side*slit,end,12.2),
                            dome(side*slit,t,12.2)],DARK,True)
        for k in range(4):
            a = slit*(.5*k-1.)
            shell(a,a+.5*slit,1.8,pi,'ccdfec')
            shell(a,a+.5*slit,0.,1.85,DARK,12.42)
            self.panel([dome(a,1.8),dome(a+.5*slit,1.8),dome(a+.5*slit,1.8,12.16),
                        dome(a,1.8,12.16)],STEEL,True)
        # Finder scope, segmented instrument barrel and gold annular baffles.
        def scope(t,x=0,y=0):
            return point(x,.813*t-.582*y,7.16+.582*t+.813*y)
        for lo,hi,r,c in [(9.8,15.26,1.96,DARK),(15.24,17.91,1.69,STEEL),
                          (17.91,23.48,1.58,'d7edff'),(23.42,25.28,1.99,DARK),
                          (25.23,26.31,2.22,WHITE),(26.26,26.44,2.25,GOLD),
                          (26.44,26.53,2.07,DARK),(26.53,26.59,1.8,'1b627b'),
                          (26.59,26.65,1.49,self.tint),(26.65,26.68,1.24,'5f99c8')]:
            self.bar(scope(lo),scope(hi),r,c,24)
        for i in [17.88,18.53,21.64,22.42,23.13]:
            self.bar(scope(i),scope(i+.19),1.76,DARK,20)
        for j in range(8):
            a=tau*j/8
            self.rod(scope(15.,1.78*cos(a),1.78*sin(a)),
                     scope(23.85,1.78*cos(a),1.78*sin(a)),.084,STEEL)
        self.bar(scope(16,0,1.96),scope(22,0,1.96),.24,DARK,9)
        self.bar(scope(21,0,1.96),scope(22.23,0,1.96),.31,GOLD,9)
        for j in range(5):
            self.hull(*scope(12.64+3*j,0,-2.39),5.08,6.09,4.98)

    def meridian(self):
        def arc(t,r,d=102):
            return cos(t)*r,d,2+sin(t)*r
        for j in range(56):
            a,b=pi*j/56,pi*(j+1)/56
            for r,d,w,c in [(21.94,101.72,.132,STEEL),(21.94,102.28,.132,STEEL),
                            (21.25,102,.076,self.tint)]:
                self.rod(arc(a,r,d),arc(b,r,d),w,c)
            self.panel([arc(a,21.94,101.72),arc(a,21.94,102.28),
                        arc(b,21.94,102.28),arc(b,21.94,101.72)],WHITE,True)
            self.rod(arc(a,21.93,101.77),arc(a,21.22 if j%4 else 20.53),.064,
                     STEEL if j%4 else GOLD)
            if j%4==0:
                self.rod(arc(a,21.93,102.27),arc(a,21.24),.073,STEEL)
            x,d,h=arc((a+b)/2,21.7)
            self.hull(x,d,h-1.01,1.84,1.09,2.04)
        for side in [-1,1]:
            self.box(21.72*side,102,1.06,2.16,3.36,2.12,STEEL)
            self.box(21.72*side,102,2.12,2.39,3.51,.36,WHITE)
            self.hull(21.72*side,102,0,2.38,3.51,2.35)

    def dunes(self):
        self.sandbar()
        self.lighthouse()
        self.skiff(-15.43,108)
        for s in [-1,1]:
            for u,d,size in [(20.9,54,1.06),(22.3,67,1.36),(21.1,81,1.17),(26.8,96,1.44)]:
                # The neighbouring streets use this same feathered palm.
                self.plant(s*u,d,self.sand_height(s*u,d)-.28,planting.palm,size+.045*s)
                self.hull(s*u,d,-.47,1,1,5.7*size)
            self.cabana(s*10.7,90,'e75a51')
            self.cabana(s*18.7,99.52,'29adb8')
            self.cabana(s*24.94,72.43,'f3a938')
            self.box(s*1.78,88.72,-.21,.24,9.13,.58,'b4724c')
            for i in range(6):
                self.pole(s*2.34,85+i,0,.093,1.19,'b4724c',n=7)
                if i:
                    self.rod((s*2.34,84+i,1.03),(s*2.34,85+i,1.03),.034,WHITE)
        for i in range(9):
            self.box(0,84.7+i*.996,.124,4.3,.94,.16,'db985a')
        self.hull(0,89,.01,5,8,.21)

    def sandbar(self):
        # Radial cross-sections share the exact tidal contour with the foam
        # bake. Every slope is below the road where it passes under the deck.
        coast = shore()
        water = self.sea-self.y
        n = len(coast)
        rings = []
        for t,height,shade in [(.002,.1,'f5e1b4'),(.21,.09,'f5e1b4'),(.42,.06,'f5e1b4'),
                               (.56,.02,'f7d693'),(.66,-.08,'f7d693'),(.74,-.29,'f7d693'),
                               (.81,-.71,'f1cf8c'),(.88,-1.34,'f1cf8c'),(.954,-2.11,'e5bd8b'),
                               (1.,water,'c59875'),(1.14,water-1.39,None)]:
            ring = []
            for x,z in coast:
                u = x*t
                d = (z-404)*t+404-self.z
                ripple = (.11*sin(.37*d+.5*u)+.29*cos(.23*u-.174*d)+.24*sin(.59*d-.23*u))
                h = height+ripple*min(1,max(0,min((t-.36)*4,(1-t)*7)))
                h += .52*max(0,1-((abs(u)-27.)/7.)**2-((d-82.)/17.)**2)
                if abs(u)<18.7 and d<84.34:
                    h=min(h,-.14)
                if d>=84.34 and abs(u)<12.5:
                    h=min(h,.147)
                ring.append(self.at(u,d,h))
            if rings:
                # The outer edge runs clockwise from above, so the inner
                # section follows it in the strip to point the normals up.
                g.emit(ring+rings[-1][0],bridge(n),rings[-1][1])
            rings.append((ring,shade))
        g.emit(rings[0][0],[tuple(reversed(range(n)))],'f5e1b4')
        self.sand = [r[0] for r in rings]

        rng = Random(6388)
        for x,d in [(-35,110),(-42,98),(32,109),(19,119),(-5,124),(-28,58),(32,73)]:
            for j in range(8):
                u,v = x+rng.uniform(-3,3),d+rng.uniform(-2,2)
                r = rng.uniform(.36,1.57)
                cap = water+rng.uniform(.29,1.24)*r
                scale = [rng.uniform(.81,1.32) for _ in range(7)]
                def ledge(radius,h):
                    return [self.at(u+r*radius*k*cos(tau*i/7),
                                    v+r*.71*radius*k*sin(tau*i/7),h+.19*r*sin(i+v))
                            for i,k in enumerate(scale)]
                low,mid,top = ledge(1.41,water-.78),ledge(.94,cap-.19*r),ledge(.75,cap)
                g.emit(low+mid,bridge(7,False),'686d86')
                g.emit(mid+top,bridge(7,False),'9c93a2')
                g.emit(top,[tuple(reversed(range(7)))],'c9b4a7')
        # Salt grass in little windblown clumps, kept off the walking lane.
        for s in [-1,1]:
            for u,d in [(24,92),(19,105),(21,66),(20,79),(9,107),(22,106),
                        (19.5,84),(30,93),(24,55),(28,68),(7,113),(26,91),(5,97)]:
                for j in range(13):
                    x,z = s*u+rng.uniform(-2.4,2.4),d+rng.uniform(-1.4,1.4)
                    p = Vector(self.at(x,z,self.sand_height(x,z)-.031))
                    for k in range(4):
                        a = rng.uniform(0,tau)
                        length = rng.uniform(.15,.62)
                        tip = p+planting.radial(a)*length+planting.UP*rng.uniform(.18,.56)
                        base = planting.radial(a+pi/2)*.077
                        bent = p.lerp(tip,.58)+planting.UP*.17
                        g.emit([p+base,p-base,bent,tip],[(0,1,2),(0,2,3)],
                               '66c679' if k<2 else 'b6e772')

    def sand_height(self,u,d):
        """Barycentric placement on the same two triangles as the actual beach."""
        x,_,z = self.at(u,d,0)
        for outer,inner in zip(self.sand[1:],self.sand):
            for i in range(len(outer)):
                for a,b,c in [(outer[i-1],inner[i-1],inner[i]),(outer[i-1],inner[i],outer[i])]:
                    xu,zu,xv,zv = b[0]-a[0],b[2]-a[2],c[0]-a[0],c[2]-a[2]
                    area = xu*zv-zu*xv
                    s = ((x-a[0])*zv-(z-a[2])*xv)/area
                    t = ((z-a[2])*xu-(x-a[0])*zu)/area
                    if min(s,t,1-s-t)>=-1e-6:
                        return a[1]+(b[1]-a[1])*s+(c[1]-a[1])*t-self.y
        return self.sea-self.y

    def skiff(self,u,d):
        # A clinker-built dinghy drawn up for the night. The keel follows
        # the wet sand; inside, two worn oars lie loose across the thwarts.
        h = self.sand_height(u,d)-.27
        sections = [(-3.1,.86,.18),(-2.36,1.16,.04),(-1.09,1.33,.0),
                    (.51,1.39,.0),(1.78,1.09,.09),(2.87,.42,.29),(3.31,.042,.52)]
        self.hull(u,d,h,2.81,6.53,1.57)
        for s in [-1,1]:
            def at(row,a,b):
                z,w,rise = row
                return u+s*w*a,d+z,h+b+rise
            for first,last in zip(sections,sections[1:]):
                for a,b,k,l,c in [(.0,-.19,.64,.27,'345677'),(.64,.27,.79,.53,'31779c'),
                                  (.79,.53,.86,.69,'ffa758'),(.86,.69,.98,1.03,WHITE)]:
                    self.panel([at(first,a,b),at(last,a,b),at(last,k,l),at(first,k,l)],c,True)
                self.rod(at(first,.98,1.03),at(last,.98,1.03),.089,'85544b')
                self.rod(at(first,.89,.79),at(last,.89,.79),.032,'31779c')
            for row in sections:
                self.rod(at(row,.91,.94),at(row,.36,.11),.066,'85544b')
            self.rod((u+.58*s,d-1.89,h+.89),(u+.12*s,d+1.89,h+1.18),.06,'b4724c')
            self.box(u+.138*s,d+1.84,h+1.19,.235,.81,.088,'db985a',-.121*s)
        self.box(u,d-3.1,h+.64,1.66,.127,1.14,'31779c')
        for offset in [-1.98,-.46,1.23]:
            self.box(u,d+offset,h+.81,2.26,.53,.103,'db985a')
        self.box(u,d-.27,h+.26,1.48,4.66,.13,'b4724c')
        for j in range(4):
            x,z = u-2.8,d+(j-1.5)*2.24
            hh = self.sand_height(x,z)
            self.pole(x,z,hh-.25,.129,1.51,'b4724c',n=7)
            self.pole(x,z,hh+.94,.139,.23,WHITE,n=7)
            if j:
                self.rod((x,z-2.24,previous),(x,z-1.12,hh+.55),.029,'d99861')
                self.rod((x,z-1.12,hh+.55),(x,z,hh+.99),.029,'d99861')
            previous=hh+.99

    def cabana(self, u, d, shade):
        self.pole(u,d,-1,.072,3.91,WHITE,n=7)
        self.pole(u,d,2.94,.149,.21,GOLD,.064,9)
        self.hull(u,d,-.31,.28,.28,3.46)
        self.hull(u,d,1.82,4.7,4.7,1.18)
        for i in range(10):
            def cloth(k,r,h):
                return u+r*cos(tau*k/10),d+r*sin(tau*k/10),h
            c = shade if i%2==0 else WHITE
            self.panel([cloth(i,.04,3.06),cloth(i+1,.04,3.06),
                        cloth(i+1,1.17,2.84),cloth(i,1.17,2.84)],c,True)
            self.panel([cloth(i,1.17,2.84),cloth(i+1,1.17,2.84),
                        cloth(i+1,2.46,2.19),cloth(i,2.46,2.19)],c,True)
            self.panel([cloth(i,2.46,2.19),cloth(i+1,2.46,2.19),cloth(i+1,2.46,2.06),
                        cloth(i+.5,2.34,1.89),cloth(i,2.46,2.06)],c,True)
            self.rod(cloth(i,.02,2.78),cloth(i,2.46,2.18),.026,DARK)
        for s in [-1,1]:
            x=u+s*1.23
            self.box(x,d-.71,.41,1.04,1.5,.12,WHITE)
            self.box(x,d-.71,.49,.78,1.5,.048,shade)
            for side in [-1,1]:
                self.rod((x+side*.43,d-1.36,-.48),(x+side*.43,d+.47,.43),.055,WHITE)
                self.rod((x+side*.43,d+.31,-.48),(x+side*.43,d-1.27,.43),.055,WHITE)
            for dx,w,c in [(0,.78,shade),(-.46,.14,WHITE),(.46,.14,WHITE)]:
                self.panel([(x+dx-w/2,d,.52),(x+dx+w/2,d,.52),
                            (x+dx+w/2,d+.75,1.38),(x+dx-w/2,d+.75,1.38)],c,True)

    def lighthouse(self):
        red,rust = 'df5349','9b4345'
        self.hull(0,100,-.58,11.02,11.02,7.13)
        self.hull(0,100,6.53,8.8,8.8,8.5)
        self.hull(0,100,14.97,7.08,7.08,11.52)
        self.hull(0,100,20,9.45,9.45,2.71)
        self.hull(0,100,25.78,6.9,6.9,3.02)
        self.hull(0,100,28.4,.82,.82,4.02)
        self.turn(0,100,[(-.96,7.54,'947d80'),(.21,7.54,STEEL),(.4,7.31,WHITE),
                         (.4,6.24,STEEL),(.74,6.24,DARK),(.94,6.03,WHITE),
                         (.94,5.72,WHITE),(1.54,5.37,STEEL),(1.74,5.37,WHITE),(1.74,5.12)],48)
        # Precisely tapered bands, with a thin shadow at the seams in the
        # enamel; the Fresnel lantern sits in a working iron gallery above.
        def radius(y):
            return 5.32-y*.124
        for i in range(7):
            lo,hi = max(1.68,i*3.),i*3.+3
            self.turn(0,100,[(lo,radius(lo),red if i%2 else 'fff4db'),
                             (hi-.077,radius(hi)+.012,rust if i%2 else 'd6e4e0'),
                             (hi,radius(hi))],56)
        for i in range(16):
            a = tau*i/16+.13
            def point(r,h):
                return (r*sin(a),100+r*cos(a),h)
            self.rod(point(2.99,19.28),point(4.41,21.07),.164,DARK,.117)
            self.rod(point(4.45,21.26),point(4.45,22.46),.074,DARK)
            self.rod(point(2.76,22.27),point(2.76,25.66),.104,DARK)
            self.rod(point(3.91,26.02),point(.66,28.58),.061,rust)
        self.turn(0,100,[(19.05,2.91,STEEL),(19.29,3.16,WHITE),(19.4,3.16,DARK),
                         (19.4,2.9,WHITE),(20.61,3.48,DARK),(20.87,4.69,DARK),
                         (21.15,4.69,GOLD),(21.26,4.69,STEEL),(21.26,2.99,DARK),
                         (21.42,2.99,WHITE),(22.12,2.99,STEEL),(22.12,2.86,DARK),
                         (22.36,2.86,'+ffb655'),(22.68,2.73,'+ffe591'),(23.37,2.73,'+fffae0'),
                         (24.16,2.73,'+ffe591'),(25.06,2.73,'+ffb655'),(25.44,2.73,DARK),
                         (25.44,3.03,DARK),(25.66,3.03,rust),(25.66,4.13,DARK),
                         (25.93,4.13,GOLD),(26.,4.13,red),(26.14,3.81,red),
                         (28.53,.71,rust),(28.62,.71,GOLD),(28.62,.42)],48)
        for h,r,w,c in [(21.78,4.45,.07,DARK),(22.42,4.45,.112,DARK),
                        (22.74,2.78,.078,COPPER),(23.68,2.79,.063,GOLD),
                        (24.72,2.78,.092,COPPER),(25.34,2.78,.114,DARK)]:
            self.turn(0,100,[(h-w,r-.07,c),(h-w,r+.07,c),(h+w,r+.07,c),
                             (h+w,r-.07,c),(h-w,r-.07)],32)
        self.pole(0,100,28.41,.512,1.13,DARK,.382)
        self.pole(0,100,29.43,.72,.22,red,.536)
        self.pole(0,100,29.48,.091,2.6,DARK,.061)
        g.ball(*self.at(0,100,32.12),.22,.22,.22,GOLD)
        self.bar((-.81,98.71,31.11),(.81,101.29,31.11),.051,GOLD,5)
        self.panel([(.51,100.815,30.78),(.51,100.815,31.44),(1.1,101.76,31.11)],GOLD,True)
        self.panel([(-.8,98.72,30.82),(-.58,99.07,30.82),
                    (-.58,99.07,31.4),(-.8,98.72,31.4)],red,True)
        # External service ladder, hooded windows and the keepers' porch.
        for side in [-1,1]:
            self.rod((radius(1.61)+.28,100+side*.35,1.61),
                     (radius(20.74)+.28,100+side*.35,20.74),.057,DARK)
        for i in range(37):
            h = 1.92+i*.512
            self.rod((radius(h)+.28,99.65,h),(radius(h)+.28,100.35,h),.043,DARK)
        for i in range(15):
            h = 2.97+(i%5)*3.61
            a = (i//5)*tau/3+.41*sin(i*1.4)-.49
            if i//5==1:
                a+=.23
            def radial(dr,dy,w,thick,height,c):
                r = radius(h)+dr
                self.box(r*sin(a),100+r*cos(a),h+dy,w,thick,height,c,a)
            radial(.03,0,1.15,.31,1.72,DARK)
            radial(.193,0,.84,.058,1.47,'447e95')
            radial(.246,.123,.96,.07,.077,WHITE)
            radial(.245,0,.06,.07,1.54,WHITE)
            radial(.18,.91,1.39,.67,.16,WHITE)
            radial(.22,-.92,1.32,.57,.13,STEEL)
        self.box(0,94.94,2.35,3.16,1.15,3.62,WHITE)
        self.box(0,94.25,2.42,2.31,.28,3.16,DARK)
        self.box(0,94.06,2.27,2.04,.16,2.78,'31779c')
        self.box(0,93.93,2.81,1.62,.13,.94,'447e95')
        self.box(0,93.95,4.03,3.69,1.82,.27,rust)
        self.box(0,94.74,5.17,5.55,.56,1.69,DARK)
        for s in [-1,1]:
            self.box(s*1.92,95.48,5.17,.24,1.19,1.09,STEEL)
            self.box(0,94.41,5.17+s*.75,5.48,.08,.086,GOLD)
        self.face(0,94.415,5.23,'ABYDOS',1.06,LAMP)
        for i in range(4):
            self.box(0,92.31+i*.416,.23+i*.197,3.89,.44,.21,'ebddcf')
        self.hull(0,94.27,.22,3.6,2.18,5.86)
        for s in [-1,1]:
            self.pole(s*1.56,93.28,.53,.095,3.45,DARK,n=8)
            self.pole(s*1.72,93.45,3.24,.18,.44,LAMP,n=8)

    def market(self):
        # A summer night fair tucked between the six old brick smokestacks.
        shops = [('ラーメン','ramen','b43740'),('アイス','sweets','1c95a7'),
                 ('コーヒー','coffee','55517b'),('ソーダ','drinks','e06c3a')]
        for s in [-1,1]:
            for i in range(4):
                self.stall(s,54+i*8,*shops[(i+(2 if s<0 else 0))%4])
            for i in range(3):
                self.chimney(s*(19.7+i*1.61),95.5+7.68*i,18+4*i)
        self.festival_lights()
        self.grill()

    def lantern(self,x,d,h,c):
        # Lacquer collars, a folded paper bell and two ink ribs catch the
        # warm wick. The crest faces both approaches to the summer stalls.
        paper = {'+ff5252':'+ea3532','+ffae75':'+ff9b4d','+ff6b43':'+f85638',
                 '+ffc085':'+ffd285','+ff774c':'+fc7543'}.get(c,c)
        self.turn(x,d,[(h-.451,.162,DARK),(h-.396,.177,GOLD),
                       (h-.37,.169,paper),(h-.319,.236,paper),
                       (h-.219,.302,paper),(h-.193,.318,'b7493d'),
                       (h-.171,.321,paper),(h-.086,.341,paper),
                       (h+.087,.341,paper),(h+.172,.321,'b7493d'),
                       (h+.194,.318,paper),(h+.284,.276,paper),
                       (h+.369,.171,GOLD),(h+.389,.171,DARK),(h+.449,.171)],16)
        for side in (-1,1):
            tag = self.frontage(x,d+side*.343,0. if side>0 else pi)
            ink = '622845' if c=='+ffae75' else '962e3a'
            for i in range(6):
                a = pi*i/3.
                tag.disc(.083*cos(a),self.y+h+.083*sin(a),.0,.043,ink,6)
            tag.disc(.0,self.y+h,.002,.026,DARK,8)
        self.rod((x,d,h-.38),(x,d,h-.71),.027,'cc3a3f',.073)
        self.rod((x,d,h+.34),(x,d,h+.57),.042,DARK)

    def festival_lights(self):
        for row,d in enumerate([50,66,82]):
            rise=2.57 if row==2 else 0.
            def hook(k):
                return k*2.023,d,6.66+k*k*.034+rise
            for s in [-1,1]:
                self.pole(s*18.21,d,0,.139,9.83+rise,DARK,n=8)
                self.pole(s*18.21,d,9.72+rise,.183,.35,GOLD,n=8)
                self.hull(s*18.21,d,0,.31,.31,10.+rise)
            for j in range(-9,9):
                self.rod(hook(j),hook(j+1),.042,DARK)
                x,z,h=hook(j+.5)
                self.lantern(x,z,h-.552,['+ff5252','+ffae75','+ff6b43'][int(j+row)%3])
                if j>-9:
                    x,z,h=hook(j)
                    self.panel([(x-.32,z,h-.03),(x+.32,z,h-.03),(x+.09,z+.09,h-.58)],
                               [WHITE,'e34349','336789'][j%3],True)
            self.hull(0,d,5.36+rise,18,.6,1.98)
            for s in [-1,1]:
                self.hull(13.53*s,d,6.22+rise,9,.6,3.26)

    def stall(self,s,d,word,trade,accent):
        u = 18.78*s
        f = self.frontage(u,d,-s*pi/2)
        y = self.y
        self.hull(s*21.26,d,0,6.57,7.69,4.62)
        f.tile(0,y+1.95,-3.55,7.49,3.87,3.84,'9a6774')
        f.tile(0,y+.376,-.84,7.13,.752,1.47,'85544b')
        f.tile(0,y+2.14,-1.51,7.14,2.41,.26,'525775')
        f.tile(0,y+.56,-.16,7.32,1.12,1.93,'b4724c')
        f.tile(0,y+1.14,.08,7.43,.18,1.96,DARK)
        f.ink(0,y+.53,.815,6.62,.76,accent)
        f.ink(0,y+.86,.842,6.62,.053,GOLD)
        for i in range(-3,4):
            f.tile(i*.93,y+2.01,-1.32,.103,1.81,.12,'85544b')
        for side in [-1,1]:
            f.tile(side*3.52,y+1.97,-.48,.23,3.93,2.11,'85544b')
            f.tile(side*3.52,y+1.81,.53,.198,3.62,.13,accent)
            f.tile(side*2.94,y+2.5,-.88,.41,1.13,.12,WHITE)
            for j in range(4):
                f.ink(side*2.94,y+2.16+j*.19,-.81,.26,.059,accent)
        f.tile(0,y+2.82,-.56,6.81,.18,1.61,DARK)
        f.tile(0,y+2.7,-.39,5.2,.12,.22,LAMP)
        f.tile(0,y+3.77,-2.14,7.84,.34,6.51,DARK)
        for j in range(-4,5):
            c = accent if j%2==0 else WHITE
            f.slope(j*.846,y+4.047,-.65,.84,.72,1.71,c)
            # Individual sewn noren panels over the service counter.
            f.tile(j*.846,y+3.06,1.045,.814,.536,.043,c)
            if j%2==0:
                logo(f,j*.846,y+3.06,1.079,.384,trade,WHITE)
        f.tile(2.61,y+2.11,.82,.72,2.92,.27,DARK)
        f.ink(2.61,y+2.11,.967,.631,2.78,accent)
        kana(f,word,2.61,y+2.15,.986,.536,LAMP)
        self.lantern(s*17.91,d-s*2.76,2.16,'+ffc085' if s>0 else '+ff774c')
        # Dishes, coloured syrup bottles and a counter grill beneath the awning.
        for j in range(4):
            x,z=s*18.58,d+s*(-1.32+j*.39)
            self.pole(x,z,1.24,.081,.29,[accent,'1c95a7',COPPER,WHITE][j],n=7)
            self.pole(x,z,1.53,.043,.12,DARK,n=6)
        f.tile(1.,y+1.27,.31,1.96,.12,.91,STEEL)
        for k in range(3):
            x,z=s*18.37,d+s*(.44+k*.54)
            if trade in ('ramen','coffee'):
                self.pole(x,z,1.33,.123,.24,WHITE,.244,10)
                self.pole(x,z,1.562,.21,.022,COPPER,n=10)
                self.rod((x,z,1.53),(x+.23,z+.09,1.91),.022,GOLD)
            else:
                self.pole(x,z,1.33,.13,.39,accent,.18,10)
                self.pole(x,z,1.7,.19,.048,WHITE,n=10)
                self.rod((x,z,1.74),(x-.092,z,1.97),.027,GOLD)
        # Paper order slips above the side trays, a lacquer tea chest
        # and a rack of little condiment bottles behind the cook.
        for i in range(5):
            u=-2.441+i*.369
            level=y+2.373-.067*cos(i*2.47)
            f.tile(u,level,-.233,.279,.528,.031,WHITE)
            f.ink(u,level+.157,-.204,.208,.079,accent)
            for j in range(3):
                f.ink(u,level+.018-.071*j,-.204,.145-.028*j,.02,DARK)
        for j in range(6):
            u=1.152+j*.23
            h=.228+.19*(j%2)
            g.cylinder(*f.at(u,y+1.766,-1.089),.072,h,(COPPER,'319090',DARK)[j%3],8,.083)
            g.cylinder(*f.at(u,y+1.766+h,-1.089),.048,.089,WHITE,7)
        f.tile(1.731,y+1.731,-1.068,1.62,.086,.399,'85544b')
        f.tile(-2.153,y+1.352,.013,.737,.226,.344,'9a4539')
        f.tile(-2.153,y+1.473,.013,.77,.024,.375,GOLD)
        for i in range(7):
            u=-3.+i*.959
            f.tile(u,y+.483,.827,.791,.511,.052,'b4724c')
            f.ink(u,y+.493,.862,.708,.416,accent)
            if i%2==1:
                logo(f,u,y+.496,.871,.273,trade,WHITE)
        f.tile(0,y+4.27,-2.21,6.64,.67,4.76,'8d5256')
        for k in [-1,1]:
            f.tile(k*2.98,y+4.69,-2.21,.188,.156,4.78,COPPER)
        f.tile(0,y+4.68,-2.21,6.32,.11,4.12,accent)
        f.tile(0,y+4.74,-2.21,3.38,.065,2.96,WHITE)

    def chimney(self,u,d,h):
        self.hull(u,d,0,4.86,4.86,h+.66)
        self.turn(u,d,[(0.,2.93,DARK),(2.23,2.93,COPPER),(2.74,2.6,'9a6774'),
                       (.58*h,2.11,DARK),(.58*h,2.38,DARK),(.58*h+.56,2.38,GOLD),
                       (.58*h+.68,2.38,'b44038'),(.83*h,1.94,WHITE),(.9*h,1.87,'b44038'),
                       (h-.87,1.81,DARK),(h-.87,2.19,DARK),(h-.56,2.19,self.tint),
                       (h-.24,2.19,DARK),(h+.28,2.19,STEEL),(h+.28,1.63,DARK),
                       (h-2.42,1.63)],24,False)
        self.pole(u,d,h-2.49,1.68,.08,'98454b')
        for i in range(8):
            a=tau*i/8
            self.rod((u+2.84*cos(a),d+2.84*sin(a),2.06),
                     (u+2.16*cos(a),d+2.16*sin(a),.58*h),.107,STEEL)
        for side in [-1,1]:
            self.rod((u+side*.41,d+2.89,2.01),(u+side*.41,d+1.91,h-.29),.059,DARK)
        for j in range(24):
            t=j/24
            self.rod((u-.41,d+2.89-.98*t,2.01+(h-2.3)*t),
                     (u+.41,d+2.89-.98*t,2.01+(h-2.3)*t),.046,GOLD)
        end=11 if u>0 else -11
        self.bar((u,d,3.21),(end,d,3.21),.69,STEEL,10)
        self.rod((u,d,4.06),(end,d,4.06),.18,COPPER)
        self.hull((u+end)*.5,d,2.45,abs(u-end),1.5,1.86)

    def grill(self):
        red = 'c94646'
        self.hull(0,103,.07,23,19,12.42)
        self.hull(0,103,8.23,29.81,23.26,3.18)
        self.hull(0,103,12.28,24.93,18.2,3.65)
        self.box(0,103,4.4,23,19,8.8,'ca4448')
        self.box(0,103,.59,24.51,20.56,1.19,DARK)
        self.box(0,103,3.06,23.04,19.07,3.62,'356988')
        self.box(0,103,11.44,18.75,14.56,3.27,red)
        self.box(0,103,11.72,18.86,14.71,1.65,'447e95')
        for side in [-1,1]:
            for j in range(9):
                k=j-4
                self.box(11.49*side,103+k*2.27,3.07,.46,.29,4.17,'85544b')
                self.box(k*2.72,103+side*9.61,3.07,.31,.46,4.17,red)
                self.box(k*2.16,103+side*7.43,11.72,.194,.37,2.48,red)
            self.box(0,103+side*9.82,4.79,24.15,.63,.27,DARK)
            self.box(11.83*side,103,4.79,.67,20.18,.27,DARK)
            self.box(0,103+side*10.01,4.55,23.73,.16,.154,LAMP)
            self.box(0,103+side*10.31,.38,23.61,2.31,.69,'9a6774')
        self.box(0,93.24,6.59,20.51,.97,3.53,'85544b')
        self.box(0,92.64,6.59,20.31,.31,3.31,DARK)
        self.box(0,93.07,2.32,5.12,.77,3.33,'85544b')
        for i in range(-15,16):
            self.box(i*.684,93.36,2.34,.077,.17,2.76,COPPER)
        self.box(0,93.18,2.18,22.29,.22,.131,'85544b')
        for i in range(3):
            self.box(0,90.81+i*.36,.139+i*.172,7.41-i*.47,.51,.2,'9a6774')
        for side in [-1,1]:
            self.box(0,92.44,6.59+side*1.54,20.17,.08,.097,GOLD)
            self.box(side*9.99,92.44,6.59,.096,.08,3.12,GOLD)
            self.box(side*1.12,92.63,2.32,2.13,.12,2.91,'447e95')
            for j in range(6):
                self.box(side*(.34+j*.347),92.53,2.32,.087,.11,2.95,'85544b')
            self.box(side*1.16,92.49,2.51,2.24,.11,.092,'85544b')
            f = self.frontage(0,92.38)
            f.disc(side*8.13,self.y+6.62,0.,1.15,red,21)
            logo(f,side*8.13,self.y+6.62,.039,1.74,'ramen',WHITE)
        self.face(0,92.36,6.71,'GOURMET  68',2.07,'+ffba57')
        for j in range(-6,7):
            self.lantern(j*1.63,92.9,3.97,'+ff9368' if j%2 else '+ffc462')
        for w,l,h in [(14.9,11.82,8.59),(12.36,9.35,12.69)]:
            self.eaves(w,l,h,GOLD)
        self.box(0,103,15.56,14.57,9.7,.49,DARK)
        self.box(0,103,15.84,13.37,9.21,.206,COPPER)
        for u in [-5,5]:
            self.box(u,103,16.16,2.18,5.43,.72,DARK)
            for k in range(8):
                self.box(u,100.94+k*.61,16.57,2.22,.31,.17,STEEL)

    def eaves(self,w,l,h,accent):
        """Flared hipped roofs with curved corner rafters and gilt fascia."""
        def corner(j,a,t):
            bx,bz = [(1,-a),(-a,-1),(-1,a),(a,1)][j]
            y = h+2.91*t**1.74+.81*abs(a)**3*(1.-t)
            return (w-5.11*t)*bx,103+(l-4.52*t)*bz,y
        for j in range(4):
            for i in range(16):
                a,b=i/8-1,(i+1)/8-1
                for t,top in [(0.,.43),(.43,.71),(.71,1.)]:
                    self.panel([corner(j,a,t),corner(j,b,t),corner(j,b,top),
                                corner(j,a,top)],DARK,True)
                    self.rod(corner(j,a,t),corner(j,a,top),.081 if i else .18,
                             '584969' if i else COPPER)
                x,y=corner(j,a,0),corner(j,b,0)
                self.rod(x,y,.122,accent)
                self.rod((*x[:2],x[2]-.15),(*y[:2],y[2]-.15),.139,'b44038')

    def garden(self):
        # A curved three-octave stone keyboard sweeps round the foot of
        # the organ. Its black accidentals follow the real sequence.
        self.avenue()
        self.hull(0,101,.03,27.91,27.91,2.01)
        self.turn(0,101,[(.02,14.28,'e1cdb4'),(.47,14.28,WHITE),(.47,13.61,'e1cdb4'),
                         (.85,13.61,GOLD),(.93,13.61,WHITE),(.93,13.19,'e1cdb4'),
                         (1.48,13.19,WHITE),(1.55,12.78,'4a9eb0'),(1.55,.17)],56)
        for i in range(21):
            a,b=(i-10.5)*.084,(i-9.5)*.084
            self.key(a,b,.12,2.38,9.81,15.68,DARK)
            self.key(a,b,1.84,1.96,15.62,15.77,GOLD)
            self.key(a+.0019,b-.0019,2.38,2.73,10.43,15.55,WHITE)
            if i%7 not in (2,6):
                self.key(b-.022,b+.022,2.72,3.11,10.59,13.67,'373d61')
        self.hull(0,96.,1.41,21.54,9.56,1.78)
        self.box(0,103.41,2.68,21.33,7.31,2.38,WHITE)
        self.box(0,103.41,3.47,21.59,7.56,.27,GOLD)
        self.box(0,103.41,3.89,21.92,7.96,.36,DARK)
        self.box(0,103.41,4.14,21.74,7.78,.24,WHITE)
        self.box(0,104.99,10.7,21.48,2.33,12.98,'6d6f89')
        self.hull(0,103.44,.15,21.74,7.6,18.46)
        for i in range(-8,9):
            length = 2.09+abs(i)**1.55*.33+(1.32 if i%4==0 else 0.)
            self.pipe(i*1.146,100.62+.008*i*i,length)
            if i<8:
                self.pole((i+.5)*1.146,101.99,4.18,.25,length*.82,'adcfec',n=11)
        self.rose_window()
        for side in [-1,1]:
            self.spire(12.8*side,99.66)
            self.box(side*12.8,104.12,10.42,2.38,9.16,15.51,'e1cdb4')
            self.box(side*12.8,105.74,18.14,2.67,6.41,.52,WHITE)
            self.colonnade(side)
            self.hull(12.8*side,104.12,2.63,2.51,9.16,15.55)
        for k in range(3):
            self.box(0,104.26,17.26+k*.65,23.57,6.41-k*.16,.66,
                     '6d6f89' if k==0 else WHITE)
        for j in range(-4,5):
            x = j*2.28
            apex = 13.06+1.86*cos(j*.87)
            self.box(x,106.32,9.16,1.91,.58,12.75,'e1cdb4')
            self.box(x,106.67,(apex+4.51)*.5,1.34,.18,apex-4.51,'447e95')
            self.box(x,106.79,(apex+4.51)*.5,.076,.11,apex-4.51,GOLD)
            self.bar((x,106.56,apex),(x,106.78,apex),.671,'447e95',16)
            self.rod((x-.78,106.81,apex),(x+.78,106.81,apex),.091,WHITE)
        self.box(0,98.17,17.89,25.9,2.46,2.06,WHITE)
        self.box(0,98.17,18.96,26.41,2.76,.26,GOLD)
        self.box(0,98.17,16.88,26.16,2.59,.27,GOLD)
        self.face(0,96.87,17.97,'TRINITY   /   OVERTURE',1.52,'9f665d')
        self.hull(0,98.17,16.75,26.44,2.8,2.37)
        for i in range(-8,9):
            self.rod((i*1.245,104.93,18.51),(i*1.245,98.18,18.51),.11,'e1cdb4')

    def avenue(self):
        rng=Random(7358)
        for side in [-1,1]:
            self.box(side*21.31,65.87,.21,6.04,35.77,.43,'e1cdb4')
            self.box(side*21.31,65.87,.45,5.24,35.44,.09,'59817c')
            self.hull(21.31*side,65.87,.01,6.04,35.77,.48)
            for i in range(7):
                d=51+5*i
                self.plant(side*21,d,.014,planting.canopy,'plum',rng.uniform(1.09,1.27))
                self.hull(side*21,d,.44,.56,.56,2.87)
                self.box(side*18.66,d,.61,1.23,4.967,1.14,WHITE)
                self.box(side*18.66,d,1.21,1.34,4.95,.15,GOLD)
                for j in [-1,0,1]:
                    p = Vector(self.at(side*18.66,d+j*1.54,1.34))
                    planting.crownlet(p,.56,.49,1.04,'28ac87' if j else '66c679',rng)
                    for k in range(2):
                        sprig = p+Vector((rng.uniform(-.38,.38),.373,side*.34))
                        planting.spray(sprig,side*pi/2,.34,.17,'ffe0df' if k else 'ffb1c4')
                if i%2==0:
                    self.pole(side*18.58,d,1.06,.127,1.58,'6d6f89',n=7)
                    self.pole(side*18.58,d,2.52,.333,.63,LAMP,.229,8)
                    self.pole(side*18.58,d,3.12,.42,.38,GOLD,.048,8)

    def key(self,a,b,base,top,inside,outside,c):
        points = [self.at(r*sin(t),107.-r*cos(t),h+(.182*(15.55-r) if h>=2.38 else 0))
                  for h in [base,top]
                  for r,t in [(inside,a),(inside,b),(outside,b),(outside,a)]]
        g.emit(points,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(3,7,6,2),(0,4,7,3),(1,2,6,5)],c)

    def pipe(self,u,d,length):
        top = 4.17+length
        self.turn(u,d,[(4.17,.17,GOLD),(4.77,.36,WHITE),(4.88,.479,GOLD),
                       (5.07,.479,'db954c'),(5.15,.422,GOLD),(top-.53,.422,WHITE),
                       (top-.39,.466,GOLD),(top-.12,.442,WHITE),(top,.512,GOLD),
                       (top,.384,DARK),(top-.39,.384)],16)
        self.pole(u,d,top-.42,.389,.039,DARK,n=16)
        self.box(u,d-.426,5.42,.47,.082,.33,'a6704d')
        self.box(u,d-.474,5.31,.445,.051,.091,DARK)
        self.box(u,d-.489,5.61,.55,.158,.073,WHITE)

    def rose_window(self):
        # Real leadwork, faceted glass and a six-pointed brass star.
        y = 12.23
        self.bar((0,102.86,y),(0,104.32,y),4.44,WHITE,48)
        self.bar((0,102.68,y),(0,102.88,y),4.19,GOLD,48)
        self.bar((0,102.53,y),(0,102.75,y),3.96,'3f4e78',48)
        def p(a,r,d=102.443):
            return cos(a)*r,d,y+r*sin(a)
        for i in range(12):
            a = tau*i/12
            self.panel([p(a,.66),p(a-.246,2.22),p(a,3.68),p(a+.246,2.22)],
                       ['+4189ca','+aa7eae','+57aba6'][i%3],True)
            for s in [-1,1]:
                self.rod(p(a,.571,102.39),p(a+s*.246,2.22,102.39),.083,WHITE)
                self.rod(p(a,3.68,102.39),p(a+s*.246,2.22,102.39),.083,GOLD)
            self.rod(p(a,3.8,102.36),p(a+tau/12,3.8,102.36),.125,WHITE)
            if i%2:
                self.rod(p(a,1.811,102.22),p(a+tau/3,1.811,102.22),.082,GOLD)
        self.bar((0,102.12,y),(0,102.49,y),.82,WHITE,24)
        self.bar((0,101.96,y),(0,102.13,y),.596,LAMP,24)

    def spire(self,u,d):
        self.hull(u,d,.12,3.29,3.29,20.53)
        self.hull(u,d,20.57,2.56,2.56,6.13)
        self.turn(u,d,[(.09,2.31,WHITE),(1.29,2.31,GOLD),(1.51,2.21,'e1cdb4'),
                       (2.,1.79,WHITE),(2.26,1.66,WHITE),(15.97,1.52,GOLD),
                       (16.34,1.77,WHITE),(18.75,1.85,'6d6f89'),(19.06,1.85,WHITE),
                       (19.34,2.22,GOLD),(19.52,2.22,'447e95'),(21.17,1.82,GOLD),
                       (21.46,2.47,'4873a5'),(21.88,2.03,'4873a5'),(25.58,.25,GOLD),
                       (25.82,.24)],8,False)
        for j in range(8):
            a=j*tau/8
            def at(r,h):
                return u+r*cos(a),d+r*sin(a),h
            self.rod(at(1.73,2.),at(1.53,16.42),.139,'e1cdb4',.119)
            self.rod(at(2.18,19.51),at(1.86,21.24),.146,WHITE,.116)
            self.rod(at(2.04,21.86),at(.25,25.61),.062,GOLD)
        self.pole(u,d,25.37,.094,1.7,GOLD,n=8)
        g.ball(*self.at(u,d,25.89),.32,.32,.32,GOLD)

    def colonnade(self,side):
        # Four airy Gothic lancets on either side of the garden.
        u=side*22.77
        self.box(u,100.83,.41,4.34,27.2,.75,'e1cdb4')
        self.hull(u,100.83,.12,4.36,27.2,.84)
        for j in range(5):
            d=88.83+6*j
            self.pole(u,d,.77,.49,5.05,WHITE,.38,10)
            self.pole(u,d,5.38,.63,.52,GOLD,n=10)
            self.hull(u,d,.74,1.,1.,5.21)
            if j==4:
                continue
            for s in [-1,1]:
                def edge(k):
                    a=k*pi/24
                    return (u,d+3+s*3*(2*cos(a)-1),5.77+4.9*sin(a))
                for i in range(8):
                    self.rod(edge(i),edge(i+1),.29,WHITE)
                centre = Vector(self.at(u,d+3+s*1.42,1.07))
                planting.crownlet(centre,1.42,.71,1.08,'28ac87',Random(114+j+s))
            self.hull(u,d+3,6.09,.68,6.14,4.13)
            self.pole(u,d+3,9.98,.23,1.24,GOLD,.07,8)
            self.rod((u,d+3,7.62),(u,d+3,10.04),.047,GOLD)
            self.turn(u,d+3,[(6.37,.056,GOLD),(6.72,.32,LAMP),(7.38,.39,GOLD),
                             (7.43,.49,GOLD),(7.76,.05)],8,False)

    def vault(self):
        # A sealed magnetic door surrounded by two banks of coolant routing.
        slate = '495e78'
        self.hull(0,100,.04,45.17,23.12,18.88)
        self.hull(0,87.58,.04,40.53,2.95,17.67)
        self.box(0,100,8.83,44.81,22.32,17.66,slate)
        self.box(0,100,1.04,45.2,22.86,2.08,DARK)
        self.box(0,100,17.69,45.27,23.56,.84,STEEL)
        self.box(0,100,18.31,42.61,21.69,.79,DARK)
        self.box(0,88.46,8.03,40.25,1.08,15.78,'152943')
        self.box(0,87.74,15.28,25.08,1.51,3.84,DARK)
        self.face(0,86.92,15.49,'00   /   ARCHIVE',2.46,self.tint)
        self.box(0,87.4,13.48,24.88,1.15,.18,STEEL)
        self.box(0,87.06,17.06,24.96,.69,.21,self.tint)
        self.iris()
        for s in [-1,1]:
            for i in range(4):
                u = s*(8.22+2.96*i)
                self.box(u,87.86,6.79,2.53,.84,11.81,slate)
                self.box(u,87.35,6.77,2.11,.21,10.91,DARK)
                for j in range(11):
                    h = 2.08+j*.951
                    self.box(u,87.11,h,1.97,.36,.34,STEEL)
                    self.box(u,87.04,h+.31,.87+.17*((i+j)%5),.24,.112,
                             '+ff7c69' if (i*5+j)%7==1 else self.tint)
                self.rod((u,87.12,1.04),(u,87.12,2.21),.197,COPPER)
                self.box(s*(3.74+i*4.81),111.44,8.01,3.67,.81,11.26,DARK)
                for j in range(9):
                    self.box(s*(3.74+i*4.81),111.98,4.3+j*.95,3.55,.55,.37,STEEL)
            for d in [91.52,100,108.48]:
                self.box(s*22.33,d,9.22,.81,2.91,16.89,STEEL)
                self.box(s*22.83,d,9.22,.49,2.59,14.51,DARK)
                self.box(s*23.14,d,12.36,.21,1.82,1.34,COPPER)
                self.box(s*23.14,d,11.42,.21,1.82,.23,self.tint)
            self.box(s*20.17,87.73,8.73,2.93,2.91,17.46,slate)
            self.box(s*20.17,86.21,8.73,1.96,.35,16.81,STEEL)
            self.box(s*20.17,85.97,11.58,.23,.26,7.86,self.tint)
            self.box(s*12.47,99.74,19.19,9.98,17.68,3.29,'7b939b')
            self.box(s*12.47,99.74,20.81,10.25,17.91,.45,slate)
            self.hull(s*12.47,99.74,18.59,10.23,17.87,3.67)
            for d in [95.7,103.79]:
                self.fan(s*12.47,d,21.038)
            for k in range(3):
                x = s*(1.36+k*1.51)
                self.bar((x,93.53,18.73),(x,106.22,18.73),.64,STEEL,10)
                for a in [-1,1]:
                    self.bar((x,99.88+a*5.84,18.73),(x,99.88+a*5.37,18.73),.69,COPPER,10)
            for i in range(4):
                self.server(s,53+9*i,i)
        # Cable trays bridge the server aisles, with proper end supports.
        for d in (52.69,65.81,79.52):
            self.hull(0,d,8.68,42.08,1.77,1.62)
            for s in [-1,1]:
                self.box(s*20.17,d,8.79,1.07,1.98,2.62,STEEL)
                self.box(0,d+.74*s,9.51,42.09,.28,1.21,slate)
                self.box(0,d+.74*s,10.14,42.42,.38,.157,STEEL)
                self.box(0,d+.74*s,8.87,42.35,.38,.23,DARK)
                for k in range(-5,6):
                    self.box(k*3.62,d+.891*s,9.49,.36,.24,.98,STEEL)
            self.box(0,d,8.97,38.77,1.39,.51,DARK)
            self.box(0,d,8.71,22.73,.34,.127,self.tint)
            self.rod((-21.1,d,9.79),(21.1,d,9.79),.24,COPPER,n=8)

    def iris(self):
        for d,r,c in [(87.73,6.34,STEEL),(87.55,6.01,DARK),(87.39,5.37,'7b939b'),
                      (87.17,4.83,DARK),(87.,4.51,'374759'),(86.87,2.48,self.tint),
                      (86.69,2.24,DARK)]:
            self.bar((0,d,6.63),(0,d+.25,6.63),r,c,36)
        f = self.frontage(0,86.65)
        y = self.y+6.63
        for j in range(24):
            a = j*tau/24
            def point(r,t=0.):
                return r*cos(a+t),y+r*sin(a+t)
            f.stroke(*point(5.52),*point(5.84),-.82,.214,self.tint if j%3 else GOLD)
            if j%3==0:
                f.stroke(*point(2.42,.573),*point(4.5),-.307,.103,DARK)
                # Bolt each keeper into the stepped bezel, from front to back.
                self.bar((-5.61*cos(a),87.98,6.63+5.61*sin(a)),
                         (-5.61*cos(a),87.07,6.63+5.61*sin(a)),.39,STEEL,8)
                f.disc(*point(5.61),-.36,.19,GOLD,9)
        f.disc(0,y,0,1.72,'495e78',24)
        for s in [-1,1]:
            f.stroke(0,y+1.07,s*1.1,y-.73,.04,.182,self.tint)
            f.stroke(s*.89,y-.71,0,y-.71,.04,.174,self.tint)
        f.disc(0,y-.13,.048,.19,LAMP,12)

    def fan(self,u,d,h):
        self.turn(u,d,[(h-.12,3.68,STEEL),(h+.41,3.68,WHITE),
                       (h+.41,3.38,DARK),(h-.03,3.38)],28)
        self.pole(u,d,h-.03,3.49,.11,DARK,n=28)
        self.pole(u,d,h+.07,.96,.58,STEEL,.65,12)
        self.pole(u,d,h+.65,.51,.09,COPPER,n=12)
        for j in range(10):
            def p(t,r,y):
                a = (j+t)*tau/10
                return u+r*cos(a),d+r*sin(a),h+y
            self.panel([p(0,.76,.42),p(.85,.76,.51),p(.55,3.28,.39),
                        p(-.031,3.21,.19)],'7b939b',True)
            self.rod(p(0,.72,.52),p(.35,3.54,.56),.049,DARK)

    def server(self,s,d,i):
        u=s*21.4
        self.hull(u,d,0,6.82,8.55,8.69)
        self.box(u,d,4,6.56,8.22,8,DARK)
        self.box(u,d,8.19,6.84,8.59,.44,STEEL)
        self.box(u,d,8.47,5.86,7.34,.23,'495e78')
        f=self.frontage(18.12*s,d,-s*pi/2)
        y=self.y
        f.lip(0,y+4,.11,6.71,6.94,.25,'495e78')
        f.ink(0,y+4,.271,6.34,6.49,'192b45')
        f.lip(0,y+1.56,.31,6.41,1.18,.23,STEEL)
        for j in range(6):
            h=2.64+j*.79
            f.ink(0,y+h,.284,5.91,.21,'467189')
            length = 1.13+((i*5+j*3)%7)*.627
            f.ink(-2.94+length*.5,y+h,.301,length,.178,self.tint if j%3 else '+3195e9')
            f.ink(2.81,y+h,.305,.35,.22,'+ff7c69' if j==i else GOLD)
        for k in [-1,1]:
            self.box(u+2.41*k,d,4,.43,8.41,7.72,STEEL)
            self.box(s*24.72,d+2.59*k,4.36,.26,1.97,6.64,'495e78')
            self.rod((s*24.93,d+2.59*k,.87),(s*24.93,d+2.59*k,7.69),.136,COPPER)

    def relay(self):
        # A three-mast coastal radio array. Each level has a catwalk, flight
        # light, diagonals and a concrete cable drum below the open truss.
        for u in [-15,0,15]:
            self.broadcast(u)
        for s in [-1,1]:
            for i in range(3):
                d = 54+i*11
                u = s*21.27
                h = 2.67+i*.43
                self.pole(u,d,0,2.56,.41,'7b939b')
                self.pole(u,d,.41,1.28,.41,DARK)
                self.pole(u,d,.82,1.06,h-.82,WHITE,.81)
                self.pole(u,d,h-.43,.97,.21,self.tint)
                self.bar((u,d,h),(u,d-.43,h+.68),.29,DARK,8)
                self.dish((u,d-.43,h+.68),(-s*.39,-1,.76+i*.49),2.24)
                self.hull(u,d-.5,0,4.74,4.43,h+3.03)
            self.dish((s*15,98.2,15.19),(s*.75,-1,.58),3.71)
            self.rod((s*15,101.3,13.87),(s*15,98.2,15.19),.43,STEEL,n=9)
            self.hull(s*15.21,97.59,11.99,7.44,6.34,7.84)
            for d in [102,113]:
                self.pole(s*26,d,0,.73,1.44,STEEL,n=9)
                self.pole(s*26,d,1.41,.74,.21,GOLD,n=9)
                self.rod((s*26,d,1.31),(s*15,102,21.02),.048,DARK)
        self.face(0,95.02,2.67,'T I D E',1.54,'+c1ebff')

    def broadcast(self,u):
        d=102
        violet='7b80a1'
        self.hull(u,d,0,12.91,12.91,5.84)
        self.turn(u,d,[(.04,6.71,DARK),(.67,6.71,STEEL),(.91,6.51,'495e78'),
                       (4.79,6.51,WHITE),(4.81,6.82,DARK),(5.04,6.82,self.tint),
                       (5.18,6.82,DARK),(5.57,6.82,STEEL),(5.57,4.27,WHITE),
                       (6.41,4.02,STEEL),(6.41,2.91,'495e78'),(8.91,1.83,DARK),
                       (9.31,1.83,DARK),(9.31,.56)],24,False)
        self.box(u,95.59,2.48,6.17,.95,2.87,DARK)
        if u:
            self.box(u,95.06,2.37,4.61,.21,2.38,STEEL)
            for j in range(4):
                self.box(u,94.91,1.71+j*.42,4.14,.24,.15,WHITE)
        self.hull(u,95.34,1.,6.27,1.47,3.04)
        for i in range(16):
            a=tau*i/16
            if cos(a)<-.86:
                continue
            self.box(u+6.52*sin(a),d+6.52*cos(a),2.69,.39,.53,3.69,STEEL,a)
            if i%2==0:
                self.box(u+6.75*sin(a),d+6.75*cos(a),2.74,.18,.24,2.17,self.tint,a)
        height=16.16 if u else 27.61
        count=7 if u else 11
        def truss(j,k):
            t=j/count
            r=3.26-2.82*t
            a=(k+.5)*pi/2
            return u+r*cos(a),d+r*sin(a),6.09+t*height
        self.pole(u,d,9.28,.48,height-2.84,violet,.18,9)
        for k in range(4):
            self.rod(truss(0,k),truss(count,k),.189,WHITE,.091,n=7)
            for j in range(count):
                self.rod(truss(j,k),truss(j,k+1),.089,STEEL)
                self.rod(truss(j,k),truss(j+1,k+1),.094,violet,.058)
                if j%3==0:
                    self.rod(truss(j,k+1),truss(j+1,k),.076,WHITE,.061)
        for j in range(3):
            fraction=[.193,.52,.821][j]
            r=4.12-2.11*fraction
            h=6.04+fraction*height
            self.hull(u,d,h-.21,r*1.98,r*1.98,1.18)
            self.turn(u,d,[(h-.18,.47,STEEL),(h-.18,r,DARK),(h,r,self.tint),
                           (h+.094,r,STEEL),(h+.11,r,STEEL),(h+.11,.47)],18)
            for k in range(12):
                a=k*tau/12
                def rail(t,y):
                    return u+(r-.07)*cos(t),d+(r-.07)*sin(t),h+y
                self.rod(rail(a,0),rail(a,.85),.068,WHITE)
                self.rod(rail(a,.85),rail(a+tau/12,.85),.051,DARK)
        self.hull(u,d,6.11,4.98,4.98,height*.63)
        self.hull(u,d,6.11+height*.63,2.33,2.33,height*.37)
        top=6.09+height
        antenna=3.02 if u else 6.01
        self.pole(u,d,top-.47,.79,.68,DARK,.51,9)
        for j in range(4):
            self.pole(u,d,top+.19+j*antenna/4.,.33-.05*j,antenna/4.,
                      WHITE if j%2 else 'ce6348',.28-.05*j,10)
        g.ball(*self.at(u,d,top+antenna+.21),.31,.38,.31,'+ff5252')
        self.hull(u,d,top,.88,.88,antenna+.69)
        if u==0:
            for i in range(4):
                a=pi*i/2
                x,z=u+1.24*cos(a),d+1.24*sin(a)
                self.box(x,z,31.26,.81,.33,3.34,WHITE,pi/2-a)
                self.rod((u,d,31.26),(x,z,31.26),.144,DARK)

    def dish(self,where,orientation,r):
        # A front-silvered parabolic reflector with a dark-backed metal skin.
        origin = Vector(self.at(*where))
        axis = (Vector(self.at(*orientation))-Vector(self.at(0,0,0))).normalized()
        u = axis.cross(planting.UP).normalized()
        v = axis.cross(u)
        def point(a,t,k=0.):
            return origin+r*(axis*(.36*t*t+k)+t*(cos(a)*u+sin(a)*v))
        n=24
        for j in range(4):
            a,b=j*.25,(j+1)*.25
            for k,c in [(0.,WHITE),(-.043,'a3b4ca')]:
                inner,outer=max(.012,a),b
                if k<0:
                    inner,outer=outer,inner
                g.emit([point(i*tau/n,t,k) for t in [inner,outer] for i in range(n)],bridge(n),c)
        g.emit([point(i*tau/n,1,k) for k in [0.,-.043] for i in range(n)],bridge(n),STEEL)
        feed = origin+axis*r*.95
        g.beam(origin-axis*.15,origin+axis*.18,.121*r,STEEL,10)
        g.beam(feed-axis*r*.169,feed,.123*r,DARK,10)
        g.beam(feed-axis*r*.043,feed+axis*r*.053,.093*r,self.tint,10)
        for i in range(12):
            a=tau*i/12
            planting.stem(origin-axis*r*.168,point(a,.96,-.043),.034*r,.011*r,STEEL,5)
            if i%3==0:
                planting.stem(point(a,.88),feed-axis*r*.042,.023*r,.013*r,DARK,5)

    def build(self, at, strip, asphalt, yellow):
        self.approach(at,strip,asphalt,yellow)
        getattr(self,self.code)()
        g.batch('Lookout_'+self.sign.split(' ')[0],smooth=True)
