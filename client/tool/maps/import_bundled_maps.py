"""Cook pinned CC0 starter scenes into playable, tree-free bundled maps.

Run from anywhere: python3 client/tool/maps/import_bundled_maps.py
Source downloads and licences are recorded beside each map. Collision proxies
are conservative boxes, not a claim of arbitrary triangle-mesh physics.
"""
import copy
import hashlib
import json
import math
import re
import struct
import subprocess
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
SOURCES = {
    'hill_town': ('town', 'tactical-shooter-hill-town', '27595', 'Hill Town'),
    'loading_depot': ('depot', 'self-storage-facility-and-loading-bay', '34733', 'Loading Depot'),
    'parking_deck': ('parking', 'car-park-and-road-vehicle-fleet', '32562', 'Parking Deck'),
}
EXPECTED = {
    'hill_town': '5e7544e5fe2253c131a45f4f83a97e48a03e04d4b24c89ca1c4c2363c5729c4a',
    'loading_depot': '75b4d2818472d5c97c54ae34e7a38ff519895f211b001eb28d774dff640f7bd6',
    'parking_deck': 'a267142f68aaa68e031ce97299d0775d3b6ed55010ea96a32e6b0768ad7813e5',
}


def fetch(url, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    if not path.exists():
        subprocess.run(['curl', '-fsSL', '--retry', '3', url, '-o', str(path)], check=True)
    return path.read_bytes()


def read_glb(data):
    size = struct.unpack_from('<I', data, 12)[0]
    doc = json.loads(data[20:20 + size])
    length, kind = struct.unpack_from('<II', data, 20 + size)
    assert kind == 0x004e4942
    return doc, data[28 + size:28 + size + length]


def write_glb(doc, binary, path):
    binary += bytes(-len(binary) % 4)
    doc['buffers'] = [{'byteLength': len(binary)}]
    payload = json.dumps(doc, separators=(',', ':')).encode()
    payload += b' ' * (-len(payload) % 4)
    path.write_bytes(struct.pack('<III', 0x46546c67, 2, 28 + len(payload) + len(binary)) +
                     struct.pack('<II', len(payload), 0x4e4f534a) + payload +
                     struct.pack('<II', len(binary), 0x004e4942) + binary)


def transform(node):
    if 'matrix' in node:
        return np.array(node['matrix']).reshape(4, 4).T
    x, y, z, w = node.get('rotation', [0, 0, 0, 1])
    m = np.eye(4)
    m[:3, :3] = [[1-2*y*y-2*z*z, 2*x*y-2*z*w, 2*x*z+2*y*w],
                 [2*x*y+2*z*w, 1-2*x*x-2*z*z, 2*y*z-2*x*w],
                 [2*x*z-2*y*w, 2*y*z+2*x*w, 1-2*x*x-2*y*y]]
    m[:3, :3] *= node.get('scale', [1, 1, 1])
    m[:3, 3] = node.get('translation', [0, 0, 0])
    return m


def accessor(doc, binary, index):
    a = doc['accessors'][index]
    v = doc['bufferViews'][a['bufferView']]
    dtype = {5120: 'i1', 5121: 'u1', 5122: '<i2', 5123: '<u2', 5125: '<u4', 5126: '<f4'}[a['componentType']]
    width = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
    stride = v.get('byteStride', np.dtype(dtype).itemsize * width)
    result = np.ndarray((a['count'], width), dtype=dtype, buffer=binary,
                        offset=v.get('byteOffset', 0) + a.get('byteOffset', 0),
                        strides=(stride, np.dtype(dtype).itemsize)).astype(float)
    if a.get('normalized'):
        info = np.iinfo(dtype)
        result = np.maximum(-1, result / info.max)
    return result


def batch_static(doc, binary):
    """Bake static transforms and group by material to bound Scene draw calls."""
    old_nodes = doc['nodes']
    parents = {child:i for i,n in enumerate(old_nodes) for child in n.get('children', [])}
    matrices = {}
    def matrix(i):
        if i not in matrices: matrices[i] = (matrix(parents[i]) if i in parents else np.eye(4)) @ transform(old_nodes[i])
        return matrices[i]
    groups = {}
    for i, node in enumerate(old_nodes):
        if 'mesh' not in node: continue
        m = matrix(i)
        normal_matrix = np.linalg.inv(m[:3,:3]).T
        for primitive in doc['meshes'][node['mesh']]['primitives']:
            attrs = primitive['attributes']
            pos = accessor(doc, binary, attrs['POSITION'])
            pos = (m @ np.column_stack((pos,np.ones(len(pos)))).T).T[:,:3]
            normals = accessor(doc, binary, attrs['NORMAL']) @ normal_matrix.T
            normals /= np.maximum(np.linalg.norm(normals, axis=1)[:,None], 1e-12)
            uv = accessor(doc,binary,attrs['TEXCOORD_0']) if 'TEXCOORD_0' in attrs else np.zeros((len(pos),2))
            indices = accessor(doc,binary,primitive['indices']).astype(np.uint32).reshape(-1,3)
            if np.linalg.det(m[:3,:3]) < 0: indices = indices[:,[0,2,1]]
            groups.setdefault(primitive.get('material',0),[]).append((pos,normals,uv,indices))
    data = bytearray(binary)
    def stream(values, kind, dtype):
        values = np.asarray(values,dtype=dtype)
        data.extend(bytes(-len(data)%4))
        view = len(doc['bufferViews'])
        doc['bufferViews'].append(dict(buffer=0,byteOffset=len(data),byteLength=values.nbytes))
        data.extend(values.tobytes())
        item = dict(bufferView=view,componentType=5125 if kind=='SCALAR' else 5126,count=len(values),type=kind)
        if kind=='VEC3': item.update(min=values.min(axis=0).tolist(),max=values.max(axis=0).tolist())
        index=len(doc['accessors']);doc['accessors'].append(item);return index
    primitives=[]
    for material, pieces in sorted(groups.items()):
        offset=0; ids=[]
        for pos,normal,uv,index in pieces:
            ids.append(index+offset);offset+=len(pos)
        positions=np.concatenate([p[0] for p in pieces])
        normals=np.concatenate([p[1] for p in pieces])
        uvs=np.concatenate([p[2] for p in pieces])
        vertices = np.column_stack((positions,normals,uvs)).astype('<f4')
        unique, inverse = np.unique(vertices,axis=0,return_inverse=True)
        remapped = inverse[np.concatenate(ids).reshape(-1)]
        primitives.append(dict(material=material,attributes=dict(POSITION=stream(unique[:,:3],'VEC3','<f4'),NORMAL=stream(unique[:,3:6],'VEC3','<f4'),TEXCOORD_0=stream(unique[:,6:],'VEC2','<f4')),indices=stream(remapped,'SCALAR','<u4')))
    doc['nodes']=[dict(name='static map material batches',mesh=0)]
    doc['meshes']=[dict(name='static map',primitives=primitives)]
    doc['scenes']=[dict(nodes=[0])];doc['scene']=0
    doc.pop('skins',None)
    doc['extensionsRequired']=[e for e in doc.get('extensionsRequired',[]) if e!='KHR_mesh_quantization']
    return bytes(data),len(primitives)


def compact(doc, binary):
    """Strip unreachable authoring data, including removed tree meshes/streams."""
    mesh_accessors = set()
    mats = set()
    for mesh in doc['meshes']:
        for primitive in mesh['primitives']:
            mesh_accessors.update(primitive['attributes'].values())
            if 'indices' in primitive: mesh_accessors.add(primitive['indices'])
            if 'material' in primitive: mats.add(primitive['material'])
    def remap_list(key, used):
        values = sorted(used)
        mapping = {old: new for new, old in enumerate(values)}
        doc[key] = [doc.get(key, [])[i] for i in values]
        return mapping
    material_map = remap_list('materials', mats)
    accessor_map = remap_list('accessors', mesh_accessors)
    for mesh in doc['meshes']:
        for primitive in mesh['primitives']:
            primitive['attributes'] = {k:accessor_map[v] for k,v in primitive['attributes'].items()}
            if 'indices' in primitive: primitive['indices'] = accessor_map[primitive['indices']]
            if 'material' in primitive: primitive['material'] = material_map[primitive['material']]
    texture_refs = []
    def textures(obj):
        if isinstance(obj, dict):
            for k,v in obj.items():
                if k.endswith('Texture') and isinstance(v, dict) and 'index' in v: texture_refs.append(v)
                else: textures(v)
        elif isinstance(obj, list):
            for v in obj: textures(v)
    textures(doc['materials'])
    texture_map = remap_list('textures', {v['index'] for v in texture_refs})
    for v in texture_refs: v['index'] = texture_map[v['index']]
    image_refs = []
    for texture in doc['textures']:
        if 'source' in texture: image_refs.append(texture)
        for ext in texture.get('extensions', {}).values():
            if 'source' in ext: image_refs.append(ext)
    image_map = remap_list('images', {v['source'] for v in image_refs})
    for v in image_refs: v['source'] = image_map[v['source']]
    views = {a['bufferView'] for a in doc['accessors']}
    views.update(i['bufferView'] for i in doc['images'] if 'bufferView' in i)
    view_map = remap_list('bufferViews', views)
    for a in doc['accessors']: a['bufferView'] = view_map[a['bufferView']]
    for i in doc['images']:
        if 'bufferView' in i: i['bufferView'] = view_map[i['bufferView']]
    packed = bytearray()
    for view in doc['bufferViews']:
        packed.extend(bytes(-len(packed)%4))
        offset = view.get('byteOffset', 0)
        view['byteOffset'] = len(packed)
        packed.extend(binary[offset:offset+view['byteLength']])
    return bytes(packed)


def cook(map_id, label, slug, source_id, title):
    out = ROOT / 'assets/maps' / map_id
    out.mkdir(parents=True, exist_ok=True)
    url = f'https://cdn.3dassets.dev/assets/{source_id}/v1/model.glb'
    data = fetch(url, Path(f'/tmp/p106-{label}-source.glb'))
    digest = hashlib.sha256(data).hexdigest()
    if map_id in EXPECTED and EXPECTED[map_id] != digest:
        raise ValueError(f'{map_id}: upstream source changed')
    d, binary = read_glb(data)
    nodes = d['nodes']
    worlds = {}
    parent = {}
    for i, n in enumerate(nodes):
        for child in n.get('children', []): parent[child] = i
    def world(i):
        if i not in worlds: worlds[i] = (world(parent[i]) if i in parent else np.eye(4)) @ transform(nodes[i])
        return worlds[i]
    def points(i):
        n = nodes[i]
        if 'mesh' not in n: return []
        values = []
        for primitive in d['meshes'][n['mesh']]['primitives']:
            p = accessor(d, binary, primitive['attributes']['POSITION'])
            p = (world(i) @ np.column_stack((p, np.ones(len(p)))).T).T[:, :3]
            p[:, 2] *= -1  # Scene reflects glTF Z exactly once.
            values.append((p, primitive))
        return values
    banned = re.compile(r'tree|foliage|olive|operator|trooper|officer|veteran|gunner|desert-scout|assault-rifle|defender-carbine|pump-shotgun|objective-device|defuse-kit|riot-shield', re.I)
    removed = set()
    def remove(i):
        removed.add(i)
        for j in nodes[i].get('children', []): remove(j)
    for i, n in enumerate(nodes):
        if banned.search(n.get('name', '')): remove(i)
    keep = [i for i in range(len(nodes)) if i not in removed]
    remap = {old: new for new, old in enumerate(keep)}
    objects = []
    for i in keep:
        name = nodes[i].get('name', '')
        if '/' in name or not re.match(r'^\d{3}-', name): continue
        leaves = []
        def visit(j):
            if j in removed: return
            for p, primitive in points(j): leaves.append((p, primitive))
            for child in nodes[j].get('children', []): visit(child)
        visit(i)
        if leaves: objects.append((name, leaves))
    floor = {'town': .12, 'depot': .01, 'parking': .43}[label]
    # Playable deck/yard bounds deliberately exclude descending exit ramps.
    bounds = {'town': ([-10, -1, -9], [10, 10, 9]),
              'depot': ([-10.5, -1, -9], [10.5, 8, 9]),
              'parking': ([-18, -1, -9], [18, 8, 9])}[label]
    boxes = []
    def add_box(name, low, high):
        low, high = np.array(low), np.array(high)
        low = np.maximum(low, bounds[0])
        high = np.minimum(high, bounds[1])
        low[1] = max(low[1], floor)
        if high[1] <= floor + .025 or (high-low).min() < .015: return
        if high[0] < bounds[0][0] or low[0] > bounds[1][0] or high[2] < bounds[0][2] or low[2] > bounds[1][2]: return
        boxes.append(dict(id=f'proxy_{len(boxes):04d}', center=((low+high)/2).round(5).tolist(), size=(high-low).round(5).tolist()))
    decoration = re.compile(r'floor|ground|deck-slab|marking|bay-tile|lamp|sign|number|padlock|camera|barrier-tape|roof|ridge|gable|parapet', re.I)
    for name, leaves in objects:
        if decoration.search(name):
            if 'parapet' not in name: continue
        all_p = np.concatenate([p for p, _ in leaves])
        low, high = all_p.min(axis=0), all_p.max(axis=0)
        if 'arched-passage' in name or 'freestanding-archway' in name:
            axis = 0 if high[0]-low[0] > high[2]-low[2] else 2
            # Opening remains clear; lintel is a conservative flat arch proxy.
            center = (low[axis]+high[axis])/2
            for side in [-1, 1]:
                a, b = low.copy(), high.copy()
                if side < 0: b[axis] = center-1.2
                else: a[axis] = center+1.2
                add_box(name, a, b)
            a = low.copy(); a[1] += 2.5
            add_box(name, a, high)
        elif 'stair' in name and 'core' not in name:
            # Preserve individual horizontal treads instead of blocking the
            # flight with one tall box. Decorative railings are separate.
            for p, primitive in leaves:
                if 'indices' not in primitive: continue
                indices = accessor(d, binary, primitive['indices']).astype(int).reshape(-1, 3)
                for tri in p[indices]:
                    a, b = tri.min(axis=0), tri.max(axis=0)
                    if b[1]-a[1] < .003 and min(b[0]-a[0], b[2]-a[2]) > .12:
                        a[1] -= .12
                        add_box(name, a, b)
        elif 'storage-unit' in name or 'door' in name or 'gate' in name:
            # Separate authored pieces preserve corridor and doorway gaps.
            for p, _ in leaves: add_box(name, p.min(axis=0), p.max(axis=0))
        else:
            add_box(name, low, high)
    # Exact duplicate treads/parts do not need duplicate collision queries.
    boxes = list({tuple(b['center']+b['size']): b for b in boxes}.values())
    for i, box in enumerate(boxes): box['id'] = f'proxy_{i:04d}'
    def clear(x, z):
        if not(bounds[0][0]+.7 < x < bounds[1][0]-.7 and bounds[0][2]+.7 < z < bounds[1][2]-.7): return False
        for b in boxes:
            c, size = b['center'], b['size']
            if c[1]+size[1]/2 <= floor+.01 or c[1]-size[1]/2 >= floor+1.9: continue
            if abs(x-c[0]) < size[0]/2+.4 and abs(z-c[2]) < size[2]/2+.4: return False
        return True
    grid = {(x,z) for x in range(math.ceil(bounds[0][0])+1, math.floor(bounds[1][0]))
                    for z in range(math.ceil(bounds[0][2])+1, math.floor(bounds[1][2])) if clear(x,z)}
    components = []
    while grid:
        comp = {grid.pop()}; pending = list(comp)
        while pending:
            x,z = pending.pop()
            for p in [(x+1,z),(x-1,z),(x,z+1),(x,z-1)]:
                if p in grid:
                    grid.remove(p); comp.add(p); pending.append(p)
        components.append(comp)
    component = max(components, key=len)
    start = min(component, key=lambda p: (p[1], abs(p[0])))
    end = max(component, key=lambda p: (p[0]-start[0])**2+(p[1]-start[1])**2)
    targets = []
    candidates = sorted(component, key=lambda p: -((p[0]-start[0])**2+(p[1]-start[1])**2))
    for x,z in candidates:
        if (x-start[0])**2+(z-start[1])**2 < 16: continue
        if all((x-t['position'][0])**2+(z-t['position'][2])**2 >= 9 for t in targets):
            targets.append(dict(id=f'target_{len(targets)}', position=[x, floor+1.22, z], moving=False))
            if len(targets) == 6: break
    assert len(targets) == 6, (map_id, len(component), len(targets))
    level = dict(schemaVersion=2, id=map_id, name=title, scene='level.glb',
                 coordinates=dict(up='Y', unit='meters', forward='+Z'),
                 bounds=dict(min=bounds[0],max=bounds[1]), floorHeight=floor,
                 northYawDegrees=0, colliders=boxes,
                 spawns=[dict(id='spawn_a', team='a',position=[start[0],floor,start[1]],yawDegrees=0),
                         dict(id='spawn_b',team='b',position=[end[0],floor,end[1]],yawDegrees=180)],
                 buyZones=[dict(id='buy_a',team='a',center=[min(bounds[1][0]-2.5,max(bounds[0][0]+2.5,start[0])),floor+1.5,min(bounds[1][2]-2.5,max(bounds[0][2]+2.5,start[1]))],size=[5,3,5]),
                           dict(id='buy_b',team='b',center=[min(bounds[1][0]-2.5,max(bounds[0][0]+2.5,end[0])),floor+1.5,min(bounds[1][2]-2.5,max(bounds[0][2]+2.5,end[1]))],size=[5,3,5])],
                 targets=targets, pickups=[], lights=[])
    # Prune banned scene subtrees and their meshes. Never ship staged operators
    # as if they were gameplay bots, or leave removed tree nodes in the scene.
    d['nodes'] = [copy.deepcopy(nodes[i]) for i in keep]
    for node in d['nodes']:
        if 'children' in node: node['children'] = [remap[j] for j in node['children'] if j in remap]
    for scene in d['scenes']: scene['nodes'] = [remap[j] for j in scene['nodes'] if j in remap]
    used_mesh = sorted({n['mesh'] for n in d['nodes'] if 'mesh' in n})
    mesh_map = {old:new for new,old in enumerate(used_mesh)}
    d['meshes'] = [d['meshes'][i] for i in used_mesh]
    for node in d['nodes']:
        if 'mesh' in node: node['mesh'] = mesh_map[node['mesh']]
    d.pop('animations', None)
    d['asset']['generator'] = 'Protocol106 curated CC0 map cooker'
    d['asset']['copyright'] = '3DAssets.dev, CC0-1.0; scene adapted by Protocol106'
    binary, batches = batch_static(d, binary)
    binary = compact(d, binary)
    write_glb(d, binary, out/'level.glb')
    (out/'level.json').write_text(json.dumps(level,indent=2)+'\n')
    record = dict(source=url, page=f'https://3dassets.dev/packs/{slug}', license='CC0-1.0',
                  author='3DAssets.dev', aiGenerated=True, sourceSha256=digest, sourceBytes=len(data),
                  cookedSha256=hashlib.sha256((out/'level.glb').read_bytes()).hexdigest(),
                  removedNodes=len(removed), collision='authored-piece conservative AABB proxies; arch openings and stair treads split',
                  changes=['Removed trees and staged characters/equipment','Added runtime collision, spawn, buy zones and training targets','Removed decorative rigid clips'],
                  bounds=bounds, walkableGridPoints=len(component), staticMaterialBatches=batches)
    (out/'SOURCE.json').write_text(json.dumps(record,indent=2)+'\n')
    print(map_id, digest, 'nodes',len(d['nodes']),'proxies',len(boxes),'walkable',len(component),'spawn',start,'targets',len(targets))

if __name__ == '__main__':
    for map_id, info in SOURCES.items(): cook(map_id, *info)
