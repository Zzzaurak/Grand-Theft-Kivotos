"""Convert the supplied stationary exercise prop into a street bicycle.

The source is untouched. Its local mesh is in a Z-up bind pose. Keep its UVs
and texture, discard the floor brackets, and give the wheels and cranks pivots.
"""
from pathlib import Path
import json
import struct
import tempfile

import bpy
import numpy as np

import geometry as g


def data():
    source = g.ROOT / 'game/assets/props/my_abydosclassroom_01_cycle.glb'
    with source.open('rb') as f:
        f.seek(12)
        length, _ = struct.unpack('<II', f.read(8))
        doc = json.loads(f.read(length))
        f.seek(8, 1)
        payload = f.read()

    def view(index):
        v = doc['bufferViews'][index]
        start = v.get('byteOffset', 0)
        return payload[start:start+v['byteLength']]

    def read(index):
        item = doc['accessors'][index]
        dtype = {5126:'<f4', 5123:'<u2', 5125:'<u4', 5121:'<u1'}[item['componentType']]
        size = {'VEC3':3, 'VEC4':4, 'VEC2':2, 'SCALAR':1}[item['type']]
        return np.frombuffer(view(item['bufferView']), dtype=dtype,
                             count=item['count']*size, offset=item.get('byteOffset',0)).reshape(-1,size)

    primitive = doc['meshes'][0]['primitives'][0]
    attributes = {key:read(index) for key,index in primitive['attributes'].items()}
    texture = view(doc['images'][0]['bufferView'])
    return attributes, read(primitive['indices']).reshape(-1,3), texture


def classify(points, faces, joints):
    # The source assigns the front wheel to the main body. Use the connected
    # tire and spoke islands as well as skin indices when splitting the mesh.
    groups = np.arange(len(points))
    by_position = {}
    for k, point in enumerate(points):
        key = tuple(point.round(4))
        groups[k] = by_position.setdefault(key, k)
    for indices in faces:
        group = min(groups[indices])
        for old in groups[indices]:
            if old != group:
                groups[groups==old] = group
    labels = np.full(len(points), 'Frame', dtype='U14')
    for island in np.unique(groups):
        mask = groups==island
        pts = points[mask]
        low, high = pts.min(axis=0), pts.max(axis=0)
        middle = (low+high)*.5
        span = high-low
        # The two separate training supports are the only low wide islands.
        if (high[2]<.047 or (low[2]<.03 and high[2]<.203 and low[1]>.11)):
            labels[mask] = 'Bracket'
        elif low[2]>.159 and high[2]<.227 and low[1]>.235 and abs(middle[0])>.033:
            labels[mask] = 'Bracket'
        elif np.any(joints[mask]>=2):
            labels[mask] = ('LeftPedal' if middle[0]>0 else 'RightPedal') if span[1]>.052 else 'Crank'
        elif span[0]<.042 and (span[2]>.24 or len(pts)==15) and abs(middle[1])>.104:
            labels[mask] = 'FrontWheel' if middle[1]<0 else 'RearWheel'
    return labels[faces[:,0]]


def material(texture):
    with tempfile.TemporaryDirectory() as folder:
        path = Path(folder)/'SeaBreeze.png'
        path.write_bytes(texture)
        image = bpy.data.images.load(str(path))
        image.pack()
        image.filepath = '//SeaBreeze.png'
    mat = g.material('ffffff')
    node = mat.node_tree.nodes.new('ShaderNodeTexImage')
    node.image = image
    node.location = (-400, 200)
    mat.node_tree.links.new(node.outputs['Color'], mat.node_tree.nodes.get('Principled BSDF').inputs['Base Color'])
    return mat


def build_cycle():
    g.begin()
    attr, faces, texture = data()
    points, uv = attr['POSITION'], attr['TEXCOORD_0']
    bone = attr['JOINTS_0'][np.arange(len(points)),attr['WEIGHTS_0'].argmax(axis=1)]
    parts = classify(points,faces,bone)
    mat = material(texture)
    scale = 1.36
    lift = np.array([0,0,.01615])
    pivots = {'Frame':lift, 'FrontWheel':(0,-.28175,.18775), 'RearWheel':(0,.28175,.18775),
              'Crank':(0,.0683,.19695), 'RightPedal':(-.077,.0683,.1081), 'LeftPedal':(.077,.0683,.2858)}
    for label, pivot in pivots.items():
        subset = faces[parts==label]
        indices, inverse = np.unique(subset.reshape(-1),return_inverse=True)
        assert len(indices)>10, label
        mesh = bpy.data.meshes.new(label)
        mesh.from_pydata(((points[indices]-pivot)*scale).tolist(),[],inverse.reshape(-1,3).tolist())
        mesh.update()
        coords = uv[indices][inverse].copy()
        coords[:,1] = 1.-coords[:,1]
        layer = mesh.uv_layers.new(name='UVMap')
        layer.data.foreach_set('uv',coords.flatten().tolist())
        for poly in mesh.polygons:
            poly.use_smooth = True
        mesh.normals_split_custom_set_from_vertices(attr['NORMAL'][indices].tolist())
        mesh.materials.append(mat)
        obj = bpy.data.objects.new(label,mesh)
        obj.location = (np.array(pivot)-lift)*scale
        bpy.context.collection.objects.link(obj)
    g.finish('bike')
