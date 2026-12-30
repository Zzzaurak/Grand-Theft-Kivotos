"""Check the exported geometry, not the authoring script's intended positions.

Use the same Python environment as lamplight.py. A vertex test catches plants,
signs and rails passing through the usable portion of a road. The actual car
sweeps and the 3D camera's motion are tested independently in Godot.
"""
from base64 import b64decode
import json
import zlib

import numpy as np
from scipy.spatial import cKDTree
from PIL import Image

from lamplight import ROOT, mesh_groups


def envelope(bay):
    rows=[]
    for link in bay["links"]+list(bay["sites"].values()):
        # The wide viewing decks have stalls on the two outer verges.
        points=np.array(link["samples"])
        samples=np.vstack([np.linspace(points[i],points[i+1],15,endpoint=False)
                           for i in range(len(points)-1)]+[points[-1:]])
        caps=np.zeros((len(samples),1))
        caps[0,0],caps[-1,0]=-1.,1.
        rows.extend(np.hstack([samples,caps]))
    rows=np.array(rows)
    return rows,cKDTree(rows[:,(0,2)])


def intrusion(node,points,road):
    if node.startswith(("Causeway","Approach","Inland")):
        return 0
    rows,tree=road
    v=points[(points[:,1]>-6.1)&(points[:,1]<24.)]
    if len(v)==0:
        return 0
    distance,id_row=tree.query(v[:,(0,2)],distance_upper_bound=6.)
    mask=distance<5.
    centre=rows[id_row[mask]]
    height=v[mask,1]-centre[:,1]
    # The end fences are planar. A spherical distance alone would also
    # count the observatory entrance beyond the last metre of the deck.
    delta=v[mask]-centre[:,:3]
    forward=delta[:,2]*centre[:,3]-delta[:,0]*centre[:,4]
    on_span=forward*centre[:,6]<=.001
    return np.count_nonzero(on_span&(height>.075)&(height<4.44)&
                            (distance[mask]<np.minimum(4.91,centre[:,5]-.3)))


def ramp_envelope(bay):
    samples=[]
    for r in bay["ramps"]:
        points=np.array(r["samples"])
        axis=np.array([r["axis"][0],0,r["axis"][1]])
        points=np.vstack((points[0]-axis*15,points,points[-1]+axis*3.))
        for a,b in zip(points,points[1:]):
            samples.extend(np.linspace(a,b,1+int(np.linalg.norm(b-a)*10),endpoint=False))
    street=np.array(samples)
    return street,cKDTree(street[:,(0,2)])


def ramp_intrusion(node,vertices,lanes):
    if node.startswith(("Riverside lanes","Inland")):
        return 0
    points,tree=lanes
    v=vertices[(vertices[:,1]<19.1)&(vertices[:,1]>-6.34)]
    d,i=tree.query(v[:,(0,2)],distance_upper_bound=2.44)
    ids=d<2.44
    y=v[ids,1]-points[i[ids],1]
    return np.count_nonzero((y>.2)&(y<3.6))


def promenade(bay):
    fields=json.loads((ROOT/"promenades.json").read_text())
    assert set(fields["banks"])==set(bay["centers"])
    for area,b in fields["banks"].items():
        w,h=b["size"]
        n=w*h//fields["rate"]**2
        for name,size in (("clearance",w*h),("foot",n),("car",n),("heights",4*n)):
            assert len(zlib.decompress(b64decode(b[name])))==size,(area,name)
        for key,columns in (("ground",9),("borders",5),("walls",5)):
            buf=np.frombuffer(zlib.decompress(b64decode(b[key])),"<f4")
            assert buf.size and not buf.size%columns and np.isfinite(buf).all(),(area,key)
        assert b["walks"] and b["stop"]
        for entry in (r for r in bay["ramps"] if r["area"]==area):
            x,y,z,half=bay["centers"][area]
            rows=np.array(entry["samples"])
            assert max(abs(rows[0,0]-x),abs(rows[0,2]-z))==half and rows[0,1]==y
            assert abs(rows[-1,1]-b["datum"]-.06)<.001
            grade=np.diff(rows,axis=0)
            assert np.max(abs(grade[:,1])/np.linalg.norm(grade[:,(0,2)],axis=1))<.26


def main():
    bay=json.loads((ROOT/"bay.json").read_text())
    promenade(bay)
    lanes=ramp_envelope(bay)
    road=envelope(bay)
    errors=[]
    rail_count=0
    for tag in [*bay["centers"],"bay","esplanade","uptown"]:
        layout=ROOT/(tag+'.json')
        if layout.is_file():
            for rail in json.loads(layout.read_text()).get('camera_rails',[]):
                rail_count+=1
                if len(rail)!=7 or not np.isfinite(rail).all() or rail[-1]<=0 or rail[:3]==rail[3:6]:
                    errors.append((tag,"invalid lens rail",rail))
        triangle_count=0
        bad=0
        for mat,node,vertices,indices,_ in mesh_groups(tag,(0.,0.,0.)):
            if not np.isfinite(vertices).all() or np.max(indices)>=len(vertices):
                errors.append((tag,node,mat,"non-finite coordinate or invalid index"))
                continue
            triangle_count+=len(indices)
            a,b,c=vertices[indices[:,0]],vertices[indices[:,1]],vertices[indices[:,2]]
            area=np.cross(b-a,c-a)
            bad+=int(np.count_nonzero(np.sum(area*area,axis=1)<1.e-20))
            offset=bay["centers"].get(tag,(0,0,0))[:3]
            found=ramp_intrusion(node,vertices+np.asarray(offset),lanes)
            if found:
                errors.append((tag,node,mat,"arcade clearance",int(found)))
            if tag not in bay["centers"]:
                found=intrusion(node,vertices,road)
                if found:
                    errors.append((tag,node,mat,"road envelope",int(found)))
        print(tag,triangle_count,"triangles",bad,"degenerates")
        if bad or triangle_count==0: errors.append((tag,"invalid geometry"))
    for row in bay["parcels"]+bay["arcades"]:
        if not np.isfinite(row).all() or min(row[3:6])<=0:
            errors.append(("volume",row))
    for name,n in [("shore",4096),("relief",2048),("lamplight",3072),("chart",3072),("pigment",512)]:
        with Image.open(ROOT/(name+".png")) as data:
            if data.size!=(n,n): errors.append(("bake",name,data.size))
            data.verify()
    if errors:
        raise SystemExit(f"{len(errors)} mesh or chart errors. {errors[:20]}")
    print("PASS city geometry /",len(bay["links"]),"links /",len(bay["sites"]),"public spurs /",
          len(bay["ramps"]),"waterfront ramps /",
          len(bay["parcels"])+len(bay["arcades"]),"obstacle volumes /",rail_count,"camera rails")


if __name__=="__main__":
    main()
