import 'dart:math' as math;
import 'dart:ui';

/// Touch geometry for the original cabinet's physical plunger spring.
/// No opaque widget overlays the machine. A finger that starts inside this
/// invisible region owns ONLY the shooter; other fingers remain flippers.
class CabinetPlungerInput {
  const CabinetPlungerInput._();

  static const Rect hitZone = Rect.fromLTWH(335, 576, 52, 153);
  static const double boardWidth = 400;
  static const double boardHeight = 760;

  static double viewScale(double width, double height) {
    if (width <= 0 || height <= 0) return 1;
    return math.min(width / boardWidth, height / boardHeight);
  }

  static Offset toWorld(
    Offset viewportPoint, {
    required double viewWidth,
    required double viewHeight,
  }) {
    final scale = viewScale(viewWidth, viewHeight);
    return Offset(
      200 + (viewportPoint.dx - viewWidth / 2) / scale,
      380 + (viewportPoint.dy - viewHeight / 2) / scale,
    );
  }

  static bool hitWorld(Offset world) => hitZone.contains(world);

  static bool hitViewport(
    Offset viewportPoint, {
    required double viewWidth,
    required double viewHeight,
  }) => hitWorld(toWorld(
    viewportPoint, viewWidth: viewWidth, viewHeight: viewHeight,
  ));

  // Pointer drags in logical screen px become the SAME world pull distance
  // irrespective of Android display resolution and phone aspect ratio.
  static double pullFromDrag(
    double downInViewportPixels, {
    required double viewWidth,
    required double viewHeight,
  }) => math.max(0, downInViewportPixels) / viewScale(viewWidth, viewHeight);

  /// Keep the tap threshold physical, then scale the remaining stroke to
  /// the space under the grip. The cabinet edge is stable across viewports.
  static double mapPull(double distance, {
    required double available,
    required double minimum,
    required double full,
  }) {
    if (available <= minimum || !distance.isFinite) return 0;
    if (distance <= minimum || available >= full) return distance;
    final fraction = ((distance - minimum) / (available - minimum))
        .clamp(0.0, 1.0);
    return minimum + (full - minimum) * fraction;
  }
}
