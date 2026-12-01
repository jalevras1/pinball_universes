import 'dart:math' as math;
import 'dart:ui';

import 'table_data.dart';

/// The plunger launches ONLY straight up x=352 and exits at y=198. The
/// first return-rail waypoint is at that EXACT location (no snap/teleport).
/// A powered ball then enters
/// the upper channel (which is visible on the approved machine artwork),
/// follows a distinct raised route for its own machine, and is released into
/// free play to the left of the physical shooter divider.
///
/// This is a continuously sampled ball path, not a teleport or fake score.
/// Raised-channel travel bypasses all lower-deck colliders until discharge.
class UpperReturnLane {
  const UpperReturnLane._();

  static const entrance = Offset(352, 198);
  static const minEntranceVelocityY = -260.0;
  static const minSpeed = 240.0;
  static const maxSpeed = 560.0;

  static const Map<PinballTableId, List<Offset>> routes =
      <PinballTableId, List<Offset>>{
    PinballTableId.astralOrrery: [
      Offset(352, 198), Offset(352, 190), Offset(352, 182), Offset(348, 169), Offset(339, 156),
      Offset(323, 144), Offset(298, 140), Offset(276, 158),
    ],
    PinballTableId.moonfallSanctuary: [
      Offset(352, 198), Offset(352, 190), Offset(352, 182), Offset(345, 172), Offset(332, 157),
      Offset(310, 156), Offset(289, 169), Offset(266, 187),
    ],
    PinballTableId.nebulaTempest: [
      Offset(352, 198), Offset(352, 190), Offset(352, 182), Offset(345, 169), Offset(329, 152),
      Offset(307, 146), Offset(281, 158), Offset(259, 177),
    ],
    PinballTableId.circuitVelocity: [
      Offset(352, 198), Offset(352, 190), Offset(352, 182), Offset(347, 166), Offset(334, 152),
      Offset(313, 147), Offset(287, 158), Offset(264, 179),
    ],
    PinballTableId.quantumGrid: [
      Offset(352, 198), Offset(352, 190), Offset(352, 182), Offset(347, 172), Offset(336, 162),
      Offset(316, 151), Offset(293, 149), Offset(268, 165),
    ],
    PinballTableId.reactorRush: [
      Offset(352, 198), Offset(352, 190), Offset(352, 182), Offset(348, 170), Offset(334, 160),
      Offset(315, 148), Offset(294, 153), Offset(274, 169),
    ],
    PinballTableId.grandMechanism: [
      Offset(352, 198), Offset(352, 190), Offset(352, 182), Offset(347, 170), Offset(332, 161),
      Offset(314, 149), Offset(296, 151), Offset(278, 167),
    ],
    PinballTableId.chronoCitadel: [
      Offset(352, 198), Offset(352, 190), Offset(352, 182), Offset(346, 172), Offset(328, 158),
      Offset(311, 153), Offset(287, 158), Offset(273, 179),
    ],
    PinballTableId.brassLabyrinth: [
      Offset(352, 198), Offset(352, 190), Offset(352, 182), Offset(345, 173), Offset(325, 163),
      Offset(304, 155), Offset(283, 164), Offset(266, 180),
    ],
  };

  static bool canCapture({
    required Offset previous,
    required Offset current,
    required Offset velocity,
  }) =>
      previous.dy >= entrance.dy &&
      current.dy <= entrance.dy &&
      current.dx >= 343 && current.dx <= 362 &&
      velocity.dy < minEntranceVelocityY;

  static double speedFor(Offset incomingVelocity) =>
      (minSpeed + (-incomingVelocity.dy + minEntranceVelocityY) * 0.30)
          .clamp(minSpeed, maxSpeed).toDouble();

  static double length(PinballTableId id) {
    final path = routes[id]!;
    var total = 0.0;
    for (var i = 1; i < path.length; i++) {
      total += (path[i] - path[i - 1]).distance;
    }
    return total;
  }

  static UpperReturnStep advance(
      PinballTableId id, double previousDistance, double deltaTime,
      double travelSpeed) {
    final route = routes[id]!;
    final maximum = length(id);
    final next = math.min(maximum,
        math.max(0.0, previousDistance) + math.max(0.0, deltaTime) * travelSpeed);
    if (next >= maximum) {
      return UpperReturnStep(maximum, route.last, true);
    }
    var covered = 0.0;
    for (var i = 1; i < route.length; i++) {
      final a = route[i - 1], b = route[i];
      final segmentLength = (b - a).distance;
      if (covered + segmentLength >= next) {
        final t = segmentLength <= 1e-8 ? 0.0 :
            ((next - covered) / segmentLength).clamp(0.0, 1.0).toDouble();
        return UpperReturnStep(next, Offset.lerp(a, b, t)!, false);
      }
      covered += segmentLength;
    }
    return UpperReturnStep(maximum, route.last, true);
  }

  static Offset exitVelocity(PinballTableId id, double speed) {
    final route = routes[id]!;
    final outlet = route.last - route[route.length - 2];
    return outlet / outlet.distance * speed;
  }
}

class UpperReturnStep {
  const UpperReturnStep(this.distance, this.position, this.finished);
  final double distance;
  final Offset position;
  final bool finished;
}