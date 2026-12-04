"""Build the original, untextured test room; no third-party assets or Blender needed."""

import json
import struct
import math
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def build_glb(boxes):
    """Bake metre-based UV0 and tangent frames into each static surface."""
    document = dict(asset=dict(version='2.0', generator='Protocol106 PBR pipeline fixture'),
                    scene=0, scenes=[dict(nodes=list(range(len(boxes))))], nodes=[], meshes=[],
                    materials=[dict(name=name, pbrMetallicRoughness=dict(baseColorFactor=[1,1,1,1],
                               metallicFactor=0, roughnessFactor=.8))
                               for name in ['p106_concrete', 'p106_metal', 'p106_wood']],
                    buffers=[], bufferViews=[], accessors=[])
    binary = bytearray()

    def stream(values, kind, width, component=5126, bounds=False):
        binary.extend(bytes(-len(binary) % 4))
        payload = struct.pack('<' + ('f' if component == 5126 else 'H') * len(values), *values)
        view = len(document['bufferViews'])
        document['bufferViews'].append(dict(buffer=0, byteOffset=len(binary), byteLength=len(payload),
                                           target=34963 if component == 5123 else 34962))
        binary.extend(payload)
        accessor = dict(bufferView=view, componentType=component, count=len(values)//width, type=kind)
        if bounds:
            accessor['min'] = [min(values[i::width]) for i in range(width)]
            accessor['max'] = [max(values[i::width]) for i in range(width)]
        index = len(document['accessors'])
        document['accessors'].append(accessor)
        return index

    def mesh(size, material, tetra=False):
        faces = [
            [(1,-1,-1),(1,1,-1),(1,1,1),(1,-1,1)],
            [(-1,-1,1),(-1,1,1),(-1,1,-1),(-1,-1,-1)],
            [(-1,1,-1),(-1,1,1),(1,1,1),(1,1,-1)],
            [(-1,-1,1),(-1,-1,-1),(1,-1,-1),(1,-1,1)],
            [(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)],
            [(1,-1,-1),(-1,-1,-1),(-1,1,-1),(1,1,-1)],
        ]
        if tetra:
            points = [(-1,-1,-1),(1,-1,1),(-1,1,1),(1,1,-1)]
            faces = [[points[i] for i in face] for face in [(0,1,2),(0,3,1),(0,2,3),(1,3,2)]]
        positions, normals, uvs, tangents, indices = [], [], [], [], []
        for corners in faces:
            vertices = [[v*axis/2 for v,axis in zip(p,size)] for p in corners]
            sub = lambda a,b: [x-y for x,y in zip(a,b)]
            dot = lambda a,b: sum(x*y for x,y in zip(a,b))
            cross = lambda a,b: [a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0]]
            unit = lambda v: [x/math.sqrt(dot(v,v)) for x in v]
            edge = sub(vertices[1], vertices[0])
            tangent = unit(edge)
            normal = unit(cross(edge, sub(vertices[2],vertices[0])))
            bitangent = cross(normal,tangent)
            base = len(positions)//3
            for vertex in vertices:
                positions.extend(vertex); normals.extend(normal)
                tangents.extend([*tangent,-1])
                relative = sub(vertex, vertices[0])
                uvs.extend([dot(relative,tangent)/2, -dot(relative,bitangent)/2])
            for i in range(1,len(vertices)-1):
                indices.extend([base,base+i,base+i+1])
        primitive = dict(attributes=dict(POSITION=stream(positions,'VEC3',3,bounds=True),
                          NORMAL=stream(normals,'VEC3',3), TEXCOORD_0=stream(uvs,'VEC2',2),
                          TANGENT=stream(tangents,'VEC4',4)), indices=stream(indices,'SCALAR',1,5123), material=material)
        index = len(document['meshes'])
        document['meshes'].append(dict(primitives=[primitive]))
        return index

    # Base nodes come first; variant nodes are appended after their parents.
    for box in boxes:
        document['nodes'].append(dict(name=box['id'], translation=[box['center'][0],box['center'][1],-box['center'][2]],
                                       scale=[1,1,1]))
    for index, box in enumerate(boxes):
        material = 2 if box['id'] == 'cover' else 1 if box['id'] == 'bench' else 0
        high = mesh(box['size'],material)
        node = document['nodes'][index]
        if box['id'] == 'cover':
            node['children'] = [len(document['nodes']),len(document['nodes'])+1]
            document['nodes'].extend([dict(name='cover_lod0',mesh=high),
                                       dict(name='cover_lod1',mesh=mesh(box['size'],material,tetra=True))])
        else:
            node['mesh'] = high
    binary.extend(bytes(-len(binary)%4))
    document['buffers'] = [dict(byteLength=len(binary))]
    payload = json.dumps(document,separators=(',',':')).encode()
    payload += b' ' * (-len(payload)%4)
    return (struct.pack('<III',0x46546c67,2,28+len(payload)+len(binary))
            + struct.pack('<II',len(payload),0x4e4f534a)+payload
            + struct.pack('<II',len(binary),0x004e4942)+binary)


def main():
    boxes = [
        {"id": "floor", "center": [0, -0.15, 0], "size": [20, 0.3, 20]},
        dict(id="west", center=[-9.75, 1.5, 0], size=[0.5, 3, 20]),
        dict(id="east", center=[9.75, 1.5, 0], size=[0.5, 3, 20]),
        dict(id="north", center=[0, 1.5, 9.75], size=[19, 3, 0.5]),
        dict(id="south", center=[0, 1.5, -9.75], size=[19, 3, 0.5]),
        dict(id="cover", center=[3, 0.7, 2], size=[2, 1.4, 2]),
        dict(id="bench", center=[-3, 0.4, -5], size=[3, 0.8, 1]),
    ]
    level = dict(
        schemaVersion=2,
        id="pipeline_lab",
        name="Pipeline Lab",
        coordinates=dict(up="Y", unit="meters", forward="+Z"),
        scene="level.glb",
        environment="assets/resources/forest_sky.hdr",
        bounds=dict(min=[-10, -1, -10], max=[10, 6, 10]),
        floorHeight=0,
        northYawDegrees=0,
        colliders=boxes,
        spawns=[
            dict(id="spawn_a", team="a", position=[0, 0, -6], yawDegrees=0),
            dict(id="spawn_b", team="b", position=[0, 0, 6], yawDegrees=180),
        ],
        buyZones=[dict(id="buy_a", team="a", center=[0, 1, -6], size=[6, 2, 4])],
        targets=[
            dict(id="target_left", position=[-3, 1.22, 5], moving=False),
            dict(id="target_right", position=[3, 1.22, 5], moving=False),
        ],
        pickups=[
            dict(id="rack_rifle", weapon="rifle", position=[-3, 0.95, -5]),
            dict(id="rack_pistol", weapon="pistol", position=[-2, 0.95, -5]),
        ],
        lights=[
            dict(id="lab_light", position=[0, 4, 0], color=[0.8, 0.9, 1], intensity=5)
        ],
    )
    out = ROOT / "assets/maps/pipeline_lab"
    out.mkdir(parents=True, exist_ok=True)
    level['audioZones'] = [dict(id='room_ambience', center=[0, 2, 0], size=[18, 4, 18],
                              asset='assets/maps/pipeline_lab/ambience.wav', volume=.25, priority=0)]
    level['triggers'] = [dict(id='welcome', center=[0, 1, -6], size=[4, 2, 2],
                             event='training.welcome', message='PIPELINE LAB / MOVE FORWARD TO THE TARGETS'),
                         dict(id='crossing', center=[0, 1, 0], size=[2, 2, .02],
                              event='training.crossing', once=True)]
    level['navigation'] = dict(points=[dict(id=name, position=pos) for name, pos in
                                      [('nav_start', [0, 0, -6]), ('nav_mid', [0, 0, 0]), ('nav_end', [0, 0, 6])]],
                               links=[])
    level['navigation']['links'] = [{'from': 'nav_start', 'to': 'nav_mid'}, {'from': 'nav_mid', 'to': 'nav_end'}]
    level['lodGroups'] = [dict(id='cover_detail', levels=[dict(node='cover_lod0', screenSize=.15),
                                                       dict(node='cover_lod1', screenSize=0)], hysteresis=.1)]
    samples = [int(32767 * (.08 * math.sin(2*math.pi*60*i/16000) + .02 * math.sin(2*math.pi*120*i/16000))) for i in range(16000)]
    with wave.open(str(out / 'ambience.wav'), 'wb') as sound:
        sound.setparams((1, 2, 16000, 0, 'NONE', 'not compressed'))
        sound.writeframes(struct.pack('<16000h', *samples))
    (out / "level.glb").write_bytes(build_glb(boxes))
    (out / "level.json").write_text(json.dumps(level, indent=2) + "\n")
    print(f"Generated {out.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
