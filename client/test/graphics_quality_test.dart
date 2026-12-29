import 'dart:convert';
import 'dart:io';

import 'package:flutter_scene/scene.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/levels/level_material_source.dart';
import 'package:protocol106_client/core/rendering/level_surfaces.dart';
import 'package:protocol106_client/core/rendering/scene_quality.dart';
import 'package:protocol106_client/core/rendering/surface_box.dart';
import 'package:protocol106_client/core/rendering/surface_profiles.dart';
import 'package:protocol106_client/core/settings/game_settings.dart';
import 'package:protocol106_client/core/settings/settings_cubit.dart';
import 'package:protocol106_client/core/services/shared_prefs/shared_prefs_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vector_math/vector_math.dart';

import '../tool/validate_level.dart' as validator;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Quality transitions retain the near shadow footprint and blend the far edge', () {
    final sun = SunLight(PhysicalSkySource());
    for (final preset in [
      GraphicsPreset.balanced,
      GraphicsPreset.high,
      GraphicsPreset.balanced,
    ]) {
      applySunShadowBudget(sun, preset);
      expect(sun.light.firstCascadeFarBound, 14);
      expect(sun.light.cascadeOverlap, greaterThan(0));
      expect(sun.shadowFadeRange, greaterThanOrEqualTo(6));
      expect(sun.shadowFilter, DirectionalShadowFilter.bilinearPcf);
      expect(
        sun.shadowMaxDistance,
        greaterThan(sun.light.firstCascadeFarBound!),
      );
    }
    applySunShadowBudget(sun, GraphicsPreset.low);
    expect(sun.shadowCascadeCount, 1);
    expect(sun.light.firstCascadeFarBound, isNull);
  });
  test('Live GI is explicit, bounded and resets to disabled', () {
    final gi = GlobalIlluminationSettings();
    applyGlobalIllumination(
      gi,
      const GameSettings(
        graphicsPreset: GraphicsPreset.high,
        globalIllumination: true,
      ),
    );
    expect(gi.enabled, isTrue);
    expect(gi.resolution, Vector3(12, 6, 12));
    expect(gi.volumeMode, IrradianceVolumeMode.followCamera);
    expect(gi.updateWhenIdleOnly, isFalse);
    expect(gi.bakeOnly, isFalse);
    applyGlobalIllumination(
      gi,
      const GameSettings(graphicsPreset: GraphicsPreset.low),
    );
    expect(gi.enabled, isFalse);
    expect(gi.resolution, Vector3(8, 4, 8));
  });
  test(
    'Quality transitions reset expensive passes without stale render state',
    () {
      final ao = AmbientOcclusionSettings();
      final ssr = ScreenSpaceReflectionsSettings();
      final sun = SunLight(PhysicalSkySource());
      const high = GameSettings(
        graphicsPreset: GraphicsPreset.high,
        contactShadows: true,
        screenReflections: true,
        aoIntensity: .9,
        aoRadius: .4,
        reflectionIntensity: .6,
      );
      applySurfaceEffects(ao, ssr, sun, high);
      expect(sun.contactShadows, isTrue);
      expect(sun.shadowMapResolution, 2048);
      expect(ao.method, AmbientOcclusionMethod.groundTruth);
      expect(ao.halfResolution, isFalse);
      expect(ao.intensity, .9);
      expect(ssr.enabled, isTrue);
      expect(ssr.intensity, .6);
      expect(ssr.resolutionScale, .75);
      const low = GameSettings(
        graphicsPreset: GraphicsPreset.low,
        contactShadows: false,
        screenReflections: false,
        ambientOcclusion: false,
        shadows: false,
        exposure: 1.3,
        fogEnabled: false,
        saturation: 1.1,
      );
      applySurfaceEffects(ao, ssr, sun, low);
      expect(sun.contactShadows, isFalse);
      expect(sun.castsShadow, isFalse);
      expect(ao.enabled, isFalse);
      expect(ao.depthMipChain, isFalse);
      expect(ssr.enabled, isFalse);
      expect(ssr.maxSteps, 24);
    },
  );

  test('Contact shadows need sun shadows; reflection and AO controls stay independent', () {
    final ao = AmbientOcclusionSettings();
    final ssr = ScreenSpaceReflectionsSettings();
    final sun = SunLight(PhysicalSkySource());
    applySurfaceEffects(
      ao,
      ssr,
      sun,
      const GameSettings(
        shadows: false,
        contactShadows: true,
        ambientOcclusion: false,
        screenReflections: true,
      ),
    );
    expect(sun.contactShadows, isFalse);
    expect(ssr.enabled, isTrue);
    applySurfaceEffects(
      ao,
      ssr,
      sun,
      const GameSettings(
        shadows: true,
        contactShadows: true,
        ambientOcclusion: false,
      ),
    );
    expect(sun.contactShadows, isTrue);
    expect(ao.enabled, isFalse);
  });

  test('Old High preferences retain contact shadows and new controls survive storage', () async {
    SharedPreferences.setMockInitialValues({
      'game_settings': jsonEncode({'graphicsPreset': 'high'}),
    });
    final storage = SharedPrefsService(await SharedPreferences.getInstance());
    final cubit = SettingsCubit(storage: storage);
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.contactShadows, isTrue);
    expect(cubit.state.screenReflections, isFalse);
    await cubit.update(
      cubit.state.copyWith(
        contactShadows: false,
        screenReflections: true,
        aoIntensity: .8,
        aoRadius: .4,
        reflectionIntensity: .7,
      ),
    );
    final restored = SettingsCubit(storage: storage);
    addTearDown(restored.close);
    await restored.load();
    expect(restored.state, cubit.state);
    await restored.applyPreset(GraphicsPreset.low);
    expect(restored.state.screenReflections, isFalse);
    expect(restored.state.contactShadows, isFalse);
    await restored.applyPreset(GraphicsPreset.high);
    expect(restored.state.contactShadows, isTrue);
    expect(restored.state.screenReflections, isFalse);
  });

  test(
    'Persisted graphics strengths are clamped to supported control ranges',
    () async {
      SharedPreferences.setMockInitialValues({
        'game_settings': jsonEncode({
          'aoIntensity': 8,
          'aoRadius': -2,
          'reflectionIntensity': 5,
        }),
      });
      final cubit = SettingsCubit(
        storage: SharedPrefsService(await SharedPreferences.getInstance()),
      );
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.aoIntensity, 1.5);
      expect(cubit.state.aoRadius, .05);
      expect(cubit.state.reflectionIntensity, 1);
    },
  );

  test('Cover has metric UV density, outward triangles and valid normal-map tangent frames', () {
    final box = buildSurfaceBox(Vector3(28, 3, 2.5));
    Vector3 position(int index) => Vector3(
      box.positions[index * 3],
      box.positions[index * 3 + 1],
      box.positions[index * 3 + 2],
    );
    for (var face = 0; face < 6; face++) {
      final base = face * 4;
      final normal = Vector3(
        box.normals[base * 3],
        box.normals[base * 3 + 1],
        box.normals[base * 3 + 2],
      );
      final tangent = Vector3(
        box.tangents[base * 4],
        box.tangents[base * 4 + 1],
        box.tangents[base * 4 + 2],
      );
      final sign = box.tangents[base * 4 + 3];
      final edgeU = position(base + 1) - position(base),
          edgeV = position(base + 3) - position(base);
      expect(
        box.texCoords[(base + 1) * 2] - box.texCoords[base * 2],
        closeTo(edgeU.length / 2, 1e-6),
      );
      expect(
        box.texCoords[base * 2 + 1] - box.texCoords[(base + 3) * 2 + 1],
        closeTo(edgeV.length / 2, 1e-6),
      );
      expect(normal.dot(tangent), closeTo(0, 1e-6));
      expect(
        normal.cross(tangent).scaled(sign).dot(-edgeV.normalized()),
        closeTo(1, 1e-6),
      );
    }
    for (var i = 0; i < box.indices.length; i += 3) {
      final a = box.indices[i], b = box.indices[i + 1], c = box.indices[i + 2];
      final normal = Vector3(
        box.normals[a * 3],
        box.normals[a * 3 + 1],
        box.normals[a * 3 + 2],
      );
      expect(
        (position(b) - position(a))
            .cross(position(c) - position(a))
            .dot(normal),
        greaterThan(0),
      );
    }
    expect(() => buildSurfaceBox(Vector3(0, 1, 1)), throwsArgumentError);
    expect(
      () => buildSurfaceBox(Vector3.all(1), tileMeters: double.nan),
      throwsArgumentError,
    );
  });

  test('Only explicitly tagged materials use the shared surface library', () {
    final geometry = UnskinnedGeometry()
      ..setLocalBounds(Aabb3.minMax(Vector3.all(-1), Vector3.all(1)), null);
    final original = PhysicallyBasedMaterial()..name = 'authored_metal';
    final tagged = PhysicallyBasedMaterial()..name = 'p106_concrete';
    final concrete = PhysicallyBasedMaterial();
    final a = Node(mesh: Mesh(geometry, tagged)),
        b = Node(mesh: Mesh(geometry, original));
    final root = Node()
      ..add(a)
      ..add(b);
    expect(bindLevelSurfaces(root, {SurfaceProfile.concrete: concrete}), 1);
    expect(a.mesh!.primitives.single.material, same(concrete));
    expect(b.mesh!.primitives.single.material, same(original));
    expect(a.mesh!.primitives.single.geometry, same(geometry));
  });

  test('Reserved source materials require UV0, tangents and compatible streams', () {
    final bytes = File('assets/maps/pipeline_lab/level.glb').readAsBytesSync();
    validateLevelMaterialSource(validator.validateGlb(bytes));
    for (final mutation in <void Function(Map<String, dynamic>)>[
      (d) => d['materials'][0]['name'] = 'p106_typo',
      (d) => d['materials'][0]['alphaMode'] = 'BLEND',
      (d) => d['meshes'][0]['primitives'][0]['attributes'].remove('TEXCOORD_0'),
      (d) => d['meshes'][0]['primitives'][0]['attributes'].remove('TANGENT'),
      (d) =>
          d['accessors'][d['meshes'][0]['primitives'][0]['attributes']['TANGENT']]['count'] =
              1,
    ]) {
      final source = validator.validateGlb(bytes);
      mutation(source);
      expect(() => validateLevelMaterialSource(source), throwsFormatException);
    }
  });
}
