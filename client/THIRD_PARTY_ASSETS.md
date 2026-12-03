# Third-party game assets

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
