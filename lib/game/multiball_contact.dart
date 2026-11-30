import 'dart:ui';

import 'swept_rail.dart';

double _dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;

class MultiballContact {
  const MultiballContact(this.firstPosition, this.secondPosition,
      this.firstVelocity, this.secondVelocity, this.impulse);
  final Offset firstPosition;
  final Offset secondPosition;
  final Offset firstVelocity;
  final Offset secondVelocity;
  final double impulse;
}

/// Equal-mass steel balls on the same deck. A relative-motion sweep catches
/// head-on crossings even when neither endpoint overlaps. The normal
/// impulse conserves momentum; tangential velocity is unchanged.
MultiballContact? resolveBallPair({
  required Offset firstPrevious,
  required Offset secondPrevious,
  required Offset firstPosition,
  required Offset secondPosition,
  required Offset firstVelocity,
  required Offset secondVelocity,
  required double diameter,
}) {
  if (diameter <= 0) return null;
  final from = secondPrevious - firstPrevious;
  final to = secondPosition - firstPosition;
  final hit = sweepRail(
    fromX: from.dx, fromY: from.dy, toX: to.dx, toY: to.dy,
    ax: 0, ay: 0, bx: 0, by: 0, radius: diameter,
  );
  final distance = to.distance;
  if (hit == null && distance >= diameter) return null;
  final relativeVelocity = secondVelocity - firstVelocity;
  final normal = hit != null
      ? Offset(hit.normalX, hit.normalY)
      : distance > 0.000001
          ? to / distance
          : relativeVelocity.distance > 0.000001
              ? -relativeVelocity / relativeVelocity.distance
              : const Offset(1, 0);
  final closing = _dot(relativeVelocity, normal);
  // Only approaching balls exchange momentum, never separating overlaps.
  final impulse = closing < 0 ? -closing * 0.96 : 0.0;
  final midpoint = hit == null
      ? (firstPosition + secondPosition) / 2
      : (Offset.lerp(firstPrevious, firstPosition, hit.fraction)! +
         Offset.lerp(secondPrevious, secondPosition, hit.fraction)!) / 2;
  final offset = normal * (diameter / 2 + 0.01);
  return MultiballContact(midpoint - offset, midpoint + offset,
      firstVelocity - normal * impulse,
      secondVelocity + normal * impulse, impulse);
}
