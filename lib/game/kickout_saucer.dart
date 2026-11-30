import 'dart:ui';

import 'swept_rail.dart';
import 'table_data.dart';

/// A recessed mechanical saucer captures a moderate-speed ball, then a
/// solenoid returns the same ball to the lower playfield.
class KickoutSaucer {
  const KickoutSaucer(this.center, this.exitVelocity);
  final Offset center;
  final Offset exitVelocity;
  static const double mouthRadius = 10;
  static const double holdSeconds = 0.65;
  static const double cooldownSeconds = 1.25;
  static const int points = 800;

  bool canCapture({
    required Offset previous,
    required Offset current,
    required Offset velocity,
    required double cooldown,
    required bool occupied,
  }) {
    if (occupied || cooldown > 0 ||
        velocity.distance < 75 || velocity.distance > 520) return false;
    final hit = sweepRail(
      fromX: previous.dx, fromY: previous.dy,
      toX: current.dx, toY: current.dy,
      ax: center.dx, ay: center.dy, bx: center.dx, by: center.dy,
      radius: mouthRadius,
    );
    if (hit == null) return false;
    return velocity.dx * hit.normalX + velocity.dy * hit.normalY < -30;
  }

  static KickoutSaucer? forBoard(PinballTableId id) => switch (id) {
    PinballTableId.moonfallSanctuary =>
      const KickoutSaucer(Offset(260, 470), Offset(65, 350)),
    PinballTableId.reactorRush =>
      const KickoutSaucer(Offset(260, 490), Offset(55, 340)),
    _ => null,
  };
}
