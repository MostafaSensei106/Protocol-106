# RANGE 106 — breakable glass, paving, vegetation and breaking surf

2026-12-29. These changes are connected to the default warehouse. Runtime visual
acceptance and performance measurements remain pending.

- **Glass:** facade and side windows are split into individual panes. The 90
  sloping roof panes now use the same gameplay/render definitions instead of
  decorative, unshootable roof glazing. A hit removes its pane from authoritative
  movement/hitscan collision and removes the renderer node/collider. Raycasts use
  the pane's oriented local bounds; movement and loose props use conservative
  axis-aligned bounds for the inclined roof. The initiating bullet breaks the
  pane; later bullets pass through the opening. Reset/next round restores panes.
- **Fragments:** 24 triangular fragments per pane, with gravity, angular motion,
  collision/bounce/friction and sleeping on the fixed simulation clock. The pool
  is capped at 192, with local collision candidate filtering and a 12-second
  lifetime. They are cosmetic and do not damage/block the player. Body support
  bounds now use the same rotation matrix as rendered dropped props.
- **Audio:** positional break and debris sounds have distance attenuation and
  stereo direction. Weapon drops now use a positional hard prop impact rather
  than a non-positional cartridge sound. Glass audio is CC0 by Joseph SARDIN,
  [Glass Burst / BigSoundBank](https://bigsoundbank.com/glass-burst-s0148.html).
  Source URLs, edits and source/runtime hashes are in
  `assets/resources/audio/glass_sources.json`.
- **Ground:** 360 individual 3 m concrete slabs, 4 cm joints, per-slab tint and
  rotated texture orientation replace the visually continuous concrete surface.
  The shared smooth foundation retains movement collision; tile tops differ by
  under 2 cm. Existing paint, drain and equipment overlays remain.
- **Vegetation:** the default map no longer creates an empty ground-cover list.
  Seeded grass/fern clusters occupy the mountain foothills and soil ledges below
  the snow line; no plants are placed in the paved compound. The shader adds a
  matching patchy meadow tint beneath the vegetation. Plants seat on the actual
  triangulated terrain and avoid steep faces/snow. Existing bundled models are
  reused, with gentle wind sway and bounded visibility distances.
- **Surf:** a binary search solves the actual terrain/mean-water intersection.
  A 201 × 7 near-shore strip produces animated whitewater, breaking crests and
  run-up, supplemented by eight bounded spray emitters. The 30 Hz strip and the
  original Gerstner sea share simulation time. This is an authored breaker model,
  not a fluid simulation or arbitrary-body water solver.
- **Sea sound:** the existing CC0 surf recording is normalized to −18 LUFS /
  −2 dBTP, the outdoor mix is louder, and shelter fades over entrance distance
  instead of switching abruptly. Breaker accents and spray use a shared 7.2 s
  timing model. Sound levels still honor master/ambient sliders and pause.

Build fixes from the player's diagnostics:

- Added `GroundCoverLayout.facility()` and restored `NightLamps.update()` for
  standalone integration previews; the main scene retains the lighting controller.
- The saved hook stderr showed all six materials compiled and then `impellerc`
  aborting while compiling the raw lighting bundle. Its hook now explicitly
  requests GLSL ES 3.00, matching the engine's material compiler. **A direct
  compile of that lighting bundle exited 0 after the fix.** This was a focused
  shader compile, not a game build or game launch.
- Registered `shore_foam.fmat` in the material hook. It needs a normal rebuild.

Added focused tests for pane removal/restoration and fragment contacts, oriented
roof hits, clear spawn planting, shoreline intersection and smooth sound shelter.
No tests, analyzer, full game build, benchmark or capture were run. The player's
next build/run must still establish native behavior, audio balance and appearance.
