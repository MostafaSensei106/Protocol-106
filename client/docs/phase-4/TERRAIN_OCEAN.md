# Terrain and ocean art pass — 2026-12-28

Player review: a bare single-material mountain and an unconvincing sea. This
increment applies downloaded environment skills and published rendering methods
to the existing Flutter Scene renderer. It does not replace the engine.

## Installed skills and applied guidance

| Skill | Source | Applied here |
| --- | --- | --- |
| 3d-ultra-realistic-water | [MengTo/Skills](https://github.com/MengTo/Skills/tree/main/agent-skills/3d/3d-ultra-realistic-water) | Shared spectrum, per-pixel derivatives, footprint filtering, Jacobian foam, inverse displacement for buoyancy |
| texture-3d-game-landscapes | [MengTo/Skills](https://github.com/MengTo/Skills/tree/main/agent-skills/game-development/texture-3d-game-landscapes) | Physical surface masks, three detail scales, snow retention, triplanar cliffs and wet shore |
| scenario-unity-world-building | [Scenario Labs](https://github.com/scenario-labs/skills/tree/main/skills/game-engines/unity/scenario-unity-world-building) | Deterministic recipes, terrain-seated dressing, coherent landmarks and preserving playable metrics |
| scenario-unity-expert | [Scenario Labs](https://github.com/scenario-labs/skills/tree/main/skills/game-engines/unity/scenario-unity-expert) | Background dependency for the world-building guide; no Unity tools run |

Installed through Codex's skill installer into the user's skill directory.
`ENVIRONMENT_SKILLS.json` records source URLs and downloaded instruction hashes.
MIT notices are retained under `third_party/notices/`. The algorithms were adapted
to Dart/.fmat; no Three.js module, Unity scene or proprietary engine code is
bundled. Newly installed skills enter automatic discovery on the next turn;
their instruction/reference files were read directly for this increment.

## Mountain composition and surface layers

- Replace smooth rounded humps with domain-warped peaks, ridged detail and carved
  drainage-shaped channels. These are authored procedural forms, not a claimed
  hydraulic erosion simulation. Keep the training rectangle below its floor.
- A 129 × 161 landscape retains the existing extent while adding silhouette
  detail. Seeded talus clusters are seated into sampled terrain, with slope and
  density rejection. No trees or randomly suspended buildings are added.
- `coastal_landscape.fmat` uses six packed texture samplers: photographed rock,
  earth and Snow 02, each carrying color/AO and normal/roughness. Existing build
  packing preserves the previous terrain shader's sampler budget.
- Rock uses triplanar mapping on vertical cliffs. Snow accumulates higher up on
  upward-facing ledges, with a noisy snow line and exposure variation. Steep
  faces retain exposed rock. Low gentle slopes transition to earth, and the
  shoreline darkens and becomes smoother where wet. World-space macro patches,
  strata and fine normal detail avoid one repeating tile across the mountain.
- Snow 02 is a newly downloaded 1K CC0 Poly Haven set. Exact maps and hashes are
  in `assets/resources/materials/facility_sources.json`; the importer, asset
  bundle and build hook include it.

## Ocean changes

Gerstner is also the default model documented by Epic's Water Waves system. The
previous implementation's deficiencies were sparse geometric sampling, vertex
normals and arbitrary foam placement. This pass develops that model rather than
claiming that renaming it, increasing wave count or using an FFT alone proves
visual quality.

- Eight wind-directed components use deep-water dispersion and a bounded sum of
  horizontal steepness. CPU phases wrap in double precision and the exact
  direction/k/amplitude/phase parameters are uploaded to the material.
- Geometry fades each component when the local grid cannot resolve its
  wavelength. The fragment shader independently computes analytic derivatives
  at each pixel, with its own footprint fade and filtered capillary detail.
- Stable undisplaced UV coordinates carry the simulation's XZ into shading.
  Explicit conversion handles the scene's legacy Z reflection once.
- The horizontal Jacobian identifies compressed crests; a cellular mask makes
  foam porous. Shore wash uses seabed depth cached from the same coastal height
  recipe, replacing the arbitrary fixed-X stripe. Bathymetry is approximate at
  the water grid resolution; it is not depth-buffer refraction.
- Beer–Lambert attenuation separates shallow bottom color from deep water.
  Fresnel response, roughness and sun-facing crest scattering share the live
  lighting. Environment reflections remain the fallback.
- High graphics enables a 0.35-scale planar capture with overscan and three blur
  mips. The mean reflection plane is at sea level; sea geometry and the player's
  viewmodel are excluded. Lower presets avoid this extra scene submission.
- Floating markers query world height by four iterations of inverse horizontal
  displacement, then use the existing damped buoyancy approximation.

The ocean remains outside the playable boundary. There is no full fluid solver,
swimming, boat wake or player-water interaction in this increment.

## Primary rendering references

- NVIDIA GPU Gems, Mark Finch / Cyan Worlds: [Effective Water Simulation from
  Physical Models](https://developer.nvidia.com/gpugems/gpugems/part-i-natural-effects/chapter-1-effective-water-simulation-physical-models).
- Epic: [Simulating Waves Using the Water Waves Asset](https://dev.epicgames.com/documentation/en-us/unreal-engine/simulating-waves-using-the-water-waves-asset?application_version=4.27).
- Epic's concrete scene breakdown: [Shadows of the Abbey Island](https://dev.epicgames.com/documentation/fortnite/shadows-of-the-abbey-island-in-fortnite),
  for Gerstner ocean layers, opaque water, shoreline foam and slope-driven rock.
- Epic: [Landscape Material Expressions](https://dev.epicgames.com/documentation/en-us/unreal-engine/landscape-material-expressions-in-unreal-engine),
  for normalized surface layers and transitions.

## Acceptance still open

No analyzer, tests, build, benchmark or native capture was run, honoring the
user's standing instruction. Source files were acquired and Dart files formatted.
The installed skills' visual/performance acceptance checks were not run. The
player still needs to assess snow coverage, skyline, grazing water, High's
reflection and reset/pause in the real game; no visual approval or frame-budget
result is claimed. New shaders/textures require a normal full restart/build.
