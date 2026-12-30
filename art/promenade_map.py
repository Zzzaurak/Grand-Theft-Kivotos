"""Bake the walkable banks from the exported meshes, in bay metres.

Run after art/build.py. The game needs only the baked JSON. Four samples per
metre preserve thin railings and bollards. A coarser continuous height field
absorbs the kerbs instead of making every slab a separate collision body.
"""
from base64 import b64encode
from collections import defaultdict
import json
from math import ceil
import zlib

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi
from shapely import linestrings, polygonize, get_parts, simplify, get_coordinates, multilinestrings, node

from estuary import BANKS, SUNPORT_ROADS, rounded
from lamplight import ROOT, mesh_groups

RATE = 4
# The edge of the lower street joins the end of each ramp at six centimetres.
LANDING = .06
CLEAR = 2.55
# Surveyed floor space in front of each landmark, not its building centroid.
STOPS = {"sunny": (119, 33), "abydos": (111, 279), "millennium": (39, -405),
         "trinity": (338, 25), "gehenna": (-368, -39), "eridu": (335, -350)}


def encode(values):
    return b64encode(zlib.compress(values.tobytes(), 9)).decode("ascii")


def edges(mask):
    """One pair of endpoints per horizontal/vertical run in a raster boundary."""
    for flip, plane in enumerate((mask, mask.T)):
        rows = np.diff(plane, axis=0, prepend=False, append=False)
        y,x = np.where(np.diff(rows, axis=1, prepend=False, append=False))
        coords = np.column_stack((x,y)).reshape(-1,2,2)
        yield coords[:,:,::-1] if flip else coords


def simplify_outline(mask):
    lines = linestrings(np.concatenate(list(edges(mask))))
    # Raster corners can touch diagonally in the middle of a long run.
    # Node all such crossings before deciding which side is walkable.
    paths = get_parts(node(multilinestrings(lines)))
    measured = 0
    for polygon in get_parts(polygonize(paths)):
        pt = polygon.representative_point()
        if not mask[int(pt.y),int(pt.x)]:
            continue
        measured += polygon.area
        p = simplify(polygon, .72)
        for ring in (p.exterior, *p.interiors):
            yield get_coordinates(ring)
    if measured!=np.sum(mask):
        raise ValueError(("Incomplete collision outline", measured, np.sum(mask)))


def span_shape(row, radius):
    x, _, z, dx, dz, half = row
    return (x+dx*(half+radius),z+dz*(half+radius)), (x-dx*(half+radius),z-dz*(half+radius))


class Bank:
    def __init__(self, area, datum, radius, points, bay):
        self.area = area
        self.datum = datum
        self.bay = bay
        self.ramps = [r for r in bay["ramps"] if r["area"]==area]
        self.perimeter = rounded(points,radius)
        self.corner = np.floor(np.min(points,axis=0)).astype(int)-3
        self.end = np.ceil(np.max(points,axis=0)).astype(int)+3
        self.size = tuple((self.end-self.corner)*RATE)
        self.domain = Image.new("L", self.size)
        self.blocks = Image.new("L", self.size)
        self.pen = ImageDraw.Draw(self.blocks)
        self.grades = defaultdict(list)
        self.draw_shore()
        # The distant forest is a runtime MultiMesh, absent from the GLBs.
        # Trunks in the inner city still need walk and camera clearance.
        for x,y,z,scale in bay["greenbelt"]:
            if abs(y-datum) < .05:
                i,j=self.pixels([(x,z)])[0]
                radius=round(scale*RATE*.29)
                self.pen.ellipse((i-radius,j-radius,i+radius,j+radius),255)

    def pixels(self, pts):
        return list(map(tuple, ((np.asarray(pts)-self.corner)*RATE).astype(int).tolist()))

    def draw_shore(self):
        pen = ImageDraw.Draw(self.domain)
        pen.polygon(self.pixels(self.perimeter), 255)
        for area,y,r,pts in BANKS:
            if y>self.datum:
                pen.polygon(self.pixels(rounded(pts,r)), 0)
        for key,(x,y,z,r) in self.bay["centers"].items():
            # Set back from the tiered shopping podiums and buttresses.
            reach = r + (4.22 if key=="millennium" else 3.18)
            pen.rectangle(self.pixels([(x-reach,z-reach),(x+reach,z+reach)]), 0)
        for road in [*self.bay["links"],*self.bay["sites"].values()]:
            # Open the underpasses only where there is enough headroom for
            # the chase camera as well as the truck. Bridge legs are sampled
            # independently from the exported mesh.
            rows = road["samples"]
            for a,b in zip(rows,rows[1:]):
                if min(a[1],b[1])-self.datum>5.4:
                    continue
                l,r = span_shape(a,.48)
                u,v = span_shape(b,.48)
                pen.polygon(self.pixels([l,r,v,u]),0)

    def survey(self, node, vertices, faces):
        if node.startswith(("Pavement ", "Inland", "Riverside lanes", "Skyline")):
            return
        lo,hi = vertices.min(axis=0), vertices.max(axis=0)
        if (hi[1]<self.datum or lo[1]>self.datum+CLEAR or
                (lo[[0,2]]>self.end).any() or (hi[[0,2]]<self.corner).any()):
            return
        tri = vertices[faces]
        lo,hi = tri.min(axis=1),tri.max(axis=1)
        near = (hi[:,0]>self.corner[0])&(hi[:,2]>self.corner[1])&(lo[:,0]<self.end[0])&(lo[:,2]<self.end[1])
        low = lo[:,1]-self.datum
        high = hi[:,1]-self.datum
        base = near & (low>.01) & (high<.363) & (high-low<.022)
        # Only sizeable upward-facing facets are a road surface. The top of
        # a low railing or a painted line must not displace a vehicle wheel.
        planes = tri[base]
        if len(planes):
            norm = np.cross(planes[:,1]-planes[:,0],planes[:,2]-planes[:,0])[:,1]
            for t in planes[norm>.14]:
                cm = round(float(t[0,1]-self.datum)*100)
                self.grades[cm].append(self.pixels(t[:,[0,2]]))
        hit = near & (high>.369) & (low<CLEAR)
        # Use only the trunk of a tree for a physical obstacle. Canopy
        # triangles extend into the street but do not form a solid wall.
        if node.startswith("Terrace canopy"):
            hit &= low<1.18
        for points in ((tri[hit][:,:,[0,2]]-self.corner)*RATE).astype(int).tolist():
            self.pen.polygon([tuple(p) for p in points],255)

    def ramp_cuts(self):
        mask = Image.new("L",self.size)
        wall = ImageDraw.Draw(mask)
        for ramp in self.ramps:
            a,b = [np.array(ramp["samples"][i])[::2] for i in (0,-1)]
            direction = np.array(ramp["axis"])
            side = direction[::-1]*[1,-1]*(ramp["half"]+.08)
            wall.polygon(self.pixels([a-side,a+side,b+side,b-side]),255)
        return np.array(mask)>0

    def connected(self, active):
        """Ignore islands and rear lots which no player could reach."""
        labels,_ = ndi.label(active)
        keys = []
        for ramp in self.ramps:
            pt = np.array(ramp["samples"][-1])[::2] + np.array(ramp["axis"])*1.5
            x,z = self.pixels([pt])[0]
            label = labels[z,x]
            if not label:
                raise ValueError((self.area, "obstructed landing", pt))
            keys.append(label)
        return np.isin(labels,keys)

    def contour(self, mask, border, cuts):
        limits, blocks = [],[]
        edge = ndi.maximum_filter(~border, size=5)
        # At the toe and sides of a ramp the inclined surface and its own
        # guard rails meet this bank. Do not close the landing with a wall.
        joins = ndi.maximum_filter(cuts, size=5)
        tall = np.zeros(mask.shape, np.float32)
        for x,y,z,w,h,d in self.bay["parcels"]:
            if y>self.datum+2.6 or y+h<self.datum+3.8:
                continue
            (i,j),(k,l) = self.pixels([(x-w*.5-1.45,z-d*.5-1.45),(x+w*.5+1.45,z+d*.5+1.45)])
            if i<mask.shape[1] and j<mask.shape[0] and k>=0 and l>=0:
                patch = tall[max(j,0):l+1,max(i,0):k+1]
                np.maximum(patch,y+h-self.datum,out=patch)
        for line in simplify_outline(mask):
            for a,b in zip(line,line[1:]):
                x,z = np.floor((a+b)*.5).astype(int)
                if joins[z,x]:
                    continue
                foot = (a-.5)/RATE+self.corner
                end = (b-.5)/RATE+self.corner
                height = max(2.74,tall[z,x])
                target = limits if edge[z,x] else blocks
                target.extend([*foot,*end,height])
        return encode(np.array(limits,"<f4")),encode(np.array(blocks,"<f4"))

    def levels(self, walk, cuts):
        field = Image.new("L",self.size,1)
        pen = ImageDraw.Draw(field)
        for y in sorted(self.grades):
            for tri in self.grades[y]:
                pen.polygon(tri,y)
        height = np.asarray(field,dtype=np.float32)*.01
        # Match the last bridge cross-section at the level transition.
        height[ndi.maximum_filter(cuts,size=9)] = LANDING
        smooth = ndi.gaussian_filter(height,sigma=RATE*.51)[::RATE,::RATE]
        solid = ndi.maximum_filter(walk,size=RATE*4+1)[::RATE,::RATE]
        # Quantise to centimetres so flat courtyards can be packed into a
        # few long quads. Do not feed holes (NaN) to the physics engine.
        grid = np.round(smooth,2)+self.datum
        return grid.astype("<f4"),solid

    def surface(self, grid, solid):
        patch = solid[:-1,:-1]&solid[1:,1:]&solid[:-1,1:]&solid[1:,:-1]
        flat = (grid[:-1,:-1]==grid[1:,1:])&(grid[:-1,:-1]==grid[1:,:-1])&(grid[:-1,:-1]==grid[:-1,1:])
        rows = []
        for z in range(patch.shape[0]):
            # Coalesce only *exactly* level spans. A ramp or a kerb retains
            # its two surveyed triangles per metre, without a vertical step.
            mask = flat[z]&patch[z]
            bounds = np.flatnonzero(np.diff(mask,prepend=False,append=False))
            rows.extend((a,z,b) for a,b in bounds.reshape(-1,2))
            rows.extend((x,z,x+1) for x in np.flatnonzero(patch[z]&~mask))
        x,z,u = np.asarray(rows).T
        def at(i,j):
            return np.column_stack((i+self.corner[0],grid[j,i]+.005,j+self.corner[1]))
        a,b,c,d = at(x,z),at(u,z),at(u,z+1),at(x,z+1)
        return encode(np.stack((a,b,c,a,c,d),axis=1).astype("<f4"))

    def lanes(self, field, width):
        # A one-metre graph for each travel mode. Diagonals may not squeeze
        # through a corner. Retain only components that have a way back up.
        labels,_ = ndi.label(field[::RATE,::RATE]>=round(width*16))
        result = np.zeros_like(labels,dtype=np.uint8)
        for i,ramp in enumerate(self.ramps):
            x,z = np.rint(np.array(ramp["samples"][-1])[::2]-self.corner).astype(int)
            component = labels[z,x]
            if not component:
                raise ValueError(("blocked connection",self.area,i))
            result[labels==component]=i+1
        return result

    def sidewalks(self, field, foot, stop):
        # Select level, connected walking runs along the verges of each
        # arcade. These can be replayed in either direction without a teleport.
        # Exclude live traffic lanes from ambient pacing only. The player
        # and the GPS still use the full surface, including ramp exits.
        field = field.copy()
        for ramp in self.ramps:
            end = np.array(ramp["samples"][-1])[::2]
            x,z = self.pixels([end])[0]
            r = ceil(RATE*(ramp["half"]+.45))
            field[max(0,z-r):z+r+1,max(0,x-r):x+r+1] = 0
        if self.area == "sunny":
            for x,z,a,b,width in SUNPORT_ROADS:
                (left,top),(right,bottom) = self.pixels([(x,z),(a,b)])
                gap = ceil((width*.5+.4)*RATE)
                field[max(0,top-gap):bottom+gap+1,max(0,left-gap):right+gap+1] = 0
        paths = []
        squares = [stop,stop+(-12,9),stop+(15,-9),stop+(19,18)]
        for ramp in self.ramps:
            end = np.array(ramp["samples"][-1])[::2]
            squares.extend([end+np.array(ramp["axis"])*d for d in (10.,29.)])
        for center in squares:
            dx,dz = np.rint(center-self.corner).astype(int)
            best = None
            for transpose in [False,True]:
                across,along=(dx,dz) if transpose else (dz,dx)
                room = field.T if transpose else field
                graph = foot.T if transpose else foot
                for delta in range(-15,16):
                    j=across+delta
                    start,end=max(0,along-14),min(graph.shape[1]-1,along+14)
                    if j<0 or j>=graph.shape[0] or end-start<7: continue
                    free=(room[j*RATE,start*RATE:end*RATE+1]>15)
                    runs=np.flatnonzero(np.diff(free,prepend=False,append=False))
                    for a,b in runs.reshape(-1,2):
                        i,k=start+ceil(a/RATE),start+(b-1)//RATE
                        if k-i<8 or not graph[j,(i+k)//2]: continue
                        x,z=(j,(i+k)/2) if transpose else ((i+k)/2,j)
                        if any((x-u)**2+(z-v)**2<61 for u,v,*_ in paths): continue
                        clear=room[j*RATE,i*RATE:k*RATE]
                        score=k-i-.41*abs(delta)-abs(float(np.mean(clear))/16-2.)*.7
                        coords=[(j,i),(j,k)] if transpose else [(i,j),(k,j)]
                        if best is None or score>best[0]:
                            best=score,x,z,(self.corner+coords).tolist()
            if best: paths.append(best[1:])
        return [run for _,_,run in paths]

    def finish(self):
        cuts = self.ramp_cuts()
        ground = np.array(self.domain)>0
        # A one-pixel closing connects the two sides of thin glazed panels.
        solid = ndi.binary_closing(np.array(self.blocks)>0,iterations=1)
        floor = ground & ~cuts & ~solid
        # Reject cracks between adjacent walls without deleting narrow alleys.
        passable = self.connected(ndi.distance_transform_edt(floor)>.47*RATE)
        walk = floor & ndi.binary_dilation(passable,iterations=2)
        height,solid = self.levels(walk,cuts)
        edge, walls = self.contour(walk,ground,cuts)
        # Reserve the high retaining walls in the lower grid. Only the toe
        # of the ramp is shared, so a path cannot cut across the embankment.
        gates = Image.new("L",self.size)
        slots = ImageDraw.Draw(gates)
        for ramp in self.ramps:
            b = np.array(ramp["samples"][-1])[::2]
            direction = np.array(ramp["axis"])
            side = direction[::-1]*[1,-1]*(ramp["half"]-.48)
            a = b-direction*3.25
            b = b+direction*.27
            slots.polygon(self.pixels([a-side,a+side,b+side,b-side]),255)
        room = ndi.distance_transform_edt(walk | (np.array(gates)>0))
        field = np.minimum(255, np.rint(room*16/RATE)).astype(np.uint8)
        foot = self.lanes(field,.65)
        car = self.lanes(field,1.5)
        stop = np.array(STOPS[self.area])
        z,x = np.where((field[::RATE,::RATE]>=3.25*16)&(car!=0))
        candidates = self.corner+np.column_stack((x,z))
        goal = candidates[np.argmin(np.linalg.norm(candidates-stop,axis=1))]
        print(self.area, "area", int(walk.sum()/RATE**2), "stop", goal, "ramps", len(self.ramps), flush=True)
        return dict(corner=self.corner.tolist(), size=list(map(int,self.size)), datum=self.datum, stop=goal.tolist(),
                    clearance=encode(field), heights=encode(height), borders=edge, walls=walls,
                    foot=encode(foot), car=encode(car), ground=self.surface(height,solid),
                    walks=self.sidewalks(field,foot,goal))


def bake():
    bay = json.loads((ROOT/"bay.json").read_text())
    banks = [Bank(*entry,bay) for entry in BANKS if entry[0] in bay["centers"]]
    for tag in ["bay","esplanade","uptown"]:
        for _,node,vertices,indices,_ in mesh_groups(tag,(0.,0.,0.)):
            for bank in banks:
                bank.survey(node,vertices,indices)
    data = {"rate":RATE,"banks":{b.area:b.finish() for b in banks}}
    dest = ROOT/"promenades.json"
    dest.write_text(json.dumps(data,separators=(',',':'))+'\n')
    print("Wrote",dest,dest.stat().st_size)


if __name__=="__main__":
    bake()
