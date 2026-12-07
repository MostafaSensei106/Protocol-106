import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../game/combat/combat_announcer.dart';
import '../../../widgets/game_button.dart';
import '../game/training_state.dart';

class CombatBanner extends StatefulWidget {
  const CombatBanner({super.key, required this.state});
  final TrainingState state;

  @override
  State<CombatBanner> createState() => _CombatBannerState();
}

class _CombatBannerState extends State<CombatBanner>
    with TickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 760),
  );
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat(reverse: true);

  late final Animation<double> _slam = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.68,
        end: 0.94,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 55,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.94,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 45,
    ),
  ]).animate(_enter);

  late final Animation<double> _wings = CurvedAnimation(
    parent: _enter,
    curve: const Interval(0.08, 0.58, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _shockwave = CurvedAnimation(
    parent: _enter,
    curve: const Interval(0.0, 0.72, curve: Curves.easeOut),
  );
  late final Animation<double> _sheen = CurvedAnimation(
    parent: _enter,
    curve: const Interval(0.18, 0.95, curve: Curves.easeInOut),
  );

  @override
  void initState() {
    super.initState();
    if (widget.state.bannerTime > 0) _enter.forward(from: 0);
  }

  @override
  void didUpdateWidget(CombatBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    final activeNow = widget.state.bannerTime > 0;
    final wasActive = oldWidget.state.bannerTime > 0;
    final triggered =
        activeNow &&
        (!wasActive ||
            widget.state.bannerSequence != oldWidget.state.bannerSequence ||
            widget.state.bannerTitle != oldWidget.state.bannerTitle);
    if (triggered) _enter.forward(from: 0);
  }

  @override
  void dispose() {
    _enter.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final visible = state.bannerTime > 0 && state.bannerTitle.isNotEmpty;
    final kind = _resolveKind(state);
    final style = _styleFor(kind, state);
    final maxDuration = state.roundBanner ? 5.0 : 2.6;
    final progress = (state.bannerTime / maxDuration).clamp(0.0, 1.0);

    return Positioned(
      top: MediaQuery.sizeOf(context).height * .12,
      left: 20,
      right: 20,
      child: IgnorePointer(
        child: Center(
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: visible ? 1 : 0,
            child: !visible
                ? const SizedBox.shrink()
                : AnimatedBuilder(
                    animation: Listenable.merge([_enter, _pulse]),
                    builder: (context, _) {
                      final pulse = _pulse.value;
                      final titleSpacing = 2.0 + (1 - _wings.value) * 5.0;
                      return ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: state.roundBanner ? 640 : 470,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Emblem stage with expanding shockwave & slam scale.
                            SizedBox(
                              width: 112,
                              height: 92,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  if (_shockwave.value < 1)
                                    Opacity(
                                      opacity: (1 - _shockwave.value) * 0.65,
                                      child: Container(
                                        width: 44 + _shockwave.value * 64,
                                        height: 44 + _shockwave.value * 64,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: style.primary,
                                            width: 2.2 * (1 - _shockwave.value),
                                          ),
                                        ),
                                      ),
                                    ),
                                  Container(
                                    width: 68 + pulse * 10,
                                    height: 68 + pulse * 10,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: style.primary.withValues(
                                            alpha: 0.28 + pulse * 0.14,
                                          ),
                                          blurRadius: 24,
                                          spreadRadius: 3,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Transform.scale(
                                    scale: _slam.value,
                                    child: CustomPaint(
                                      size: const Size(86, 86),
                                      painter: _KillEmblemPainter(
                                        kind: kind,
                                        primary: style.primary,
                                        secondary: style.secondary,
                                        pulse: pulse,
                                      ),
                                    ),
                                  ),
                                  if (state.bannerStreak >= 2 &&
                                      !state.roundBanner)
                                    Positioned(
                                      right: 4,
                                      bottom: 4,
                                      child: Transform.scale(
                                        scale: _wings.value.clamp(0.4, 1.0),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xf00c1318),
                                            border: Border.all(
                                              color: style.primary,
                                              width: 1.4,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              3,
                                            ),
                                          ),
                                          child: Text(
                                            '${state.bannerStreak}×',
                                            style: gameText(
                                              size: 11,
                                              color: style.secondary,
                                              weight: FontWeight.w900,
                                              spacing: 0.5,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            // Winged banner plate with sheen sweep and live decay bar.
                            Transform.scale(
                              scaleX: 0.72 + _wings.value * 0.28,
                              child: ClipRect(
                                child: Stack(
                                  children: [
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.fromLTRB(
                                        24,
                                        12,
                                        24,
                                        14,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            const Color(0x0010181d),
                                            const Color(0xe8131d24),
                                            const Color(0xf51c2931),
                                            const Color(0xe8131d24),
                                            const Color(0x0010181d),
                                          ],
                                          stops: const [
                                            0.0,
                                            0.14,
                                            0.5,
                                            0.86,
                                            1.0,
                                          ],
                                        ),
                                        border: Border(
                                          top: BorderSide(
                                            color: style.primary.withValues(
                                              alpha: 0.9,
                                            ),
                                            width: 2,
                                          ),
                                          bottom: BorderSide(
                                            color: style.primary.withValues(
                                              alpha: 0.35,
                                            ),
                                          ),
                                        ),
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            style.tag,
                                            style: gameText(
                                              size: 9,
                                              color: style.secondary,
                                              weight: FontWeight.w800,
                                              spacing: 2.6,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              state.bannerTitle,
                                              style: gameText(
                                                size: state.roundBanner
                                                    ? 28
                                                    : 25,
                                                color: style.primary,
                                                weight: FontWeight.w900,
                                                spacing: titleSpacing,
                                              ),
                                            ),
                                          ),
                                          if (state.bannerSubtitle.isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                top: 5,
                                              ),
                                              child: Text(
                                                state.bannerSubtitle,
                                                textAlign: TextAlign.center,
                                                style: gameText(
                                                  size: 10,
                                                  color: GameColors.ink
                                                      .withValues(alpha: 0.88),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    if (_sheen.value > 0 && _sheen.value < 1)
                                      Positioned.fill(
                                        child: FractionalTranslation(
                                          translation: Offset(
                                            (_sheen.value * 2.4) - 1.2,
                                            0,
                                          ),
                                          child: Container(
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                begin: Alignment.centerLeft,
                                                end: Alignment.centerRight,
                                                colors: [
                                                  const Color(0x00ffffff),
                                                  style.secondary.withValues(
                                                    alpha: 0.22,
                                                  ),
                                                  const Color(0x00ffffff),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    Positioned(
                                      left: 36,
                                      right: 36,
                                      bottom: 0,
                                      child: SizedBox(
                                        height: 2.5,
                                        child: Align(
                                          alignment: Alignment.center,
                                          child: FractionallySizedBox(
                                            widthFactor: progress,
                                            child: Container(
                                              color: style.primary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }

  Announcement _resolveKind(TrainingState state) {
    if (state.bannerKind case final kind?) return kind;
    return switch (state.bannerTitle) {
      'FIRST BLOOD' => Announcement.firstBlood,
      'DOUBLE KILL' => Announcement.doubleKill,
      'TRIPLE KILL' => Announcement.tripleKill,
      'MULTI KILL' => Announcement.multiKill,
      'RAMPAGE' => Announcement.rampage,
      'DOMINATING' => Announcement.dominating,
      'UNSTOPPABLE' => Announcement.unstoppable,
      'ANNIHILATION' => Announcement.annihilation,
      'ERADICATION' => Announcement.eradication,
      'GODLIKE' => Announcement.godlike,
      'COUNTER-TERRORISTS WIN' => Announcement.counterTerroristsWin,
      _ => Announcement.terroristsWin,
    };
  }

  ({Color primary, Color secondary, String tag}) _styleFor(
    Announcement kind,
    TrainingState state,
  ) => switch (kind) {
    Announcement.firstBlood => (
      primary: const Color(0xffff3b4e),
      secondary: const Color(0xffffc1c7),
      tag: 'FIRST STRIKE',
    ),
    Announcement.doubleKill => (
      primary: const Color(0xffffb838),
      secondary: const Color(0xfffff0ba),
      tag: '2× ELIMINATION',
    ),
    Announcement.tripleKill => (
      primary: const Color(0xffff6a2b),
      secondary: const Color(0xffffd352),
      tag: '3× STREAK',
    ),
    Announcement.multiKill => (
      primary: const Color(0xff3ce8d2),
      secondary: const Color(0xffd7fff8),
      tag: '4× MULTI KILL',
    ),
    Announcement.rampage => (
      primary: const Color(0xffff2e6e),
      secondary: const Color(0xffffd352),
      tag: '5× RAMPAGE',
    ),
    Announcement.dominating => (
      primary: const Color(0xffff5277),
      secondary: const Color(0xffffe2a8),
      tag: '6× DOMINATING',
    ),
    Announcement.unstoppable => (
      primary: const Color(0xffb56cff),
      secondary: const Color(0xff7ff4ff),
      tag: '7× UNSTOPPABLE',
    ),
    Announcement.annihilation => (
      primary: const Color(0xff52b8ff),
      secondary: const Color(0xffe0f6ff),
      tag: '8× ANNIHILATION',
    ),
    Announcement.eradication => (
      primary: const Color(0xff42f59b),
      secondary: const Color(0xffe6fff2),
      tag: '9× ERADICATION',
    ),
    Announcement.godlike => (
      primary: const Color(0xffffd84d),
      secondary: const Color(0xfffffbe0),
      tag: '${math.max(10, state.bannerStreak)}× OVERDRIVE',
    ),
    Announcement.terroristsWin => (
      primary: GameColors.accent,
      secondary: const Color(0xffffd352),
      tag: 'ROUND COMPLETE',
    ),
    Announcement.counterTerroristsWin => (
      primary: GameColors.teal,
      secondary: const Color(0xffd7fff8),
      tag: 'ROUND COMPLETE',
    ),
  };
}

class _KillEmblemPainter extends CustomPainter {
  _KillEmblemPainter({
    required this.kind,
    required this.primary,
    required this.secondary,
    required this.pulse,
  });

  final Announcement kind;
  final Color primary, secondary;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.42;

    final darkFill = Paint()..color = const Color(0xe80e161c);
    final fill = Paint()..color = primary;
    final highlight = Paint()..color = secondary;
    final stroke = Paint()
      ..color = primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeJoin = StrokeJoin.miter;
    final thinStroke = Paint()
      ..color = secondary.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    switch (kind) {
      case Announcement.firstBlood:
        _drawDiamond(canvas, c, r * 0.88, darkFill, stroke);
        // Crosshair ticks
        for (final angle in [0.0, math.pi / 2, math.pi, math.pi * 1.5]) {
          final dir = Offset(math.cos(angle), math.sin(angle));
          canvas.drawLine(c + dir * (r * 0.62), c + dir * (r * 1.08), stroke);
        }
        // Crimson blade / droplet core
        final drop = Path()
          ..moveTo(c.dx, c.dy - r * 0.48)
          ..quadraticBezierTo(
            c.dx + r * 0.34,
            c.dy + r * 0.08,
            c.dx,
            c.dy + r * 0.44,
          )
          ..quadraticBezierTo(
            c.dx - r * 0.34,
            c.dy + r * 0.08,
            c.dx,
            c.dy - r * 0.48,
          )
          ..close();
        canvas.drawPath(drop, fill);
        canvas.drawCircle(c + Offset(0, r * 0.08), r * 0.11, highlight);

      case Announcement.doubleKill:
        _drawOctagon(canvas, c, r * 0.84, darkFill, stroke);
        // Twin upward chevrons
        for (final dy in [-r * 0.18, r * 0.14]) {
          final chevron = Path()
            ..moveTo(c.dx - r * 0.44, c.dy + dy + r * 0.14)
            ..lineTo(c.dx, c.dy + dy - r * 0.24)
            ..lineTo(c.dx + r * 0.44, c.dy + dy + r * 0.14)
            ..lineTo(c.dx + r * 0.28, c.dy + dy + r * 0.24)
            ..lineTo(c.dx, c.dy + dy - r * 0.04)
            ..lineTo(c.dx - r * 0.28, c.dy + dy + r * 0.24)
            ..close();
          canvas.drawPath(chevron, dy < 0 ? highlight : fill);
        }
        // Flanking tally bars
        for (final side in [-1.0, 1.0]) {
          canvas.drawLine(
            c + Offset(side * r * 0.96, -r * 0.24),
            c + Offset(side * r * 0.96, r * 0.24),
            stroke,
          );
        }

      case Announcement.tripleKill:
        _drawHexagon(canvas, c, r * 0.88, darkFill, stroke);
        _drawHexagon(canvas, c, r * 0.68, null, thinStroke);
        // Three radiating blades
        for (final offset in [-r * 0.34, 0.0, r * 0.34]) {
          final tall = offset == 0 ? r * 0.52 : r * 0.36;
          final blade = Path()
            ..moveTo(c.dx + offset, c.dy - tall)
            ..lineTo(c.dx + offset + r * 0.13, c.dy + r * 0.26)
            ..lineTo(c.dx + offset, c.dy + r * 0.16)
            ..lineTo(c.dx + offset - r * 0.13, c.dy + r * 0.26)
            ..close();
          canvas.drawPath(blade, offset == 0 ? highlight : fill);
        }

      case Announcement.multiKill:
        // Swept quad-wing star crest
        _drawDiamond(canvas, c, r * 0.72, darkFill, stroke);
        final star = Path();
        for (var i = 0; i < 8; i++) {
          final angle = i * math.pi / 4 - math.pi / 2;
          final rad = i.isEven ? r * (0.98 + pulse * 0.05) : r * 0.36;
          final pt = c + Offset(math.cos(angle) * rad, math.sin(angle) * rad);
          if (i == 0) {
            star.moveTo(pt.dx, pt.dy);
          } else {
            star.lineTo(pt.dx, pt.dy);
          }
        }
        star.close();
        canvas.drawPath(star, fill);
        _drawDiamond(canvas, c, r * 0.34, darkFill, thinStroke);
        _drawDiamond(canvas, c, r * 0.16, highlight, null);

      case Announcement.rampage:
      case Announcement.dominating:
        // Serrated winged battle shield with crown spikes
        final wings = Path()
          ..moveTo(c.dx, c.dy + r * 0.68)
          ..lineTo(c.dx - r * 1.05, c.dy - r * 0.32)
          ..lineTo(c.dx - r * 0.62, c.dy - r * 0.22)
          ..lineTo(c.dx - r * 0.38, c.dy - r * 0.78)
          ..lineTo(c.dx, c.dy - r * 0.44)
          ..lineTo(c.dx + r * 0.38, c.dy - r * 0.78)
          ..lineTo(c.dx + r * 0.62, c.dy - r * 0.22)
          ..lineTo(c.dx + r * 1.05, c.dy - r * 0.32)
          ..close();
        canvas.drawPath(wings, darkFill);
        canvas.drawPath(wings, stroke);
        if (kind == Announcement.dominating) {
          _drawHexagon(canvas, c, r * 0.56, null, thinStroke);
        }
        final core = Path()
          ..moveTo(c.dx, c.dy - r * 0.42)
          ..lineTo(c.dx + r * 0.32, c.dy)
          ..lineTo(c.dx, c.dy + r * 0.44)
          ..lineTo(c.dx - r * 0.32, c.dy)
          ..close();
        canvas.drawPath(core, fill);
        canvas.drawCircle(c, r * 0.13, highlight);

      case Announcement.unstoppable:
      case Announcement.annihilation:
        // Broken orbital rings + piercing lightning spear (or cross-nova)
        final arcPaint = Paint()
          ..color = primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4;
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: r * 0.88),
          0.35,
          math.pi * 0.75,
          false,
          arcPaint,
        );
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: r * 0.88),
          math.pi + 0.35,
          math.pi * 0.75,
          false,
          arcPaint,
        );
        _drawHexagon(canvas, c, r * 0.62, darkFill, thinStroke);
        if (kind == Announcement.annihilation) {
          for (final a in [math.pi / 4, -math.pi / 4]) {
            final dir = Offset(math.cos(a), math.sin(a));
            canvas.drawLine(c - dir * (r * 0.68), c + dir * (r * 0.68), stroke);
          }
          _drawDiamond(canvas, c, r * 0.32, fill, highlight);
        } else {
          final bolt = Path()
            ..moveTo(c.dx + r * 0.14, c.dy - r * 0.78)
            ..lineTo(c.dx - r * 0.26, c.dy + r * 0.04)
            ..lineTo(c.dx + r * 0.04, c.dy + r * 0.04)
            ..lineTo(c.dx - r * 0.14, c.dy + r * 0.78)
            ..lineTo(c.dx + r * 0.28, c.dy - r * 0.06)
            ..lineTo(c.dx - r * 0.02, c.dy - r * 0.06)
            ..close();
          canvas.drawPath(bolt, highlight);
        }

      case Announcement.eradication:
      case Announcement.godlike:
        // Radiant sunburst rays + imperial winged halo + 3-spike crown
        for (var i = 0; i < 12; i++) {
          final a = i * math.pi / 6;
          final inner = r * 0.72;
          final outer = r * (i.isEven ? 1.08 + pulse * 0.06 : 0.9);
          canvas.drawLine(
            c + Offset(math.cos(a) * inner, math.sin(a) * inner),
            c + Offset(math.cos(a) * outer, math.sin(a) * outer),
            i.isEven ? stroke : thinStroke,
          );
        }
        _drawOctagon(canvas, c, r * 0.66, darkFill, stroke);
        final crown = Path()
          ..moveTo(c.dx - r * 0.38, c.dy + r * 0.24)
          ..lineTo(c.dx - r * 0.44, c.dy - r * 0.22)
          ..lineTo(c.dx - r * 0.18, c.dy + r * 0.02)
          ..lineTo(c.dx, c.dy - r * 0.42)
          ..lineTo(c.dx + r * 0.18, c.dy + r * 0.02)
          ..lineTo(c.dx + r * 0.44, c.dy - r * 0.22)
          ..lineTo(c.dx + r * 0.38, c.dy + r * 0.24)
          ..close();
        canvas.drawPath(crown, fill);
        canvas.drawPath(crown, thinStroke);
        canvas.drawCircle(c + Offset(0, r * 0.08), r * 0.1, highlight);

      case Announcement.terroristsWin:
      case Announcement.counterTerroristsWin:
        final shield = Path()
          ..moveTo(c.dx, c.dy - r * 0.92)
          ..lineTo(c.dx + r * 0.78, c.dy - r * 0.56)
          ..lineTo(c.dx + r * 0.64, c.dy + r * 0.26)
          ..lineTo(c.dx, c.dy + r * 0.92)
          ..lineTo(c.dx - r * 0.64, c.dy + r * 0.26)
          ..lineTo(c.dx - r * 0.78, c.dy - r * 0.56)
          ..close();
        canvas.drawPath(shield, darkFill);
        canvas.drawPath(shield, stroke);
        final mark = Path()
          ..moveTo(c.dx - r * 0.36, c.dy - r * 0.14)
          ..lineTo(c.dx, c.dy + r * 0.36)
          ..lineTo(c.dx + r * 0.36, c.dy - r * 0.14)
          ..lineTo(c.dx + r * 0.2, c.dy - r * 0.28)
          ..lineTo(c.dx, c.dy + r * 0.06)
          ..lineTo(c.dx - r * 0.2, c.dy - r * 0.28)
          ..close();
        canvas.drawPath(mark, highlight);
    }
  }

  void _drawDiamond(
    Canvas canvas,
    Offset c,
    double radius,
    Paint? fill,
    Paint? stroke,
  ) {
    final path = Path()
      ..moveTo(c.dx, c.dy - radius)
      ..lineTo(c.dx + radius, c.dy)
      ..lineTo(c.dx, c.dy + radius)
      ..lineTo(c.dx - radius, c.dy)
      ..close();
    if (fill != null) canvas.drawPath(path, fill);
    if (stroke != null) canvas.drawPath(path, stroke);
  }

  void _drawHexagon(
    Canvas canvas,
    Offset c,
    double radius,
    Paint? fill,
    Paint? stroke,
  ) => _drawPolygon(canvas, c, radius, 6, -math.pi / 2, fill, stroke);

  void _drawOctagon(
    Canvas canvas,
    Offset c,
    double radius,
    Paint? fill,
    Paint? stroke,
  ) => _drawPolygon(canvas, c, radius, 8, math.pi / 8, fill, stroke);

  void _drawPolygon(
    Canvas canvas,
    Offset c,
    double radius,
    int sides,
    double startAngle,
    Paint? fill,
    Paint? stroke,
  ) {
    final path = Path();
    for (var i = 0; i < sides; i++) {
      final a = startAngle + i * 2 * math.pi / sides;
      final pt = c + Offset(math.cos(a) * radius, math.sin(a) * radius);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    if (fill != null) canvas.drawPath(path, fill);
    if (stroke != null) canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(_KillEmblemPainter oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.primary != primary ||
      (oldDelegate.pulse - pulse).abs() > 0.02;
}
