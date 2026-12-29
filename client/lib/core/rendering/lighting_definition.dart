import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import '../settings/game_settings.dart';

Vector3 _vector(Object? value, String name, {Vector3? fallback}) {
  if (value == null && fallback != null) return fallback.clone();
  if (value is! List ||
      value.length != 3 ||
      value.any((v) => v is! num || !v.isFinite)) {
    throw FormatException('$name must contain three finite numbers');
  }
  return Vector3(
    (value[0] as num).toDouble(),
    (value[1] as num).toDouble(),
    (value[2] as num).toDouble(),
  );
}

double _number(
  Map<String, dynamic> json,
  String key,
  double fallback, {
  double min = 0,
  double max = double.infinity,
}) {
  final value = json[key] ?? fallback;
  if (value is! num || !value.isFinite || value < min || value > max) {
    throw FormatException('Invalid lighting $key: $value');
  }
  return value.toDouble();
}

enum RigLightKind { point, spot, rect }

class RigLightDefinition {
  RigLightDefinition({
    required this.id,
    required this.kind,
    required this.position,
    required this.target,
    required this.color,
    required this.intensity,
    this.range = 12,
    this.radius = .2,
    this.innerCone = .65,
    this.outerCone = 1.05,
    this.width = 1,
    this.height = 1,
    this.nightOnly = false,
    this.nightBoost = 1,
    this.shadow = false,
    this.scattering = 0,
    this.priority = 1,
  });
  final String id;
  final RigLightKind kind;
  final Vector3 position, target, color;
  final double intensity,
      range,
      radius,
      innerCone,
      outerCone,
      width,
      height,
      nightBoost,
      scattering,
      priority;
  final bool nightOnly, shadow;

  factory RigLightDefinition.fromJson(Map<String, dynamic> json) {
    final position = _vector(json['position'], 'position');
    final kind = RigLightKind.values.byName(json['type'] as String);
    final target = _vector(
      json['target'],
      'target',
      fallback: position + Vector3(0, -1, 0),
    );
    if (kind != RigLightKind.point && (target - position).length2 < .0001) {
      throw const FormatException('A light needs a nonzero aim');
    }
    final inner = _number(json, 'innerCone', .65, max: 1.56);
    final outer = _number(json, 'outerCone', 1.05, min: .01, max: 1.56);
    if (inner >= outer) {
      throw const FormatException('Inner cone exceeds outer cone');
    }
    return RigLightDefinition(
      id: json['id'] as String,
      kind: kind,
      position: position,
      target: target,
      color: json['color'] != null
          ? _vector(json['color'], 'color')
          : kelvinToLinear(
              _number(json, 'temperature', 4500, min: 1000, max: 15000),
            ),
      intensity: _number(json, 'intensity', 1),
      range: _number(json, 'range', 12, min: .1),
      radius: _number(json, 'radius', .2),
      innerCone: inner,
      outerCone: outer,
      width: _number(json, 'width', 1, min: .01),
      height: _number(json, 'height', 1, min: .01),
      nightOnly: json['schedule'] == 'night',
      nightBoost: _number(json, 'nightBoost', 1),
      priority: _number(json, 'priority', 1, min: .1, max: 100),
      shadow: json['shadow'] == true,
      scattering: _number(json, 'scattering', 0, max: 1),
    );
  }
}

/// A color-temperature approximation converted from display RGB into linear RGB.
Vector3 kelvinToLinear(double kelvin) {
  final t = kelvin.clamp(1000.0, 15000.0) / 100;
  final r = t <= 66 ? 255.0 : 329.698727446 * math.pow(t - 60, -.1332047592);
  final g = t <= 66
      ? 99.4708025861 * math.log(t) - 161.1195681661
      : 288.1221695283 * math.pow(t - 60, -.0755148492);
  final b = t >= 66
      ? 255.0
      : t <= 19
      ? 0.0
      : 138.5177312231 * math.log(t - 10) - 305.0447927307;
  double linear(num channel) {
    final v = channel.clamp(0.0, 255.0) / 255;
    return v <= .04045
        ? v / 12.92
        : math.pow((v + .055) / 1.055, 2.4).toDouble();
  }

  return Vector3(linear(r), linear(g), linear(b));
}

class LightingRegion {
  LightingRegion({
    required this.id,
    required this.center,
    required this.extents,
    this.blendDistance = 3,
    this.exposureEv = 0,
    this.fogScale = 1,
    this.density = 0,
    Vector3? albedo,
    this.anisotropy = .45,
  }) : albedo = albedo ?? Vector3(.85, .9, .95);
  final String id;
  final Vector3 center, extents, albedo;
  final double blendDistance, exposureEv, fogScale, density, anisotropy;
  factory LightingRegion.fromJson(Map<String, dynamic> json) {
    final extents = _vector(json['extents'], 'extents');
    if (extents.x <= 0 || extents.y <= 0 || extents.z <= 0) {
      throw const FormatException('Lighting volume extents must be positive');
    }
    return LightingRegion(
      id: json['id'] as String,
      center: _vector(json['center'], 'center'),
      extents: extents,
      blendDistance: _number(json, 'blendDistance', 3),
      exposureEv: _number(json, 'exposureEv', 0, min: -2, max: 2),
      fogScale: _number(json, 'fogScale', 1, max: 2),
      density: _number(json, 'density', 0, max: .025),
      albedo: _vector(
        json['albedo'],
        'albedo',
        fallback: Vector3(.85, .9, .95),
      ),
      anisotropy: _number(json, 'anisotropy', .45, min: -.9, max: .9),
    );
  }
  double coverage(Vector3 eye) {
    final delta = eye - center;
    final x = math.max(0.0, delta.x.abs() - extents.x);
    final y = math.max(0.0, delta.y.abs() - extents.y);
    final z = math.max(0.0, delta.z.abs() - extents.z);
    final d = math.sqrt(x * x + y * y + z * z);
    if (blendDistance == 0) return d == 0 ? 1 : 0;
    final t = (1 - d / blendDistance).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }
}

class RigAtmosphere {
  const RigAtmosphere({
    this.rayleigh = 2,
    this.mie = .005,
    this.turbidity = 6,
    this.anisotropy = .8,
    this.shadowSoftness = .16,
    this.shadowAmbientStrength = .25,
  });
  final double rayleigh,
      mie,
      turbidity,
      anisotropy,
      shadowSoftness,
      shadowAmbientStrength;
  factory RigAtmosphere.fromJson(Map<String, dynamic> json) => RigAtmosphere(
    rayleigh: _number(json, 'rayleigh', 2, min: .1, max: 8),
    mie: _number(json, 'mie', .005, min: .0001, max: .1),
    turbidity: _number(json, 'turbidity', 6, min: 1, max: 20),
    anisotropy: _number(json, 'anisotropy', .8, min: -.9, max: .9),
    shadowSoftness: _number(json, 'shadowSoftness', .16, max: 1),
    shadowAmbientStrength: _number(json, 'shadowAmbientStrength', .25, max: 1),
  );
}

class LightingRigDefinition {
  LightingRigDefinition({
    required this.id,
    this.lights = const [],
    this.probes = const [],
    this.postVolumes = const [],
    this.fogVolumes = const [],
    this.visibility = const {},
    this.atmosphere = const RigAtmosphere(),
  });
  final String id;
  final List<RigLightDefinition> lights;
  final List<LightingRegion> probes, postVolumes, fogVolumes;
  final Map<String, double> visibility;
  final RigAtmosphere atmosphere;
  factory LightingRigDefinition.fromJson(Map<String, dynamic> json) {
    if (json['version'] != 1) {
      throw const FormatException('Unsupported lighting rig version');
    }
    List<T> list<T>(String key, T Function(Map<String, dynamic>) read) => [
      for (final value in (json[key] as List? ?? const []))
        read(Map<String, dynamic>.from(value as Map)),
    ];
    final rig = LightingRigDefinition(
      id: json['id'] as String,
      atmosphere: RigAtmosphere.fromJson(
        Map<String, dynamic>.from(json['atmosphere'] as Map? ?? const {}),
      ),
      lights: list('lights', RigLightDefinition.fromJson),
      probes: list('probes', LightingRegion.fromJson),
      postVolumes: list('postVolumes', LightingRegion.fromJson),
      fogVolumes: list('fogVolumes', LightingRegion.fromJson),
      visibility: {
        for (final entry in (json['visibility'] as Map? ?? const {}).entries)
          entry.key as String: _number(
            {'value': entry.value},
            'value',
            900,
            min: 25,
          ),
      },
    );
    if (rig.fogVolumes.length > 4) {
      throw const FormatException('At most four fog volumes are supported');
    }
    final ids = <String>{};
    for (final id in [
      ...rig.lights.map((v) => v.id),
      ...rig.probes.map((v) => v.id),
      ...rig.postVolumes.map((v) => v.id),
      ...rig.fogVolumes.map((v) => v.id),
    ]) {
      if (id.isEmpty || !ids.add(id)) {
        throw FormatException('Duplicate/empty lighting id: $id');
      }
    }
    return rig;
  }
}

class LightingBudget {
  const LightingBudget(
    this.cascades,
    this.sunResolution,
    this.sunDistance,
    this.localShadows,
    this.localResolution,
    this.probeResolution,
    this.skyInterval,
    this.fogSteps,
    this.fogDistance,
  );
  final int cascades,
      sunResolution,
      localShadows,
      localResolution,
      probeResolution,
      fogSteps;
  final double sunDistance, skyInterval, fogDistance;
  factory LightingBudget.forPreset(GraphicsPreset preset) => switch (preset) {
    GraphicsPreset.low => const LightingBudget(1, 512, 35, 0, 0, 64, 2, 0, 0),
    GraphicsPreset.balanced => const LightingBudget(
      2,
      1024,
      60,
      2,
      512,
      128,
      1,
      20,
      60,
    ),
    GraphicsPreset.high => const LightingBudget(
      3,
      2048,
      100,
      4,
      1024,
      256,
      .5,
      36,
      90,
    ),
  };
}
