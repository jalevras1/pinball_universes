import 'dart:math' as math;
import 'dart:ui';

import 'rollover_bank.dart';
import 'table_data.dart';

/// A freely rotating plate on a horizontal axle. Crossing the plate
/// transfers momentum; actual completed revolutions close scoring switches.
class SpinnerTarget {
  SpinnerTarget(this.center);
  final Offset center;
  static const double halfWidth = 16;
  static const int pointsPerTurn = 100;
  static const double minimumSpeed = 140;
  static const double drag = 3.8;
  static const double stopSpeed = 1.5;
  static const double tau = 2 * math.pi;
  double angle = 0;
  double angularVelocity = 0;
  double _travel = 0;
  double _lastStrike = -100;
  int turns = 0;

  bool strike(Offset previous, Offset current, Offset velocity, double now) {
    if (now - _lastStrike < 0.12 || velocity.dy.abs() < minimumSpeed ||
        (current.dy - previous.dy) * velocity.dy <= 0 ||
        !RolloverSwitch(center, halfWidth: halfWidth).crossed(previous, current)) {
      return false;
    }
    _lastStrike = now;
    angularVelocity = (angularVelocity + velocity.dy * 0.065)
        .clamp(-80.0, 80.0).toDouble();
    return true;
  }

  /// Analytic drag integration keeps the same rotation at different frame
  /// rates. No timer-based free points: only real angular travel is counted.
  int advance(double dt) {
    if (!dt.isFinite || dt <= 0 || angularVelocity.abs() <= stopSpeed) {
      return 0;
    }
    final speed = angularVelocity.abs();
    final duration = math.min(dt, math.log(speed / stopSpeed) / drag);
    final decay = math.exp(-drag * duration);
    final rotation = angularVelocity * (1 - decay) / drag;
    angularVelocity = duration < dt ? 0 : angularVelocity * decay;
    if (angularVelocity.abs() <= stopSpeed + 0.000001) angularVelocity = 0;
    angle = (angle + rotation) % tau;
    _travel += rotation.abs();
    final completed = (_travel / tau).floor();
    _travel -= completed * tau;
    turns += completed;
    return completed;
  }

  void stop() {
    angularVelocity = 0;
    _travel = 0;
  }

  void reset() {
    stop();
    angle = 0;
    turns = 0;
    _lastStrike = -100;
  }

  /// Candidate locations selected against existing guide, bumper, target
  /// and passage-mouth geometry. Each universe receives one spinner table.
  static SpinnerTarget? forBoard(PinballTableId id) => switch (id) {
    PinballTableId.nebulaTempest => SpinnerTarget(const Offset(200, 480)),
    PinballTableId.circuitVelocity => SpinnerTarget(const Offset(190, 480)),
    PinballTableId.grandMechanism => SpinnerTarget(const Offset(210, 490)),
    _ => null,
  };
}
