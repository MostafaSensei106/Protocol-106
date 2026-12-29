import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../../../widgets/game_button.dart';
import '../game/facility_layout.dart';
import '../game/campus_traversal_run.dart';

class CampusOverview extends StatelessWidget {
  const CampusOverview({
    super.key,
    required this.position,
    required this.yaw,
    required this.course,
    this.compact = false,
  });
  final vm.Vector3 position;
  final double yaw;
  final CampusTraversalRun course;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final area = CampusPlan.areaAt(position);
    final route = area?.code == 'E5';
    final hint = route && course.running
        ? 'CHECKPOINT ${course.completed + 1}/${CampusTraversalRun.checkpoints.length}  ${course.elapsed.toStringAsFixed(1)}s'
        : route && course.result != null
        ? 'FINISHED ${course.result!.toStringAsFixed(1)}s / BEST ${course.best!.toStringAsFixed(1)}s'
        : area?.hint ?? 'Follow the marked roads between training sectors';
    return IgnorePointer(
      child: Container(
        width: compact ? 128 : 184,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xc4121c24),
          border: Border.all(color: const Color(0x405c7481)),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'PROTOCOL / CAMPUS 106',
              style: gameText(size: compact ? 8 : 10, color: GameColors.muted),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: compact ? 122 : 164,
              width: double.infinity,
              child: CustomPaint(
                painter: _CampusMapPainter(position.clone(), yaw),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              area == null ? 'CONNECTOR ROAD' : '${area.code} / ${area.name}',
              style: gameText(
                size: compact ? 9 : 11,
                weight: FontWeight.w700,
                color: area == null ? GameColors.teal : Color(area.color),
              ),
            ),
            if (!compact) ...[
              const SizedBox(height: 4),
              Text(
                hint,
                maxLines: 3,
                style: gameText(size: 9, color: const Color(0xffaabcc5)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CampusMapPainter extends CustomPainter {
  _CampusMapPainter(this.position, this.yaw);
  final vm.Vector3 position;
  final double yaw;
  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / 140, size.height / 200);
    final width = 132 * scale, height = 191 * scale;
    final origin = Offset((size.width - width) / 2, (size.height - height) / 2);
    Offset at(double x, double z) =>
        origin + Offset((x + 22) * scale, (118 - z) * scale);
    Rect rect(double x, double z, double w, double d) =>
        Rect.fromPoints(at(x - w / 2, z + d / 2), at(x + w / 2, z - d / 2));
    canvas.drawRect(
      Rect.fromLTWH(origin.dx, origin.dy, width, height),
      Paint()..color = const Color(0xff182a32),
    );
    for (final road in CampusPlan.roads) {
      canvas.drawRect(
        rect(road.x, road.z, road.width, road.depth),
        Paint()..color = const Color(0xff425963),
      );
    }
    for (final area in [...CampusPlan.areas, CampusPlan.depot]) {
      final box = rect(area.x, area.z, area.width - 3, area.depth - 3);
      canvas.drawRect(
        box,
        Paint()..color = Color(area.color).withValues(alpha: .13),
      );
      canvas.drawRect(
        box,
        Paint()
          ..color = Color(area.color).withValues(alpha: .65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .7,
      );
      final label = TextPainter(
        text: TextSpan(
          text: area.code,
          style: TextStyle(
            fontFamily: 'Barlow',
            fontSize: 8,
            fontWeight: FontWeight.w700,
            color: Color(area.color),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(
        canvas,
        box.center - Offset(label.width / 2, label.height / 2),
      );
    }
    final point = at(position.x, position.z),
        dir = Offset(math.sin(yaw), -math.cos(yaw));
    final side = Offset(-dir.dy, dir.dx);
    final arrow = Path()
      ..moveTo((point + dir * 6).dx, (point + dir * 6).dy)
      ..lineTo((point - dir * 3 + side * 3).dx, (point - dir * 3 + side * 3).dy)
      ..lineTo((point - dir * 3 - side * 3).dx, (point - dir * 3 - side * 3).dy)
      ..close();
    canvas.drawCircle(point, 7, Paint()..color = const Color(0x404fe0ce));
    canvas.drawPath(arrow, Paint()..color = const Color(0xffed7970));
  }

  @override
  bool shouldRepaint(covariant _CampusMapPainter old) =>
      old.position != position || old.yaw != yaw;
}
