/// Texture factors multiply the ARM map; values below one make surfaces smoother.
class SurfaceResponse {
  const SurfaceResponse(this.metallic, this.roughness);
  final double metallic, roughness;

  static SurfaceResponse forTexture(String name) => switch (name) {
    'concrete_floor_02' => const SurfaceResponse(0, 1.7),
    'concrete_wall_009' => const SurfaceResponse(0, 1.1),
    'plywood' || 'wooden_planks' => const SurfaceResponse(0, 1.15),
    'brown_mud_03' => const SurfaceResponse(0, 1.3),
    'asphalt_02' || 'rubber_tiles' => const SurfaceResponse(0, 1.15),
    'blue_metal_plate' ||
    'metal_plate' ||
    'rusty_metal_02' => const SurfaceResponse(1, 1.2),
    'corrugated_iron' => const SurfaceResponse(.25, 1.2),
    'painted_metal_shutter' => const SurfaceResponse(.1, 1.15),
    _ => const SurfaceResponse(0, 1),
  };
}
