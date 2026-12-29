import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/rendering/surface_response.dart';

void main() {
  test('Dry nonmetals ignore JPEG metallic-channel noise', () {
    for (final name in [
      'concrete_floor_02',
      'concrete_wall_009',
      'rock_face',
      'plywood',
      'wooden_planks',
      'factory_brick',
      'rubber_tiles',
      'gravelly_sand',
      'brown_mud_03',
    ]) {
      final response = SurfaceResponse.forTexture(name);
      expect(response.metallic, 0, reason: name);
      expect(response.roughness, greaterThanOrEqualTo(1), reason: name);
    }
  });
  test(
    'Concrete ARM midtones remain matte; exposed metal retains its mask',
    () {
      final concrete = SurfaceResponse.forTexture('concrete_floor_02');
      expect(.52 * concrete.roughness, greaterThan(.8));
      expect(SurfaceResponse.forTexture('metal_plate').metallic, 1);
      expect(
        SurfaceResponse.forTexture('corrugated_iron').metallic,
        lessThan(1),
      );
    },
  );
}
