import 'package:flutter_scene/scene.dart';
import 'package:flutter_scene/physics.dart';
import 'package:vector_math/vector_math.dart';

import 'kinematic_body.dart';

/// Adapts a headless FPS body to scene queries without running physics twice.
/// Gameplay advances on its own fixed clock; this component mirrors that pose.
class SceneBodyComponent extends Component {
  SceneBodyComponent(this.body, {required this.height});
  final KinematicBody body;
  final double Function() height;
  double _lastHeight = -1;
  Collider? _collider;

  @override
  void onMount() {
    _collider ??= Collider(
      shape: CapsuleShape(
        radius: body.radius,
        halfHeight: body.standingHeight / 2 - body.radius,
      ),
      collisionLayer: 2,
    );
    if (!_collider!.isAttached) node.addComponent(_collider!);
    sync();
  }

  void sync() {
    final value = height();
    node.position = body.position + Vector3(0, value / 2, 0);
    if (value != _lastHeight) {
      _lastHeight = value;
      _collider?.shape = CapsuleShape(
        radius: body.radius,
        halfHeight: value / 2 - body.radius,
      );
    }
  }

  @override
  void update(double deltaSeconds) => sync();
}
