# Pipeline Lab

Original procedural test geometry, a constant PBR material and a synthesized
60/120 Hz ambient hum, authored for this
project and covered by the repository license. No models or textures were copied
from another game. Reproduce with `python3 tool/levels/create_pipeline_lab.py`
from `client/`. The existing forest HDR is referenced, not duplicated; its source
and license remain in the [asset inventory](../../../THIRD_PARTY_ASSETS.md).

This is a pipeline verification room, not the planned Underground Parking map.
Schema v2 demonstrates enter/exit triggers, one ambient zone, validated floor
waypoints and a cube/tetrahedron LOD pair. Collision remains the authored box at
both detail levels; the intentionally simple variants are not final game art.
See the [pipeline guide](../../../docs/LEVEL_PIPELINE.md) for validation, import
and Blender authoring.
