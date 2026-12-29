import 'dart:typed_data';
import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'package:flutter_scene/gpu.dart' as gpu;
import 'package:vector_math/vector_math.dart' as vm;

import 'game_scene_space.dart';
import 'lighting_definition.dart';

class FogSpotLight {
  const FogSpotLight(this.component, this.scattering);
  final SpotLightComponent component;
  final double scattering;
}

/// Integrates participating media, then depth-aware upsamples S.rgb/T.a into HDR.
class LocalVolumetricFogPass extends CustomRenderPass {
  LocalVolumetricFogPass._(this.volumes, this._library);
  final List<LightingRegion> volumes;
  gpu.ShaderLibrary? _library;
  int steps = 20;
  double maxDistance = 60, time = 0;
  vm.Vector3 sunDirection = vm.Vector3(0, 1, 0);
  vm.Vector3 sunRadiance = vm.Vector3.zero();
  List<FogSpotLight> lights = const [];

  static Future<LocalVolumetricFogPass> load(
    List<LightingRegion> volumes,
  ) async {
    final key = await gpu.resolveShaderBundleKey(
      'lighting',
      package: 'protocol106_client',
    );
    final library = await gpu.ShaderLibrary.fromAsset(key);
    if (library == null ||
        library['LocalFogIntegrate'] == null ||
        library['LocalFogComposite'] == null) {
      throw StateError(
        'Lighting shaders are missing; rebuild the registered lighting shader bundle.',
      );
    }
    return LocalVolumetricFogPass._(volumes, library)..enabled = false;
  }

  @override
  String get name => 'local_volumetric_fog';
  @override
  RenderStage get stage => RenderStage.afterScene;
  @override
  Set<RenderInput> get inputs => const {
    RenderInput.depth,
    RenderInput.shadowMap,
  };
  static final _nearest = gpu.SamplerOptions(
    minFilter: gpu.MinMagFilter.nearest,
    magFilter: gpu.MinMagFilter.nearest,
    widthAddressMode: gpu.SamplerAddressMode.clampToEdge,
    heightAddressMode: gpu.SamplerAddressMode.clampToEdge,
  );

  @override
  void execute(RenderPassContext context) {
    final depth = context.sceneDepthLinear;
    final library = _library;
    if (depth == null || library == null || steps == 0) return;
    final target = context.createTransientTarget('fog_scattering', scale: .5);
    final spot = context.spotShadows;
    final packed = packSpotLights(
      lights,
      spot?.matrices ?? const [],
      spot?.rects ?? const [],
    );
    context.applyShader(
      library['LocalFogIntegrate']!,
      target: target,
      textures: {
        'input_depth': depth,
        'input_shadow': context.shadowMap ?? depth,
      },
      samplers: {'input_depth': _nearest, 'input_shadow': _nearest},
      uniforms: {
        'PostCameraInfo': context.cameraInfo,
        'PostShadowInfo': context.shadowInfo ?? ByteData(80 * 4),
        'FogVolumeInfo': packVolumes(
          volumes,
          steps: steps,
          maxDistance: maxDistance,
          time: time,
        ),
        'FogLightInfo': packed,
      },
    );
    context.applyShader(
      library['LocalFogComposite']!,
      textures: {'input_fog': target, 'input_depth': depth},
      samplers: {'input_depth': _nearest, 'input_fog': _nearest},
    );
  }

  static ByteData packVolumes(
    List<LightingRegion> volumes, {
    required int steps,
    required double maxDistance,
    required double time,
  }) {
    final data = Float32List(56);
    final count = volumes.length.clamp(0, 4);
    for (var i = 0; i < count; i++) {
      final v = volumes[i], c = GameSceneSpace.reflect(volumes[i].center);
      data.setAll(i * 4, [
        c.x - v.extents.x,
        c.y - v.extents.y,
        c.z - v.extents.z,
        v.density,
      ]);
      data.setAll(16 + i * 4, [
        c.x + v.extents.x,
        c.y + v.extents.y,
        c.z + v.extents.z,
        v.anisotropy,
      ]);
      data.setAll(32 + i * 4, [v.albedo.x, v.albedo.y, v.albedo.z, 0]);
    }
    data.setAll(48, [count.toDouble(), steps.toDouble(), maxDistance, 1]);
    data[52] = time;
    return ByteData.sublistView(data);
  }

  /// Match the projection apex and aim, not the renderer's transient slot order.
  static int shadowSlot(SpotLightComponent light, List<vm.Matrix4> matrices) {
    final pos = light.worldPosition, dir = light.worldDirection.normalized();
    for (var i = 0; i < matrices.length; i++) {
      final apex = matrices[i].transformed(vm.Vector4(pos.x, pos.y, pos.z, 1));
      final forward = pos + dir;
      final aimed = matrices[i].transformed(
        vm.Vector4(forward.x, forward.y, forward.z, 1),
      );
      final error = apex.x.abs() + apex.y.abs() + apex.w.abs();
      if (error < .01 && aimed.w > 0 && aimed.x.abs() + aimed.y.abs() < .02) {
        return i;
      }
    }
    return -1;
  }

  ByteData packSpotLights(
    List<FogSpotLight> lights,
    List<vm.Matrix4> matrices,
    List<vm.Vector4> rects,
  ) {
    final data = Float32List(152);
    var count = 0;
    for (final candidate in lights) {
      if (count == 4) break;
      final component = candidate.component, light = component.light;
      final slot = shadowSlot(component, matrices);
      if (slot < 0 || slot >= rects.length) continue;
      final position = component.worldPosition,
          direction = component.worldDirection.normalized();
      final color = light.color * light.intensity;
      data.setAll(count * 4, [position.x, position.y, position.z, light.range]);
      data.setAll(16 + count * 4, [
        direction.x,
        direction.y,
        direction.z,
        math.cos(light.outerConeAngle),
      ]);
      data.setAll(32 + count * 4, [
        color.x,
        color.y,
        color.z,
        math.cos(light.innerConeAngle),
      ]);
      data.setAll(48 + count * 4, [candidate.scattering, light.radius, 0, 0]);
      data.setRange(64 + count * 16, 80 + count * 16, matrices[slot].storage);
      data.setAll(128 + count * 4, rects[slot].storage);
      count++;
    }
    data.setAll(144, [
      sunDirection.x,
      sunDirection.y,
      sunDirection.z,
      count.toDouble(),
    ]);
    data.setAll(148, [sunRadiance.x, sunRadiance.y, sunRadiance.z, 0]);
    return ByteData.sublistView(data);
  }

  void dispose() {
    enabled = false;
    _library = null;
    lights = const [];
  }
}
