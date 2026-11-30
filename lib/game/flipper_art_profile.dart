import 'dart:math' as math;
import 'dart:ui';

import 'approved_board_geometry.dart';
import 'table_data.dart';

/// Premium flippers are cut directly from each approved machine cover.
/// The original baked paddles are erased from the gameplay-only backplate;
/// selection artwork remains untouched. Resting sprites reproduce the exact
/// source image pixels, and hinge rotation matches the physics collider.
class FlipperArtProfile {
  const FlipperArtProfile({
    required this.leftPivotPx,
    required this.leftTipPx,
    required this.rightPivotPx,
    required this.rightTipPx,
    required this.leftCropPx,
    required this.rightCropPx,
  });

  final Offset leftPivotPx;
  final Offset leftTipPx;
  final Offset rightPivotPx;
  final Offset rightTipPx;
  final Rect leftCropPx;
  final Rect rightCropPx;

  Offset get leftPivot =>
      ApprovedArtworkCatalog.sourcePixelToWorld(leftPivotPx.dx, leftPivotPx.dy);
  Offset get rightPivot =>
      ApprovedArtworkCatalog.sourcePixelToWorld(rightPivotPx.dx, rightPivotPx.dy);
  Offset get leftTip =>
      ApprovedArtworkCatalog.sourcePixelToWorld(leftTipPx.dx, leftTipPx.dy);
  Offset get rightTip =>
      ApprovedArtworkCatalog.sourcePixelToWorld(rightTipPx.dx, rightTipPx.dy);
  double get leftLength => (leftTip - leftPivot).distance;
  double get rightLength => (rightTip - rightPivot).distance;
  double get leftAngle => math.atan2(
      leftTip.dy - leftPivot.dy, leftTip.dx - leftPivot.dx);
  double get rightAngle => math.atan2(
      rightTip.dy - rightPivot.dy, rightPivot.dx - rightTip.dx);
  Rect get leftWorldRect => _map(leftCropPx);
  Rect get rightWorldRect => _map(rightCropPx);

  static Rect _map(Rect pixels) {
    const box = ApprovedArtworkCatalog.imageDrawRect;
    return Rect.fromLTWH(
      box.left + pixels.left * box.width / 1024,
      box.top + pixels.top * box.height / 1536,
      pixels.width * box.width / 1024,
      pixels.height * box.height / 1536,
    );
  }

  static FlipperArtProfile forUniverse(PinballUniverseId universe) =>
      switch (universe) {
        PinballUniverseId.celestial => const FlipperArtProfile(
          leftPivotPx: Offset(252, 1264),
          leftTipPx: Offset(389, 1323),
          rightPivotPx: Offset(697, 1265),
          rightTipPx: Offset(563, 1323),
          leftCropPx: Rect.fromLTWH(199, 1211, 241, 163),
          rightCropPx: Rect.fromLTWH(513, 1212, 238, 162),
        ),
        PinballUniverseId.neon => const FlipperArtProfile(
          leftPivotPx: Offset(249, 1286),
          leftTipPx: Offset(407, 1360),
          rightPivotPx: Offset(760, 1286),
          rightTipPx: Offset(606, 1360),
          leftCropPx: Rect.fromLTWH(190, 1227, 274, 190),
          rightCropPx: Rect.fromLTWH(550, 1227, 270, 190),
        ),
        PinballUniverseId.clockwork => const FlipperArtProfile(
          leftPivotPx: Offset(293, 1280),
          leftTipPx: Offset(440, 1340),
          rightPivotPx: Offset(731, 1280),
          rightTipPx: Offset(582, 1340),
          leftCropPx: Rect.fromLTWH(237, 1224, 257, 170),
          rightCropPx: Rect.fromLTWH(529, 1224, 259, 170),
        ),
      };
}
