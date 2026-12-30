"""Procedural miniature sets. Coordinates inside the script follow Godot (Y up, metres)."""
from pathlib import Path
from math import cos, sin, tau, pi

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
OUTPUT = ROOT / 'game/assets/world'
BLENDS = HERE / 'scenes'
OUTPUT.mkdir(parents=True, exist_ok=True)
BLENDS.mkdir(parents=True, exist_ok=True)
FONTS = ['/System/Library/Fonts/Supplemental/Arial Bold.ttf',
         '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
         'C:/Windows/Fonts/arialbd.ttf']

# Static geometry is batched and split by material. Keep geometry requiring animation separate.
def convert(pt):
    x, y, z = pt
    return (x,-z,y)


def begin():
    global materials, verts, polygons, colors, font, hits, camera_blocks, signs, airspace, blossoms, camera_rails
    bpy.ops.wm.read_factory_settings(use_empty=True)
    materials, verts, polygons, colors, hits, signs = {}, [], [], [], [], []
    camera_blocks = []
    camera_rails = []
    airspace = []
    blossoms = []
    font = next((bpy.data.fonts.load(path) for path in FONTS if Path(path).exists()), None)


def material(tint):
    if tint not in materials:
        glow = tint.startswith('+')
        hexcode = tint.lstrip('+')
        mat = bpy.data.materials.new(('Glow_' if glow else 'Paint_') + hexcode)
        rgba = tuple((int(hexcode[i:i+2],16)/255.)**2.2 for i in [0,2,4]) + (1.,)
        mat.diffuse_color = rgba
        mat.use_nodes = True
        node = mat.node_tree.nodes.get('Principled BSDF')
        node.inputs['Base Color'].default_value = rgba
        node.inputs['Roughness'].default_value = .97
        if glow:
            node.inputs['Emission Color'].default_value = rgba
            node.inputs['Emission Strength'].default_value = .65
        materials[tint] = mat
    return materials[tint]


def emit(points, faces, tint):
    start = len(verts)
    verts.extend(convert(pt) for pt in points)
    polygons.extend(tuple(start + i for i in face) for face in faces)
    colors.extend([tint]*len(faces))


def batch(name, origin=(0,0,0), smooth=False):
    if not verts:
        return
    mesh = bpy.data.meshes.new(name)
    offset = convert(origin)
    mesh.from_pydata(verts if origin == (0,0,0) else
                     [(u-offset[0],v-offset[1],w-offset[2]) for u,v,w in verts],[],polygons)
    mesh.update()
    if smooth:
        # Only the triangular foliage/rocks need shared normals. Preserve
        # the hard edges of planters, balcony slabs and steel girders.
        mesh.polygons.foreach_set('use_smooth', [len(face)==3 for face in polygons])
    indices = {}
    for c in dict.fromkeys(colors):
        indices[c] = len(indices)
        mesh.materials.append(material(c))
    mesh.polygons.foreach_set('material_index',[indices[c] for c in colors])
    ob=bpy.data.objects.new(name,mesh)
    ob.location = offset
    bpy.context.collection.objects.link(ob)
    verts.clear()
    polygons.clear()
    colors.clear()


def tidysigns():
    if not signs:
        return
    bpy.ops.object.select_all(action='DESELECT')
    for s in signs:
        s.select_set(True)
        bpy.context.view_layer.objects.active=s
    bpy.ops.object.convert(target='MESH')
    if len(signs) > 1:
        bpy.ops.object.join()
    bpy.context.object.name='Lettering'
    signs.clear()


def finish(name, save=True):
    batch('Details')
    tidysigns()
    if save:
        bpy.ops.wm.save_as_mainfile(filepath=str(BLENDS/(name+'.blend')), compress=True)
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT/(name+'.glb')), export_format='GLB',
                              export_animations=False, export_cameras=False, export_lights=False)


def block(x,y,z,w,h,d):
    hits.append([round(v,4) for v in [x,y,z,w,h,d]])


def air_block(x,base,z,w,h,d):
    """Flight volumes use the floor altitude, unlike the centre-based body shapes."""
    if min(w,h,d) <= 0:
        raise ValueError('An air volume must have positive extents')
    airspace.append([round(v,4) for v in (x,base,z,w,h,d)])


def camera_block(x,y,z,w,h,d):
    camera_blocks.append([round(v,4) for v in [x,y,z,w,h,d]])


def box(x,y,z,w,h,d,c,solid=False,a=0):
    if solid:
        block(x,y,z,w,h,d)
    pts = [(x+i*w*cos(a)/2+k*d*sin(a)/2,y+j*h/2,z-i*w*sin(a)/2+k*d*cos(a)/2)
           for i,j,k in [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),
                         (-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]]
    emit(pts, [(3,2,1,0),(4,5,6,7),(0,1,5,4),(7,6,2,3),(4,7,3,0),(1,2,6,5)], c)


def cylinder(x,y,z,r,h,c,n=12,top=None,a=0):
    # y is the level of the bottom of the cylinder.
    r2 = r if top is None else top
    pts = [(x+radius*cos(a+tau*i/n),level,z+radius*sin(a+tau*i/n))
           for radius,level in [(r,y),(r2,y+h)] for i in range(n)]
    faces = [tuple(range(n)),tuple(reversed(range(n,n*2)))]
    faces += [(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)]
    emit(pts,faces,c)


def camera_rail(start, end, radius):
    """The lens can travel through open trusses and under thin oblique braces."""
    camera_rails.append([round(v,4) for v in (*start,*end,radius)])


def beam(start,end,r,c,n=8,camera=False):
    if camera:
        camera_rail(start,end,r)
    base = Vector(start)
    tip = Vector(end)
    axis = (tip-base).normalized()
    u = axis.orthogonal().normalized()
    v = u.cross(axis)
    pts = [center+r*(u*cos(tau*i/n)+v*sin(tau*i/n)) for center in (base,tip) for i in range(n)]
    faces = [tuple(range(n)),tuple(reversed(range(n,n*2)))]
    faces += [(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)]
    emit(pts,faces,c)


def ring(x,y,z,r,thickness,color,vertical=False,n=28,camera=False):
    def pt(i):
        theta = tau*i/n
        if vertical:
            return (x+r*cos(theta),y+r*sin(theta),z)
        return (x+r*cos(theta),y,z+r*sin(theta))
    for k in range(n):
        beam(pt(k),pt(k+1),thickness,color,6,camera=camera)


def ico_data(subdivisions):
    bm=bmesh.new()
    bmesh.ops.create_icosphere(bm,subdivisions=subdivisions,radius=1)
    bm.verts.index_update()
    points = [tuple(v.co) for v in bm.verts]
    faces = [tuple(v.index for v in f.verts) for f in bm.faces]
    bm.free()
    return points, faces


ICO = ico_data(2)


def ball(x,y,z,w,h,d,c):
    points,faces=ICO
    emit([(x+u*w,y+v*h,z+k*d) for u,v,k in points], faces,c)


def text(x,y,z,label,size,c,a=0):
    curve=bpy.data.curves.new('sign','FONT')
    curve.body=label
    curve.align_x='CENTER'
    curve.align_y='CENTER'
    if font:
        curve.font=font
    curve.size=size
    curve.extrude=.01
    curve.resolution_u=3
    obj=bpy.data.objects.new(label,curve)
    bpy.context.collection.objects.link(obj)
    obj.location=convert((x,y,z))
    obj.rotation_euler=Matrix(((cos(a),0,sin(a)),(sin(a),0,-cos(a)),(0,1,0))).to_euler()
    curve.materials.append(material(c))
    signs.append(obj)


def stripe(x,z,w,d,c,y=.011):
    box(x,y,z,w,.008,d,c)
