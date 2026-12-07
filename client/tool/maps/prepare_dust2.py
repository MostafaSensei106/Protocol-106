"""Normalize the CC-BY Dust II GLB and derive coarse player collision boxes.

Usage: python3 tool/maps/prepare_dust2.py /path/to/de_dust2.glb
"""
import json
import math
import struct
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/maps/de_dust2"
CELL = 0.6


def main(source: Path) -> None:
    data = source.read_bytes()
    if data[:4] != b"glTF" or struct.unpack_from("<I", data, 4)[0] != 2:
        raise ValueError("expected a glTF 2.0 GLB")
    json_len = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20 : 20 + json_len])
    bin_len, bin_type = struct.unpack_from("<II", data, 20 + json_len)
    if bin_type != 0x004E4942:
        raise ValueError("expected embedded GLB binary data")
    binary = bytearray(data[28 + json_len : 28 + json_len + bin_len])
    accessors = doc["accessors"]
    views = doc["bufferViews"]
    gltf_root = doc["nodes"][doc["scenes"][doc.get("scene", 0)]["nodes"][0]]
    matrix = np.asarray(gltf_root.get("matrix", np.eye(4).reshape(-1).tolist())).reshape(4, 4).T
    linear = matrix[:3, :3]
    floor_origin = float(matrix[1, 3])

    # Bake Sketchfab's root transform and normalize its world offset. Its
    # per-axis scale is already the model's meter scale.
    positions = set()
    for mesh in doc["meshes"]:
        for primitive in mesh["primitives"]:
            index = primitive["attributes"]["POSITION"]
            if index in positions:
                continue
            positions.add(index)
            accessor = accessors[index]
            view = views[accessor["bufferView"]]
            stride = view.get("byteStride", 12)
            offset = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
            arr = np.ndarray(
                (accessor["count"], 3), dtype="<f4", buffer=binary,
                offset=offset, strides=(stride, 4),
            )
            arr[:] = arr @ linear.T + matrix[:3, 3]
    world_points = [
        np.ndarray(
            (accessors[index]["count"], 3), dtype="<f4", buffer=binary,
            offset=views[accessors[index]["bufferView"]].get("byteOffset", 0)
            + accessors[index].get("byteOffset", 0),
            strides=(views[accessors[index]["bufferView"]].get("byteStride", 12), 4),
        ).copy()
        for index in positions
    ]
    points = np.concatenate(world_points)
    center_x = float((points[:, 0].min() + points[:, 0].max()) * 0.5)
    center_z = float((points[:, 2].min() + points[:, 2].max()) * 0.5)
    normal_accessors = set()
    for mesh in doc["meshes"]:
        for primitive in mesh["primitives"]:
            if "NORMAL" in primitive["attributes"]:
                normal_accessors.add(primitive["attributes"]["NORMAL"])
    normal_matrix = np.linalg.inv(linear)
    for index in normal_accessors:
        accessor = accessors[index]
        view = views[accessor["bufferView"]]
        stride = view.get("byteStride", 12)
        offset = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
        arr = np.ndarray(
            (accessor["count"], 3), dtype="<f4", buffer=binary,
            offset=offset, strides=(stride, 4),
        )
        arr[:] = arr @ normal_matrix
        arr[:] /= np.maximum(np.linalg.norm(arr, axis=1)[:, None], 1e-8)
    for index in positions:
        accessor = accessors[index]
        view = views[accessor["bufferView"]]
        stride = view.get("byteStride", 12)
        offset = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
        arr = np.ndarray(
            (accessor["count"], 3), dtype="<f4", buffer=binary,
            offset=offset, strides=(stride, 4),
        )
        arr[:, 0] -= center_x
        arr[:, 1] -= floor_origin
        arr[:, 2] -= center_z
        accessor["min"] = arr.min(axis=0).astype(float).tolist()
        accessor["max"] = arr.max(axis=0).astype(float).tolist()
    points = np.concatenate([
        np.ndarray(
            (accessors[index]["count"], 3), dtype="<f4", buffer=binary,
            offset=views[accessors[index]["bufferView"]].get("byteOffset", 0)
            + accessors[index].get("byteOffset", 0),
            strides=(views[accessors[index]["bufferView"]].get("byteStride", 12), 4),
        ).copy()
        for index in positions
    ])

    # Mark 0.6 m cells crossed by near-vertical map triangles. Merge adjacent
    # cells with matching height ranges into broad-phase AABB collision boxes.
    occupied: dict[tuple[int, int], tuple[float, float]] = {}
    for mesh in doc["meshes"]:
        for primitive in mesh["primitives"]:
            pa = accessors[primitive["attributes"]["POSITION"]]
            pv = views[pa["bufferView"]]
            ps = pv.get("byteStride", 12)
            po = pv.get("byteOffset", 0) + pa.get("byteOffset", 0)
            verts = np.ndarray(
                (pa["count"], 3), dtype="<f4", buffer=binary,
                offset=po, strides=(ps, 4),
            )
            ia = accessors[primitive["indices"]]
            iv = views[ia["bufferView"]]
            dtype = {5121: "u1", 5123: "<u2", 5125: "<u4"}[ia["componentType"]]
            io = iv.get("byteOffset", 0) + ia.get("byteOffset", 0)
            ids = np.ndarray((ia["count"],), dtype=dtype, buffer=binary, offset=io)
            for tri_ids in ids.reshape(-1, 3):
                tri = verts[tri_ids]
                normal = np.cross(tri[1] - tri[0], tri[2] - tri[0])
                length = float(np.linalg.norm(normal))
                if length < 1e-6 or abs(float(normal[1])) / length > 0.32:
                    continue
                low_y, high_y = float(tri[:, 1].min()), float(tri[:, 1].max())
                if high_y - low_y < 0.45:
                    continue
                low_xz, high_xz = tri[:, (0, 2)].min(axis=0), tri[:, (0, 2)].max(axis=0)
                x0, z0 = np.floor(low_xz / CELL).astype(int)
                x1, z1 = np.floor(high_xz / CELL).astype(int)
                # Sample triangle edges densely; vertical wall projections are
                # often degenerate, so an interior-only rasterizer misses them.
                samples = []
                for edge in range(3):
                    a, b = tri[edge, (0, 2)], tri[(edge + 1) % 3, (0, 2)]
                    steps = max(1, int(math.ceil(float(np.linalg.norm(b-a)) / (CELL * 0.3))))
                    samples.extend(a + (b-a) * (j / steps) for j in range(steps + 1))
                for sample in samples:
                    key = (math.floor(float(sample[0]) / CELL), math.floor(float(sample[1]) / CELL))
                    previous = occupied.get(key)
                    occupied[key] = (min(low_y, previous[0]), max(high_y, previous[1])) if previous else (low_y, high_y)
                # Fill non-degenerate projected interiors at cell centers.
                a, b, c = tri[:, (0, 2)]
                denom = (b[1]-c[1])*(a[0]-c[0]) + (c[0]-b[0])*(a[1]-c[1])
                if abs(float(denom)) > 1e-7:
                    for gx in range(x0, x1 + 1):
                        for gz in range(z0, z1 + 1):
                            p = ((gx + .5) * CELL, (gz + .5) * CELL)
                            w1 = ((b[1]-c[1])*(p[0]-c[0]) + (c[0]-b[0])*(p[1]-c[1]))/denom
                            w2 = ((c[1]-a[1])*(p[0]-c[0]) + (a[0]-c[0])*(p[1]-c[1]))/denom
                            w3 = 1 - w1 - w2
                            if min(w1, w2, w3) >= -1e-5:
                                key = (gx, gz)
                                previous = occupied.get(key)
                                occupied[key] = (min(low_y, previous[0]), max(high_y, previous[1])) if previous else (low_y, high_y)

    # Merge each Z row into X runs, then merge identical runs along Z.
    rows = []
    for z in sorted({key[1] for key in occupied}):
        xs = sorted(x for x, zz in occupied if zz == z)
        runs = []
        for x in xs:
            low, high = occupied[(x, z)]
            signature = (round(low / 0.5), round(high / 0.5))
            if runs and x == runs[-1][1] + 1 and signature == runs[-1][2]:
                runs[-1] = (runs[-1][0], x, signature, min(runs[-1][3], low), max(runs[-1][4], high))
            else:
                runs.append((x, x, signature, low, high))
        for x0, x1, _, low, high in runs:
            rows.append((x0, x1, z, low, high))
    boxes = []
    active = {}
    for x0, x1, z, low, high in sorted(rows, key=lambda row: (row[0], row[1], round(row[3] / .5), round(row[4] / .5), row[2])):
        key = (x0, x1, round(low / .5), round(high / .5))
        current = active.get(key)
        if current and z == current[1] + 1:
            active[key] = (current[0], z, min(current[2], low), max(current[3], high))
        else:
            if current:
                a, b, bottom, top = current
                boxes.append((x0, x1, a, b, bottom, top))
            active[key] = (z, z, low, high)
    for (x0, x1, _, _), (z0, z1, low, high) in active.items():
        boxes.append((x0, x1, z0, z1, low, high))
    colliders = []
    for index, (x0, x1, z0, z1, low, high) in enumerate(boxes):
            colliders.append({
                "id": f"wall_{index:04d}",
                "center": [round((x0 + x1 + 1) * CELL / 2, 3), round((low + high) / 2, 3), round((z0 + z1 + 1) * CELL / 2, 3)],
                "size": [round((x1 - x0 + 1) * CELL, 3), round(high - low, 3), round((z1 - z0 + 1) * CELL, 3)],
            })

    bounds = points.min(axis=0), points.max(axis=0)
    lo, hi = bounds
    # Spawn in the open central mid lane; the player can move immediately.
    OUT.mkdir(parents=True, exist_ok=True)
    root = {
        "schemaVersion": 1, "id": "de_dust2", "name": "Dust II",
        "coordinates": {"up": "Y", "unit": "meters", "forward": "+Z"},
        "scene": "level.glb",
        "bounds": {"min": [round(float(lo[0] - CELL), 3), round(float(lo[1] - 0.02), 3), round(float(lo[2] - CELL), 3)],
                   "max": [round(float(hi[0] + CELL), 3), round(float(hi[1] + 0.02), 3), round(float(hi[2] + CELL), 3)]},
        "floorHeight": 0,
        "spawns": [{"id": "mid_spawn", "team": "neutral", "position": [0, 0, 0], "yawDegrees": 0}],
        "colliders": colliders, "buyZones": [], "targets": [], "pickups": [], "lights": [],
    }
    (OUT / "level.json").write_text(json.dumps(root, indent=2) + "\n")
    gltf_root.pop("matrix", None)
    # Keep original CC-BY author/title/source metadata embedded in the GLB.
    padded_json = json.dumps(doc, separators=(",", ":")).encode()
    padded_json += b" " * (-len(padded_json) % 4)
    binary.extend(bytes(-len(binary) % 4))
    glb = (struct.pack("<III", 0x46546C67, 2, 28 + len(padded_json) + len(binary))
           + struct.pack("<II", len(padded_json), 0x4E4F534A) + padded_json
           + struct.pack("<II", len(binary), 0x004E4942) + binary)
    (OUT / "level.glb").write_bytes(glb)
    (OUT / "SOURCE.md").write_text(
        "# Dust II map asset\n\n"
        "Model: [de_dust2 - CS map](https://sketchfab.com/3d-models/de-dust2-cs-map-056008d59eb849a29c0ab6884c0c3d87)\n\n"
        "Author: pancakesbassoondonut (vrchris). License: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).\n\n"
        "The bundled GLB is normalized to meters and centered for this runtime.\n"
    )
    print(f"Prepared {OUT}: {len(colliders)} collision boxes, bounds {lo.round(2)}..{hi.round(2)}")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("usage: python3 tool/maps/prepare_dust2.py /path/to/map.glb")
    main(Path(sys.argv[1]))
