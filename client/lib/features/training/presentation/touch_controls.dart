// Flutter's bundled icon font is used without a Material widget dependency.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../widgets/game_button.dart';

class TouchControls extends StatefulWidget {
  const TouchControls({
    super.key,
    required this.onMove,
    required this.onLook,
    required this.onFire,
    required this.onAim,
    required this.onCrouch,
    required this.onJump,
    required this.onReload,
    this.onFlash,
    this.onSmoke,
    required this.onPickUp,
    required this.onDrop,
    required this.onSwitchWeapon,
    required this.onSlide,
    required this.onSprint,
  });
  final void Function(double strafe, double forward) onMove;
  final ValueChanged<Offset> onLook;
  final ValueChanged<bool> onFire, onAim, onCrouch;
  final VoidCallback onJump,
      onReload,
      onPickUp,
      onDrop,
      onSwitchWeapon,
      onSlide;
  final ValueChanged<bool> onSprint;
  final VoidCallback? onFlash, onSmoke;
  @override
  State<TouchControls> createState() => _TouchControlsState();
}

class _TouchControlsState extends State<TouchControls> {
  Offset _stick = Offset.zero;
  int? _movePointer;

  void _move(Offset local) {
    final delta = local - const Offset(60, 60);
    final value = delta.distance > 42 ? delta / delta.distance * 42 : delta;
    setState(() => _stick = value);
    widget.onMove(value.dx / 42, -value.dy / 42);
  }

  void _release() {
    _movePointer = null;
    setState(() => _stick = Offset.zero);
    widget.onMove(0, 0);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final portrait = constraints.maxWidth < 540;
        return Stack(
          children: [
            Positioned.fill(
              left: constraints.maxWidth * .38,
              top: 56,
              bottom: 56,
              child: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerMove: (event) => widget.onLook(event.delta),
              ),
            ),
            Positioned(
              left: 16,
              bottom: 64,
              child: Semantics(
                label: 'Movement joystick',
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (event) {
                    if (_movePointer != null) return;
                    _movePointer = event.pointer;
                    _move(event.localPosition);
                  },
                  onPointerMove: (event) {
                    if (_movePointer == event.pointer) {
                      _move(event.localPosition);
                    }
                  },
                  onPointerUp: (event) {
                    if (_movePointer == event.pointer) _release();
                  },
                  onPointerCancel: (event) {
                    if (_movePointer == event.pointer) _release();
                  },
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0x2410191e),
                      border: Border.all(color: const Color(0x66edf0e7)),
                    ),
                    child: Center(
                      child: Transform.translate(
                        offset: _stick,
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: const Color(0x66edf0e7),
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xb3edf0e7)),
                          ),
                          child: const Icon(
                            Icons.open_with,
                            size: 22,
                            color: GameColors.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 50,
              bottom: 194,
              child: _TouchAction(
                label: 'Sprint',
                icon: Icons.directions_run,
                onHold: widget.onSprint,
              ),
            ),
            Positioned(
              left: portrait ? 16 : 148,
              bottom: portrait ? 258 : 68,
              child: _TouchAction(
                label: 'Slide',
                icon: Icons.airline_seat_legroom_extra,
                onTap: widget.onSlide,
              ),
            ),
            Positioned(
              left: portrait ? 16 : 148,
              bottom: portrait ? 318 : 128,
              child: _TouchAction(
                label: 'Pick up',
                icon: Icons.pan_tool_alt_outlined,
                onTap: widget.onPickUp,
              ),
            ),
            Positioned(
              left: portrait ? 76 : 208,
              bottom: portrait ? 318 : 128,
              child: _TouchAction(
                label: 'Drop',
                icon: Icons.file_download_outlined,
                onTap: widget.onDrop,
              ),
            ),
            Positioned(
              right: 72,
              bottom: 128,
              child: _TouchAction(
                label: 'Fire weapon',
                caption: 'FIRE',
                icon: Icons.my_location,
                size: 80,
                primary: true,
                onHold: widget.onFire,
                onLook: widget.onLook,
              ),
            ),
            Positioned(
              right: portrait ? 96 : 168,
              bottom: portrait ? 234 : 172,
              child: _TouchAction(
                label: 'Aim',
                icon: Icons.center_focus_strong,
                onHold: widget.onAim,
              ),
            ),
            Positioned(
              right: 10,
              bottom: 198,
              child: _TouchAction(
                label: 'Jump',
                icon: Icons.arrow_upward,
                onTap: widget.onJump,
              ),
            ),
            Positioned(
              right: 10,
              bottom: 68,
              child: _TouchAction(
                label: 'Crouch',
                icon: Icons.accessibility_new,
                onHold: widget.onCrouch,
              ),
            ),
            Positioned(
              right: 74,
              bottom: 64,
              child: _TouchAction(
                label: 'Reload',
                icon: Icons.refresh,
                onTap: widget.onReload,
              ),
            ),
            Positioned(
              right: 138,
              bottom: 64,
              child: _TouchAction(
                label: 'Switch weapon',
                caption: 'SWAP',
                icon: Icons.swap_horiz,
                onTap: widget.onSwitchWeapon,
              ),
            ),
            if (widget.onFlash != null)
              Positioned(
                right: portrait ? 10 : 204,
                bottom: portrait ? 318 : 64,
                child: _TouchAction(
                  label: 'Flash',
                  icon: Icons.flash_on,
                  onTap: widget.onFlash,
                ),
              ),
            if (widget.onSmoke != null)
              Positioned(
                right: portrait ? 10 : 264,
                bottom: portrait ? 258 : 64,
                child: _TouchAction(
                  label: 'Smoke',
                  icon: Icons.cloud_outlined,
                  onTap: widget.onSmoke,
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _TouchAction extends StatefulWidget {
  const _TouchAction({
    required this.label,
    required this.icon,
    this.caption,
    this.size = 52,
    this.primary = false,
    this.onTap,
    this.onHold,
    this.onLook,
  });
  final String label;
  final String? caption;
  final IconData icon;
  final double size;
  final bool primary;
  final VoidCallback? onTap;
  final ValueChanged<bool>? onHold;
  final ValueChanged<Offset>? onLook;

  @override
  State<_TouchAction> createState() => _TouchActionState();
}

class _TouchActionState extends State<_TouchAction> {
  int? _pointer;
  bool get _pressed => _pointer != null;

  void _end(PointerEvent event, {bool cancelled = false}) {
    if (_pointer != event.pointer) return;
    setState(() => _pointer = null);
    widget.onHold?.call(false);
    if (!cancelled) widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    excludeSemantics: true,
    button: true,
    child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) {
        if (_pressed) return;
        setState(() => _pointer = event.pointer);
        widget.onHold?.call(true);
      },
      onPointerMove: (event) {
        if (_pointer == event.pointer) widget.onLook?.call(event.delta);
      },
      onPointerUp: _end,
      onPointerCancel: (event) => _end(event, cancelled: true),
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _pressed
              ? const Color(0xaa77c8b4)
              : widget.primary
              ? const Color(0x66ff7548)
              : const Color(0x5510191e),
          border: Border.all(
            color: _pressed
                ? GameColors.teal
                : widget.primary
                ? GameColors.accent
                : const Color(0x88edf0e7),
            width: widget.primary ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              widget.icon,
              size: widget.primary ? 32 : 23,
              color: GameColors.ink,
            ),
            if (widget.caption != null)
              Text(
                widget.caption!,
                style: gameText(size: 8, weight: FontWeight.w700),
              ),
          ],
        ),
      ),
    ),
  );
}
