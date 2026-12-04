"""Build the original, untextured test room; no third-party assets or Blender needed."""

import json
import struct
import math
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def build_glb(boxes):
    # One indexed cube, shared by all nodes. Coordinates in the GLB are glTF RH.
    faces = [
        ((1, 0, 0), [(1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1)]),
        ((-1, 0, 0), [(-1, -1, 1), (-1, 1, 1), (-1, 1, -1), (-1, -1, -1)]),
        ((0, 1, 0), [(-1, 1, -1), (-1, 1, 1), (1, 1, 1), (1, 1, -1)]),
        ((0, -1, 0), [(-1, -1, 1), (-1, -1, -1), (1, -1, -1), (1, -1, 1)]),
        ((0, 0, 1), [(-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]),
        ((0, 0, -1), [(1, -1, -1), (-1, -1, -1), (-1, 1, -1), (1, 1, -1)]),
    ]
    positions, normals, indices = [], [], []
    for normal, corners in faces:
        start = len(positions) // 3
        positions.extend(v * 0.5 for corner in corners for v in corner)
        normals.extend(normal * 4)
        indices.extend(start + i for i in (0, 1, 2, 0, 2, 3))
    binary = struct.pack("<72f72f36H", *positions, *normals, *indices)
    document = {
        "asset": {"version": "2.0", "generator": "Protocol106 pipeline fixture"},
        "scene": 0,
        "scenes": [{"nodes": list(range(len(boxes)))}],
        "nodes": [
            {
                "name": box["id"],
                "mesh": 0,
                "translation": [box["center"][0], box["center"][1], -box["center"][2]],
                "scale": box["size"],
            }
            for box in boxes
        ],
        "meshes": [
            {
                "primitives": [
                    {
                        "attributes": {"POSITION": 0, "NORMAL": 1},
                        "indices": 2,
                        "material": 0,
                    }
                ]
            }
        ],
        "materials": [
            {
                "name": "lab concrete",
                "pbrMetallicRoughness": {
                    "baseColorFactor": [0.3, 0.4, 0.42, 1],
                    "metallicFactor": 0,
                    "roughnessFactor": 0.85,
                },
            }
        ],
        "buffers": [{"byteLength": len(binary)}],
        "bufferViews": [
            {"buffer": 0, "byteOffset": 0, "byteLength": 288, "target": 34962},
            {"buffer": 0, "byteOffset": 288, "byteLength": 288, "target": 34962},
            {"buffer": 0, "byteOffset": 576, "byteLength": 72, "target": 34963},
        ],
        "accessors": [
            {
                "bufferView": 0,
                "componentType": 5126,
                "count": 24,
                "type": "VEC3",
                "min": [-0.5] * 3,
                "max": [0.5] * 3,
            },
            {"bufferView": 1, "componentType": 5126, "count": 24, "type": "VEC3"},
            {"bufferView": 2, "componentType": 5123, "count": 36, "type": "SCALAR"},
        ],
    }
    cover = next(node for node in document['nodes'] if node['name'] == 'cover')
    cover.pop('mesh')
    cover['children'] = [len(document['nodes']), len(document['nodes']) + 1]
    document['nodes'].extend([dict(name='cover_lod0', mesh=0), dict(name='cover_lod1', mesh=1)])
    tetra = [(-.5, -.5, -.5), (.5, -.5, .5), (-.5, .5, .5), (.5, .5, -.5)]
    low_indices = []
    for a, b, c in [(0, 1, 2), (0, 3, 1), (0, 2, 3), (1, 3, 2)]:
        low_indices.extend([a, b, c])
    offset = len(binary)
    binary += struct.pack('<12f12f12H', *(v for p in tetra for v in p),
                          *(v / math.sqrt(.75) for p in tetra for v in p), *low_indices)
    document['buffers'][0]['byteLength'] = len(binary)
    document['bufferViews'].extend([
        dict(buffer=0, byteOffset=offset, byteLength=48, target=34962),
        dict(buffer=0, byteOffset=offset + 48, byteLength=48, target=34962),
        dict(buffer=0, byteOffset=offset + 96, byteLength=24, target=34963)])
    document['accessors'].extend([
        dict(bufferView=3, componentType=5126, count=4, type='VEC3', min=[-.5]*3, max=[.5]*3),
        dict(bufferView=4, componentType=5126, count=4, type='VEC3'),
        dict(bufferView=5, componentType=5123, count=12, type='SCALAR')])
    document['meshes'].append(dict(primitives=[dict(attributes=dict(POSITION=3, NORMAL=4), indices=5, material=0)]))
    payload = json.dumps(document, separators=(",", ":")).encode()
    payload += b" " * (-len(payload) % 4)
    return (
        struct.pack("<III", 0x46546C67, 2, 28 + len(payload) + len(binary))
        + struct.pack("<II", len(payload), 0x4E4F534A)
        + payload
        + struct.pack("<II", len(binary), 0x004E4942)
        + binary
    )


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
