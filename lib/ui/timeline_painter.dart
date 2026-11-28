import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arq.dart';
import 'colors.dart';

class TimelinePainter extends CustomPainter {
  TimelinePainter(this.sim);
  final ArqSimulation sim;
  static const double scale = 40;
  static const double senderX = 76;
  static const double stroke = 24;

  List<Offset> _line(Transmission t, Size size) {
    final left = senderX;
    final right = math.max(left + 1, size.width - 38);
    final visibleEnd = math.min(t.droppedAt ?? t.end, sim.time);
    final progress = t.progressAt(visibleEnd);
    final startX = t.ack ? right : left;
    final endX = t.ack ? left : right;
    final nowY = size.height - 25;
    Offset point(double time, double progress) => Offset(
      startX + (endX - startX) * progress,
      nowY - (sim.time - time) * scale,
    );
    return [
      point(t.start, 0),
      for (final (time, progress) in t.positions)
        if (time < visibleEnd) point(time, progress),
      point(visibleEnd, progress),
    ];
  }

  Transmission? hitTestFrame(Offset point, Size size) {
    Transmission? closest;
    var closestDistance = 22.0;
    for (final t in sim.transmissions.reversed) {
      if (!t.activeAt(sim.time)) continue;
      final points = _line(t, size);
      for (var i = 1; i < points.length; i++) {
        final a = points[i - 1];
        final delta = points[i] - a;
        final length2 = delta.dx * delta.dx + delta.dy * delta.dy;
        final fraction = length2 == 0
            ? 0.0
            : (((point.dx - a.dx) * delta.dx + (point.dy - a.dy) * delta.dy) /
                      length2)
                  .clamp(0.0, 1.0);
        final distance = (point - (a + delta * fraction)).distance;
        if (distance <= closestDistance) {
          closest = t;
          closestDistance = distance;
        }
      }
    }
    return closest;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = const Color(0xffe7ebf3)
      ..strokeWidth = 1;
    final left = senderX;
    final right = math.max(left + 1, size.width - 38);
    canvas.drawLine(Offset(left, 0), Offset(left, size.height), linePaint);
    canvas.drawLine(Offset(right, 0), Offset(right, size.height), linePaint);
    final grid = Paint()
      ..color = const Color(0xfff1f3f8)
      ..strokeWidth = 1;
    final offset = (size.height - 25 - sim.time * scale) % (scale * 2);
    for (double y = offset; y < size.height; y += scale * 2) {
      canvas.drawLine(Offset(left, y), Offset(right, y), grid);
    }
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (final t in sim.transmissions) {
      if (t.start > sim.time) continue;
      final points = _line(t, size);
      final a = points.first;
      final b = points.last;
      if (a.dy < -40 && b.dy < -40) continue;
      final color = t.droppedAt != null
          ? const Color(0xffed8b56)
          : t.ack
          ? teal
          : blue;
      final paint = Paint()
        ..color = color.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      final path = Path()..moveTo(a.dx, a.dy);
      for (final point in points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, paint);
      canvas.drawCircle(b, stroke / 2, Paint()..color = color);
      if (t.droppedAt != null) {
        final cross = Paint()
          ..color = color
          ..strokeWidth = 2;
        canvas.drawLine(
          b + const Offset(-5, -5),
          b + const Offset(5, 5),
          cross,
        );
        canvas.drawLine(
          b + const Offset(-5, 5),
          b + const Offset(5, -5),
          cross,
        );
      }
      if ((b - a).distance > 25) {
        final midpoint = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
        final label =
            '${t.delayed ? '延迟 ' : ''}${t.ack
                ? t.nak
                      ? 'NAK '
                      : 'ACK '
                : t.repeat
                ? '重传 '
                : '帧 '}${t.sequence}';
        final text = TextPainter(
          text: TextSpan(
            text: label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              backgroundColor: Colors.white,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        text.paint(canvas, midpoint + const Offset(-10, -15));
      }
    }
    final remaining = sim.sender.deadlines.keys.toSet();
    for (final t in sim.transmissions.reversed) {
      if (t.ack || !remaining.remove(t.frame)) continue;
      final start = _line(t, size).first;
      final text = TextPainter(
        text: TextSpan(
          text:
              '${math.max(0, sim.sender.deadlines[t.frame]! - sim.time).toStringAsFixed(1)} s',
          style: const TextStyle(
            color: blue,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(
        canvas,
        Offset(left - text.width - 12, start.dy - text.height / 2),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant TimelinePainter oldDelegate) => true;
}
