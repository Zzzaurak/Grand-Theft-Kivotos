"""Overhead chart sampled at the same coordinates as the navigation mesh.

Only the cartography UI uses this chart. The world itself is built from GLBs.
Rebuild the chart after Blender exports the current play spaces.
"""
import json
from base64 import b64decode
import zlib
from math import cos, sin, pi
from pathlib import Path
from PIL import Image, ImageDraw

WORLD=Path(__file__).resolve().parents[1]/"game/assets/world"
EDGE=1200
RATE=4
TONES={
    "sunny":"285671","trinity":"355975","millennium":"305678",
    "eridu":"394b70","abydos":"435e75","gehenna":"394964",
    "observation":"2a5067","foundry":"2c4a62","sandbar":"4c6980",
    "north":"27475d","east":"27475d","islet":"2b5c69"
}


def px(x,z):
    return round((x+EDGE*.5)*RATE), round((z+EDGE*.5)*RATE)


def walking_layer(chart):
    """Tint only banks with an actual route out through an arcade."""
    routes=json.loads((WORLD/"promenades.json").read_text())
    palette=[]
    for i in range(256):
        t=min(1.,i/65.)
        palette.extend(round(a+(b-a)*t) for a,b in zip((57,104,124),(88,151,163)))
    for bank in routes["banks"].values():
        w,h=bank["size"]
        field=Image.frombytes("L",(w,h),zlib.decompress(b64decode(bank["clearance"])))
        texture=field.copy()
        texture.putpalette(palette)
        size=round(w*RATE/routes["rate"]),round(h*RATE/routes["rate"])
        layer=texture.convert("RGB").resize(size,Image.Resampling.LANCZOS)
        mask=field.point(lambda v: 255 if v>0 else 0).resize(size,Image.Resampling.LANCZOS)
        chart.paste(layer,px(*bank["corner"]),mask)


def emit():
    bay=json.loads((WORLD/"bay.json").read_text())
    chart=Image.new("RGB",(EDGE*RATE,)*2,"#143354")
    pen=ImageDraw.Draw(chart)
    outlines=[]
    for name,level,boundary in sorted(bay["banks"],key=lambda row: row[1]):
        outlines.append((TONES[name],[px(*p) for p in boundary]))
    for width,color in [(38,"#184062"),(15,"#205471"),(6,"#3b7d92")]:
        for tint,points in outlines:
            pen.line(points+[points[0]],color,width*2,joint="curve")
    for tint,points in outlines:
        pen.polygon(points,"#"+tint)
    for x,y,z,size in bay["greenbelt"]:
        u,v=px(x,z)
        r=round(size*1.94*RATE)
        pen.ellipse((u-r,v-r,u+r,v+r),"#2d5d6b")
    for x,y,z,w,h,d in bay["parcels"]:
        if h<3.5 or w*d<22:
            continue
        rect=px(x-w*.5,z-d*.5),px(x+w*.5,z+d*.5)
        pen.rounded_rectangle(rect,5,"#395e7c" if h<36 else "#406a88")
    for name,(x,y,z,r) in bay["centers"].items():
        layout=json.loads((WORLD/(name+".json")).read_text())
        for a,b,c,w,h,d in layout["airspace"]:
            if h<2.75 or w*d<12:
                continue
            pen.rounded_rectangle((px(x+a-w*.5,z+c-d*.5),px(x+a+w*.5,z+c+d*.5)),4,"#588099")
    walking_layer(chart)
    for name,(x,y,z,r) in bay["centers"].items():
        lane=36 if name=="sunny" else 46
        for offset in [-lane,0,lane]:
            end=r if not offset else r-10
            pen.line((px(x+offset,z-end),px(x+offset,z+end)),"#78a7b9",22)
            pen.line((px(x-end,z+offset),px(x+end,z+offset)),"#78a7b9",22)
    for ramps in bay["ramps"]:
        x,_,z=ramps["samples"][0]
        u,_,v=ramps["samples"][-1]
        dx,dz=ramps["axis"]
        reach=20 if ramps["area"]=="sunny" else 24
        path=[px(x-dx*reach,z-dz*reach),px(u,v)]
        pen.line(path,"#214764",24)
        pen.line(path,"#90d3cf",16)
    for road in bay["links"]+list(bay["sites"].values()):
        lane=[px(q[0],q[2]) for q in road["samples"]]
        pen.line(lane,"#182f54",42,joint="curve")
        pen.line(lane,"#537994",28,joint="curve")
    # Monorail in two hairpins. Deliberately thinner than a playable roadway.
    rail=[]
    for sign in (-1,1):
        for k in range(41):
            a=pi*k/40
            rail.append(px(sign*(76+36*sin(a)),-252-sign*36*cos(a)))
    pen.line(rail+[rail[0]],"#5688a1",8,joint="curve")
    # The bases of non-driveable landmarks are only ink, never GPS anchors.
    for x,z,r in [(bay["wheel"][0],bay["wheel"][2],12.),
                  (bay["sanctum"][0],bay["sanctum"][2],19.)]:
        pen.ellipse((px(x-r,z-r),px(x+r,z+r)),outline="#6fa8b3",width=8)
        pen.ellipse((px(x-r*.36,z-r*.36),px(x+r*.36,z+r*.36)),fill="#6fa8b3")
    dest=WORLD/"chart.png"
    chart.resize((3072,3072),Image.Resampling.LANCZOS).save(dest)
    meta=dest.with_suffix(".png.import")
    if not meta.exists():
        meta.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\n'
                        'compress/mode=0\nmipmaps/generate=true\ndetect_3d/compress_to=0\n')
    print(dest)


if __name__=="__main__":
    emit()
