// flutter run -d linux --enable-flutter-gpu -t integration_test/night_lamps_smoke.dart
import 'package:flutter_scene/scene.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:protocol106_client/core/rendering/night_lamps.dart';
import 'package:vector_math/vector_math.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SizedBox.shrink());
  await WidgetsBinding.instance.endOfFrame;
  final lamps = NightLamps();
  final foot = Vector3(8, 2, -7.5);
  final root = lamps.create(foot);
  final source = root.children.singleWhere(
    (node) => node.name == 'night emitter',
  );
  final component = source.getComponent<SpotLightComponent>()!;
  final position = component.worldPosition;
  // A source embedded in the pole projects the pole over its entire shadow map.
  for (final node in root.children.where((node) => node.mesh != null)) {
    final bounds = node.combinedWorldBounds!;
    if (bounds.containsVector3(position)) {
      throw StateError('Lamp source is inside ${node.name}');
    }
  }
  if (raycastNode(
        root,
        Ray.originDirection(position, component.worldDirection),
        maxDistance: 4,
      ) !=
      null) {
    throw StateError('Lamp fixture blocks its own beam');
  }
  lamps.update(1, shadows: true);
  if (!component.light.castsShadow || component.light.intensity != 60) {
    throw StateError('Night lighting did not enable shadows');
  }
  lamps.update(0, shadows: true);
  if (component.light.castsShadow || component.light.intensity != 0) {
    throw StateError('Daylight did not disable lamp');
  }
  debugPrint('NIGHT_LAMP_SMOKE_PASSED');
  await SystemNavigator.pop();
}
