"""Run in Blender background mode. Usage in README. Modifies only generated art/scenes and game/assets/world."""
import json
from pathlib import Path
import random as rng
import sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
import geometry as g
import streets
import landmarks


def metadata(name,bounds,lanes,points,ground):
    # Use a connected center-line network. Missions and NPCs can reuse these nodes independently.
    roads=[]
    for i,x in enumerate(lanes):
        for j,z in enumerate(lanes):
            if i+1<len(lanes):
                roads.append([[x,z],[lanes[i+1],z]])
            if j+1<len(lanes):
                roads.append([[x,z],[x,lanes[j+1]]])
    data={'bounds':bounds,'ground':ground,'lanes':lanes,'roads':roads,'points':points,'collision':g.hits}
    if g.camera_blocks:
        data['camera'] = g.camera_blocks
    if g.airspace:
        data['airspace'] = g.airspace
    if g.camera_rails:
        data['camera_rails'] = g.camera_rails
    if g.blossoms:
        data['blossoms'] = g.blossoms
    (g.OUTPUT/(name+'.json')).write_text(json.dumps(data,ensure_ascii=False,separators=(',',':'))+'\n')


def district(name):
    g.begin()
    rng.seed(355+sum(map(ord,name)))
    streets.road(name)
    streets.street_life(name)
    landmarks.populate(name)
    metadata(name,[-67,67,-67,67],[-46,0,46],
             {'start':[0,18], 'garage':[-46,17], 'home':[6,13], 'landmark':[-9,-23],
              'landmark2':[9,23], 'east':[64,0], 'west':[-64,0], 'north':[0,-64], 'south':[0,64]},
             [[0,-.495,0,136,1,136]])
    g.finish(name)


def sunny():
    g.begin()
    from sunny import build
    build()
    metadata('sunny',[-45.8,45.8,-45.8,45.8],[-36,0,36],
             {'start':[0,14],'garage':[-36,17],'home':[5,12], 'landmark':[-5,-18], 'landmark2':[5,18],
              'north':[0,-40],'south':[0,40],'east':[40,0],'west':[-40,0]},[[0,-.495,0,94,1,94]])
    g.finish('sunny')


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    if "--vehicle-output" in args:
        if args[:-1] != ["extract_transport", "bike", "--vehicle-output"]:
            raise ValueError("Use extract_transport bike --vehicle-output DIRECTORY")
        g.OUTPUT = g.BLENDS = Path(args[-1]).resolve(strict=True)
        args = args[:-2]
    for name in (args or ['sunny', *streets.ZONE_PALETTES, 'bay', 'special', 'extract_transport', 'bike']):
        print('Building',name,flush=True)
        if name=='sunny':
            sunny()
        elif name=='bay':
            from bay import build_bay
            build_bay()
        elif name in ('special', 'liner'):
            from special import build_sets
            build_sets(metadata, only=None if name=='special' else name)
        elif name=='bike':
            from cycle import build_cycle
            build_cycle()
        elif name in ('transport', 'extract_transport', 'taxi'):
            from transport import build_fleet
            build_fleet(extract=name=='extract_transport', styles=['taxi'] if name=='taxi' else None)
        elif name in streets.ZONE_PALETTES:
            district(name)
        else:
            raise ValueError(f'Unknown art set {name}')
