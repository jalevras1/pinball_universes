import 'dart:math' as math;
import 'dart:ui';

import 'approved_board_geometry.dart';
import 'table_data.dart';

/// Source-art-traced elevated return ramps. Artwork (1024 x 1536) is the
/// source of truth, converted by the same transform used for the backplate.
/// Unlike a decorative ramp, a captured ball follows a continuous upper
/// lane, ignores colliders underneath, and returns to normal gravity at exit.
class ArtworkRamp {
  ArtworkRamp({
    required this.id,
    required this.title,
    required this.sourcePoints,
    required this.award,
    required this.exitVelocity,
  }) : centerline = List<Offset>.unmodifiable(sourcePoints
            .map((p) => ApprovedArtworkCatalog.sourcePixelToWorld(p.dx, p.dy))) {
    _distances = <double>[0];
    for (var i = 1; i < centerline.length; i++) {
      _distances.add(_distances.last +
          (centerline[i] - centerline[i - 1]).distance);
    }
  }

  final String id;
  final String title;
  final List<Offset> sourcePoints;
  final List<Offset> centerline;
  final int award;
  final Offset exitVelocity;
  late final List<double> _distances;
  static const double entranceRadius = 19;
  static const double minUpwardVelocity = 95;
  static const double travelSpeed = 315;
  static const double recaptureCooldown = 1.35;

  Offset get entrance => centerline.first;
  Offset get exit => centerline.last;
  double get length => _distances.last;

  bool canCapture({
    required Offset previous,
    required Offset current,
    required Offset velocity,
    required double cooldown,
  }) {
    if (cooldown > 0 || velocity.dy > -minUpwardVelocity) return false;
    // Swept entrance sensor, so even a fast upward shot cannot skip its mouth.
    final v = current - previous;
    final size = v.dx * v.dx + v.dy * v.dy;
    if (size < 1e-9) return false;
    final toward = entrance - previous;
    final along = toward.dx * v.dx + toward.dy * v.dy;
    // Passing near an entrance from its back side or moving away from it
    // cannot magnetically pull the ball into the elevated route.
    if (along < 0) return false;
    final tangent = centerline[1] - entrance;
    if (velocity.dx * tangent.dx + velocity.dy * tangent.dy <= 0) {
      return false;
    }
    final t = (along / size).clamp(0.0, 1.0).toDouble();
    final nearest = previous + v * t;
    return (nearest - entrance).distance <= entranceRadius;
  }

  ArtworkRampFrame advance(double traveled, double dt) {
    if (dt < 0 || !dt.isFinite || traveled < 0) {
      throw ArgumentError('Invalid upper ramp time/distance');
    }
    final distance = math.min(length, traveled + travelSpeed * dt);
    if (distance >= length) {
      return ArtworkRampFrame(length, exit, true);
    }
    var upper = 1;
    while (upper < _distances.length - 1 &&
        _distances[upper] < distance) {
      upper++;
    }
    final start = _distances[upper - 1];
    final span = _distances[upper] - start;
    final ratio = span < 1e-8 ? 1.0 : (distance - start) / span;
    return ArtworkRampFrame(distance,
        Offset.lerp(centerline[upper - 1], centerline[upper], ratio)!, false);
  }
}

class ArtworkRampFrame {
  const ArtworkRampFrame(this.distance, this.position, this.finished);
  final double distance;
  final Offset position;
  final bool finished;
}

/// Each board selects tracks matched to its existing source cover image.
/// Within a universe the cover art is currently shared, so the pictured
/// ramp paths stay in the same exact positions; scoring is board-specific.
/// The independently traced bumpers/rails remain unique on all 9 boards.
class ArtworkRampNetwork {
  ArtworkRampNetwork._();

  static Offset _p(double x, double y) => Offset(x, y);

  // Curves manually traced from the *approved* illustrated machine art.
  // No new cyan pipes, rails or mirrored placeholder tracks are painted.
  static final Map<PinballUniverseId, List<List<Offset>>> sourcePaths = {
    PinballUniverseId.celestial: [
      [_p(150, 726),_p(120, 652),_p(146, 562),_p(211, 484),
       _p(250, 413),_p(250, 351),_p(200, 301),_p(143, 272),
       _p(135, 209),_p(177, 158),_p(245, 139)],
      [_p(791, 616),_p(822, 549),_p(883, 473),_p(921, 385),
       _p(913, 302),_p(873, 242),_p(805, 217),_p(741, 254),
       _p(693, 335)],
    ],
    PinballUniverseId.neon: [
      [_p(335, 502),_p(263, 462),_p(199, 410),_p(144, 334),
       _p(111, 256),_p(126, 191),_p(183, 147),_p(244, 135)],
      [_p(690, 514),_p(766, 463),_p(828, 398),_p(882, 317),
       _p(877, 245),_p(831, 177),_p(755, 133),_p(699, 141)],
    ],
    PinballUniverseId.clockwork: [
      [_p(309, 570),_p(238, 535),_p(184, 487),_p(174, 425),
       _p(224, 365),_p(247, 308),_p(217, 255),_p(155, 213),
       _p(173, 157),_p(225, 130)],
      [_p(786, 616),_p(856, 565),_p(879, 503),_p(842, 448),
       _p(792, 381),_p(780, 304),_p(829, 251),_p(878, 202),
       _p(830, 148)],
    ],
  };

  static final Map<PinballTableId, List<ArtworkRamp>> _byTable = {
    for (final table in pinballTables)
      table.id: [
        for (var i = 0; i < 2; i++)
          ArtworkRamp(
            id: '${table.id.name}_${i == 0 ? 'left' : 'right'}',
            title: i == 0 ? 'LEFT RAMP' : 'RIGHT RAMP',
            sourcePoints: sourcePaths[table.universe]![i],
            award: 550 + 200 * i + (table.variant * 50),
            exitVelocity: Offset(i == 0 ? 145 : -145, 235),
          ),
      ],
  };

  static List<ArtworkRamp> forTable(PinballTableId id) => _byTable[id]!;
}
