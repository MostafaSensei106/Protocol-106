# Protpcol 106

Native Flutter first-person training sandbox built with Flutter Scene and flutter_bloc. It runs locally without starting the Go backend.

Phase 0 decisions and remaining gates: [foundation and visual identity](docs/phase-0/README.md).
Controls and weapons: [Phase 1](docs/phase-1/README.md). The latest increments are
the [coastal warehouse and materials](docs/phase-4/README.md) and
[surface combat impacts](docs/phase-2/README.md).
The [environment follow-up](docs/phase-4/ENVIRONMENT.md) adds a photographic sky
backdrop, Gerstner ocean/foam, coastal terrain, wind/surf ambience and wall-mounted
equipment. Press G to throw a weapon with momentum, tumbling and world collision;
its actual settled position remains available for pickup.
The [lighting increment](docs/phase-4/LIGHTING.md) adds clock-linked fixtures,
physical atmospheric scattering, local volumetric fog and eye adaptation.
Edit `assets/data/lighting/range_106.json` for lights and regions; Settings →
Environment controls exposure, fog and lighting. Shader changes need a normal rebuild.
Open Settings → Controls to rebind keys or choose hold/toggle aim and crouch.
Press **V** to cycle supported weapon fire modes. Weapon tuning is centralized in
`assets/data/weapons.json`; restart the game after editing it.
The menus now use original tactical artwork with locally bundled Rajdhani,
Barlow and Cairo from Google Fonts. Artwork prompts and font source hashes live
under `assets/ui/` and `assets/fonts/`. Performance benchmarking is currently
deferred; the prepared tools are not measured performance evidence.

The default [training campus](docs/phase-4/CAMPUS.md) now connects six sectors
with roads: warehouse, container yard, CQB house, precision range, timed traversal
course and effects hangar. Follow the sector signs and campus overview to explore.

Development plan and implementation tracking: [docs/README.md](docs/README.md).

Imported level pipeline: [authoring and validation](docs/LEVEL_PIPELINE.md).
Use `--dart-define=LEVEL_MANIFEST=assets/maps/pipeline_lab/level.json` to play the
original pipeline test room. Without it, training uses the coastal RANGE 106 warehouse.

```sh
flutter pub get
dart run build_runner build
flutter run -d linux --enable-flutter-gpu
```

Use the device ID for Android, iOS, macOS or Windows. Native Flutter GPU is also enabled in the checked-in platform runners.

## Play

Enter the range from the launcher. WASD moves, Shift sprints forward, Ctrl holds crouch, C slides during a grounded sprint, Space jumps, the mouse looks, left mouse fires, right mouse aims, and R reloads. Escape pauses and releases the mouse. Keys 1 and 2 select the two carried slots. Approach a weapon rack or dropped weapon and press F to pick it up; with two slots full this swaps the active gun. G drops the active weapon with its remaining ammunition. Q throws a flashbang; E throws smoke. Each has two charges, restocked 12 seconds after the last throw in this training mode. Dropped guns can be picked up again.

Six detailed viewmodels: M4A1, M1911, SCAR-L, MP5A5, M870 and M24. Magazines, fire cadence, damage, automatic/semi-automatic triggers, shotgun pellets and reload durations vary by weapon. Reserve ammunition is unlimited in this local training mode. Articulated training mannequins have separate head and torso hit zones, headshot damage and respawns. The concrete warehouse has sloped glazed skylights, metal galleries, external and internal stairs, equipment benches, cover and a coastal courtyard. Its structural boxes supply both visible geometry and gameplay collision. Touch devices have move/look, fire, hold aim/crouch/sprint, slide, jump, reload, pickup, drop and switch controls.

The first-person view uses matching textured tactical arms for each gun. Imported
handedness is preserved and all textures are embedded in each GLB. Reloads move
the actual magazine and solve the support arm toward its grip socket. Shotgun
shell loading and bolt-action handling have separate paths. Right mouse holds
ADS; left mouse continues firing while ADS is held.

Weapon effects use Flutter Scene's particle system with Kenney sprites: muzzle flame, drifting vapor and impact sparks. Raw mouse input changes aim immediately. Fixed-step eye positions are interpolated for smooth travel; recoil, sway and sprint carry affect the weapon separately. A damped recoil spring drives the camera and hitscan together, while raw mouse aim stays immediate. Yellow damage and score feedback appears next to the crosshair. A bounded pool of 32 physical casings bounces on cover and terrain.

The coastal facility uses a procedural sky, sky-driven ambient light and reflections,
and a matching sun with soft cascaded shadows. Low/balanced/high presets use
512/1024/2048 shadow maps and 1/2/2 cascades; high adds contact shadows. ACES tone
mapping, subtle bloom and color grading shape the daylight. The weapon lowers
smoothly during sprint and near cover. Sprint gives way to aiming and firing;
a crouched player cannot stand or jump into an overhead collider.

Movement source provenance and the inspected Blender archive contents are
recorded in [tactical movement notes](third_party/notices/tactical-movement.md).
The Blender FBX animations are not imported into the Dart renderer.

## Settings

Press **F3** during training for measured scene performance, or launch with
`--dart-define=SHOW_PERFORMANCE=true` on touch devices. The panel shows completed
render FPS, frame interval, render CPU time, draw calls and vertices/indices
across passes, plus cumulative simulation steps and dropped simulation time.
GPU time is unavailable. See the
[engine audit](docs/ENGINE_AUDIT.md) and [roadmap](docs/ROADMAP.md) for definitions
and the tactical arms/watch implementation plan.

Open **SETTINGS** from the pause menu. The launcher contains only the game title and PLAY. Graphics, controls, audio and gameplay each have a dedicated section. Changes apply immediately and save locally through the shared preferences service.

Graphics includes low/balanced/high presets, render scale, FXAA/SMAA/MSAA, dynamic shadows, ambient occlusion, adaptive quality and frame-rate limit. Atmosphere controls adjust HDR exposure, exponential height fog, fog start/density/color, height falloff, sun scatter, sky/sun intensity, bloom, contrast, saturation and temperature; all save locally. Unsupported MSAA falls back through the renderer. Frame rate limits do not guarantee device performance. Audio has separate master, effects and footstep volumes.

Photographed PBR sets include concrete, rock, metal decking, asphalt, corrugated
iron, a painted shutter, rusted metal, wooden planks, brick and rubber. Original
albedo, OpenGL normal and ARM JPEGs are bundled; the build hook generates GPU
textures during a normal build. `python3 tool/import_facility_materials.py`
reproduces the eleven warehouse sets, including seven new sets in the latest batch.
See [THIRD_PARTY_ASSETS.md](THIRD_PARTY_ASSETS.md) for license, URLs and hashes.

Impacts now distinguish stone dust, metal sparks, wood debris, glass, rubber and
soil. Actual hits feed bounded effect pools and up to 48 reused bullet marks;
empty-sky shots produce no impact. Reset clears these effects and marks.
No test/build/benchmark/capture was run for this increment, at the user's request.

## Layout

- `lib/core/`: settings/Cubit, error mapping, Result/API executor, Dio/Retrofit, WebSocket codec, audio and preference storage.
- `lib/features/training/game/`: fixed-step movement, collision, weapons/inventory/pickups, hitscan, scene and particles.
- `lib/features/training/presentation/`: launcher, HUD, input capture and touch controls.
- `lib/features/settings/`: dedicated settings page.
- `lib/widgets/`: shared native interface controls.

The copied application core was reduced to the reusable preferences, errors, Result, BlocObserver and networking pieces. Commerce, payment, invoice, notification and unrelated authentication/router dependencies were removed. A snapshot of the original imported core was saved under `/tmp/protocol106-core-import-1796264410` during the migration.

## Backend integration boundary

`core/networking/lobby_api.dart` is the generated Retrofit contract for the actual Go lobby endpoints. `LobbyRepository` wraps it with the reused Result/error mapping and request deduplication. `game_connection.dart` and `protocol.dart` implement native WebSocket protocol v3. Training does not call these endpoints yet. Local scene coordinates use Y up and meters; the server currently uses Z up and its existing world units. Replication must convert axes and scale rather than copying coordinates directly. See [../PROTOCOL.md](../PROTOCOL.md).

## Verify

```sh
flutter analyze
flutter test
flutter build linux --release
```

Keep sources and generated Dart models in version control. `flutter_scene_generated/` contains engine-specific outputs and is ignored by its generated rules.

## After adding native plugins

A hot reload or hot restart cannot add native plugin registration to an already-running executable. If `shared_preferences` or `flutter3d_pointer_lock` reports `MissingPluginException`, stop the app completely, run `flutter pub get`, then start a fresh `flutter run -d linux --enable-flutter-gpu` (or your native target). The pointer method channel is probed before its event stream is opened; a stale runner can use cursor movement until it is rebuilt. Linux uses a local MIT-licensed pointer plugin patch in `packages/flutter3d_pointer_lock` to receive motion from Flutter’s inner GTK event widget. X11 is preferred for unrestricted relative movement (including XWayland on Wayland desktops).

## Native visual checks

`flutter run -d linux --enable-flutter-gpu -t tool/scene_preview.dart` opens a
preview. N switches weapon, R reloads, F moves into the trees. Add
`--dart-define=CAPTURE_SCENE=true` to save hold/reload screenshots of every
weapon and a forest close-up in `/tmp/protocol106-captures/`. Add `--dart-define=COMBAT_PREVIEW=true` for automatic damage/reload/grenade, river, cabin and hill captures.

The reusable movement body is in `lib/core/physics/kinematic_body.dart`. A Flutter
Scene component mirrors it to a capsule collider; static cover and trunk
colliders use the installed BasicSimulation backend for queries. This backend
has no dynamic rigid-body solver.

Forest import preparation:

```sh
python3 tool/import_forest_assets.py
blender --background --python tool/prepare_forest_models.py
blender --background --python tool/prepare_tree_lod.py -- third_party/sources/forest/tree_small_02/source.blend
blender --background --python tool/bake_tree_impostor.py
blender --background --python tool/bake_forest_ground.py
python3 tool/import_detailed_weapons.py
python3 tool/embed_weapon_textures.py
python3 tool/import_cstrike_audio.py
python3 tool/generate_smoke_sprite.py
```

The tree conversion starts from the artist's LOD1. It deliberately avoids the
aggressive whole-tree simplification that destroys leaf silhouettes. Foliage
masks use the original alpha maps; the arm maps are embedded rather than left as
unresolved external filenames.

Vegetation visibility follows the camera's vertical FOV, aspect ratio, position
and direction each frame. Objects wholly outside that volume are hidden from
color, depth and shadow passes. Intersecting canopies remain visible. Trees use
207,926-triangle near meshes, 51,981-triangle medium meshes and a two-triangle
four-view baked impostor at distance, with hysteresis between levels. Grass
draw distance and nearby tree shadows also follow the graphics preset.
`TrainingScene.visibilityStats` exposes the selected counts and estimated
vegetation triangles for diagnostics; capture previews print these and frame
timings. These counts exclude other scene geometry and extra shadow passes.
