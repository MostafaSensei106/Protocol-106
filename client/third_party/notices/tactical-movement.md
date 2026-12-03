# Tactical movement references

The supplied `blender_source_files_freefpstemplate.zip` was inspected. It contains
Blender rigs, meshes, textures and exported FBX animations, but no Unreal project,
Blueprints or movement source. No assets from that archive are bundled by this
change; the existing GLB weapons and procedural arms remain in use.

Infima project reference:
https://infimagames.gumroad.com/l/fps-tutorial-source-files

The camera-relative horizontal acceleration / deceleration logic in
`lib/features/training/game/player_controller.dart` is adapted into Dart from:
https://github.com/godotengine/godot-demo-projects/blob/master/3d/kinematic_character/player/cubio.gd
The adaptation uses exponential interpolation to make response consistent across
frame rates. Sliding, crouch clearance, input handling and collision subdivision
are application code. The upstream MIT notice follows.

Copyright (c) 2014-present Godot Engine contributors.
Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.

Permission is hereby granted, free of charge, to any person obtaining
a copy of this software and associated documentation files (the
"Software"), to deal in the Software without restriction, including
without limitation the rights to use, copy, modify, merge, publish,
distribute, sublicense, and/or sell copies of the Software, and to
permit persons to whom the Software is furnished to do so, subject to
the following conditions:

The above copyright notice and this permission notice shall be
included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

Unity Standard Assets Characters was also reviewed. Its Unity Companion License
limits use to Unity-dependent projects, so no code from it is ported here:
https://github.com/Unity-Technologies/Standard-Assets-Characters/blob/master/LICENSE.md

## Controls and rendering

WASD: move; Shift + forward: sprint; Ctrl: hold crouch; C: slide during sprint;
Space: jump; right mouse: ADS. ADS or backwards input cancels sliding. Headroom
checks keep the body crouched under cover. The native and touch look paths use direct relative input without a camera filter; saved sensitivity remains radians/pixel. Fixed-step camera positions are interpolated separately from mouse angles.

The range has no roof. PhysicalSkySource drives the visible sky, baked ambient
lighting/reflections and SunLight. Shadow cascades/resolution follow the graphics
preset; exposure, bloom, AO, antialiasing and adaptive resolution use the existing
settings. This uses flutter_scene, not Unreal Lumen/Nanite. FBX/Blender animations
need conversion and rig integration before they can be used in this renderer.
