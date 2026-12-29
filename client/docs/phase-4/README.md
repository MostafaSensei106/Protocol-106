# RANGE 106 — coastal warehouse

Current priority: build the playable warehouse from `assets/ui/training_facility.png`.
This supersedes the older Parking-first order for this increment. The concept
remains an illustration; it is not a screenshot or proof of visual acceptance.

## Implemented world

- Concrete facade, four projecting concrete fins and three sloping glazed roof
  fields, with mullions, extraction housings and corrugated upper cladding.
- Open main training entrance, upper/lower access doors, external front balcony,
  right exterior staircase, west interior staircase and connected target galleries.
- Coral lane paint and facade stripe, original 106 stencil, cyan fixtures,
  bounded interior fill lights, damp courtyard patches, drains and panel seams.
- Wall-mounted weapon panels with rubber standing mats, timber supply crates, weathered
  service cabinets, rear brick lining and a closed metal service shutter.
- Continuous coastal headland, connected hills, grounded rock outcrops and sea
  replace the default forest/river composition. The isolated lower terrace and
  distant floating post were removed in the environment follow-up. No trees added.
- Spawn is `(0, 0, -18)`, facing the entrance. Six weapons now mount on the
  entrance walls; six target origins are retained. A rear central catwalk
  supports the central upper target.

`FacilityLayout` supplies the same boxes to movement/hitscan and visible solids.
Stairs rise 0.2 m per tread; gallery decks are 3 m high. Rails have thin rails and
posts rather than solid invisible slabs. Roof fins, mullions, pipes, painted
details and the inaccessible lower coast are decorative; they do not introduce
a second movement or physics system. The existing legacy/gameplay coordinate
bridge remains the only world-space conversion.

`TrainingScene` uses `buildFacilityEnvironment`, including structural materials,
instead of the previous `buildRangeEnvironment`. Imported manifest levels retain
their loading path. Matching decorative meshes share cached geometry and
instanced draws. The updated sea uses a bounded 65 × 65 grid at at most 30 Hz,
dispersive Gerstner waves, procedural ripple shading and moving shore foam.
Two floating markers follow damped buoyancy forces. The ocean remains outside
the playable bounds; swimming and player buoyancy are not implemented.

## Material batch

Seven **additional** Poly Haven CC0 PBR sets were downloaded in this batch, each
at 1K with original albedo, OpenGL normal and packed ARM:

| Material | Actual use |
| --- | --- |
| Asphalt 02 | Arrival apron |
| Corrugated Iron | Roof, upper enclosure and extraction housings |
| Painted Metal Shutter | Closed rear service opening |
| Rusty Metal 02 | Exterior service cabinet and pumping enclosure |
| Wooden Planks | Stacked supply crates |
| Factory Brick | Rear acoustic wall lining |
| Rubber Tiles | Equipment standing mats |

These extend the earlier Concrete Wall 009 (2K), Metal Plate and Rock Face (1K)
batch. The existing concrete floor is used throughout the courtyard. Every new
set is registered with the asset bundle and texture build hook and consumed by
the live scene. The loader shares each map set rather than reloading per prop.

Reproduction: `python3 tool/import_facility_materials.py`. Source API metadata,
exact URLs, SHA-256, file sizes and CC0 notices are recorded in
`assets/resources/materials/facility_sources.json` and each `source-files.json`.
The build hook cooks the textures during the next normal game build.

## Remaining work

- Player review of silhouette, glass, wet surfaces and stair traversal in the
  running game; no visual match is claimed without that review.
- Day/dusk/night reference views using the saved environment settings, final
  light tuning and measured shadow/resource budgets.
- Update historical forest-specific acceptance fixtures for the new default
  map; the reusable terrain/river implementation remains available to tools.
- Manifest export, overview/navigation, breakable doors/glass and material
  footstep recordings are separate follow-ups. The service shutter stays closed.

No analyzer, tests, game build, benchmark or capture was run for this increment,
as requested. Source-file integrity checks are part of downloading the materials,
not performance or gameplay validation.

The next presentation increment is documented in [Phase 2](../phase-2/README.md).
The newer [environment and weapon physics pass](ENVIRONMENT.md) records the sky,
sea, ambient audio, wall mounts and physical weapon drops.
The latest [terrain and ocean art pass](TERRAIN_OCEAN.md) adds downloaded skills,
layered snow/earth/rock, mountain ridges, per-pixel ocean shading and High reflections.

The [lighting and eye-adaptation increment](LIGHTING.md) adds the data-driven rig,
neutral fixtures, physical sky base, scheduled probes and local volumetric air.

The [environment details increment](ENVIRONMENT_DETAILS.md) adds breakable panes,
physical glass fragments/sound, modular paving, grass and shore breakers/spray.

The [multi-district campus expansion](CAMPUS.md) supersedes the old compact
courtyard bounds: six training sectors, 24 targets, roads, CQB, precision lanes,
a timed traversal route and effects hangar now surround the original warehouse.
