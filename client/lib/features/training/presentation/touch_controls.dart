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
  void _move(Offset local) {
    final d = local - const Offset(60, 60);
    final length = d.distance;
    final v = length > 45 ? d / length * 45 : d;
    setState(() => _stick = v);
    widget.onMove(v.dx / 45, -v.dy / 45);
  }

  void _release() {
    setState(() => _stick = Offset.zero);
    widget.onMove(0, 0);
  }

  Widget _holdButton(String label, ValueChanged<bool> onChanged) => Listener(
    onPointerDown: (_) => onChanged(true),
    onPointerUp: (_) => onChanged(false),
    onPointerCancel: (_) => onChanged(false),
    child: GameButton(label: label, compact: true, onPressed: () {}),
  );

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(
        left: 170,
        bottom: 125,
        child: Column(
          children: [
            Listener(
              onPointerDown: (_) => widget.onSprint(true),
              onPointerUp: (_) => widget.onSprint(false),
              onPointerCancel: (_) => widget.onSprint(false),
              child: GameButton(
                label: 'SPRINT',
                compact: true,
                onPressed: () {},
              ),
            ),
            const SizedBox(height: 8),
            GameButton(
              label: 'SLIDE',
              compact: true,
              onPressed: widget.onSlide,
            ),
            const SizedBox(height: 8),
            GameButton(
              label: 'F  TAKE',
              compact: true,
              onPressed: widget.onPickUp,
            ),
            const SizedBox(height: 8),
            GameButton(
              label: 'G  DROP',
              compact: true,
              onPressed: widget.onDrop,
            ),
            const SizedBox(height: 8),
            GameButton(
              label: 'SWITCH',
              compact: true,
              onPressed: widget.onSwitchWeapon,
            ),
          ],
        ),
      ),

      Positioned(
        top: 90,
        right: 0,
        bottom: 185,
        left: MediaQuery.sizeOf(context).width * 0.4,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onPanUpdate: (event) => widget.onLook(event.delta),
        ),
      ),
      Positioned(
        left: 28,
        bottom: 120,
        child: Semantics(
          label: 'Movement joystick',
          child: GestureDetector(
            onPanStart: (event) => _move(event.localPosition),
            onPanUpdate: (event) => _move(event.localPosition),
            onPanEnd: (_) => _release(),
            onPanCancel: _release,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x3310191e),
                border: Border.all(color: GameColors.muted),
              ),
              child: Center(
                child: Transform.translate(
                  offset: _stick,
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      color: Color(0x9977c8b4),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      Positioned(
        right: 130,
        bottom: 125,
        child: Column(
          children: [
            if (widget.onFlash != null)
              GameButton(
                label: 'FLASH',
                compact: true,
                onPressed: widget.onFlash!,
              ),
            if (widget.onSmoke != null)
              GameButton(
                label: 'SMOKE',
                compact: true,
                onPressed: widget.onSmoke!,
              ),
            _holdButton('AIM', widget.onAim),
            const SizedBox(height: 12),
            _holdButton('CROUCH', widget.onCrouch),
          ],
        ),
      ),
      Positioned(
        right: 28,
        bottom: 125,
        child: Column(
          children: [
            GameButton(label: 'JUMP', compact: true, onPressed: widget.onJump),
            const SizedBox(height: 14),
            Listener(
              onPointerDown: (_) => widget.onFire(true),
              onPointerUp: (_) => widget.onFire(false),
              onPointerCancel: (_) => widget.onFire(false),
              child: Semantics(
                label: 'Fire weapon',
                button: true,
                child: Container(
                  width: 80,
                  height: 80,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xaaff7548),
                    shape: BoxShape.circle,
                    border: Border.all(color: GameColors.accent),
                  ),
                  child: Text('FIRE', style: gameText(weight: FontWeight.w800)),
                ),
              ),
            ),
            const SizedBox(height: 14),
            GameButton(
              label: 'RELOAD',
              compact: true,
              onPressed: widget.onReload,
            ),
          ],
        ),
      ),
    ],
  );
}
