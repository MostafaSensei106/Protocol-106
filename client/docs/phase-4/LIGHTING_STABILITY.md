# Dry material response and stable graphics look

2026-12-29, following player reports of an overall wet/metallic appearance and
lighting glitches. These are source-level fixes; native visual acceptance and
performance measurements remain pending.

## Findings and fixes

- Roughness factors multiply the packed map. Concrete's map averages about 0.52,
  but the extra 0.6 factor lowered that to about 0.31. `SurfaceResponse` now gives
  dry concrete a 1.7 multiplier, clamped by the material shader, rather than
  smoothing it further. Other dry surface responses retain or increase roughness.
- Nonmetallic materials explicitly set metallic to zero. JPEG ARM images contain
  small blue-channel errors even on nonmetals; those errors no longer become
  spurious metalness. Bare metal retains the source mask; painted surfaces get
  reduced metalness. Glass/fragments are dielectric instead of metallic.
- Removed the courtyard's metallic wet-patch overlays. Shore rock wetness is
  confined to the waterline and uses a rougher wet response. Thin paving paint
  and drain overlays sit above the new slab tops instead of competing with them.
- Reflection blending now has an explicit global sky base. With no stable base,
  the engine could otherwise reuse a previous probe-blended environment as the
  next frame's starting environment. Sky bakes update that base in place.
  Local probes are specular-only, at weight 0.65, so their captured illumination
  does not recursively become the room's diffuse light. Optional GI remains
  separate; enabling it does not turn probe diffuse feedback back on.
- The sun uses bilinear PCF, avoiding the rotated Poisson screen-space sampling
  pattern. Eye adaptation strength is reduced to 0.35, and local warehouse air
  density is 0.002 / doorway 0.003 instead of 0.008 / 0.012.

## Near/far shadow transitions and frame spikes

The player's follow-up narrowed the report to nearby shadows versus distant
lighting. Source review identified three concrete discontinuities:

- Cascade overlap was zero, and the far fade was only 2 m. The near cascade is
  now pinned to 14 m on Balanced/High, cascades overlap by 18%, and the far edge
  fades over 6–18 m according to range. One shared policy configures the sun;
  the controller no longer rewrites a competing shadow budget every frame.
- The app independently gated local shadows by camera distance, even though the
  engine already selects visible shadow casters with stable slot order and
  hysteresis. Entering its hard distance gate toggled `castsShadow` and could
  evict caches/re-plan the atlas. The app now keeps authored shadow requests
  stable and lets the engine handle visibility/slot selection. Balanced allows
  the four 512 px interior spots; High allows four at 1024 px. Low skips them.
  Authored priority orders otherwise equal requests; the engine chooses visible
  winners by influence and its own retained-slot bias.
- Initial probe captures were delayed until the camera entered their coverage.
  The installed SDK captures all six faces on that first capture (time slicing
  only applies after an environment exists). Probes now activate during initial
  SceneView warm-up. Both shading tiers are warmed so crossing into a probe or
  distant feature does not first compile the other lit shader during play.
  Later sliced captures wait for the camera to settle for 350 ms; in-progress
  slices pause while moving/looking and resume after settling.

These fixes target source-level causes of seams and mid-play work. No measured
frame-time reduction is claimed without a native run on the player's GPU.

## Settings

Neutral defaults: full render resolution with SMAA on Balanced, adaptive scaling
off; AO 0.5 / 0.24 m, optional SSR strength 0.3, sky gain 0.55, sun gain 1.8,
bloom 0.035, contrast 1.02, saturation 0.96, neutral temperature. SSR and live GI
remain off unless explicitly enabled. Higher presets change work budgets, not
surface material definitions. Low retains its cheaper render scale and FXAA.

Selecting a quality preset now also resets exposure, lighting, fog and effect
gains. It previously changed switches while retaining possibly extreme saved
values. Audio, bindings, sensitivity and weather/time selection are preserved.
Lighting schema version 2 migrates known old default values once; custom numeric
overrides and explicit adaptation/day-cycle/fog opt-outs are retained. The old
Balanced render signature is upgraded to the stable full-resolution profile.

Settings serialization was regenerated. New focused tests cover surface classes,
old-default migration, preserved overrides and preset restoration. Tests and
analyzer were not run; no game build/launch, benchmark or capture was performed
for this follow-up. The earlier direct lighting-bundle compile succeeded after
specifying GLSL ES 3.00. Runtime appearance still needs the player's review.
