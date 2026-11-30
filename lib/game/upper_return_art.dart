import 'dart:ui';

import 'table_data.dart';
import 'upper_return_lane.dart';

/// Draws a short, physically grounded return chute over the exact same
/// centerline used by the launch ball solver. No physics-only invisible
/// bend and no floating decorative overlay disconnected from the ball.
class UpperReturnArt {
  const UpperReturnArt._();

  static void draw(
    Canvas canvas,
    PinballTableInfo table, {
    required bool carryingBall,
  }) {
    final points = UpperReturnLane.routes[table.id]!;
    if (points.length < 2) return;
    final track = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      track.lineTo(p.dx, p.dy);
    }
    final Color rim;
    final Color wall;
    final Color channel;
    final Color glint;
    switch (table.universe) {
      case PinballUniverseId.celestial:
        rim = const Color(0xFFE1B96D); // match gilded star-ramp trim
        wall = const Color(0xFF13264A);
        channel = const Color(0xFF347CB2);
        glint = const Color(0xFFB6E8FF);
        break;
      case PinballUniverseId.neon:
        rim = const Color(0xFF2A536E);
        wall = const Color(0xFF0A152C);
        channel = const Color(0xFF137EA9);
        glint = const Color(0xFF6DFBFF);
        break;
      case PinballUniverseId.clockwork:
        rim = const Color(0xFFCB9253);
        wall = const Color(0xFF3B2118);
        channel = const Color(0xFF815135);
        glint = const Color(0xFFFFDB91);
        break;
    }

    void stripe(Color color, double width, {double opacity = 1}) {
      canvas.drawPath(
        track,
        Paint()
          ..color = color.withValues(alpha: opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // Each layer is a narrow structural material; the art underneath remains
    // visible. The curved path is physically IDENTICAL to the ball path.
    stripe(const Color(0xFF03050C), 17, opacity: 0.66);
    stripe(rim, 13, opacity: 0.93);
    stripe(wall, 10);
    stripe(channel, 7.6);
    stripe(glint, 1.7, opacity: carryingBall ? 0.88 : 0.43);

    // Beveled inlet: clearly shows where the plunger tube meets the ramp.
    final inlet = points.first;
    canvas.drawCircle(inlet, 8.8, Paint()..color = rim);
    canvas.drawCircle(inlet, 6.5, Paint()..color = wall);
    canvas.drawCircle(inlet, 3.5,
        Paint()..color = glint.withValues(alpha: carryingBall ? 0.78 : 0.40));

    // A short termination bridge, not a target or a scoring collider.
    final out = points.last;
    canvas.drawCircle(out, 7.4, Paint()..color = rim);
    canvas.drawCircle(out, 5.5, Paint()..color = channel);
    canvas.drawCircle(out, 2, Paint()..color = glint);
  }
}
