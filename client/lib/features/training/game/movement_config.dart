/// Current training tuning in metres/seconds. Content can supply a different
/// profile without changing the motor or camera implementation.
final class MovementConfig {
  const MovementConfig({
    this.walkSpeed = 4.6,
    this.sprintSpeed = 7,
    this.crouchSpeed = 1.9,
    this.aimSpeed = 2.6,
    this.jumpSpeed = 7.2,
    this.gravity = 20,
    this.groundAcceleration = 12,
    this.airAcceleration = 1.5,
    this.groundFriction = 7,
    this.stopSpeed = 2,
    this.airSpeedCap = 1.1,
    this.crouchHeight = 1,
    this.crouchEyeHeight = .82,
    this.eyeResponse = 16,
    this.coyoteSeconds = .1,
    this.jumpBufferSeconds = .12,
    this.slideDuration = .8,
    this.slideCooldown = 1.35,
    this.slideMinSpeed = 3.5,
    this.slideSpeed = 9,
    this.slideDrag = 1.15,
    this.stepHeight = .28,
    this.maxSlopeDegrees = 50,
  }) : assert(walkSpeed > 0 && sprintSpeed >= walkSpeed),
       assert(crouchSpeed > 0 && aimSpeed > 0 && jumpSpeed > 0 && gravity > 0),
       assert(
         groundAcceleration > 0 && airAcceleration >= 0 && groundFriction >= 0,
       ),
       assert(stopSpeed >= 0 && airSpeedCap > 0),
       assert(crouchHeight > 0 && crouchHeight <= 1.75),
       assert(crouchEyeHeight > 0 && crouchEyeHeight < crouchHeight),
       assert(eyeResponse > 0 && coyoteSeconds >= 0 && jumpBufferSeconds >= 0),
       assert(slideDuration > 0 && slideCooldown >= slideDuration),
       assert(slideMinSpeed > 0 && slideSpeed > 0 && slideDrag >= 0),
       assert(stepHeight >= 0 && maxSlopeDegrees > 0 && maxSlopeDegrees < 90);

  final double walkSpeed,
      sprintSpeed,
      crouchSpeed,
      aimSpeed,
      jumpSpeed,
      gravity;
  final double groundAcceleration,
      airAcceleration,
      groundFriction,
      stopSpeed,
      airSpeedCap;
  final double crouchHeight,
      crouchEyeHeight,
      eyeResponse,
      coyoteSeconds,
      jumpBufferSeconds;
  final double slideDuration,
      slideCooldown,
      slideMinSpeed,
      slideSpeed,
      slideDrag;
  final double stepHeight, maxSlopeDegrees;
}
