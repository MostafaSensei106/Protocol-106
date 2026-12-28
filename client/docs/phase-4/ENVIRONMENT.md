# Coastal environment and weapon physics — 2026-12-28

This follow-up addresses the player's review: empty sky, weak sea, detached
out-of-bounds scenery, absent ambience, floor racks and instant G-key drops.

The newer [terrain/ocean art pass](TERRAIN_OCEAN.md) supersedes the first
mountain and four-wave surface below: layered snow/rock/earth, ridged terrain,
eight shared waves, per-pixel normals, depth/crest foam and High reflections.

## Environment

- Removed detached observation-post/terrace props. A continuous rock landscape
  joins the training foundation, coast and distant inland hills. It stays below
  the playable courtyard; no new invisible colliders or walkable off-map claims.
- Added a real 2048 × 1024 sky panorama from Poly Haven, blended in the existing
  weather shader. Clock-controlled sun, night tint, procedural moving clouds and
  environment lighting remain. The latest request for photographic background
  detail supersedes the older procedural-only sky direction for this map.
- The first sea increment summed four Gerstner components with deep-water dispersion
  `omega = sqrt(g*k)`, horizontal displacement and analytic surface normals.
  A 65 × 65 adaptive-density grid updates up to 30 Hz. Small wind ripples use a
  separate procedural normal field in `coastal_water.fmat`; derivative filtering
  reduces distant aliasing. Foam changes with shore wash and wave crests.
- Two marine markers follow a damped vertical buoyancy approximation and surface
  normals. This is a surface-wave model, not a full fluid solver. The ocean is
  outside the playable boundary; there is no player swimming or underwater path.

## Audio

Two looping non-musical effects are bundled: recorded beach surf by jasinski /
qubodup and synthesized wind by Luke.RUSTLTD, both CC0 from OpenGameArt. Surf is
crossfaded at its loop seam. Volume follows the player's distance to the coast;
pan follows heading; interior shelter attenuates both. Wind has a slow gust
envelope. The mix uses master/ambient gain and announcer ducking, and follows the
existing stop/pause/resume lifecycle. Custom levels keep their audio-zone path.

Sources, authors, source/output SHA-256, preparation and licenses are recorded in
`assets/resources/environment/sources.json`. `tool/import_coastal_environment.py`
reproduces the assets using curl and ffmpeg. It does not fetch or add music.

## Equipment and G-key drops

The six floor benches are replaced with two wall panels, physical hooks and cyan
labels at the entrance. Pickups use eye-distance on mounted items; loose weapons
retain their ground pickup distance and normal interaction/ownership rules.

`DroppedWeaponBody` runs on the existing fixed simulation tick. A thrown weapon
inherits player momentum, gets forward/upward velocity and angular velocity,
falls under gravity, tumbles, collides with world boxes/ground/bounds, bounces,
loses energy through friction and goes to sleep. Rotation-dependent support
bounds approximate the weapon volume. Narrow spaces use a vertical release
inside the player's clear space instead of teleporting the gun onto a roof.

This is a lightweight rotating prop approximation, not a full contact-manifold
rigid-body engine. Loose weapons do not push the player or collide with each
other. Up to 24 loose drops are retained; the oldest despawns at the cap. Ammo,
reserve and owned instance transfer are preserved. Rendering updates the actual
pickup transform each frame, so F picks up the physically settled item. Existing
impact audio plays on energetic contacts. Reset clears the prop simulation.

## Validation status

Per the standing user instruction, no analyzer, test, build, benchmark or native
capture was run. Files were formatted and source assets prepared. Native review
of lighting, water appearance, mount alignment, stairs and throwing near corners
remains open. No measured performance or final visual acceptance is claimed.
