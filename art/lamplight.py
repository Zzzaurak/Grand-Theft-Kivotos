"""Paint light reflected by the real shopfronts, street trees and lamps.

Bake once after exporting the six districts and bay. The colour channels are
the diffuse radiance of the ground at night; the fourth channel stores local
sky visibility. There is no exposure or camera transform in this map.
"""
import json
import struct
from pathlib import Path

import numpy as np
from scipy.ndimage import gaussian_filter, maximum_filter, zoom
from scipy.spatial.transform import Rotation
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]/'game/assets/world'
N = 3072
SCALE = N / 1024.
MAT = {5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}
PANE = {'356988','447e95','525775','21647a','578f9d'}
FOLIAGE = {'147973','28ac87','66c679','b6e772','db6d98','f78da6','ffb1c4',
           '1a484d','216363','499279','229b78','4cc478','70c955','98444b','cf6247'}


def mesh_groups(name, offset):
    """Read Blender's uncompressed GLB primitives without an editor or renderer."""
    raw=(ROOT/(name+'.glb')).read_bytes()
    n=struct.unpack_from('<I',raw,12)[0]
    gltf=json.loads(raw[20:20+n])
    def view(index):
        a=gltf['accessors'][index]
        v=gltf['bufferViews'][a['bufferView']]
        k={'VEC3':3,'VEC4':4,'SCALAR':1}[a['type']]
        dt=np.dtype(MAT[a['componentType']])
        start=28+n+v.get('byteOffset',0)+a.get('byteOffset',0)
        data=np.ndarray((a['count'],k),dt,raw,start,(v.get('byteStride',dt.itemsize*k),dt.itemsize))
        if a.get('normalized'):
            data=data.astype('f4')/np.iinfo(dt).max
        return data
    for node in gltf['nodes']:
        if 'mesh' not in node or node['name'].startswith(('Gondola','Ferris','Inland ranges')):
            continue
        translation=np.array(node.get('translation',(0,0,0)),'f4')+np.array(offset,'f4')
        rotation=Rotation.from_quat(node['rotation']) if 'rotation' in node else None
        for prim in gltf['meshes'][node['mesh']]['primitives']:
            m=gltf['materials'][prim['material']]['name']
            attr=prim['attributes']
            vertices=view(attr['POSITION'])
            if rotation:
                vertices=rotation.apply(vertices).astype('f4')
            vertices=vertices+translation
            idx=view(prim['indices']).reshape((-1,3))
            swatches=view(attr['COLOR_0'])[:,:3] if 'COLOR_0' in attr else None
            yield m,node['name'],vertices,idx,swatches


def cells(p):
    # World axes and the map share the north-west origin; pixels are sampled
    # at their centres by all render passes, including reflection cameras.
    x,z=np.floor((p[:,[0,2]]+512)*SCALE).astype('i4').clip(0,N-1).T
    return z,x


def scene(name,offset,light,contact,shade):
    district=name not in ('bay','esplanade','uptown')
    for mat,node,v,idx,swatch in mesh_groups(name,offset):
        code=mat.split('_')[-1]
        neon=mat.startswith('Glow_') or mat=='Harbour_Lantern'
        pane=code in PANE or mat in ('Harbour_CanopyGlass','Harbour_Pane')
        leaf=code in FOLIAGE or mat=='Harbour_Tree'
        if not (district or neon or leaf or pane or name=='uptown'):
            continue
        if leaf:
            if district or 'canopy' in node.lower():
                np.add.at(shade,cells(v),.039)
            elif name=='uptown':
                np.add.at(contact,cells(v),.063)
            continue
        if not neon and not pane:
            # Contact darkening from the base and soffits of real objects.
            # Ignore flat road paint and the roof itself.
            above=v[:,1]-offset[1]
            ids=np.flatnonzero((above>.14)&(above<2.8))
            if len(ids):
                np.add.at(contact,cells(v[ids]),.24)
            continue
        a,b,c=(v[idx[:,j]] for j in range(3))
        mids=(a+b+c)/3
        areas=np.linalg.norm(np.cross(b-a,c-a),axis=1)*.5
        if swatch is not None:
            tint=swatch[idx[:,0]]
        else:
            tint=np.array([int(code[i:i+2],16)/255 for i in (0,2,4)],'f4')**2.2
        if pane:
            tint=np.array([1.,.56,.23],'f4') if name in ('trinity','abydos','gehenna') else np.array([.39,.75,1.],'f4')
        # Saturate linear dye near light housings. Trim the influence of
        # rooftops so a skyscraper never burns a hole in the street below.
        falloff=1/(1+(np.maximum(0,mids[:,1]-offset[1]-3.6)/3.55)**2)
        # Tall strips of plate glass contribute a quiet wash at the feet
        # of the buildings. Keep uplights from tinting a whole district.
        flux=np.minimum(1.18,areas**.83)*falloff*((.18 if district else .073) if pane else 1.)
        emitted=flux[:,None]*np.power(tint,1.35)
        grid=cells(mids)
        for i in range(3):
            np.add.at(light[:,:,i],grid,emitted[:,i])


def height_field(bay, crowns):
    """R = roof envelope, G = surrounding cornice, B = tree cover.

    The same half-metre survey serves every lens. A street canyon retains
    skylight from the open ends, unlike a uniform darkening of low floors.
    The blue channel is projected off the ground along the moving key light.
    """
    samples=[]
    for name,(x,y,z,r) in bay['centers'].items():
        layout=json.loads((ROOT/(name+'.json')).read_text())
        samples.append((y,x,z,r*2,r*2))
        for a,b,c,w,h,d in layout['airspace']:
            if w*d>1.85 and h>1.4:
                samples.append((y+b+h,x+a,z+c,w,d))
    for x,y,z,w,h,d in bay['parcels']:
        if w*d>2.56:
            samples.append((y+h,x,z,w,d))
    im=Image.new('L',(2048,2048),0)
    pen=ImageDraw.Draw(im)
    for name,y,pts in sorted(bay['banks'],key=lambda a:a[1]):
        pen.polygon([(round(x*2+1023.5),round(z*2+1023.5)) for x,z in pts],round(y+8))
    for top,x,z,w,d in sorted(samples):
        a,b=(x+512)*2,(z+512)*2
        w,d=max(.51,w),max(.51,d)
        pen.rectangle((round(a-w),round(b-d),round(a+w)-1,round(b+d)-1),round(top+8))
    file=ROOT/'relief.png'
    # A covered arcade, a tea kiosk and even an angled parasol may be the
    # closest reflector at street level. Rasterise the actual oriented bounds.
    awnings=Image.new('L',im.size,0)
    draw=ImageDraw.Draw(awnings)
    for x,y,z,w,h,d,yaw in sorted(bay['arcades'],key=lambda item:item[1]+item[4]):
        if h<1.35 or w*d<3.5:
            continue
        c,s=np.cos(yaw),np.sin(yaw)
        points=[(round(1023.5+x*2+i*c*w+k*s*d),round(1023.5+z*2+k*c*d-i*s*w))
                for i,k in ((-1,-1),(1,-1),(1,1),(-1,1))]
        draw.polygon(points,round(y+8+h))
    roof=np.maximum(np.asarray(im,dtype=np.float32),np.asarray(awnings))
    near=gaussian_filter(maximum_filter(roof,11),6.)
    far=zoom(gaussian_filter(roof.reshape(512,4,512,4).mean((1,3)),9.),4.,order=1)
    cornice=.62*near+.38*far
    clumps=gaussian_filter(np.minimum(crowns*1.35,1.),1.24)
    trees=zoom(clumps,2./3.,order=1)
    survey=np.stack([roof,cornice,np.clip(trees*302,0,255)],axis=-1)
    Image.fromarray(survey.round().astype('u1')).save(file)
    meta=file.with_suffix('.png.import')
    if not meta.exists():
        meta.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\n'
                        'compress/mode=0\nmipmaps/generate=true\ndetect_3d/compress_to=0\n')
    print('Relief',len(samples),'masses')
    return roof


def bake():
    bay=json.loads((ROOT/'bay.json').read_text())
    sources=np.zeros((N,N,3),'f4')
    contact=np.zeros((N,N),'f4')
    shade=np.zeros_like(contact)
    for name,(x,y,z,r) in bay['centers'].items():
        scene(name,(x,y,z),sources,contact,shade)
    for name in ('bay','esplanade','uptown'):
        scene(name,(0.,0.,0.),sources,contact,shade)
    image=np.empty((N,N,4),'u1')
    for i in range(3):
        close=gaussian_filter(sources[:,:,i],SCALE*.96)
        broad=gaussian_filter(sources[:,:,i],SCALE*3.2)
        exposure=close*10.4+broad*27.6
        print('Lamp density',i,'peak',round(float(exposure.max()),2),
              '95% lit texel',round(float(np.percentile(exposure[exposure>.025],95)),3))
        image[:,:,i]=np.round(255*(1-np.exp(-exposure*.86))).astype('u1')
    hard=gaussian_filter(np.minimum(contact,1.),.86)
    soft=gaussian_filter(maximum_filter(np.minimum(contact,1.),3),2.25)
    roof=height_field(bay,shade)
    # Measure the solid angle occupied by nearby vertical faces from the
    # lower path. This also covers the middle of a long four-vertex wall.
    elevation=maximum_filter(roof,9)-roof
    shoulder=gaussian_filter(np.clip((elevation-1.)/7.,0.,1.),1.68)
    side=zoom(shoulder,1.5,order=1)
    canopy=gaussian_filter(np.minimum(shade,1.),3.28)
    aperture=np.clip(1-.38*soft-.47*hard-.54*canopy-.39*side,.23,1)
    image[:,:,3]=np.round(aperture*255).astype('u1')
    path=ROOT/'lamplight.png'
    Image.fromarray(image).save(path)
    # This is linear numeric data. Even the fourth lane must survive import.
    meta=path.with_suffix('.png.import')
    if not meta.exists():
        meta.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\n'
                        'compress/mode=0\nmipmaps/generate=true\ndetect_3d/compress_to=0\n'
                        'process/fix_alpha_border=false\n')
    print(path)


if __name__=='__main__':
    bake()
