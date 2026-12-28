# First playable slice

## Training Facility / RANGE 106

Purpose: a complete repeatable practice session that proves movement, aim,
weapon handling, target feedback, reset and readable surroundings. Expand the
existing shooting house; do not replace it with a new engine or multiplayer
architecture. Menu concept artwork supplies mood, not collision geometry.

The greybox brief has five connected spaces:

1. **Ready bay:** safe spawn, equipment information and an unobstructed exit.
2. **Movement lane:** walk/sprint approach, a step, crouch clearance, jump and
   landing checks. Avoid forcing traversal before players understand movement.
3. **Rifle lane:** clear 10/20/30 m target markers, moving and static steel
   targets, distinct cover silhouettes and visible hit feedback.
4. **Close-range house:** short corners and two sight lines for sidearm practice;
   readable openings with collision matching visible cover.
5. **Reset/exit point:** session result and retry flow, with no leftover targets,
   pickups, ammunition transactions or effect emitters across restart.

Art: matte concrete, charcoal coated metal, pale equipment labels and restrained
coral/cyan accents. The current facility is authored with native geometry and
shared collision boxes; see [implementation](../phase-4/README.md). The existing
Blender/glTF level pipeline remains available. Nav, final lighting and measured
acceptance remain open.

## Initial weapon pair

| Weapon | Existing baseline | Phase 1/2 validation |
| --- | --- | --- |
| M4A1 | Automatic, 30 rounds, 0.11 s cycle, 2.2 s reload | Stable fire/reload/equip state, ammo commit, ADS alignment, muzzle/ejection direction |
| M1911 | Semi-automatic, 8 rounds, 0.22 s cycle, 1.55 s reload | One shot per press, slide/reload timing, sights, recoil recovery and switching |

These values describe current Dart definitions, not final balance. Existing
models are temporary licensed stand-ins. Preserve the shared joint hierarchy,
authored animation channels and meter-scale parent frames. Record grip, wrist,
sight, muzzle and magazine issues with a reproducible capture before changing
rig offsets. Other weapons remain available but are outside the polishing pair.

## Next implementation gate

Phase 1 must prove a full session with both weapons: movement and stance
clearance → fire → empty/reload → switch → score/respawn → pause/resume → reset.
Follow with focused regression tests and actual native captures. Do not add
bots, online play, more maps or new rendering systems to satisfy this gate.
