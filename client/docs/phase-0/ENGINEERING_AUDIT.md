# Phase 0 engineering audit

## Existing capabilities

- Native Flutter client, Scene 0.25.1, Flutter SDK minimum 3.50 in this app.
- Fixed 120 Hz gameplay, bounded catch-up, interpolated eye and recoil poses.
- Kinematic AABB/terrain movement, stance checks and obstacle traversal.
- Local training, timed drill and tactical range with equipment/economy state.
- Six weapon viewmodels, a shared skeletal hierarchy and baked reload clips.
- Shader terrain/water, sky-driven sun/environment, quality settings and local
  persistence. No active browser frontend.

The root roadmap is a target architecture, not a reason to move every file.
Changes stay in existing domains; renderer code reads gameplay state.

## Coordinates and assets

Simulation: meters, +Y up, +Z forward, yaw zero faces +Z. Rendering: Scene's
right-handed world. `GameSceneSpace` reflects Z at the root and camera/query
boundary; imported GLB roots receive the legacy import basis once. Bone channels
are not rewritten. Source level manifest versions 1/2 remain unchanged.

Stable map IDs are lowercase snake_case; weapons use existing IDs `m4a1` and
`m1911`; runtime visual paths are under `assets/`. Generated GPU payloads and
packed terrain channels are rebuildable and stay ignored. AO is packed into
color alpha, roughness into normal alpha for six terrain samplers; RGB and
nonmetallic terrain behavior are retained.

## Limitations and open checks

- BasicSimulation supports query colliders; it is not a dynamic rigid-body
  solver. Gameplay bodies remain authoritative for local motion.
- GLB picking uses rest-pose geometry for skins. It is not the combat hitbox API.
- GPU timings are unavailable through the current app integration; Flutter
  raster time is not relabeled as GPU time.
- Render statistics measure render submission CPU. They must not be summed with
  Flutter UI time as independent costs. Profile evidence is still pending.
- Dynamic asset paths may use generic shader variants. Full startup/warm-up and
  native combat validation remain separate from successful static analysis.
- The UI backgrounds remain illustrations. The playable facility is now built
  from separate procedural geometry and photographed PBR materials; see
  [warehouse implementation](../phase-4/README.md). Native visual acceptance and
  measured budgets remain open.

## Source inventory

UI artwork and Google Fonts have explicit new source records. Existing model,
particle and PBR inventories have local license/source files. The old
`assets/resources/licenses/CREDITS.md` contains historical web paths and is not
a complete description of active content. In particular, the existing
`tool/import_cstrike_audio.py` fetches Source sound paths while older credits
describe a different recorded-audio set. Reconcile the active audio sources and
their distribution permissions before marking the release asset audit done.
This task does not redownload or replace those existing sounds.

## Diagnostics prepared, execution deferred

The bounded diagnostic overlay reports completed render intervals, p95/p99,
Flutter UI/raster and optional fixed-step timings. The native benchmark
entrypoint and runner record raw JSON with source/hardware/build metadata.
No benchmark has been run for this phase after the user's deferral; there is
no measured performance target, regression threshold or asserted bottleneck.
