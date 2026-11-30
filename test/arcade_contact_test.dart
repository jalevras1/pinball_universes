import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/arcade_contact.dart';

void main() {
  ArcadeContact? bumper(Offset from, Offset to, Offset velocity,
      {bool armed = true}) => resolvePopBumper(
        previous: from, current: to, velocity: velocity,
        center: Offset.zero, radius: 20, armed: armed,
      );

  test('fast ball cannot tunnel through a pop bumper', () {
    final hit = bumper(const Offset(-40, 0), const Offset(40, 0),
        const Offset(1600, 0))!;
    expect(hit.position.dx, closeTo(-20.02, 0.001));
    expect(hit.velocity.dx, lessThan(0));
    expect(hit.velocity.distance, lessThanOrEqualTo(1600));
    expect(hit.activated, isTrue);
  });

  test('grazing outside the bumper is not a collision', () {
    expect(bumper(const Offset(-40, 21), const Offset(40, 21),
        const Offset(1000, 0)), isNull);
  });

  test('separating overlap is corrected without energy or points', () {
    const velocity = Offset(220, 10);
    final hit = bumper(const Offset(18, 0), const Offset(19, 0), velocity)!;
    expect(hit.velocity, velocity);
    expect(hit.activated, isFalse);
    expect(hit.position.distance, greaterThan(20));
  });

  test('unarmed bumper bounces passively without firing again', () {
    final hit = bumper(const Offset(-25, 0), const Offset(-19, 0),
        const Offset(300, 0), armed: false)!;
    expect(hit.activated, isFalse);
    expect(hit.velocity.dx, closeTo(-264, 0.001));
  });

  test('an armed bumper fires only on a genuine inward impact', () {
    final hit = bumper(const Offset(-25, 0), const Offset(-19, 0),
        const Offset(300, 0))!;
    expect(hit.activated, isTrue);
    expect(hit.velocity.dx, closeTo(-534, 0.001));
  });

  bool powered(double previous, double lift, {bool pressed = true,
      Offset surface = const Offset(0, -500),
      Offset ball = const Offset(0, 300)}) => canPowerFlipper(
        pressed: pressed, previousLift: previous, lift: lift,
        ballVelocity: ball, surfaceVelocity: surface,
        normal: const Offset(0, -1),
      );

  test('rising flipper transfers power to an approaching ball', () {
    expect(powered(0.3, 0.4), isTrue);
  });

  test('held or returning flippers cannot repeatedly fire', () {
    expect(powered(1, 1), isFalse);
    expect(powered(0.8, 0.7), isFalse);
    expect(powered(0.3, 0.4, pressed: false), isFalse);
  });

  test('flipper cannot kick a ball faster than its approaching surface', () {
    expect(powered(0.3, 0.4, ball: const Offset(0, -700)), isFalse);
    expect(powered(0.3, 0.4, surface: const Offset(0, 500)), isFalse);
  });

  test('mirrored flipper impulses favor the playfield and cap speed', () {
    final left = flipperKick(const Offset(0, -450), true, 0.7);
    final right = flipperKick(const Offset(0, -450), false, 0.7);
    expect(left.dx, greaterThan(0));
    expect(left.dx, closeTo(-right.dx, 0.001));
    expect(left.dy, right.dy);
    expect(left.dy, lessThanOrEqualTo(-630));
    expect(flipperKick(const Offset(1500, -1500), true, 1).distance,
        lessThanOrEqualTo(1600.0001));
  });
}
