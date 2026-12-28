# Third-party game assets

## Terrain/ocean reference pass

[Snow 02](https://polyhaven.com/a/snow_02), Poly Haven, CC0-1.0: 1K original albedo,
OpenGL normal and ARM. Used in the actual layered mountain material, with runtime
snow retention based on height, slope and exposure. Exact source maps and hashes
are in `assets/resources/materials/facility_sources.json`.

MIT environment skill references from [MengTo/Skills](https://github.com/MengTo/Skills)
and [Scenario Labs](https://github.com/scenario-labs/skills) were installed and read.
Source records and adaptation details are in `docs/phase-4/TERRAIN_OCEAN.md` and
`ENVIRONMENT_SKILLS.json`; MIT notices are in `third_party/notices/`.
The game retains Flutter Scene and independent Dart/.fmat implementations.

## Coastal environment follow-up

- [Kloofendal 48d Partly Cloudy (Pure Sky)](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky),
  Greg Zaal / Jarod Guest, CC0. Official tonemapped panorama resized to 2048×1024;
  blended into the live weather sky rather than replacing the sky clock.
- [Beach Ocean Waves](https://opengameart.org/content/beach-ocean-waves), jasinski,
  submitted by qubodup, CC0. The first FLAC recording is converted to mono Vorbis
  with a crossfaded loop seam.
- [wind1](https://opengameart.org/content/wind1), Luke.RUSTLTD, CC0. Original
  synthesized wind sound effect converted to mono Vorbis. It is not a field
  recording or music.

Exact source URLs, source/output hashes and edits are recorded in
`assets/resources/environment/sources.json`. Reproduce with
`tool/import_coastal_environment.py` (curl + ffmpeg). Ocean geometry/ripple
shading, coastal landscape and wall fixtures are original procedural content.

## RANGE 106 warehouse PBR library — 2026-12-28

Photographed maps downloaded directly from [Poly Haven](https://polyhaven.com/license),
licensed CC0-1.0. Original JPEGs are retained; the build hook cooks GPU textures.

| Set | Resolution | Use |
| --- | --- | --- |
| [Concrete Wall 009](https://polyhaven.com/a/concrete_wall_009) | 2K | Facade, fins, foundations |
| [Metal Plate](https://polyhaven.com/a/metal_plate) | 1K | Balconies and stairs |
| [Rock Face](https://polyhaven.com/a/rock_face) | 1K | Coastal cliffs |
| [Asphalt 02](https://polyhaven.com/a/asphalt_02) | 1K | Arrival apron |
| [Corrugated Iron](https://polyhaven.com/a/corrugated_iron) | 1K | Roof and extraction housings |
| [Painted Metal Shutter](https://polyhaven.com/a/painted_metal_shutter) | 1K | Rear service shutter |
| [Rusty Metal 02](https://polyhaven.com/a/rusty_metal_02) | 1K | Service enclosures |
| [Wooden Planks](https://polyhaven.com/a/wooden_planks) | 1K | Supply crates |
| [Factory Brick](https://polyhaven.com/a/factory_brick) | 1K | Rear wall lining |
| [Rubber Tiles](https://polyhaven.com/a/rubber_tiles) | 1K | Equipment standing mats |

Each set includes albedo, OpenGL normal and packed AO/roughness/metallic maps.
Exact source URLs, SHA-256 checksums and sizes are recorded in
`assets/resources/materials/facility_sources.json`; per-set `source-files.json`
retains the source API response. Reproduce with `tool/import_facility_materials.py`.
The seven sets from Asphalt through Rubber extend the earlier three-set batch.
Warehouse architecture and modular props are original procedural geometry.

## Current menu artwork and fonts

The new menu images in `assets/ui/` are original illustrations generated with
the built-in image generation tool. They contain no extracted game screenshots,
logos or characters. Prompts, hashes and intended usage are in `assets/ui/sources.json`.

Rajdhani (Indian Type Foundry), Barlow (Jeremy Tribby / Barlow Project Authors)
and Cairo (Cairo Project Authors) are bundled locally from the official
[Google Fonts repository](https://github.com/google/fonts). Their SIL Open Font
License notices, exact source URLs and checksums are included under `assets/fonts/`.
The current images and fonts are independent of older 3D/audio asset inventories below.

This game ships authored, openly licensed models, photographed textures and recorded audio as ordinary files in `assets/resources/`. No Counter-Strike installation, Valve assets or synthesized weapon shots are required. Downloaded source archives are retained under `third_party/sources/`; the prepared runtime files are under `assets/resources/`.

## Models

| Runtime models | Artist / source | License | Preparation |
| --- | --- | --- | --- |
| ak47, m4, m1911, dragunov, g3a3, l85, mosin9130 | Tabasco / Vincent Sevedge, [Various Small Arms](https://opengameart.org/node/3609), `smallarms.zip` | CC0 (author's 2023-12-15 public-domain dedication on the source page; originally CC BY 3.0) | Converted from the original Blender meshes, oriented, centered and scaled; original material colors retained with matte metal/wood settings. |
| p90, shotgun, sniperrifle | Quaternius, [Low Poly Animated Guns](https://opengameart.org/content/low-poly-animated-guns), `FPS Pack_0.zip` | CC0-1.0 | Converted the artist's OBJ meshes and materials to GLB, normalized orientation/scale. |
| soldier | nisu, [Rigged Lowpoly WW2 Soldier](https://opengameart.org/content/rigged-lowpoly-ww2-soldier), `lowpolysoldier.zip` | CC0-1.0 | Imported the original FBX rig and supplied PNG, scaled to the game. The source is rigged, without animation clips; game code poses the existing skeleton for holding equipment and walking. Team tint and ground indicators distinguish teams. |
| knife | gamekorp, [Kabar Combat knife](https://opengameart.org/content/kabar-combat-knife), `knife gamekorp.zip` | CC0-1.0 | Converted legacy FBX 6100 mesh and UVs, embedded the original skin.jpg. The archive license is preserved alongside these credits. |
| frag_west, flashbang_west, smoke_west | Pichuliru, [CC0 Flat Grenades](https://opengameart.org/content/cc0-flat-grenades), `flat_grenades.zip` | CC0-1.0 | Converted the authored GLB variants to normalized held-prop scale. |

The 29-entry weapon catalog shares these models by family. AK/Galil use AK; M4/FAMAS use M4; SG/AUG use L85; pistols use M1911; SMGs use P90; shotguns share Shotgun; Scout uses Mosin; AWP uses SniperRifle; G3SG1/M249 use G3A3; SG550 uses Dragunov. C4 has no playable planting mechanic and uses a utility-prop visual if equipped. These are visual stand-ins, not claims of exact replicas for every catalog entry.

## Recorded audio

| Runtime audio | Artist / source | License | Preparation |
| --- | --- | --- | --- |
| pistol, rifle, sniper, shotgun | Tabasco / Vincent Sevedge, [Gunshot Sounds](https://opengameart.org/content/gunshot-sounds), `sounds.zip` | **CC BY 3.0**, following the copyright/license notice inside the archive (the current page also lists CC0). © 2009 Vincent Sevedge. | Excerpts of real CZ-52, SKS, Mosin Nagant and shotgun target-shooting recordings; trimmed, constant gain 0.85, 70 ms end fade, mono 44.1 kHz Vorbis. Archive notice retained as `tabasco-recordings.txt`. |
| reload-pistol, reload-rifle, reload-shotgun | SpringySpringo, [Gun Reload Sounds](https://opengameart.org/content/gun-reload-sounds) | CC0-1.0 | Recorded airsoft loading/cocking foley, resampled and trimmed. |
| step, step-2, knife, switch, hit, hurt, ui, empty, pin | Vehicle / Jan Schupke, [Fantasy Weapons and Apparel SFX Library](https://opengameart.org/content/fantasy-weapons-and-apparel-sfx-library), `weapons-apparel.zip` | CC0-1.0 | Organic recordings of leather boots, knife/sheath, cloth and belt hardware; edited excerpts used as footsteps, equipment, impact and interface cues. |

Weapon sounds are assigned by class: pistol/CZ-52, rifle and SMG/SKS, sniper/Mosin and shotgun/shotgun. They are real recordings, not model-specific recordings of all 29 catalog weapons. Reload and utility cues are recorded foley. No music is bundled; the music setting remains available for a future licensed track.

## Photographed PBR textures

[Poly Haven](https://polyhaven.com/license) licenses these assets CC0-1.0:

- [Aerial Sand](https://polyhaven.com/a/aerial_sand): floor color, normal and roughness maps.
- [Sandstone Cracks](https://polyhaven.com/a/sandstone_cracks): wall color, normal and roughness maps.
- [Wooden Planks](https://polyhaven.com/a/wooden_planks): wood color, normal and roughness maps; Charlotte Baglioni and Dario Barresi.

The runtime images are the downloaded 1K JPEG maps. They have not been AI-generated or replaced with procedural images.

## Reproduction and notices

Models were originally converted with Blender 3.6; audio was prepared using ffmpeg. The original conversion scripts transformed existing third-party assets; they do not generate replacement meshes or synthesize shots. Source provenance and file checksums are included in `assets/resources/licenses/`.

License references: [CC0-1.0](https://creativecommons.org/publicdomain/zero/1.0/), [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/). Changes are described above. The recorded-shot attribution and this credits file must accompany distributions. Game source code licensing is separate from these asset licenses.

## Field Lab PBR materials

Additional maps downloaded directly from Poly Haven, licensed [CC0](https://polyhaven.com/license). Original JPEGs are retained unchanged; the Flutter Scene build hook creates GPU-ready textures.

| Surface | Asset | Resolution | Maps |
| --- | --- | --- | --- |
| Floor | [Concrete Floor 02](https://polyhaven.com/a/concrete_floor_02) | 2048 | Albedo, OpenGL normal, ARM |
| Walls | [Painted Plaster Wall](https://polyhaven.com/a/painted_plaster_wall) | 1024 | Albedo, OpenGL normal, ARM |
| Metal covers | [Blue Metal Plate](https://polyhaven.com/a/blue_metal_plate) | 1024 | Albedo, OpenGL normal, ARM |
| Wood covers | [Plywood](https://polyhaven.com/a/plywood) | 1024 | Albedo, OpenGL normal, ARM |

ARM channels are ambient occlusion (R), roughness (G), and metallic (B). Source URLs, sizes and SHA-256 hashes are stored in `assets/resources/materials/sources.json`. `python3 tool/import_materials.py` can fetch and verify the originals again.

## Weapon particle sprites

Kenney Particle Pack (CC0-1.0), distributed by the artist at https://opengameart.org/content/particle-pack-80-sprites and https://kenney.nl/assets/particle-pack. Unmodified `muzzle_02.png`, `smoke_04.png`, and `spark_01.png` are used by Flutter Scene particle emitters. The license and source hashes are next to the images in `assets/resources/particles/`; the source ZIP is retained in `third_party/sources/`.

## First-person arms

[WRAD ARMS by wriks](https://github.com/wwwriks/wrad-arms), CC0-1.0. The unmodified 456 KB GLB contains the original 1,200-triangle skinned mesh, finger rig and embedded 512×512 texture. `fps_arms.glb` is rendered in place of the prototype cuboid hands. Runtime two-bone IK poses the existing arm rig to the weapon grips; individual finger joints curl around the grip and the support hand moves during reload. The license and source SHA-256 are in `assets/resources/licenses/wrad-arms-*`; an original copy is retained in `third_party/sources/wrad-arms.glb`.

## Pointer input patch

`packages/flutter3d_pointer_lock` vendors flutter3d_pointer_lock 0.5.0 from [flutter3d](https://github.com/pleiondev/flutter3d), Copyright 2026 Dmitrii Zolotov, under MIT. Its original LICENSE is retained; LOCAL_CHANGES.md records the Linux GTK event-routing fix.

## Current forest training client

The six active training viewmodels now use detailed per-weapon rigs from
[IRONLINE / cktang88/3d-fps](https://github.com/cktang88/3d-fps), replacing the
legacy stand-in meshes in this mode. Each GLB includes its matching skinned arms,
gun parts and grip markers. Original external arm base-color and normal WebP
maps are embedded into the GLBs for offline loading. Runtime conversion preserves
Flutter Scene's import handedness; metric scale is applied on a separate parent.

All following weapon assets are **CC BY 4.0**, as credited in the upstream
[asset credits](https://github.com/cktang88/3d-fps#credits--licences):

| Runtime | Creator | Original source |
| --- | --- | --- |
| M4A1 | Firewarden | https://sketchfab.com/3d-models/m4a1-40d8ef818c7549a896371cbb1f64fec6 |
| SCAR-L | Hitansh_3DArtist | https://sketchfab.com/3d-models/fn-scar-l-assault-rifle-ea1823de59684fd596d9f6726382f948 |
| MP5A5 | Rotuma | https://sketchfab.com/3d-models/mp5-submachine-gun-a73b61932a0e4eecb5db5c63c158aa24 |
| M1911 | egorbelous | https://sketchfab.com/3d-models/m1911-pistol-80a0b8a6c4314da4a7b3a7cfe6cec1d4 |
| M870 | ccransh, shotgun by tris09 | https://sketchfab.com/3d-models/fps-arms-remington-shotgun-e68ef617fe8a48cca8610d016ffd5881 |
| M24 | Naudaff3D | https://sketchfab.com/3d-models/m24-bounty-hunter-sniper-rifle-d40e74e2259549f5b025807163f1028c |

Gloved arms: **DJMaesen / bumstrum**,
https://sketchfab.com/3d-models/fps-arms-9452ce4cddde4110a4fd73e555a8e412,
CC BY 4.0. Arm rig and grip templates: **ccransh**, CC BY 4.0,
[AK-74M](https://sketchfab.com/3d-models/fps-ak-74m-animations-94be8385c402474cacd39bc096c6ca14),
[pistol](https://sketchfab.com/3d-models/fps-pistol-animations-0d7a343dcb6f401197a73c91aee93f6d),
[sniper](https://sketchfab.com/3d-models/fps-animations-sniper-rifle-c15ae8393d824f5b929e3f69691cdd31).
Upstream modifications include posing, rigging, scale normalization, AO baking
and texture conversion. Our runtime adds reload choreography, support-arm IK,
framing, material embedding and native coordinate adaptation.
License: https://creativecommons.org/licenses/by/4.0/ .
Checksums and exact download URLs are in `assets/resources/detailed_weapons.json`
and `third_party/sources/detailed_weapons/texture_sources.json`.

Forest assets from **Poly Haven, CC0**:
[Fern 02](https://polyhaven.com/a/fern_02),
[Grass Medium 01](https://polyhaven.com/a/grass_medium_01),
[Forest Floor](https://polyhaven.com/a/forest_floor), and
[Kloofendal 48d Partly Cloudy Pure Sky](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky)
(Greg Zaal, sky edits Jarod Guest).
Original alpha maps are packed into the foliage diffuse textures; foliage uses
alpha testing and two-sided rendering. The ground's larger tile is baked from
rotated photographic samples to reduce visible repetition. Source records and
hashes are in `third_party/sources/forest/sources.json`.

### User-selected Counter-Strike: Source sound recordings

Original WAV recordings from https://github.com/sourcesounds/cstrike are used
at the user's request for weapon reports, magazine/bolt/shell actions, grass
footsteps, impacts, flash/smoke grenade effects and interface buttons. No permissive asset licence is supplied
by that repository; these recordings are **not classified as CC0 or MIT**.
Valve / Counter-Strike: Source source identity is retained. Exact upstream paths,
byte sizes and hashes are in `assets/resources/audio/source/sources.json`.
M4, USP-family pistol, MP5, M3, Scout and AK-family recordings are assigned by
weapon family; SCAR-L and M24 do not have exact model-specific samples in that
repository.

The terrain, cabins, containers, mannequin geometry and absorbing smoke sprite are generated by this project.

Terrain expansion (2026-12-07): [Gravelly Sand](https://polyhaven.com/a/gravelly_sand) and [Brown Mud 03](https://polyhaven.com/a/brown_mud_03), Poly Haven CC0-1.0. Original 1K Albedo/OpenGL Normal/ARM JPEGs are unchanged. Sources, byte sizes and SHA-256 checksums are recorded in `assets/resources/materials/sources.json`; the importer verifies upstream MD5 before accepting downloads.
