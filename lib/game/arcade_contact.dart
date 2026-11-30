import 'dart:math' as math;
import 'dart:ui';

import 'swept_rail.dart';

double _dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;

class ArcadeContact {
  const ArcadeContact(this.position, this.velocity, this.activated);
  final Offset position;
  final Offset velocity;
  final bool activated;
}

/// A pop bumper is a circular collider plus a gated solenoid impulse.
/// Overlap recovery is not an impact and never earns points by itself.
ArcadeContact? resolvePopBumper({
  required Offset previous,
  required Offset current,
  required Offset velocity,
  required Offset center,
  required double radius,
  required bool armed,
}) => _resolveCircularContact(
  previous: previous, current: current, velocity: velocity,
  center: center, radius: radius, armed: armed,
  restitution: 0.88, activationSpeed: 25, poweredImpulse: 270,
);

/// Breakable targets are passive obstacles, not powered pop bumpers.
/// A weak brush or separating overlap never damages the target.
ArcadeContact? resolveDropTarget({
  required Offset previous,
  required Offset current,
  required Offset velocity,
  required Offset center,
  required double radius,
}) => _resolveCircularContact(
  previous: previous, current: current, velocity: velocity,
  center: center, radius: radius, armed: true,
  restitution: 0.68, activationSpeed: 70, poweredImpulse: 0,
);

ArcadeContact? _resolveCircularContact({
  required Offset previous,
  required Offset current,
  required Offset velocity,
  required Offset center,
  required double radius,
  required bool armed,
  required double restitution,
  required double activationSpeed,
  required double poweredImpulse,
}) {
  if (radius <= 0) return null;
  final hit = sweepRail(
    fromX: previous.dx, fromY: previous.dy,
    toX: current.dx, toY: current.dy,
    ax: center.dx, ay: center.dy, bx: center.dx, by: center.dy,
    radius: radius,
  );
  final delta = current - center;
  if (hit == null && delta.distance >= radius) return null;
  final normal = hit != null
      ? Offset(hit.normalX, hit.normalY)
      : delta.distance > 0.0001
          ? delta / delta.distance
          : (velocity.distance > 0.0001
              ? -velocity / velocity.distance
              : const Offset(0, -1));
  final incoming = _dot(velocity, normal);
  final contact = center + normal * (radius + 0.02);
  var result = velocity;
  if (incoming < 0) result -= normal * ((1 + restitution) * incoming);
  final activated = armed && incoming < -activationSpeed;
  if (activated) result += normal * poweredImpulse;
  final speed = result.distance;
  if (speed > 1600) result *= 1600 / speed;
  return ArcadeContact(contact, result, activated);
}

/// A held or returning paddle is a passive collider; only a rising stroke
/// can transfer powered energy. The paddle must approach the contact.
bool canPowerFlipper({
  required bool pressed,
  required double previousLift,
  required double lift,
  required Offset ballVelocity,
  required Offset surfaceVelocity,
  required Offset normal,
}) =>
    pressed && lift > previousLift + 0.000001 &&
    _dot(surfaceVelocity - ballVelocity, normal) > 0 &&
    _dot(surfaceVelocity, normal) > 0;

Offset flipperKick(Offset reflected, bool left, double leverage) {
  final lever = leverage.clamp(0.0, 1.0).toDouble();
  final result = Offset(
    reflected.dx + (left ? 1 : -1) * (60 + 100 * lever),
    -math.max(630.0, reflected.dy.abs() * 0.95 + 220 + 230 * lever),
  );
  return result.distance > 1600 ? result * (1600 / result.distance) : result;
}


/// Held paddles can cradle slow balls on their upper face. No snapping or
/// attraction: an actual incoming contact dissipates normal energy while
/// preserving most of the tangential motion along the illustrated paddle.
Offset cushionHeldFlipper(Offset incoming, Offset normal, double leverage) {
  final vn = _dot(incoming, normal);
  if (normal.dy > -0.45 || leverage < 0.08 || leverage > 0.92 ||
      vn >= 0 || -vn > 430) return incoming;
  final tangent = incoming - normal * vn;
  return tangent * 0.91 - normal * (vn * 0.10);
}

/// The powered stroke changes direction with the contact point. A heel shot
/// stays closer to vertical; a late tip shot travels farther across the board.
/// Keep the existing arcade strength envelope and cap total velocity.
Offset aimedFlipperKick(Offset reflected, bool left, double leverage) {
  final t = leverage.clamp(0.0, 1.0).toDouble();
  final angle = 0.06 + 0.48 * t;
  final strength = math.max(630.0, reflected.dy.abs() * 0.95 + 220 + 230 * t);
  final direction = Offset((left ? 1 : -1) * math.sin(angle), -math.cos(angle));
  final result = direction * strength + Offset(reflected.dx * 0.20, 0);
  return result.distance > 1600 ? result * (1600 / result.distance) : result;
}
