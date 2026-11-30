import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/multiball_contact.dart';

MultiballContact? collide(Offset a0, Offset b0, Offset a1, Offset b1,
    Offset av, Offset bv) => resolveBallPair(
      firstPrevious: a0, secondPrevious: b0,
      firstPosition: a1, secondPosition: b1,
      firstVelocity: av, secondVelocity: bv, diameter: 15,
    );

void main() {
  test('head-on fast balls cannot pass through one another', () {
    final result = collide(
      const Offset(-12, 0), const Offset(12, 0),
      const Offset(12, 0), const Offset(-12, 0),
      const Offset(1440, 0), const Offset(-1440, 0),
    )!;
    expect(result.firstVelocity.dx, closeTo(-1324.8, 0.001));
    expect(result.secondVelocity.dx, closeTo(1324.8, 0.001));
    expect(result.firstPosition.dx, lessThan(result.secondPosition.dx));
    expect((result.secondPosition - result.firstPosition).distance,
        greaterThan(15));
  });

  test('stationary second ball receives momentum with no energy gain', () {
    const first = Offset(500, 0);
    const second = Offset.zero;
    final result = collide(
      const Offset(-20, 0), Offset.zero,
      const Offset(-10, 0), Offset.zero, first, second,
    )!;
    expect(result.firstVelocity.dx, closeTo(20, 0.001));
    expect(result.secondVelocity.dx, closeTo(480, 0.001));
    expect(result.firstVelocity + result.secondVelocity, first + second);
    expect(result.firstVelocity.distanceSquared +
        result.secondVelocity.distanceSquared, lessThan(first.distanceSquared));
  });

  test('separating overlap is corrected with no impulse', () {
    const a = Offset(-100, 0);
    const b = Offset(100, 0);
    final result = collide(
      const Offset(-4, 0), const Offset(4, 0),
      const Offset(-5, 0), const Offset(5, 0), a, b,
    )!;
    expect(result.impulse, 0);
    expect(result.firstVelocity, a);
    expect(result.secondVelocity, b);
    expect((result.secondPosition - result.firstPosition).distance,
        greaterThan(15));
  });

  test('parallel trajectories outside contact radius do not collide', () {
    expect(collide(Offset.zero, const Offset(0, 20),
      const Offset(10, 0), const Offset(10, 20),
      const Offset(600, 0), const Offset(600, 0)), isNull);
  });

  test('coincident stationary balls separate deterministically', () {
    final result = collide(Offset.zero, Offset.zero, Offset.zero,
        Offset.zero, Offset.zero, Offset.zero)!;
    expect(result.impulse, 0);
    expect(result.firstVelocity, Offset.zero);
    expect(result.secondVelocity, Offset.zero);
    expect(result.firstPosition + result.secondPosition, Offset.zero);
    expect((result.secondPosition - result.firstPosition).distance,
        greaterThan(15));
  });

  test('oblique contact preserves tangential momentum', () {
    final result = collide(
      const Offset(-8, 0), const Offset(8, 0),
      const Offset(-6, 0), const Offset(6, 0),
      const Offset(300, 80), const Offset(-100, -40),
    )!;
    expect(result.firstVelocity.dy, 80);
    expect(result.secondVelocity.dy, -40);
    expect(result.firstVelocity.dx + result.secondVelocity.dx,
        closeTo(200, 0.001));
  });
}
