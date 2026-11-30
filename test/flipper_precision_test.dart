import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/arcade_contact.dart';

void main() {
  const up = Offset(0, -1);
  test('slow incoming ball can settle onto held upper paddle', () {
    final result = cushionHeldFlipper(const Offset(100, 200), up, 0.5);
    expect(result.dx, closeTo(91, 0.001));
    expect(result.dy, closeTo(-20, 0.001));
    expect(result.distance, lessThan(224));
  });

  test('cushion does not attract departing balls', () {
    const departing = Offset(80, -20);
    expect(cushionHeldFlipper(departing, up, 0.5), departing);
  });

  test('strong hits and underside contacts cannot be artificially trapped', () {
    const fast = Offset(80, 600);
    const under = Offset(80, -100);
    expect(cushionHeldFlipper(fast, up, 0.5), fast);
    expect(cushionHeldFlipper(under, const Offset(0, 1), 0.5), under);
  });

  test('paddle endpoints do not create invisible ball traps', () {
    const incoming = Offset(80, 100);
    expect(cushionHeldFlipper(incoming, up, 0), incoming);
    expect(cushionHeldFlipper(incoming, up, 1), incoming);
  });

  test('tip and heel shots differ in aim', () {
    const incoming = Offset(0, -400);
    final heel = aimedFlipperKick(incoming, true, 0.1);
    final tip = aimedFlipperKick(incoming, true, 0.9);
    expect(tip.dx / -tip.dy, greaterThan(heel.dx / -heel.dy));
    expect(heel.dy, lessThan(0));
    expect(tip.dy, lessThan(0));
  });

  test('aim mirrors across left and right paddles and respects speed cap', () {
    for (final t in [0.0, 0.5, 1.0]) {
      final left = aimedFlipperKick(const Offset(100, -1400), true, t);
      final right = aimedFlipperKick(const Offset(-100, -1400), false, t);
      expect(left.dx, closeTo(-right.dx, 0.001));
      expect(left.dy, closeTo(right.dy, 0.001));
      expect(left.distance, lessThanOrEqualTo(1600.0001));
    }
  });
}
