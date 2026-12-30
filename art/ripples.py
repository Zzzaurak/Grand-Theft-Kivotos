"""Bake one wrapping data texture for the Bay's wind-driven capillaries.

Red/green encode the signed surface gradient, blue holds crest shape, alpha
holds broken drybrush paths. No colour, geometry, lighting or reflection is
baked into the texture. Run with Python, numpy and Pillow.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

PATH = Path(__file__).resolve().parents[1] / "game/assets/world/whitecaps.png"


def field(n, rng):
    # Modes are integral in both axes. The repeated domain and its derivatives
    # match at the seams, even for the longer oblique waves.
    x = np.fft.rfftfreq(n)[None, :] * n
    z = np.fft.fftfreq(n)[:, None] * n
    freq = np.hypot(x * 2.28, z - .44*x)
    taper = np.exp(-((np.log(freq+.01)-np.log(19.))/.92)**2)
    taper *= np.exp(-(freq/68.)**2)
    spectrum = np.fft.rfft2(rng.normal(size=(n,n))) * taper / (freq+.02)**1.8
    surf = np.fft.irfft2(spectrum)
    surf /= surf.std()
    # A mild trochoidal warp sharpens crests without clipping the troughs.
    base = surf + .12*(surf**2-1)
    dx, dz = ((np.roll(base, -1, i)-np.roll(base, 1, i))*.5 for i in (1,0))
    grad = np.hypot(dx, dz).mean()
    slopes = [.5+.218*np.tanh(component/(1.23*grad))+.046*component/grad for component in (dx,dz)]
    return slopes[0], slopes[1], .5+.204*surf


def strokes(n, rng):
    # Hand-shaped spits of foam. Multiple small, offset nib tips form gaps and
    # satellites, a useful counterweight to the broad rhythm of the swell.
    scale = 3
    img = Image.new("L",(scale*n,)*2,1)
    draw = ImageDraw.Draw(img)
    nibs = [
        [(-1,0),(-.47,-.6),(-.2,-.45),(.14,-1),(.53,-.72),(.82,-.26),
         (1,.23),(.42,.53),(.15,.18),(-.04,.69),(-.7,.26)],
        [(-1,.08),(-.58,-.75),(-.22,-.48),(.31,-.61),(.44,-1),(.77,-.4),
         (1,-.47),(.61,.1),(.41,.06),(.1,.51),(-.06,.26),(-.37,.72),(-.27,.02)],
        [(-1,.58),(-.6,-.62),(-.3,-.98),(.08,-.44),(.4,-.65),(.72,-.35),
         (1,.3),(.28,-.03),(-.2,-.09),(-.43,-.17),(-.65,.04)]]
    for _ in range(round(n*n*.00235)):
        x,z = rng.random(2)*n
        r = rng.uniform(3,14)
        a = rng.normal(-.03,.25)
        tangent = np.array([np.cos(a),np.sin(a)])*r
        cross = np.array([-tangent[1],tangent[0]])*rng.uniform(.09,.36)
        for tip in range(int(rng.integers(1,4))):
            center = np.array([x,z]) + tip*(tangent*rng.uniform(-.64,.77)+cross*rng.uniform(-2.7,2.7))
            points = np.array([center+(tangent*u+cross*v)/(1+.66*tip)
                               for u,v in nibs[rng.integers(len(nibs))]])
            ink = int(rng.uniform(157,256))
            for i in (-n,0,n):
                for j in (-n,0,n):
                    if -r*5<x+i<n+r*5 and -r*5<z+j<n+r*5:
                        draw.polygon([tuple(p) for p in (points+(i,j))*scale],fill=ink)
    return np.asarray(img.resize((n,n),Image.Resampling.BOX))/255.


def bake(n=1024):
    rng=np.random.default_rng(8816)
    packed=np.stack((*field(n,rng),strokes(n,rng)),axis=-1)
    Image.fromarray(np.uint8(np.clip(packed,0,1)*255+.5)).save(PATH)
    cfg=PATH.with_suffix(".png.import")
    if not cfg.exists():
        cfg.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\n'
                       'compress/mode=0\nmipmaps/generate=true\nprocess/fix_alpha_border=false\n'
                       'detect_3d/compress_to=0\n')
    print(PATH)


if __name__=='__main__':
    bake()
