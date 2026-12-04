"""blender file.blend --background --python tool/levels/export_blender_level.py -- assets/maps/<id>

Meshes without metadata prefixes form the render GLB. Metadata uses runtime
coordinates (x,z,y): Blender glTF converts to (x,z,-y), Scene reflects Z once.
"""

import json
import math
import re
import sys
from pathlib import Path


def runtime_point(point):
    return [float(point[0]), float(point[2]), float(point[1])]


def box_from_corners(corners):
    converted = [runtime_point(p) for p in corners]
    low = [min(p[i] for p in converted) for i in range(3)]
    high = [max(p[i] for p in converted) for i in range(3)]
    return (
        [(a + b) / 2 for a, b in zip(low, high)],
        [b - a for a, b in zip(low, high)],
    )


def runtime_yaw(forward):
    if abs(forward[2]) > 1e-5 or math.hypot(forward[0], forward[1]) < 1e-5:
        raise ValueError("Spawn local +Y must point horizontally in Blender")
    return math.degrees(math.atan2(forward[0], forward[1]))


def build_navigation(entries):
    ids = {entry['id'] for entry in entries}
    if len(ids) != len(entries):
        raise ValueError('Duplicate navigation point ID')
    links = set()
    for entry in entries:
        for other in entry['links']:
            if other not in ids or other == entry['id']:
                raise ValueError(f"{entry['id']}: invalid navigation link {other}")
            links.add(tuple(sorted((entry['id'], other))))
    return dict(points=[dict(id=e['id'], position=e['position']) for e in entries],
                links=[{'from': a, 'to': b} for a, b in sorted(links)])


def build_lod_groups(entries):
    groups = {}
    used = set()
    for entry in entries:
        size, h = entry['screenSize'], entry['hysteresis']
        if (not math.isfinite(size) or not 0 <= size <= 1 or
                not math.isfinite(h) or not 0 <= h <= .5 or entry['node'] in used):
            raise ValueError('Invalid LOD size, hysteresis or duplicate node')
        used.add(entry['node'])
        groups.setdefault(entry['group'], []).append(entry)
    result = []
    for group, values in sorted(groups.items()):
        values.sort(key=lambda entry: -entry['screenSize'])
        if (not group or len(values) < 2 or len({v['screenSize'] for v in values}) != len(values)
                or len({v['hysteresis'] for v in values}) != 1):
            raise ValueError(f'{group}: LOD needs distinct sizes and consistent hysteresis')
        result.append(dict(id=group, hysteresis=values[0]['hysteresis'],
                           levels=[dict(node=v['node'], screenSize=v['screenSize']) for v in values]))
    return result


def boolean_property(value):
    if not isinstance(value, (bool, int)) or value not in (False, True):
        raise ValueError('Expected a boolean custom property')
    return bool(value)


def main():
    import bpy
    from mathutils import Vector

    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    if len(args) != 1:
        raise ValueError("Expected output directory assets/maps/<id> after --")
    out = Path(args[0])
    if not re.fullmatch(r"assets/maps/[a-z0-9_-]+", out.as_posix()):
        raise ValueError("Run from client/: output must be assets/maps/<id>")
    if out.exists():
        raise ValueError(
            "Output directory already exists; export to a new level ID for review"
        )
    scene = bpy.context.scene
    if abs(scene.unit_settings.scale_length - 1) > 1e-8:
        raise ValueError(
            "Author in metres with Blender Unit Scale 1; other scales are not supported"
        )
    level = {
        "schemaVersion": 2,
        "id": out.name,
        "name": scene.get("fps_name", out.name),
        "coordinates": {"up": "Y", "unit": "meters", "forward": "+Z"},
        "scene": "level.glb",
        "floorHeight": float(scene.get("fps_floor_height", 0)),
        "northYawDegrees": float(scene.get("fps_north_yaw_degrees", 0)),
        "spawns": [],
        "colliders": [],
        "buyZones": [],
        "targets": [],
        "pickups": [],
        "lights": [],
        "audioZones": [],
        "triggers": [],
    }
    if scene.get("fps_environment"):
        level["environment"] = str(scene["fps_environment"])
    render = []
    bounds = None
    nav_entries, lod_entries = [], []

    def box(obj):
        if obj.type != "MESH":
            raise ValueError(f"{obj.name}: box metadata requires a mesh")
        for column in obj.matrix_world.to_3x3().col:
            if (
                column.length < 1e-8
                or max(abs(v) for v in column.normalized()) < 1 - 1e-5
            ):
                raise ValueError(
                    f"{obj.name}: rotated/sheared collision boxes need axis-aligned proxy meshes"
                )
        return box_from_corners([obj.matrix_world @ Vector(p) for p in obj.bound_box])

    for obj in sorted(scene.objects, key=lambda obj: obj.name):
        name = obj.name
        position = runtime_point(obj.matrix_world.translation)
        if name == "LEVEL_BOUNDS":
            center, size = box(obj)
            bounds = {
                "min": [c - s / 2 for c, s in zip(center, size)],
                "max": [c + s / 2 for c, s in zip(center, size)],
            }
        elif name.startswith("SPAWN_"):
            direction = obj.matrix_world.to_3x3() @ Vector((0, 1, 0))
            level["spawns"].append(
                {
                    "id": name,
                    "position": position,
                    "team": obj.get("fps_team", "neutral"),
                    "yawDegrees": runtime_yaw(direction),
                }
            )
        elif name.startswith(("COLLIDER_", "BUY_ZONE_")):
            center, size = box(obj)
            value = {"id": name, "center": center, "size": size}
            if name.startswith("BUY_ZONE_"):
                value["team"] = obj.get("fps_team", "neutral")
                level["buyZones"].append(value)
            else:
                level["colliders"].append(value)
        elif name.startswith("TARGET_"):
            level["targets"].append(
                dict(
                    id=name,
                    position=position,
                    moving=boolean_property(obj.get("fps_moving", False)),
                )
            )
        elif name.startswith("PICKUP_"):
            level["pickups"].append(
                dict(id=name, position=position, weapon=str(obj.get("fps_weapon", "")))
            )
        elif name.startswith("LIGHT_"):
            if obj.type != "LIGHT" or obj.data.type != "POINT":
                raise ValueError(f"{name}: v1 supports point lights only")
            level["lights"].append(
                dict(
                    id=name,
                    position=position,
                    color=list(obj.data.color),
                    intensity=float(obj.get("fps_intensity", 1)),
                )
            )
        elif name.startswith('TRIGGER_'):
            center, size = box(obj)
            level['triggers'].append(dict(id=name, center=center, size=size,
                event=str(obj.get('fps_event', '')), message=str(obj.get('fps_message', '')),
                once=boolean_property(obj.get('fps_once', False))))
        elif name.startswith('AUDIO_ZONE_'):
            center, size = box(obj)
            level['audioZones'].append(dict(id=name, center=center, size=size,
                asset=str(obj.get('fps_audio_asset', '')), volume=float(obj.get('fps_volume', 1)),
                priority=obj.get('fps_priority', 0)))
        elif name.startswith('NAV_POINT_'):
            nav_entries.append(dict(id=name, position=position,
                links=[v.strip() for v in str(obj.get('fps_links', '')).split(',') if v.strip()]))
        elif name.startswith('NAV_'):
            raise ValueError(f'{name}: only NAV_POINT_ waypoints are supported; navmesh export is not implemented')
        elif name.startswith('LOD_GROUP_'):
            if obj.type != 'EMPTY':
                raise ValueError(f'{name}: LOD_GROUP_ is an Empty parent for render meshes')
        elif name.startswith('LOD_') and not obj.get('fps_lod_group'):
            raise ValueError(f'{name}: set fps_lod_group and fps_lod_screen_size on each render variant')
        elif obj.type == "MESH":
            render.append(obj)
            if obj.get('fps_lod_group'):
                lod_entries.append(dict(group=str(obj['fps_lod_group']), node=name,
                    screenSize=float(obj['fps_lod_screen_size']),
                    hysteresis=float(obj.get('fps_lod_hysteresis', .1))))
    if bounds is None or not render or not level["spawns"]:
        raise ValueError(
            "LEVEL_BOUNDS, at least one SPAWN_ and render meshes are required"
        )
    level["bounds"] = bounds
    level['navigation'] = build_navigation(nav_entries)
    level['lodGroups'] = build_lod_groups(lod_entries)
    # Serialize before touching output, rejecting NaN/Infinity authoring mistakes.
    manifest = json.dumps(level, indent=2, allow_nan=False) + "\n"
    selected, active = (
        list(bpy.context.selected_objects),
        bpy.context.view_layer.objects.active,
    )
    out.mkdir(parents=True)
    try:
        bpy.ops.object.select_all(action="DESELECT")
        for obj in render:
            obj.select_set(True)
        result = bpy.ops.export_scene.gltf(
            filepath=str(out / "level.glb"),
            export_format="GLB",
            use_selection=True,
            export_yup=True,
            export_apply=True,
            export_tangents=True,
            export_animations=False,
            export_cameras=False,
            export_lights=False,
        )
        if "FINISHED" not in result:
            raise RuntimeError(f"glTF export failed: {result}")
        (out / "level.json").write_text(manifest)
    finally:
        bpy.ops.object.select_all(action="DESELECT")
        for obj in selected:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = active
    print(f"Exported {out}; next: dart run tool/validate_level.dart {out}/level.json")


if __name__ == "__main__":
    main()
