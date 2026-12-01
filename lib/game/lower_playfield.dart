import 'dart:math' as math;
import 'dart:ui';

/// Coordinates of the working lower cabinet, independent of painted artwork.
/// Each flipper's hinge determines its feed guide. The three drain openings
/// are real non-recoverable exits, not invisible collision obstacles.
class LowerPlayfield {
  const LowerPlayfield(this.leftPivot, this.rightPivot);

  final Offset leftPivot;
  final Offset rightPivot;

  static const double railHalfWidth = 1.8;
  static const double outlaneDrainY = 690;
  static const double centerDrainY = 745;
  static const Rect leftDrain = Rect.fromLTRB(31, outlaneDrainY, 75, 745);
  static const Rect rightDrain = Rect.fromLTRB(294, outlaneDrainY, 336, 745);
  static const Rect centerDrain = Rect.fromLTRB(75, 706, 294, 745);

  List<Offset> feedGuide(bool left) {
    final p = left ? leftPivot : rightPivot;
    final sign = left ? -1.0 : 1.0;
    final startX = left ? math.max(55.0, p.dx - 40)
        : math.min(310.0, p.dx + 40);
    return <Offset>[
      Offset(startX, p.dy - 36),
      p + Offset(sign * 14, -12),
      p + Offset(sign * 4, 3),
    ];
  }

  bool isDrain(Offset position) {
    if (position.dy > centerDrainY) return true;
    if (position.dy <= outlaneDrainY) return false;
    return position.dx < leftDrain.right ||
        (position.dx > rightDrain.left && position.dx < rightDrain.right);
  }
}
