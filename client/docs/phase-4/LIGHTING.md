# RANGE 106 — lighting rig, atmosphere and eye adaptation

Implemented 2026-12-29. Native visual review, shader compilation on the target
GPU and performance measurements remain pending. No analyzer, tests, game build,
benchmark or capture was run for this increment. Settings serialization was
regenerated with build_runner; changed Dart sources were formatted.

## Ownership and authoring

`SceneLightingController` owns the default map's sky, sun, local light instances,
reflection probes, HDR look, exposure and volumetric pass. `TrainingScene` supplies
simulation time and the player's eye position; it no longer reapplies the old
atmosphere stack every frame. `LightingFrame` passes the same render-space sun to
the sea. Legacy gameplay coordinates cross `GameSceneSpace` exactly once.

Edit `assets/data/lighting/range_106.json`, then restart the game. Version 1 accepts:

- `atmosphere`: Rayleigh/Mie coefficients, turbidity, anisotropy and sun shadow
  softness/ambient contribution. Weather profiles select visibility in metres.
- `lights`: unique ID, `point`/`spot`/`rect`, position and target in gameplay
  coordinates, linear RGB or Kelvin temperature, intensity, range and source size.
  Spots take inner/outer cone half-angles in radians, `shadow`, `priority` and
  scattering strength. `schedule: "night"` fades through twilight;
  `nightBoost` scales fixtures that stay on in daytime. Rect lights have width and
  height; the engine does not shadow them.
- `probes`: center, half extents and blend distance; these define both capture
  influence and the box used for parallax-corrected reflections.
- `postVolumes`: center/half extents/blend distance, `exposureEv` and `fogScale`.
- `fogVolumes`: up to four boxes with density in inverse metres, linear albedo and
  Henyey–Greenstein anisotropy. Bounds and numeric inputs are validated on load.

Example additional fixture (give every object a distinct ID):

```json
{"id":"service_spot","type":"spot","position":[8,6,20],
 "target":[8,0,20],"temperature":4500,"intensity":55,"range":12,
 "radius":0.35,"innerCone":0.65,"outerCone":1.05,
 "shadow":true,"priority":1,"scattering":0.7,"nightBoost":1.35}
```

The warehouse has four neutral interior spots, two night courtyard spots and two
coral entrance accents. Visible neutral diffusers and accent emissive materials
follow the clock. The old six unshadowed colored fill lights were removed.
Imported manifest levels retain their point-light values and lamp geometry;
this increment adds no required fields to the level manifest.

## Sky, reflections and indirect light

The weather sky uses analytic Rayleigh/Mie single scattering, moving density
clouds and one clock-driven sun disk. Photography modulates cloud contrast only;
it no longer supplies a second stationary sun or baked directional illumination.
The same sky feeds IBL; hard weather/time edits replace the sky binding and reset
exposure/GI. Normal time advancement preserves temporal adaptation.

Manual sky refresh is 2/1/0.5 seconds by quality. The engine spreads later bakes
across frames; its initial bake still has a first-use cost. Local probes are
scheduled one at a time, one cube face per rendered frame, only near their
influence volumes. First-person geometry and particles are excluded. Pausing
stops scheduling captures. Probe diffuse contribution is disabled when optional
GI is enabled. Sky radiance already changes at night, so the environment gain is
kept stable rather than also dimming indoor probe captures globally.

SSR remains optional and replaces overlapping environment specular contribution
rather than adding a second full reflection. High retains the existing water
planar reflector. GI remains the engine's optional screen-space irradiance field;
this is not a Lumen implementation and does not require compute or an SDK upgrade.

## Exposure and fog

Settings → Environment now separates sky/weather, eye adaptation/exposure,
height/volumetric fog, light mixer and color/bloom controls. Eye Adaptation uses
`Scene.autoExposure` and GPU image luminance, with strength 0.45, EV limits
−1.25 to +1.25 by day / +0.75 at night and speed-up/down 3/1. Manual exposure gain
is retained and shown as EV compensation. A warehouse post volume blends a small
+0.15 EV adjustment and reduces global height-fog density to 20%, with a 3 m edge.
Camera location changes the view's exposure, not every object's physical lighting.
Reset/respawn and hard time/weather cuts reset adaptation; opening a menu does not.

Height fog uses weather visibility (clear 900 m, dawn 650 m, sunset/overcast 600 m,
storm 250 m, night 450 m), sky-derived color, reduced height falloff and a 0.75
opacity cap. Existing density/start/falloff preferences become proportional gains.
The separate local pass raymarches the warehouse and doorway media in 3D:
Beer–Lambert transmittance, HG scattering, slow density noise, directional shadows
and selected spotlight shadows. Spot atlas slots are matched by projection apex
and aim, never assumed to share light-list order. Directional atlas strength is
respected. Point/rect volumetric scattering is outside this first version.

The integration writes half-resolution RGBA16F scattering RGB/transmittance A;
a four-tap depth-aware composite restores full-resolution HDR before tonemapping.
Built-in God Rays are disabled to avoid duplicating the same sunlight scattering.
These are bounded air volumes, separate from grenade smoke gameplay/particles.

## Work budgets

| Preset | Sun cascades / tile / range | Local shadow spots / tile | Probe face | Local fog |
| --- | --- | --- | --- | --- |
| Low | 1 / 512 / 35 m | 0 | 64 | Off |
| Balanced | 2 / 1024 / 60 m | 2 / 512 | 128 | 20 steps, 60 m, half resolution |
| High | 3 / 2048 / 100 m | 4 / 1024 | 256 | 36 steps, 90 m, half resolution |

Shadow selection uses distance, fixture priority and a 25% retained score
advantage for selected lights to resist rapid swaps. Source count, range and
resolution are bounded; these are configured budgets, not measured frame times.

Old saved settings migrate once to `lightingVersion: 1`, enabling the day cycle,
eye adaptation and local volumetric fog. Numeric lighting gains are preserved;
subsequent opt-outs persist. New installs enable those switches by default;
Low's budget still skips local fog.

## Build integration and remaining acceptance

`hook/build.dart` registers the updated WeatherSky material and the raw
`lighting.shaderbundle.json` bundle. Both fog shaders are resolved through the
engine's generated-asset lookup. A normal rebuild is required for these shader
changes; hot reload cannot repair a stale generated bundle.

Added tests cover schema rejection, boundary blending, legacy-to-render fog
bounds and one-time settings migration with later opt-outs. They were not run.
Existing day-cycle default expectations were updated.

Player review is still needed for noon/dusk/night, courtyard-to-warehouse
adaptation, shadow selection near doors, moving target/drop shadows, glass and
metal reflections, fog at silhouettes and odd-sized views, pause/reset, imported
maps and Low/Balanced/High. Tuning brightness/density and measuring GPU/CPU/VRAM
costs remain acceptance work. This document records implementation, not visual
approval or equivalence to Unreal Engine 5.

The later [dry-response and stability follow-up](LIGHTING_STABILITY.md) supersedes
this increment's probe diffuse policy, eye-adaptation strength and default gains.
