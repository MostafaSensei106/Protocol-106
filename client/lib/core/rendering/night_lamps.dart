import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

import 'surface_box.dart';

/// A small set of bounded local lights; no per-frame node allocation.
final class NightLamps {
  final _lights = <SpotLight>[];
  PhysicallyBasedMaterial? _bulb;

  void add(Scene scene, Vector3 foot) => scene.add(create(foot));

  Node create(Vector3 foot) {
    final metal = PhysicallyBasedMaterial()
      ..baseColorFactor = Vector4(.045, .055, .065, 1)
      ..metallicFactor = .65
      ..roughnessFactor = .4;
    final bulb = _bulb ??= PhysicallyBasedMaterial()
      ..baseColorFactor = Vector4(.7, .66, .56, 1)
      ..roughnessFactor = .3;
    Node box(String name, Vector3 size, Vector3 offset, Material material) {
      final data = buildSurfaceBox(size);
      return Node(
        name: name,
        mesh: Mesh(
          MeshGeometry.fromArrays(
            positions: data.positions,
            normals: data.normals,
            texCoords: data.texCoords,
            tangents: data.tangents,
            indices: data.indices,
          ),
          material,
        ),
      )..position = offset;
    }

    final light = SpotLight(
      innerConeAngle: .65,
      outerConeAngle: 1.15,
      shadowMapResolution: 512,
      color: Vector3(1, .78, .48),
      intensity: 0,
      range: 11,
      radius: .18,
    );
    _lights.add(light);
    final root = Node(name: 'night lamp')..position = foot;
    root
      ..add(box('lamp pole', Vector3(.16, 3.8, .16), Vector3(0, 1.9, 0), metal))
      ..add(box('lamp arm', Vector3(.6, .12, .12), Vector3(.3, 3.8, 0), metal))
      ..add(
        box('lamp housing', Vector3(.75, .16, .48), Vector3(.6, 3.8, 0), metal),
      )
      ..add(
        box('lamp diffuser', Vector3(.6, .045, .36), Vector3(.6, 3.69, 0), bulb)
          ..shadowCastingMode = ShadowCastingMode.off,
      )
      ..add(
        Node(name: 'night emitter')
          // Keep the source below the diffuser and outside the opaque pole.
          ..position = Vector3(.6, 3.55, 0)
          ..addComponent(SpotLightComponent(light)),
      );
    return root;
  }

  void update(double gain, {bool shadows = false}) {
    for (final light in _lights) {
      light.intensity = 60 * gain;
      light.castsShadow = gain > .001 && shadows;
    }
    _bulb?.emissiveFactor = Vector4(5 * gain, 3.9 * gain, 2.4 * gain, 1);
  }
}
