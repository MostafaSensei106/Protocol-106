# RANGE 106 — coastal training campus

2026-12-29. The default training map expands from the warehouse courtyard to a
132 × 191 m playable campus (about eight times the previous bounded footprint).
The existing warehouse remains; three additional architectural structures and
outdoor training districts connect through roads and walkable aprons.

| Sector | Place | Playable purpose |
| --- | --- | --- |
| HQ | Armory / start | Existing weapon wall, expanded default buy area, campus orientation |
| A1 | Original warehouse | Six rifle targets, moving plates, galleries, stairs and breakable skylights |
| B2 | Container yard | Four additional targets, offset cover lanes and a stair-accessible container perch |
| C3 | CQB house | Four additional targets, partitioned rooms, two entrances, upper gallery/stair and breakable windows |
| D4 | Precision range | Five plate targets, 20/35/50 m firing distances, covered firing bays and bullet backstop |
| E5 | Traversal course | Vaults, slide/crouch tunnel, 2.4 m platforms, 1.4 m gap, bridge and timed checkpoints; two targets |
| F6 | Effects hangar | Three plates behind cover for flash/smoke sightline practice, two portals and a pitched roof |

There are 24 targets total. These use the existing hit/damage/respawn logic;
CQB/container target yaw also rotates their hit volumes so their visible facing
and shootable silhouette agree. This increment does not turn the range targets
into navigation bots or add new grenade types.

## Layout and actual gameplay

The ten-metre north/south spine lies east of the warehouse. Cross streets at
z = −25 and z = 52 connect the western and eastern districts; short branches
lead to the hangar's west portal and traversal entrance. The old east/arrival/
rear perimeter walls no longer seal off the warehouse courtyard. New perimeter
walls and the extended coast parapet bound the whole campus. Spawn remains
`(0, 0, -18)`, facing the original warehouse.

`facility_campus.dart` is part of the shared `FacilityLayout` library: building
walls, pitched roofs, doors, floors, platform gaps, stairs, cover, lamp poles,
benches and major cabinets enter both `ArenaLayout` collision/hitscan and scene
rendering. The original level-manifest path remains unchanged. Imported maps
replace the default target list and do not receive campus structures or HUD.

The traversal timer starts by walking across the lime marker at `(-8, 0, 65)`.
Five checkpoints require the correct order and deck height, finishing back on
the ground at `(-8, 0, 108)`. It uses fixed simulation time and freezes with
pause. Current and best times live in this training session, not disk storage.
Returning to the start restarts the run. This is a physical course with an
actual gap and a one-metre crouch/slide route, not a timer overlay alone.

## Presentation and integration

- Instanced concrete paving spans district pads; asphalt roads have dashed
  centres, edge lines and pedestrian crossings. Slabs receive shadows but do
  not cast unnecessary shadows from their thin edges.
- Each building has a different silhouette: existing glazed fins, CQB flat roof
  and upper gallery, open precision canopy and pitched industrial hangar.
  Container ribs, roof trusses, service furniture and support structures add
  detail using the current matte PBR material library.
- Nine static sector/direction signs use bundled Rajdhani/Barlow fonts. Their
  widget textures capture once, use no pointer input and participate in the
  scene look rather than acting as screen overlays. A corrected geometry basis
  keeps their reading consistent with the legacy/render-space bridge.
- The HUD adds a north-up campus overview with roads, sector codes and player
  direction. It shows the current sector and traversal progress. The smaller
  touch layout preserves controls; the performance overlay takes its place when
  enabled.
- CQB and hangar lighting, fixture housings/diffusers and lamp posts are added to
  the rig. The CQB has a local reflection probe; the two new interior air volumes
  keep the total at four. Shadow requests remain view-selected by the engine,
  with zero-intensity night lights excluded from shadow work.
- Ventilation fans follow simulation time. Enclosure-aware sound dampens the sea
  and wind in all three enclosed buildings. Shore breakers extend along the new
  coastline. Mountains move beyond the site and their vegetation remains outside
  the paved campus, seated on the rendered terrain rather than floating over it.

## Validation status

Added tests for target clearance, campus dimensions, standing clearance along
connecting roads/portals, landscape/vegetation placement, and ordered elevated
traversal checkpoints. Lighting-rig fixtures were updated for the expanded data.
Dart files were formatted. **No analyzer, tests, game build, benchmark or native
capture was run for this expansion**, per the standing instruction.

Native review remains necessary for routes, signs/occlusion, night lighting,
platform traversal, target facing, audio balance and GPU/CPU cost. Existing
historical forest acceptance fixtures do not establish visual acceptance for
this campus. No measured frame-rate or completed-game claim is made.
