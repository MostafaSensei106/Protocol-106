# Protocol-106

> A 3D tactical first-person shooter built with Flutter, Dart, Flutter GPU and Flutter Scene  without a traditional game engine.

Protocol-106 explores what a Flutter-based real-time 3D application can become when rendering is combined with purpose-built gameplay, physics, animation, audio and content systems. The goal is to evolve the existing prototype into an original, cohesive, playable tactical FPS, while developing reusable foundations for future 3D projects in Dart.

**Project status:** active prototype. This document is both the project vision and an implementation roadmap. Items marked as planned are design targets, not claims that the features already exist.

**Repository:** [MostafaSensei106/Protocol-106](https://github.com/MostafaSensei106/Protocol-106)

## Contents

- [Product vision](#1-product-vision)
- [Current baseline](#2-current-baseline)
- [Technical architecture](#3-technical-architecture)
- [Player controller](#4-player-controller)
- [Weapon system](#5-weapon-system)
- [First-person arms and animation](#6-first-person-arms-and-animation)
- [Combat and game rules](#7-combat-and-game-rules)
- [Physics and collision](#8-physics-and-collision)
- [Rendering, lighting and materials](#9-rendering-lighting-and-materials)
- [Water system](#10-water-system)
- [Maps and asset pipeline](#11-maps-and-asset-pipeline)
- [Environment and effects](#12-environment-and-effects)
- [Art direction and brand identity](#13-art-direction-and-brand-identity)
- [HUD, medals and menus](#14-hud-medals-and-menus)
- [Audio](#15-audio)
- [Performance and platform support](#16-performance-and-platform-support)
- [Quality assurance](#17-quality-assurance)
- [Implementation roadmap](#18-implementation-roadmap)
- [Milestone completion checklist](#19-milestone-completion-checklist)

## 1. Product vision

### 1.1 Gameplay identity

An original near-future tactical FPS with precise controls, readable combat, satisfying weapon animations and environments that feel physically coherent. Combine the accessibility of a small tactical shooter with the visual polish expected of a modern first-person game. Genre references are useful for studying common mechanics, not for copying maps, interfaces, weapon designs, sound or proprietary assets.

Core pillars:

1. **Responsive gameplay:** a player should feel that every input matters, with predictable movement and clear combat feedback.
2. **Technical independence:** the game owns its gameplay systems instead of treating a 3D renderer as a complete game engine.
3. **Visual coherence:** arms, lighting, maps, HUD, medals, audio and menus belong to one recognizable world.
4. **Scalability:** quality settings and measurable performance budgets support different hardware capabilities.
5. **Reusable engineering:** isolate general-purpose systems from Protocol-106-specific content.
6. **Original content:** use self-created assets or properly licensed models, materials, fonts and sound effects.

### 1.2 Scope

The immediate goal is a polished single-player training/range experience, a manual test environment and a complete local gameplay loop. Prioritize the quality of the core experience over the number of features. Build one representative map and a small, well-polished weapon set before expanding content.

A complete multiplayer experience is a later milestone; it must not dictate premature complexity in the initial prototype. Online synchronization, authoritative simulation, persistence and matchmaking require their own design and validation.

### 1.3 Target platform strategy

- Desktop first: keyboard, mouse and a stable pointer-capture workflow.
- Design input and HUD abstractions with touch and gamepad support in mind.
- Mobile release is conditional on real-device performance and control testing.
- Use the current development laptop with an RTX 3070 as a baseline development machine, not as evidence of mid-range device performance.
- Prefer reversible quality choices over assumptions that all platforms can render the same scene.

## 2. Current baseline

The existing project has already passed the initial proof-of-concept stage. The following is the known baseline from the prototype and previously inspected source; verify it against the active branch before changing the architecture.

| Area | Current baseline | Next step |
| --- | --- | --- |
| Rendering | Flutter Scene with a rendered 3D training environment | Improve materials, asset quality and GPU profiling |
| Camera and input | First-person desktop interaction | Formalize input actions; improve movement and device support |
| Simulation | Fixed-step gameplay simulation at 120 Hz | Preserve deterministic ordering and prevent catch-up overload |
| Physics | Custom kinematic movement and AABB-based collision; terrain sampling | Unify collision queries, expand world geometry support |
| Hit detection | Custom ray-based intersections against training targets | Common hit-query API and data-driven weapon profiles |
| Lighting | Real-time sun lighting and dynamic shadows | Quality tiers, static/dynamic lighting strategy and validation |
| Sky | Procedural sky/weather shading with day/night cycle; periodic environment refresh | Optimize sky and reflection updates independently |
| HUD | Flutter widget overlay, custom-painted medals and independent visual animations | Establish visual identity and profile overlay cost |
| HUD state | Periodic state updates at approximately 15 Hz, plus event-driven updates | Separate immediate events from noncritical telemetry |
| Performance | Quality presets, adaptive render scale and visibility checks | Add reliable frame timing, GPU metrics where supported and device benchmarks |

The existing code includes areas such as rendering, physics, training gameplay and HUD. The proposed modules below describe desired boundaries, not an instruction to rewrite working code or an assertion that those directories already exist.

## 3. Technical architecture

### 3.1 Layer responsibilities

| Layer | Responsibility |
| --- | --- |
| Platform / app | Flutter lifecycle, navigation, settings, permissions, window and device handling |
| Input | Convert hardware events to game actions and sampled action state |
| Simulation | Fixed-step clock, commands, gameplay rules, movement and interaction |
| Physics | Colliders, spatial queries, raycasts, sweeps, triggers and contact events |
| Rendering adapter | Flutter Scene integration, transforms, lighting, materials and effects |
| Animation | Skeletons, pose evaluation, animation events and blending |
| Audio | Sound events, buses, spatial playback and voice allocation |
| Content | Assets, metadata, map manifests, weapon definitions and localization |
| Presentation | HUD, menus, feedback, accessibility and debug overlays |
| Diagnostics | Profiling, logs, frame telemetry and reproducible benchmark scenarios |

Keep Flutter widget state separate from hot simulation data. A frame of gameplay should not force a rebuild of the entire 3D scene or app. Rendering reads interpolated transforms and presentation events; it does not own the gameplay truth.

Suggested organizational direction (adapt the existing `client/lib` structure rather than moving files unnecessarily):

```text
client/
  lib/
    core/
      input/
      simulation/
      physics/
      rendering/
      animation/
      audio/
      assets/
      diagnostics/
    game/
      player/
      weapons/
      utilities/
      combat/
      rules/
      world/
    features/
      training/
      match/
      menus/
      settings/
    ui/
      theme/
      components/
      hud/
  assets/
    models/
    materials/
    textures/
    animations/
    environments/
    shaders/
    audio/
    ui/
    data/
  test/
  integration_test/
```

This is a target structure. Retain existing feature folders and introduce new boundaries through incremental refactors.

### 3.2 Timing model

- Keep a fixed simulation step (currently 1/120 second).
- Clamp exceptionally large frame deltas after pause/resume; bound catch-up steps per rendered frame and measure discarded simulation time.
- Sample input consistently, preserving short button presses between ticks.
- Update simulation transforms, then interpolate previous/current poses for rendering.
- Animate UI according to presentation time, independent from simulation timing.
- Make fast visual feedback immediate where practical instead of waiting for the periodic HUD snapshot.
- Stop gameplay ticks and continuous effects when paused or inactive where appropriate.
- Use event queues or explicit commands for gameplay transactions. Avoid event listeners accumulating across map changes.

```mermaid
flowchart TD
    A[Platform input] --> B[Action state and commands]
    B --> C[Fixed-step simulation]
    C --> D[Physics and game rules]
    D --> E[Gameplay state and events]
    E --> F[Interpolated scene rendering]
    E --> G[HUD and audio effects]
    F --> H[Flutter composition]
    G --> H
```

### 3.3 Ownership and resource lifetime

Define lifecycle contracts for initialization, ticking, reset, pause/resume and disposal. A map owns entities and scene resources; the application owns shared asset caches and settings. Unload map-specific textures, meshes, animations and audio references when leaving a map.

Store stable entity identifiers, resource handles and compact runtime data. Target reusable pools for high-frequency temporary objects, avoid avoidable allocations in inner loops, and introduce data-oriented storage only when profiling justifies it. A full entity-component-system rewrite is not a prerequisite.

### 3.4 Content-driven design

Create versioned manifests for maps, weapon definitions, surface types, effect profiles and UI tokens. Validate references and constraints at load time, provide readable errors and use fallback resources for optional assets. Prefer declarative content over adding a new Dart subclass for every weapon or material.

## 4. Player controller

### 4.1 Input

Define configurable actions independent of physical keys:

| Action | Desktop default proposal |
| --- | --- |
| Move | W / A / S / D |
| Look | Mouse |
| Sprint | Shift |
| Crouch | Ctrl |
| Jump | Space |
| Slide | Sprint + crouch |
| Primary / alternate action | Left / right mouse button |
| Reload | R |
| Interact | E |
| Buy menu | B |
| Inspect | F |
| Weapon selection | Number keys / mouse wheel |
| Scoreboard | Tab |
| Pause | Esc |

Provide key remapping, mouse sensitivity, invert-look settings, hold/toggle options for crouch and aiming, and separate hip-fire/aim sensitivity. Prevent input leakage from open menus into gameplay. Handle focus loss by releasing held actions.

Touch support should be a separate input adapter with configurable virtual controls, safe-area aware HUD and adjustable camera sensitivity. Gamepad support can use the same action abstraction.

### 4.2 Movement states

| State | Expected behavior |
| --- | --- |
| Idle / walk | Stable acceleration and responsive stopping |
| Sprint | Faster locomotion, different arm pose and camera feedback |
| Crouch | Reduced collision height, speed and camera height |
| Slide | Momentum-based transition, bounded duration, surface-dependent friction |
| Jump | Grounded takeoff and consistent gravity |
| Airborne | Controlled air movement and restricted state transitions |
| Land | Ground detection and damped visual impact |
| Restricted | Input gated when paused, in menus or during specific interactions |

Use explicit transition guards rather than independent booleans that can conflict. Maintain grounded state, velocity, desired direction, stance and movement modifiers. Check overhead clearance before standing up; reconcile stance collider and camera height independently for smoothness. Slides should not penetrate obstacles or create unintended acceleration. Add configurable jump buffering and ground tolerance only if testing shows better feel.

### 4.3 Camera and visual feel

- Separate simulation pose from camera presentation.
- Smooth stance transitions, landing response and optional head bob.
- Model weapon sway individually from camera rotation.
- Separate sensitivity, FOV and recoil presentation.
- Use a configurable FOV with safe default and an option to reduce camera shaking and bob.
- Keep aim/crosshair aligned with intended gameplay behavior.
- Test low and irregular frame rates for stability.

### 4.4 Movement acceptance criteria

- No falling through flat floors, stairs or slopes within intended map constraints.
- No standing through low ceilings or leaving the player stuck after a stance change.
- Consistent travel distance and jump behavior across rendering frame rates.
- No stuck movement inputs after focus loss, pause or menu transitions.
- Input settings persist and affect the correct action.

## 5. Weapon system

### 5.1 Content families

Build a small original catalogue before adding breadth. Names below are working design categories, not commitments to final weapon branding.

| Family | Proposed variants | Game design role |
| --- | --- | --- |
| Sidearms | Compact / heavy | Backup and economy choices |
| Rifles | Lightweight / precision / balanced | Core tactical combat |
| SMGs | Compact / high-rate | Close-range gameplay |
| Shotguns | Pump-style / semi-auto-style fictional variants | Distinct close-range play |
| Precision weapons | Semi-auto / scoped | Deliberate long-range gameplay |
| Support weapons | Heavy / sustained-fire fictional variants | Alternative handling and cost tradeoffs |
| Melee | Original utility blade | Close-range interaction and movement slot |

Begin with one rifle and one sidearm that have complete animations, audio, data, UI and reload behavior. Add additional weapons after proving the pipeline.

### 5.2 Weapon definitions

Each definition should contain identifiers, display name, localized text, icon, model references, animation profile, audio profile, visual effect profile, equip duration, magazine capacity, reserve capacity, gameplay cadence, damage profile, accuracy parameters, movement modifiers, purchase cost and category.

Illustrative data shape (values deliberately omitted until balancing):

```text
WeaponDefinition
  id, displayName, category
  worldModel, viewModel, icon
  animationProfile, audioProfile, effectProfile
  magazineCapacity, reserveCapacity
  fireMode, cadence, equipDuration
  damageProfile, accuracyProfile, recoilProfile
  movementModifier, aimProfile, economyCost
```

Separate immutable definitions from runtime state (current ammunition, cooldown, selected mode, reload progress and attachments if supported).

### 5.3 Weapon state machine

- Unequipped → Equipping → Ready.
- Ready may transition to firing, aiming, inspecting, reloading or switching.
- Explicitly define interruption rules and priorities.
- Apply gameplay state transitions once, not from multiple animation callbacks.
- Use animation markers to schedule presentation events and commit reload transactions at a defined simulation point.
- Cancel or finish operations consistently on death, respawn, pause and weapon switch.

### 5.4 Weapon presentation and feedback

- First-person aim pose and sight alignment.
- Recoil presentation and recovery.
- Dynamic spread/crosshair presentation when appropriate.
- Weapon sway, movement-specific poses and landing response.
- Muzzle effects, stylized tracers and impact decals.
- Ejected casing visuals as pooled cosmetic effects, not persistent physical objects.
- Surface-specific hit sounds and effects.
- Inspect, dry-fire, reload and equip feedback.
- Optional accessibility controls for flash intensity, camera motion and effect density.

Keep the visual model independent of collision/hit calculations. Gameplay hit results originate from the simulation's query interface; effects follow the resulting event.

### 5.5 Utilities

Create a common throwable/equipment abstraction, with inventory slot, equip state, use action, cooldown or count, lifetime, effect profile and cleanup rules.

Planned fictional game utility categories:

- **Smoke:** a temporary visual obstruction with a configurable gameplay volume; use quality-scaled particles or a shader representation.
- **Flash:** a temporary in-game visual/audio status effect with accessibility-friendly presentation.
- **Incendiary utility:** a bounded stylized area effect with duration and clear visual feedback.
- **Fragmentation utility:** a discrete game damage/effect event with configurable gameplay radius.
- Shared preview, equip animation, inventory accounting, deployment effects and round reset.
- Use simplified game simulation, stylized behavior and non-real-world balancing values.

Utility effects should use the common event and lifetime systems, respect pause/reset rules, and never leave orphaned particles or status effects.

### 5.6 Weapon implementation checklist

- [ ] Immutable definitions and validated asset references.
- [ ] Inventory, slots, pickup/drop and weapon switch rules.
- [ ] Consistent ammunition and reload states.
- [ ] Common hit query and combat event integration.
- [ ] Weapon-specific presentation profiles.
- [ ] Effects, audio, icons and UI synchronization.
- [ ] Purchase integration and test cases.
- [ ] Reusable utility lifecycle.

## 6. First-person arms and animation

The hands and weapon occupy a large portion of every visible gameplay frame. Prioritize them over expensive background effects.

### 6.1 Visual model

- Original tactical gloves with recognizable material and silhouette.
- Detailed sleeves, stitching, fabric roughness and restrained markings.
- Distinctive wristwatch with a consistent Protocol-106 industrial design, optionally showing useful in-game information.
- A coherent palette shared with weapon materials and UI.
- Avoid copying another game's specific arm model, watch, insignia or animation.

Create separate first-person and world representations where useful. A first-person model can use a dedicated pose, near-plane configuration and render strategy; test depth/clipping behavior under the renderer's actual capabilities. Do not assume a second camera or pass is already supported.

### 6.2 Rig and animation pipeline

Use a shared compatible arm skeleton with stable bone names and weapon attachment points. Model weapons around a standard coordinate convention; add grip, support-hand, sight and effect sockets. Validate scale and orientation in Blender before conversion.

| Animation | Reuse strategy |
| --- | --- |
| Idle / walk / sprint | Shared within compatible grip/weapon families |
| Crouch / slide / airborne | Shared locomotion poses with weapon-specific offsets |
| Equip / holster | Shared family clips with timing profiles |
| Hip-fire / aim | Base additive curves plus authored weapon poses |
| Reload | Family-based reuse only where geometry and mechanism fit; custom clips where needed |
| Inspect | Weapon-specific or family-specific clips |
| Interaction / utilities | Dedicated reusable action set |

Every weapon does **not** require a unique full animation library. Reuse a skeleton and compatible clips, author only necessary poses and reload/inspect variations, and use animation layers and offsets to reduce work.

### 6.3 Runtime evaluation

- Clip playback, blending and crossfades.
- Additive camera/weapon sway, recoil and landing motion.
- Animation markers for presentation events.
- Optional two-bone IK or equivalent support-hand constraints, if needed after authored pose testing.
- Attachment transforms updated from evaluated pose.
- Consistent timing when simulation and render frequencies differ.
- Stop evaluating inactive viewmodels.

### 6.4 Animation sourcing

If hand-authoring all animations is impractical, start with original or licensed rigged arm packs and compatible animation packs. Retarget in Blender, fix poses, adapt clips to the weapon geometry and verify the license allows game distribution. Hire an animator for signature clips if the project budget permits. Do not redistribute third-party source models unless the license explicitly permits it.

Validate the actual Flutter Scene importer and material/animation feature coverage with a small test asset before committing to a full content pack.

### 6.5 Acceptance criteria

- Arms do not visibly detach from grips during normal animation.
- Reload, equip, shoot and inspect transitions are interruptible only according to game rules.
- No weapon clipping through the camera at standard FOV and stance settings.
- First-person and world representations use consistent gameplay state.
- Animation events fire exactly once per intended action.

## 7. Combat and game rules

### 7.1 Combat domain

- Health and armor components with explicit damage events.
- Game-defined hit regions, damage profiles and status effects.
- Target lifecycle, defeat, reset and respawn.
- Training targets with configurable score, hit reaction and reset time.
- Damage feedback separated from damage calculation.
- Hit confirmation and score events.
- Round and match reset reliably clear temporary effects.

### 7.2 Modes and match lifecycle

Initial modes:

1. **Training Range:** unlimited practice or configurable inventory, target reset, weapon testing and live performance diagnostics.
2. **Timed Challenge:** original target course, score goals, time limit and result summary.
3. **Local Sandbox:** switch maps and quality presets; enable effects for profiling.

Later, define original team-based tactical modes and scoring. Introduce warm-up, active play, round end, intermission and match end states only as required by those modes.

### 7.3 Economy and buy system

Define an economy service that validates purchases and inventory capacity. Build the buy menu on the same content data as the inventory rather than maintaining separate hardcoded weapon lists.

- Open with B when the current mode permits purchasing.
- Display available funds and item price.
- Group weapons, armor and utilities.
- Show equipment slots and current loadout.
- Show purchase unavailable states and clear feedback.
- Apply inventory and balance updates atomically.
- Support configurable buy windows/rules for future rounds.
- Training mode can bypass budget constraints with an explicit mode configuration.
- Block gameplay input that conflicts with menu navigation.

### 7.4 Match feedback

Record score, time, accuracy, relevant challenge statistics, equipment usage and event history. Show a compact scoreboard during play, then a results screen with actionable replay/retry options. Avoid duplicate scoring when multiple presentation events refer to one gameplay event.

## 8. Physics and collision

Flutter Scene is the rendering foundation; the game must explicitly own gameplay collision and physics behavior. Extend the existing kinematic solution incrementally.

### 8.1 Collision representations

- AABB and simple primitives for broadphase and static blockers.
- Capsule or equivalent player collision shape with stance-dependent height.
- Simplified collision proxies authored independently of visual meshes.
- Triangle mesh or terrain queries only when required; evaluate acceleration structures for complex static geometry.
- Trigger volumes for interactions, water, spawn zones and game objectives.
- Collision layers and masks to distinguish player, static world, targets, equipment and cosmetic effects.

### 8.2 Query layer

Create reusable interfaces for ray, overlap and swept shape queries. Return hit point, distance, normal, entity/surface identifier and optional metadata. Maintain consistent coordinate spaces and units.

Start with current collision primitives, instrument query count and candidate count, then introduce a spatial grid, BVH or another appropriate acceleration structure when map complexity requires it.

### 8.3 Simulation responsibilities

- Ground detection and sliding along collision surfaces.
- Stair step and walkable slope checks.
- Solid overhead and boundary handling.
- Basic dynamic-object constraints where actually needed.
- Simplified gameplay projectile/utility movement and trigger events.
- Pooled cosmetic physics for effects with strict budgets.
- Separate visual interpolation from simulation position.

Do not add a complete general rigid-body engine before there is a demonstrated gameplay requirement. If evaluating a library, test platform support, performance, licensing and integration against the existing fixed-step loop first.

### 8.4 Tests

Include floor, wall, corner, slope, step, ceiling, overlapping spawn, high-velocity and variable-render-rate scenarios. Provide debug collision visualization for map authors and automated query unit tests.

## 9. Rendering, lighting and materials

### 9.1 Rendering strategy

Build on Flutter GPU and Flutter Scene rather than reimplementing capabilities that already work. The following is a target capability matrix; features not exposed by the renderer may require shader work, a renderer extension or an alternative technique. Prototype each advanced feature independently and document the measured cost before combining it with the full game.

| Feature | Strategy | Priority |
| --- | --- | --- |
| PBR metallic/roughness | Standard material pipeline | P0 |
| Baked AO and normal maps | Offline texture authoring | P0 |
| Directional lighting / shadows | Existing real-time sun pipeline | P0 |
| Static/local lights | Bounded visible light count | P1 |
| Emissives and decals | Material/effect extensions | P1 |
| Reflection probes | Reuse existing environment support when possible | P1 |
| Tonemapping / color grading | Renderer-supported post-process or dedicated pass | P1 |
| Water shading | Dedicated material and quality tiers | P1 |
| Contact shadows / AO | Evaluate existing options; profile per tier | P2 |
| Screen-space reflections / indirect light | Optional quality features; avoid relying on them for baseline visibility | P3 |
| Volumetric fog | Approximate first, advanced pass only if justified | P3 |

### 9.2 Material library

Create a reusable physical material catalogue:

- Concrete, brick, plaster, painted walls and tile.
- Asphalt, wet roads, sand, earth and stone.
- Bare steel, coated metal, oxidized metal and industrial panels.
- Wood, rubber, leather and technical fabrics.
- Glass, emissive displays, foliage and water.

For opaque PBR materials define base color, normal, roughness, metallic and ambient occlusion channels; use emissive/opacity only when needed. Maintain the correct color-space convention for each input (color versus data). Standardize normal map orientation and channel packing, e.g. ORM where supported. Test imported textures under multiple light conditions.

Create reusable shader/material templates and per-instance parameter overrides if supported. Reuse textures, tile large surfaces, batch compatible geometry, and reserve unique high-resolution sets for hero objects. Avoid using transparency for geometry that can use opaque or cutout surfaces.

Advanced candidates: height/parallax approximation for surfaces, detail normals for close views, triplanar mapping for rocky geometry, wetness variation and projected impact decals. Add only when justified by visual gain and performance.

### 9.3 Lighting system

| Light type | Use |
| --- | --- |
| Directional | Main sun or moon illumination |
| Point | Lamps and localized omnidirectional illumination |
| Spot | Focused architectural lights and cones |
| Area-like approximation | Broad soft-looking fixtures if native area lights are unavailable |
| Ambient/environment | Sky contribution and reflection context |
| Emissive surfaces | Visible light sources; may need separate lights for actual illumination |

Use these categories as a design model, not a claim that every light type is currently supported in Flutter Scene.

Build day, dusk, night and indoor lighting reference scenes. Art-direct color temperature, intensity, exposure and shadow softness. Favor one main sun shadow source, limit simultaneous shadow-casting local lights, and use static/baked information for objects that do not need fully dynamic lighting.

### 9.4 Shadows

The current prototype already includes dynamic shadows and quality settings. Retain that foundation.

- Tune shadow map resolution, cascade count, split distances and coverage by quality tier.
- Limit shadow caster distance and cull irrelevant casters.
- Balance depth bias and normal bias to reduce acne and detached shadows.
- Use appropriate shadow filtering, with more samples only on high tiers.
- Avoid rebuilding expensive shadow resources unnecessarily.
- Use baked AO or simplified contact details to ground props when full dynamic shadows are too costly.
- Measure shadow pass cost separately from main shading where possible.

### 9.5 Day/night and sky

Preserve the existing sky clock, procedural sky and sun direction model. Separate time-of-day changes into:

- Fast updates: sun direction, visible sky parameters, relevant light intensity and color.
- Slower or event-driven updates: environment/reflection capture and expensive precomputation.
- Independent quality controls: cloud ray-march steps, sky/environment resolution, update frequency and shadow range.

Add configurable weather states without changing all materials every frame. Validate that sky, direct lighting and indirect/environment appearance transition coherently. The existing periodic environment refresh is a useful starting point; tune it against visible artifacts and GPU cost.

### 9.6 Post-processing and image quality

Evaluate tonemapping, exposure, restrained bloom, color grading and anti-aliasing. Do not make combat readability depend on heavy effects. Optional motion blur, film grain, lens artifacts and chromatic effects should default to subtle/off if introduced, with accessibility controls.

Avoid treating effects available in a traditional engine as guaranteed features of Flutter Scene. Prefer portable and measurable approximations over attempting to reproduce an entire high-end renderer.

### 9.7 Rendering acceptance criteria

- Materials retain a coherent color/roughness response across day and night.
- Shadow artifacts are acceptable at intended camera distances.
- Quality settings genuinely change resource costs.
- Transparent effects do not dominate fill cost or obscure critical UI.
- Every advanced effect has a documented fallback and independent toggle where feasible.

## 10. Water system

Water is both a rendering and gameplay feature. Separate shading, surface geometry, physical interaction and effects. Full fluid simulation is outside the initial scope.

### 10.1 Surface rendering

1. Start with a plane or modest reusable grid, animated normal maps and color that varies with view angle.
2. Add Fresnel reflection approximation using available environment data.
3. Add depth-dependent tint and shoreline blending if a supported scene depth path is available; otherwise use authored masks or depth metadata.
4. Add configurable waves using simple periodic math or Gerstner-style displacement where vertex shader support permits.
5. Evaluate refraction, planar reflection or screen-space reflection as optional higher-tier features. Avoid assuming access to scene color/depth until verified.

| Preset | Proposed water features |
| --- | --- |
| Low | Static/simple surface, animated normals, environment tint |
| Balanced | Waves, Fresnel approximation, depth/shore mask and ripples |
| High | Better reflection approximation, foam, optional depth-based effects |

Define water body size, flow direction, roughness, tint, opacity, wave settings and surface height through data. Support calm pools and a stylized flowing river using separate profiles.

### 10.2 Gameplay physics

- Water volumes identify when an object or player enters, remains within or leaves a body.
- Sample water surface height consistently with the gameplay representation.
- Approximate drag and buoyancy for relevant floating objects; cap and stabilize corrections.
- Define wading and swimming states only if the map needs them.
- Use simplified volume checks rather than rigid simulation of every water particle.
- Support water-specific footsteps, splash/exit effects and optional underwater visuals.
- Keep wave appearance and gameplay sampling coherent within the intended approximation.

### 10.3 Surface interaction and effects

Pool ripple emitters and splash particles, limit simultaneous effects, and trigger only on meaningful events. Use a shader mask or bounded decals for nearby ripples. Add waterfall mist, shoreline foam and rain splashes as separate effects with distance-based quality controls.

### 10.4 Acceptance criteria

- Water remains visually coherent under day/night lighting.
- No arbitrary frame-rate dependency in drag or buoyancy behavior.
- Entry/exit events do not repeatedly fire for an object held near the surface boundary.
- Water shaders degrade gracefully on lower presets.
- A dedicated test map demonstrates still water, shoreline and moving water before expanding to complex environments.

## 11. Maps and asset pipeline

### 11.1 Original map concepts

The names and layouts are proposals. Design original spaces, avoid exporting proprietary maps from existing games, and use genre references only for principles like readable traversal, clear landmarks and visual hierarchy.

| Map | Purpose | Visual direction |
| --- | --- | --- |
| Training Facility | Core gameplay and weapon benchmark | Industrial training range |
| Industrial District | Modular level authoring and indoor/outdoor lighting | Warehouses, loading areas, pipes, machinery |
| Neo Tokyo | Night lighting and material tests | Original near-future urban streets |
| Desert Outpost | Open vistas and LOD stress test | Sand, rock, concrete and utility structures |
| Hydro Facility | Water, terrain and vegetation benchmark | Reservoir, service buildings and channels |

Do not build all maps at once. Finish one vertical slice with a greybox, test traversal, art pass, lighting pass, optimized collision and profiling, then reuse the modular kit for subsequent environments.

### 11.2 Level authoring workflow

1. Define the map brief: game purpose, scale, visual landmarks and performance envelope.
2. Build a greybox in Blender or another suitable DCC tool.
3. Test walking, sprinting, crouching, jumping and camera feel using placeholder geometry.
4. Replace greybox with a modular asset kit.
5. Create simplified collision objects and semantic markers.
6. UV unwrap, assign shared PBR materials and bake supporting maps where appropriate.
7. Export visual assets and animation clips using glTF/GLB or the established importer-compatible conversion.
8. Export map metadata (spawn points, markers, lights, volumes, interaction zones).
9. Import, validate and iterate in the game runtime.
10. Profile and optimize before declaring the map complete.

### 11.3 Blender versus Unreal Editor

**Recommended:** Blender as the primary content authoring tool because it offers control over geometry, UVs, textures, armatures, animation and open asset exchange formats.

Unreal Editor can be useful for visual prototyping or arranging content the project has permission to export. Exporting compatible geometry and textures does not automatically transfer Unreal-specific lighting, materials, blueprint logic, Nanite, Lumen, particles, physics or level behavior. Recreate required behaviors and shaders in the Flutter pipeline. Check the license of every included asset and its permitted runtime distribution before using it outside the original tool.

Do not import or redistribute recognizable proprietary game maps, including extracted files from existing shooters. Publicly available does not mean licensed for reuse.

### 11.4 Asset conventions

- Adopt a consistent unit convention (e.g. one world unit per meter) and verify coordinate conversion against the importer.
- Apply transforms before export, use intentional pivots and validate orientation of first-person models.
- Maintain unique stable asset IDs, human-readable names and versioned metadata.
- Separate visual, collision and semantic marker objects.
- Store source files separately from optimized runtime assets.
- Define mipmaps, texture dimensions, channel packing and mesh LOD rules.
- Deduplicate shared textures and materials.
- Validate bounding volumes, missing textures, animation references and unsupported formats in an import/preflight tool.
- Maintain an asset license register containing source, creator, license, required attribution and redistribution constraints.

Illustrative map manifest:

```text
MapDefinition
  id, displayName, description, thumbnail
  visualScene, collisionResource, bounds
  spawnMarkers, targetMarkers, interactionZones
  waterVolumes, audioZones, environmentalSettings
  lightingProfile, qualityOverrides
```

### 11.5 Vegetation and natural assets

- Modular trees, shrubs, grass, rocks and ground-cover kits.
- Instancing for repeated geometry where the renderer supports it.
- Simplified collision only for necessary obstacles.
- Billboards or lower-detail meshes at distance when validated.
- Wind through vertex displacement or simple animated parameters.
- Distance-based culling and reduced-coverage shadows.
- Test foliage alpha overdraw, especially on mobile.

### 11.6 Map acceptance criteria

- Collision and visible geometry match the intended walkable area.
- No missing materials, broken normals, invalid references or unexpected scale.
- Each spawn is valid and resettable.
- Stable streaming/loading behavior and no resource growth across repeated map transitions.
- Performance measured in a representative worst-case viewpoint and traversal path.
- Asset licenses recorded and required attribution present.

## 12. Environment and effects

Create a common effect manager with bounded lifetimes, priority, pooling, distance/visibility policies and quality levels.

| System | Baseline | Later refinement |
| --- | --- | --- |
| Weather | Clear, overcast and rain presets | Smooth transitions and local volumes |
| Rain | Camera-local bounded particles | Wetness variation, puddles and splash events |
| Fog | Distance/height approximation | Optional volumetric treatment |
| Wind | Shared direction/intensity parameters | Foliage and particle response |
| Smoke | Bounded visual volume/particles | Higher-quality depth handling if viable |
| Fire | Stylized particles/animated material and light proxy | Distortion or richer shading if supported |
| Impacts | Pooled particles and decals | Surface-specific profiles |
| Explosions | Stylized short-lived flash, particles and audio | Optional distortion/camera feedback |
| Ambient effects | Dust, mist, environmental particles | Budgeted local zones |

Separate visual particles from gameplay damage and state. Render effects at suitable distances and suppress costly duplicates. Cap decals per area and total active effects. Provide settings for intense flashes, camera shake and effect density.

## 13. Art direction and brand identity

### 13.1 Proposed creative direction

**Near-future tactical industrial sci-fi.** Grounded materials, restrained technological detail and clean utilitarian information design. Avoid excessive neon, ornamental clutter or an interface that feels like a stock demo. The setting should be recognizable without referencing an existing game's visual identity.

A working creative interpretation of Protocol-106 is precision, controlled technology and industrial field equipment. This is a proposed direction for review, not established lore.

### 13.2 Visual language

| Token | Hex | Usage |
| --- | --- | --- |
| Carbon | #101418 | Primary dark surfaces |
| Gunmetal | #272F35 | Secondary panels and physical finishes |
| Bone | #E1DFD5 | Primary readable text and markings |
| Amber | #E89542 | Primary action and selected state |
| Cyan | #65BCC7 | Data/information accent |

Add accessible semantic colors for success, warning and danger; verify text contrast and use icon/shape/text redundancy. Treat the listed palette as an initial candidate rather than locking every map to the same color scheme.

- Typography: choose a licensed, readable interface font and an optional distinct display face for titles; define numerical alignment and sizes.
- Graphics: original angular geometry, restrained line work and functional depth.
- Iconography: consistent stroke, weight, corner treatment and grid.
- Motion: fast responsive transitions; avoid continuous animation without informational value.
- Surfaces: matte coated metal, industrial fabric, worn functional parts and selective emissive detail.
- Markings: original wordmark, symbols, equipment labels and map signage; do not borrow another game's branding.

### 13.3 Brand deliverables

- [ ] Original wordmark and symbol; monochrome and compact treatment.
- [ ] Palette, typography and semantic tokens.
- [ ] HUD component kit and icon set.
- [ ] Medal system with original silhouettes and animation rules.
- [ ] Menu and loading-screen visual templates.
- [ ] Weapon/arms style sheet and material examples.
- [ ] Map lighting reference sheet and environmental signage.
- [ ] Audio identity and event feedback guidelines.
- [ ] Screenshot and video thumbnail template.

Design the art style before scaling the asset catalog. Start with a compact style guide, test it on the main menu, in-game HUD, one weapon and one representative scene.

## 14. HUD, medals and menus

Flutter is a strength here: use its widget system for a distinct, responsive interface. Keep it separate from the rendering scene and avoid heavy per-frame widget rebuilds.

### 14.1 Gameplay HUD

| Component | Information |
| --- | --- |
| Crosshair | Aim reference and optional movement/accuracy feedback |
| Health / armor | Current status and damage feedback |
| Ammunition | Current magazine, reserve, reload/empty indication |
| Equipment | Selected weapon and utility count |
| Match header | Score, timer, current objective where applicable |
| Kill feed | Compact recent combat events |
| Medals | Brief achievement confirmation |
| Interaction prompt | Contextual action and configurable input label |
| Minimap | Optional map orientation and allowed gameplay information |
| Debug overlay | Developer-only timing, draw/resource counters where available |

Avoid organizing the HUD around decorative labels. Each item should support a gameplay decision. Position controls within consistent safe areas; use adaptive layout and scaling. Allow HUD scale and crosshair customization without breaking gameplay readability.

### 14.2 Medal design

Create original medals using a consistent geometric system. Each medal has a stable ID, trigger predicate, display text, custom symbol, color treatment, priority, duration, sound cue and animation profile.

Initial candidates: First Blood, Double Kill, Triple Kill, Multi Kill, Headshot, Precision, Killing Spree, Ace, Last Stand and Clutch. Round-dependent medals are enabled only when the underlying match rules exist.

- Define the event rules and timing window explicitly in the game domain.
- Deduplicate and prioritize overlapping medals; cap the visible queue.
- Use entry, hold and exit animation phases.
- Avoid confusing decorative movement or excessive motion.
- Pause/dispose animation controllers when they are not needed.
- Paint vector-like original icons or use licensed optimized raster assets.
- Keep screen reader / accessibility behavior appropriate to rapidly changing gameplay events.

The current Flutter overlay and custom-painted medal work can be evolved instead of discarded wholesale. In particular, profile repainting and keep idle pulse animations from consuming resources when hidden.

### 14.3 Menu and navigation architecture

| Screen | Responsibilities |
| --- | --- |
| Main menu | Play, loadout, settings, exit; original visual identity |
| Mode selection | Choose training/challenge/sandbox |
| Map selection | Original thumbnails, availability and map information |
| Loadout | Preview and select owned/available equipment |
| Buy menu | Category navigation, stats, prices, inventory and purchase action |
| Pause menu | Resume, restart, settings, return to menu |
| Settings | Graphics, controls, audio, accessibility and HUD |
| Scoreboard | Relevant match/challenge statistics |
| Results | Performance summary, retry, return and progression when defined |
| Loading | Real loading progress where measurable, actionable errors |

Wire all visible actions. Define modal focus, keyboard navigation and pointer lock release/restore. Avoid a heavy live 3D menu backdrop on low-performance presets; use a rendered preview or static original image instead.

### 14.4 Flutter overlay performance

- Preserve the existing separation of SceneView and HUD state.
- Keep periodic telemetry coalesced and use event-driven updates for immediate combat feedback.
- Prefer localized selectors, stable widget subtrees and targeted repaint boundaries where they measurably help.
- Use CustomPainter for dense procedural graphics when appropriate, with correct repaint conditions.
- Avoid costly full-screen blur, excessive opacity layering and unnecessary clipping.
- Stop inactive animations and expensive timers.
- Test the same scene with HUD disabled, normal HUD, and stress-tested medal effects to isolate UI raster/compositing overhead.

### 14.5 Accessibility and responsive UI

- Provide scalable, readable text; clear keyboard focus in menus.
- Do not communicate important state by color alone.
- Adjustable crosshair, HUD scale, camera motion, flash intensity and audio volume.
- Localizable strings with layouts tested for longer translations.
- Test 16:9, ultrawide, windowed and mobile aspect ratios as platforms become supported.

### 14.6 UI acceptance criteria

- All screens are visibly from the same original design system.
- Important gameplay information remains readable in bright and dark environments.
- Opening a menu does not produce uncontrolled player actions.
- UI shows confirmed purchases and other game-domain results accurately.
- Idle HUD does not trigger continuous unnecessary animation, rebuild or repaint.
- Menus and HUD work at intended resolutions without clipping.

## 15. Audio

Treat sound as part of game feel and brand identity, not a final decorative addition.

### 15.1 Audio events and buses

Route gameplay events through an audio interface with master, music, UI, effects, voice and ambient buses. Provide volume controls, pause rules, voice limits, fades and pooled playback where supported.

| Audio class | Examples |
| --- | --- |
| Weapons | Original fire, equip, reload, empty and inspect cues |
| Movement | Footsteps by surface, landing, slide, water entry |
| Combat | Hit confirmation, damage feedback, medals |
| Environment | Wind, industrial machinery, water, rain, ambient zones |
| Interface | Hover/selection, confirmation and error cues |
| Announcer | Original optional voice style for medals and match events |
| Music | Original menu/ambient themes, controllable independently |

### 15.2 Spatial audio

Design an emitter/listener abstraction independent of playback backend. Evaluate positional attenuation and panning, then simple occlusion or room-zone filtering only after a compatible backend is validated. Reserve voices for high-priority near-player events, prevent uncontrolled overlapping sounds and stop emitters when their owner is disposed.

Do not assume an existing package supports all desired spatial features on every platform. Validate desktop/mobile support, latency and memory before choosing a backend. Use original or properly licensed audio.

### 15.3 Acceptance criteria

- Important events are audible without overwhelming the mix.
- No sound leaks between maps or after pause/reset.
- Volume changes apply to the correct bus.
- Repeated effects respect concurrency limits.
- Gameplay and sound timing remain coherent across frame rates.

## 16. Performance and platform support

### 16.1 Performance budgets

Use frame time, not only average FPS. The following are target budgets, not measured claims.

| Refresh target | Frame interval |
| --- | ---: |
| 30 FPS | 33.33 ms |
| 60 FPS | 16.67 ms |
| 90 FPS | 11.11 ms |
| 120 FPS | 8.33 ms |

The simulation's current 120 Hz step is 8.33 ms of simulated time, not a requirement that the entire simulation consume that much CPU time. Reserve sufficient headroom for rendering, UI, input and other work. CPU and GPU work may overlap; inspect their critical paths rather than summing all reported durations blindly.

For a 60 FPS target, budget a margin under 16.67 ms on the critical path. Set real CPU, GPU, memory, draw-call and triangle budgets only after recording the baseline on a known device and map.

### 16.2 Instrumentation

Capture:

- Frame time median, p95 and p99, plus visible stutters.
- Simulation tick duration, catch-up count and query count.
- Flutter UI/raster frame timings.
- GPU timing and pass durations if profiling facilities make them available; otherwise mark them unavailable, not guessed.
- Draw calls, triangles, visible meshes, texture and buffer counts where exposed.
- Active lights/shadow casters, particles, decals, audio voices and animations.
- Asset load time and shader compilation stutter.
- Process memory and GPU memory estimates where reliably available.
- Temperature, battery/power and sustained performance on mobile.

Record device, OS, renderer backend, build mode, display/render resolution, quality preset, scene, run duration and enabled features with every benchmark.

### 16.3 Proposed quality presets

| Feature | Low | Balanced | High |
| --- | --- | --- | --- |
| Render scale | Adaptive, lower floor if acceptable | Adaptive | Higher/native target |
| Shadows | Reduced resolution, range and cascades | Moderate | Higher resolution and range |
| Sky | Fewer cloud steps, cheaper environment refresh | Moderate | Richer clouds/environment |
| Textures | Lower mip/resolution policy | Balanced | Higher detail |
| Vegetation | Reduced distance/density | Moderate | Higher density and distance |
| Water | Animated normals/simple tint | Basic wave and shoreline effects | Optional enhanced reflections/foam |
| Particles | Reduced density and lifetime | Normal | Higher bounded density |
| Post-processing | Essential only | Selected effects | Additional proven effects |
| SSR/GI | Off | Optional if measured viable | Optional, measured |

Start from the existing scene quality profiles. Do not blindly replace working thresholds. Add hysteresis, smoothing and cooldown to adaptive quality changes so it does not oscillate; expose the automatic/manual choice.

Adapt against the actual bottleneck: render scale may help pixel-bound work but not CPU-bound simulation or draw submission. The HUD should generally remain at the output display resolution.

### 16.4 Optimization techniques

- **Visibility:** camera frustum and distance culling, spatial partitioning for complex scenes and shadow-specific visibility.
- **Geometry:** modular meshes, appropriate LODs, instancing for repeated props, batch compatible static content where beneficial.
- **Materials:** limit variant explosion, use shared textures and reduce transparent overdraw.
- **Textures:** appropriate mipmaps, compression supported by actual devices and bounded texture resolution.
- **Lighting:** cap shadow casters and local lights, reduce expensive refreshes, choose static or dynamic strategies according to need.
- **Simulation:** bounded fixed-step catch-up, efficient spatial query candidates and reuse of transient allocations where measured.
- **Animation:** skip invisible/inactive models, reuse clips and cap active skeleton complexity.
- **Assets:** preload critical resources, avoid first-use hitching, unload unused map resources.
- **Flutter UI:** profile builds, layouts, paint/composition and animation independently.
- **Streaming:** defer complex world streaming until map size/memory actually requires it; begin with map-level load/unload and shared resources.

Do not introduce multiple speculative optimization frameworks at once. Make one change, measure the before/after result, and retain it only if the benefit outweighs complexity.

### 16.5 Benchmark matrix

| Scenario | Isolates |
| --- | --- |
| Empty/minimal scene | App, renderer and simulation baseline |
| Training map, stationary | Base scene rendering |
| Fixed camera path | Real-world visibility and traversal load |
| Shadow toggle/preset matrix | Shadow pass contribution |
| Sky/day-night update toggle | Sky and environment refresh cost |
| HUD off/on/effect stress | Flutter overlay composition |
| Dense vegetation/props | Draw submission, instancing and alpha overdraw |
| Water off/on | Surface and transparency cost |
| Utility/effect stress | Particle fill, decals and audio allocation |
| Repeated map transitions | Loading time and resource leaks |
| Sustained 10–20 minute run | Thermal or memory degradation |

Run on the development laptop first, then representative integrated graphics and mid-range mobile hardware when available. Record real data before publishing performance claims.

## 17. Quality assurance

### 17.1 Tests

| Layer | Representative tests |
| --- | --- |
| Unit | Clock, movement transitions, ammo, weapon cooldown, economy transactions, score events, geometry queries |
| Integration | Input → simulation → render events; equip/reload; map load/reset; HUD and menu state |
| Golden/UI | Core HUD states, buy menu, medals, map selection and settings at multiple sizes |
| Asset validation | Missing files, invalid references, transform/scale errors and license metadata |
| Performance | Repeatable camera paths, feature toggles, memory growth and stutter analysis |
| Manual | First-person feel, animation alignment, lighting coherence, audio, gameplay readability |

Use release/profile-appropriate builds for performance tests, not debug-only FPS measurements. Add platform capability checks rather than crashing when an optional rendering feature is unavailable.

### 17.2 Definition of done for any subsystem

- Gameplay and presentation behavior specified.
- Implementation integrated into existing architecture.
- Configurable values are documented and validated.
- Applicable tests pass.
- Loading, pause/reset and disposal behavior verified.
- Quality settings and accessibility impact considered.
- Performance measured if the feature is in a hot path.
- Asset provenance recorded.
- A demonstrable scenario exists.
- No critical regression in the training range.

### 17.3 Engineering workflow

Review the active repository build/run instructions before changing setup. This roadmap intentionally does not invent dependency versions, unsupported API calls, installation flags or generated file paths. Maintain reproducible build instructions in the repository as platform support evolves.

Use focused PRs organized around one capability, with screenshots/video for visible changes, baseline/after measurements for optimization PRs, and test results for gameplay changes. Include migrations for any content schema changes.

## 18. Implementation roadmap

Priorities describe sequence and dependencies, not dates or estimates. Work iteratively in vertical slices; performance and cleanup are requirements in every phase, not one final optimization pass.

### Phase 0  Audit, profiling and visual direction (P0)

**Goal:** establish a reliable starting point.

- [ ] Confirm current repository structure, capabilities and active settings.
- [ ] Record baseline on the development machine; identify dominant frame time cost.
- [ ] Add or refine diagnostic overlay and repeatable benchmark scene.
- [ ] Establish initial art direction, branding tokens, arm/weapon style and HUD wireframes.
- [ ] Standardize units, asset identifiers, content manifests and source licenses.
- [ ] Document current known rendering/importer limitations.
- [ ] Select the first map and vertical-slice weapon set.

**Exit:** representative scene has a recorded baseline; art direction and content pipeline are agreed; work is scoped.

### Phase 1  Core player and weapons (P0)

**Goal:** make the game feel good with placeholder art if necessary.

- [ ] Input actions and settings.
- [ ] Walk, sprint, crouch, slide, jump and landing.
- [ ] Collision stability, stance clearance and camera transitions.
- [ ] Data-driven weapon definitions, inventory and equipment switching.
- [ ] Reload, fire modes, aim and presentation feedback.
- [ ] Combat events, health/armor, target scoring and respawn.
- [ ] Training range reset, automated regression tests.

**Exit:** one rifle and one sidearm work through a full practice session with stable movement and consistent state.

### Phase 2  First-person presentation and combat feedback (P0)

**Goal:** replace the demo feel with polished core presentation.

- [ ] Original or licensed arm rig, gloves, sleeves and wristwatch.
- [ ] Weapon attachment sockets and standardized viewmodel coordinate conventions.
- [ ] Idle, equip, reload, shoot, aim, inspect and movement clips.
- [ ] Blending, animation markers and grip alignment.
- [ ] Muzzle effects, impacts and optional cosmetic casings.
- [ ] Weapon/surface audio profiles and basic audio buses.
- [ ] Camera/recoil/sway presentation and accessibility settings.

**Exit:** the original arm/weapon combination and combat feedback are showcase-ready from first-person view.

### Phase 3  Original interface and gameplay loop (P1)

**Goal:** create a complete experience around the core.

- [ ] Original theme, typography, icons, wordmark and menu art.
- [ ] Responsive HUD with health, ammo, equipment and crosshair.
- [ ] Medals, kill feed, audio feedback and event queue.
- [ ] Main menu, mode/map selection, settings, pause and results.
- [ ] Economy rules and working B-key buy menu.
- [ ] Timed challenge and scoreboard.
- [ ] Overlay performance benchmark and accessibility pass.

**Exit:** launch → select mode → play → use equipment/menu → finish → view result → retry works without placeholder/no-op controls.

### Phase 4  Materials, lighting and first production-style map (P1)

**Goal:** show one coherent world rather than many unfinished environments.

- [ ] Material library, shared textures and original modular props.
- [ ] Greybox, collision proxies and map metadata.
- [ ] Production lighting and day/night reference views.
- [ ] Shadow quality/caster policy, decals and emissive details.
- [ ] Mesh LOD and instancing/culling where supported and measured.
- [ ] Map loading/reset, license register and content validation.
- [ ] Profiling under bright, dark and worst-case views.

**Exit:** one original polished map runs within agreed measured budgets, and the import process is repeatable.

### Phase 5  Utilities, water and environmental breadth (P1/P2)

**Goal:** add richer interactions without sacrificing frame stability.

- [ ] Common throwable/equipment state and inventory rules.
- [ ] Smoke, flash, incendiary and fragmentation gameplay-effect profiles.
- [ ] Water surface, world volume, drag/buoyancy approximation and splash interaction.
- [ ] Weather, fog, wind and vegetation profiles.
- [ ] Pooled effects, bounded decal lists and quality fallbacks.
- [ ] Environmental/spatial sound where backend capabilities permit.
- [ ] Hydro Facility or equivalent focused water/environment test scene.

**Exit:** utilities and environmental effects function in gameplay, reset correctly, and have measurable low/high presets.

### Phase 6  Content expansion (P2)

**Goal:** expand breadth only after the pipeline is mature.

- [ ] Additional original weapon variants, complete balancing and presentation.
- [ ] More maps assembled using validated modular kits.
- [ ] Additional training challenges and optional match rule variations.
- [ ] Expand original medals and audio identity.
- [ ] Consistent asset previews, thumbnails, localizable names and settings.
- [ ] Regression tests for every new weapon/map.

**Exit:** each new weapon/map uses existing systems instead of requiring bespoke code for common features.

### Phase 7  Optimization, platform validation and release readiness (P2)

**Goal:** prove stability on intended hardware.

- [ ] Compare baseline and final benchmark scenarios; resolve critical p95/p99 stutters.
- [ ] Validate CPU, GPU and Flutter overlay costs separately where supported.
- [ ] Resource load/unload and sustained run tests.
- [ ] Integrated GPU and representative mobile measurements if available.
- [ ] Quality preset calibration and unsupported-feature fallbacks.
- [ ] Touch/gamepad adapter and responsive layout validation when targeting those platforms.
- [ ] Complete build instructions, known limitations, asset credits and release checklist.
- [ ] Decide source/content distribution only after licensing and project readiness review.

**Exit:** a reproducible playable build, documented measurements, clear supported-platform limitations and no known critical regression.

### Phase 8  Future online groundwork (P3, separate scope)

Once local gameplay is stable, evaluate command replication, snapshot interpolation, prediction/reconciliation, authoritative game rules, network transport, session lifecycle and security. Do not claim multiplayer is supported until it is tested. Plan online modes and backend selection separately with explicit requirements; reuse the local command and simulation boundaries where practical.

### Dependency summary

```mermaid
flowchart TD
    A[Baseline and art direction] --> B[Player and weapon foundations]
    B --> C[Arms animation and feedback]
    B --> D[HUD menus and economy]
    A --> E[Materials and asset pipeline]
    E --> F[First polished map]
    B --> G[Utilities and physics interactions]
    E --> H[Water and environment]
    F --> H
    C --> I[Content expansion]
    D --> I
    G --> I
    H --> I
    I --> J[Release and platform validation]
    J --> K[Future online groundwork]
```

## 19. Milestone completion checklist

### First playable vertical slice

- [ ] Stable desktop input and full core movement.
- [ ] Two polished weapons with shared arm rig and consistent controls.
- [ ] Responsive combat, target feedback and training reset.
- [ ] Original HUD and functional menus.
- [ ] One original, coherent training map.
- [ ] Measured performance and known limitations.

### Visual showcase milestone

- [ ] Distinct Protocol-106 visual identity across gameplay and menus.
- [ ] Original arms, wristwatch, weapon models and material details.
- [ ] Day/night lighting and acceptable dynamic shadows.
- [ ] High-quality combat effects, medals and original audio.
- [ ] Water/environment demonstration with scalable settings.
- [ ] Stable frame pacing during recorded gameplay.

### Release candidate milestone

- [ ] Complete local mode and repeatable results loop.
- [ ] Additional weapons and maps pass quality gates.
- [ ] Settings, accessibility and key remapping verified.
- [ ] No known critical resource leaks or collision regressions.
- [ ] Performance evidence on supported target hardware.
- [ ] Clear installation instructions, asset credits and distribution permissions.
- [ ] Honest list of supported features and limitations.

---

## Development principles

**Gameplay before feature count. Identity before asset volume. Measurement before optimization claims.**

Protocol-106 should remain an original project with a coherent artistic identity, dependable gameplay systems and a practical, reusable Flutter-based technical foundation. Prefer small, finished vertical slices over building every advanced rendering feature at once.
