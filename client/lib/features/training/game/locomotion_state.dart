import 'obstacle_traversal.dart';

/// Ground/air is independent of combat and equipment. Presentation reads this
/// after the motor resolves collisions, rather than guessing from input keys.
enum LocomotionDomain { grounded, airborne, traversal }

enum LocomotionState {
  idle,
  walking,
  sprinting,
  crouching,
  sliding,
  jumping,
  falling,
  landing,
  mantling,
  vaulting,
}

final class LocomotionMachine {
  LocomotionState _state = LocomotionState.idle;
  LocomotionState get state => _state;
  LocomotionDomain get domain => switch (state) {
    LocomotionState.jumping ||
    LocomotionState.falling => LocomotionDomain.airborne,
    LocomotionState.mantling ||
    LocomotionState.vaulting => LocomotionDomain.traversal,
    _ => LocomotionDomain.grounded,
  };

  void resolve({
    required bool grounded,
    required bool wasGrounded,
    required bool crouching,
    required bool sliding,
    required bool sprinting,
    required double speed,
    required double verticalSpeed,
  }) {
    _state = !grounded
        ? (verticalSpeed > 0
              ? LocomotionState.jumping
              : LocomotionState.falling)
        : sliding
        ? LocomotionState.sliding
        : crouching
        ? LocomotionState.crouching
        : !wasGrounded
        ? LocomotionState.landing
        : speed < .1
        ? LocomotionState.idle
        : sprinting
        ? LocomotionState.sprinting
        : LocomotionState.walking;
  }

  void traverse(
    TraversalKind kind, {
    required bool active,
    required bool grounded,
  }) {
    _state = active
        ? (kind == TraversalKind.mantle
              ? LocomotionState.mantling
              : LocomotionState.vaulting)
        : grounded
        ? LocomotionState.landing
        : LocomotionState.falling;
  }

  void reset() => _state = LocomotionState.idle;
}
