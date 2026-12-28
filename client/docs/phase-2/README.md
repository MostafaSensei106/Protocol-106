# Phase 2 — first-person presentation and combat feedback

## Implemented increment: surface impacts

Hitscan publishes `ShotImpact` records from actual world/target intersections:
position, normal, surface and a monotonically increasing sequence. A bounded
32-hit history carries multiple fixed ticks and shotgun pellets into rendering.
Shots into empty sky produce no impact. Terrain crossings are refined before
placing a mark; box normals come from the struck face.

The warehouse's structural types classify metal, stone, wood, glass and rubber.
Custom levels retain a generic stone collider fallback and soil terrain impacts;
per-collider surface metadata for imported levels remains future work.

`WeaponEffects` consumes new hit records once, using four pooled bursts per
surface: metal sparks, concrete dust, wood debris, glass-colored fragments,
rubber and soil puffs. Effects emit away from the hit normal. This is cosmetic:
glass remains a solid collider and is not claimed to shatter or allow bullets
through. Existing muzzle effects, casing simulation and combat damage remain.

Up to 48 reused surface discs leave marks on static hard surfaces. Targets,
glass, rubber and soil do not leave floating or inappropriate permanent marks.
Range reset clears particle systems, pending hit history and marks through a
revision counter; hit sequences remain monotonic across resets. Pause uses the
existing effect pause path. Pools stay bounded without per-shot mesh creation.

## Still open before completing Phase 2

- Final arm/glove/sleeve art and grip/ADS calibration for M4A1 and M1911.
- Authored inspect animation, socket/animation-marker polish and wristwatch.
- Surface-specific recorded audio and spatial attenuation/occlusion.
- Additional motion/flash accessibility controls and native presentation review.

This increment starts the next phase; it does not close the full presentation
gate. No analyzer, test, build, benchmark or native capture was run at the user's
request. No new audio or music was downloaded.
