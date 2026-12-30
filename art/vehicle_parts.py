"""Extract just a vehicle from an actor GLB. Run offline inside Blender.

These source meshes store Z-up bind coordinates (front = -Y), exactly the
working axes in geometry.py. Use the skin's inverse bind matrices to recover
axles and turrets. The rest of the actor, including cut-in props, stays out.
"""
import json
from pathlib import Path
import re
import struct
import tempfile

import bpy
import numpy as np

import geometry as g


class Model:
    def __init__(self, actor, mesh_name):
        path = g.ROOT / 'material/models' / (actor + '.glb')
        with path.open('rb') as f:
            f.seek(12)
            length, _ = struct.unpack('<II', f.read(8))
            self.doc = json.loads(f.read(length))
            f.seek(8, 1)
            self.data = f.read()
        meshes = self.doc['meshes']
        index = next(i for i, mesh in enumerate(meshes) if mesh['name'] == mesh_name)
        self.primitives = meshes[index]['primitives']
        nodes = self.doc['nodes']
        instance = next(n for n in nodes if n.get('mesh') == index)
        skin = self.doc['skins'][instance['skin']]
        self.joints = [nodes[j]['name'] for j in skin['joints']]
        inverse = self.array(skin['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1)
        self.pivots = dict(zip(self.joints, np.linalg.inv(inverse)[:, :3, 3]))
        self.turret = set()

        def collect(i):
            self.turret.add(nodes[i]['name'])
            for child in nodes[i].get('children', []):
                collect(child)

        for i in skin['joints']:
            if nodes[i]['name'] == 'Bone_Head':
                collect(i)

    def view(self, index):
        view = self.doc['bufferViews'][index]
        offset = view.get('byteOffset', 0)
        return self.data[offset:offset + view['byteLength']]

    def array(self, index):
        info = self.doc['accessors'][index]
        dtype = {5126: '<f4', 5123: '<u2', 5125: '<u4', 5121: '<u1'}[info['componentType']]
        width = {'VEC3': 3, 'VEC4': 4, 'VEC2': 2, 'SCALAR': 1, 'MAT4': 16}[info['type']]
        return np.frombuffer(self.view(info['bufferView']), dtype=dtype,
                             count=info['count']*width, offset=info.get('byteOffset', 0)).reshape(-1, width)

    def material(self, index, label):
        src = self.doc['materials'][index]
        pbr = src['pbrMetallicRoughness']
        mat = bpy.data.materials.new(label)
        mat.use_nodes = True
        mat.use_backface_culling = not src.get('doubleSided', False)
        nodes = mat.node_tree.nodes
        shader = nodes.get('Principled BSDF')
        shader.inputs['Roughness'].default_value = .96
        if 'baseColorTexture' in pbr:
            ref = self.doc['textures'][pbr['baseColorTexture']['index']]
            image = self.doc['images'][ref['source']]
            with tempfile.TemporaryDirectory() as folder:
                path = Path(folder)/(label+'.png')
                path.write_bytes(self.view(image['bufferView']))
                texture = bpy.data.images.load(str(path))
                texture.pack()
                texture.filepath = '//'+path.name
            sample = nodes.new('ShaderNodeTexImage')
            sample.image = texture
            sample.location = (-430, 180)
            mat.node_tree.links.new(sample.outputs['Color'], shader.inputs['Base Color'])
            if src.get('alphaMode') == 'BLEND':
                mat.node_tree.links.new(sample.outputs['Alpha'], shader.inputs['Alpha'])
                mat.surface_render_method = 'BLENDED'
        else:
            shader.inputs['Base Color'].default_value = (.53, .86, 1., 1.)
            shader.inputs['Alpha'].default_value = .28
            mat.surface_render_method = 'BLENDED'
        return mat

    def part(self, bone):
        if bone in self.turret:
            return 'Crown'
        if bone in ('bone_wing_02', 'bone_wing_03'):
            return 'Fan'
        if bone in ('bone_wing_04', 'bone_wing_05'):
            return 'TailFan'
        if re.fullmatch(r'[LR]_Tire_\d\d_T|L_Tire_00|bone_car_wheels_\d\d', bone):
            return 'Tyre_'+bone
        if bone in ('bone_ladle', 'bone_pan', 'bone_knife', 'bone_pot', 'bone_cuttingboard', 'bone_Bullet_01'):
            return 'Omit'
        return 'Chassis'

    def extract(self, style, scale, center):
        pivot_bones = {'Crown': 'Bone_Head', 'Fan': 'bone_wing_02', 'TailFan': 'bone_wing_04'}
        labels = np.array([self.part(name) for name in self.joints], dtype=object)
        offset = np.array([0., center, 0.])
        for slot, primitive in enumerate(self.primitives):
            attr = {key: self.array(i) for key, i in primitive['attributes'].items()}
            points = attr['POSITION']
            if slot == 0:
                offset[2] = points[:, 2].min()
            faces = self.array(primitive['indices']).reshape(-1, 3)
            joints = attr['JOINTS_0'][np.arange(len(points)), attr['WEIGHTS_0'].argmax(axis=1)]
            # A few faces have just one vertex weighted to an adjacent part.
            a, b, c = labels[joints[faces]].T
            names = np.where(b == c, b, a)
            keep = names != 'Omit'
            faces, names = faces[keep], names[keep]
            # Tread vertices share weights with wheels but the belt itself
            # wraps the whole chassis. Give it an independent scrolling UV.
            if slot and style in ('light', 'heavy', 'sweeper', 'enforcer'):
                x = points[faces, 0].mean(axis=1)*scale
                names = np.where(abs(x) < .5, 'Exhaust', np.where(x > 0, 'TreadL', 'TreadR'))
                label = 'Belt'
            else:
                label = 'Glass' if slot else 'Livery'
                if slot and style == 'heli':
                    # Discard the pre-painted rotor blur discs. Spin the solid blades.
                    names = np.where(np.isin(names, ['Fan', 'TailFan']), 'Omit', names)
            mat = self.material(primitive['material'], label)
            paint = bodywork(style, mat, attr['TEXCOORD_0'][faces], names) if label == 'Livery' else None
            if paint is not None and style == 'heli':
                paint[0][:] &= np.array([self.joints[j] == 'Bone_Body' for j in joints[faces[:, 0]]])
            for name in sorted(set(names) - {'Omit'}):
                name = str(name)
                pivot = self.pivots.get(pivot_bones.get(name, name.removeprefix('Tyre_')), offset)
                part = name + ('Glass' if label == 'Glass' else '')
                mask = names == name
                obj = add_mesh(part, attr, faces[mask], pivot, offset, scale, mat)
                if paint is not None and paint[0][mask].any():
                    obj.data.materials.append(paint[1])
                    obj.data.polygons.foreach_set('material_index', paint[0][mask].astype('i').tolist())


# Select the plain paint swatches on the supplied UV atlases. Keep decals,
# windows, rubber, interiors and trim on the original textured material.
# The second color is the starting paint for the corresponding garage model.
PAINT = {
    'light':   ('d8b687', 'd8b687'),
    'heavy':   ('adb7c1', 'adb7c1'),
    'patrol':  ('4f5969', 'f2f8ff'),
    'convoy':  ('4f5969', '297ed4'),
    'van':     ('ffaa01', 'f6a534'),
    'car':     ('dee0e1', 'f2f6f9'),
    'taxi':    ('dee0e1', 'ffbf24'),
    'heli':    ('4f5168', 'dcebf7'),
}


def bodywork(style, mat, uv, parts):
    if style not in PAINT:
        return None
    sample, color = PAINT[style]
    image = next(node.image for node in mat.node_tree.nodes if node.type == 'TEX_IMAGE')
    w, h = image.size
    pixels = np.empty(4*w*h, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    # Test the corners and centroid of each triangle on the byte texture so
    # that a large face containing a printed marking is not painted over.
    probes = np.concatenate([uv, uv.mean(axis=1, keepdims=True)], axis=1)
    u, v = ((probes%1 * (w, h)).astype(int)).transpose(2, 0, 1)
    rgb = pixels.reshape(h, w, 4)[h-1-v, u, :3]
    target = np.array(list(bytes.fromhex(sample)))/255
    selected = (abs(rgb-target).max(axis=(1, 2)) < .016) & np.isin(parts, ['Chassis', 'Crown'])
    if not selected.any():
        raise ValueError(f'No paintable panels in {style}')
    # The tanks retain the full crests, numbering and camouflage in this
    # layer too. The garage can tint them without changing any other vehicle.
    panel = mat.copy() if style in ('heavy', 'light') else g.material(color).copy()
    panel.name = 'Bodywork'
    return selected, panel


def add_mesh(label, attr, faces, pivot, offset, scale, mat):
    indices, inverse = np.unique(faces.reshape(-1), return_inverse=True)
    mesh = bpy.data.meshes.new(label)
    mesh.from_pydata(((attr['POSITION'][indices]-pivot)*scale).tolist(), [], inverse.reshape(-1, 3).tolist())
    mesh.update()
    coords = attr['TEXCOORD_0'][indices][inverse].copy()
    coords[:, 1] = 1.-coords[:, 1]
    mesh.uv_layers.new(name='UVMap').data.foreach_set('uv', coords.flatten().tolist())
    for poly in mesh.polygons:
        poly.use_smooth = True
    mesh.normals_split_custom_set_from_vertices(attr['NORMAL'][indices].tolist())
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(label, mesh)
    obj.location = (pivot-offset)*scale
    bpy.context.collection.objects.link(obj)
    return obj
