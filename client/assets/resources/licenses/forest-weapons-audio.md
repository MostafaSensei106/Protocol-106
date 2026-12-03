# Forest training assets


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
[Tree Small 02](https://polyhaven.com/a/tree_small_02),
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
footsteps, impacts and interface buttons. No permissive asset licence is supplied
by that repository; these recordings are **not classified as CC0 or MIT**.
Valve / Counter-Strike: Source source identity is retained. Exact upstream paths,
byte sizes and hashes are in `assets/resources/audio/source/sources.json`.
M4, USP-family pistol, MP5, M3, Scout and AK-family recordings are assigned by
weapon family; SCAR-L and M24 do not have exact model-specific samples in that
repository.
