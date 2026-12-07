/// Opt-in material names shared by the authoring validator and runtime library.
enum SurfaceProfile {
  concrete('concrete_floor_02', .75),
  plaster('painted_plaster_wall', .3),
  metal('blue_metal_plate', .4),
  wood('plywood', .28),
  gravel('gravelly_sand', .55),
  soil('brown_mud_03', .65);

  const SurfaceProfile(this.directory, this.normalScale);
  final String directory;
  final double normalScale;
  String get materialName => 'p106_$name';

  static SurfaceProfile? fromMaterialName(String name) {
    for (final value in values) {
      if (value.materialName == name) return value;
    }
    return null;
  }
}
