"""Bake addressable *data* maps. Python 3, Pillow, numpy and scipy; no Blender required."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, zoom

from estuary import shorelines

OUT=Path(__file__).resolve().parents[1]/'game/assets/world'


def save(field, stem):
    # All channels are linear data, never recoloured by an sRGB conversion.
    path=OUT/(stem+'.png')
    Image.fromarray(np.uint8(np.clip(field*255+.5,0,255))).save(path)
    if not path.with_suffix('.png.import').exists():
        path.with_suffix('.png.import').write_text(
            '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\n'
            'compress/mode=0\nmipmaps/generate=true\ndetect_3d/compress_to=0\n')
    print(path)


def sea(n=4096):
    # The atlas is 1200 m wide. A signed distance field removes the stair steps of
    # a boolean raster and lets foam advance and recede over shallow river banks.
    coast=Image.new('L',(n,n),0)
    pen=ImageDraw.Draw(coast)
    for outline in shorelines():
        pen.polygon([(round((x/1200+.5)*n-.5),round((z/1200+.5)*n-.5)) for x,z in outline],255)
    land=np.asarray(coast)>127
    sdf=distance_transform_edt(~land)-distance_transform_edt(land)
    save(.5+sdf*(1200/n/48),'shore')


def grain(n=512):
    rng=np.random.default_rng(3571)
    def field(u,v):
        grid=rng.random((v,u))
        return zoom(grid,(n/v,n/u),order=2,mode='grid-wrap',grid_mode=True)
    grain=field(n,n)
    wash=.49*field(9,9)+.26*field(26,25)+.11*field(55,60)+.08*field(104,130)+.06*grain
    pigment=.45*field(6,138)+.25*field(18,69)+.17*field(35,268)+.13*grain
    # Press a handful of jagged five-tip brushes into a wrapping stamp field.
    stamps=Image.new('L',(n,n),70)
    pen=ImageDraw.Draw(stamps)
    for _ in range(2050):
        x,z=rng.random(2)*n
        size=rng.uniform(1.6,12)
        a=rng.normal(-.36,.57)
        w=np.array([np.cos(a),np.sin(a)])*size
        h=np.array([-np.sin(a),np.cos(a)])*size*rng.uniform(.23,.74)
        tint=int(rng.uniform(10,254))
        points=np.array([np.array([x,z])+w*u+h*v for u,v in [
            (-1,0),(-.52,-.55),(.07,-.7),(.7,-.48),(1,-.35),(.48,.07),
            (.71,.17),(.45,.35),(-.25,.37),(-.57,.13)]])
        for i in (-n,0,n):
            for j in (-n,0,n):
                if -size*2<x+i<n+size*2 and -size*2<z+j<n+size*2:
                    pen.polygon([tuple(p) for p in points+(i,j)],tint)
    leaf=(np.asarray(stamps)/255.)*.84+grain*.16
    save(np.stack((wash,pigment,leaf),-1),'pigment')


if __name__=='__main__':
    sea()
    grain()
