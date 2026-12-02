import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/upper_return_lane.dart';
import 'package:premium_pinball/game/shooter_lane.dart';
import 'package:premium_pinball/game/table_data.dart';
import 'package:premium_pinball/game/pinball_game.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('nine individually routed shooter return channels stay separated', () {
    expect(UpperReturnLane.routes.length, 9);
    const lane = ShooterLane();
    expect(UpperReturnLane.entrance, Offset(lane.centerX, lane.exitY));
    final signatures = <String>{};
    for (final table in pinballTables) {
      final route = UpperReturnLane.routes[table.id]!;
      expect(route.first, UpperReturnLane.entrance);
      expect(route.last.dx, lessThan(328));
      // The elevated return rises from the tube, then feeds down and left.
      // The separate clearance test checks each outlet against actual hardware.
      expect(route[1].dx, lane.centerX);
      expect(route[1].dy, lessThan(lane.exitY));
      for (var i = 1; i < route.length; i++) {
        expect(route[i].dx, lessThanOrEqualTo(route[i - 1].dx));
        expect((route[i] - route[i - 1]).distance, greaterThan(0));
      }
      expect(signatures.add(route.join(' ; ')), isTrue, reason: table.id.name);
      expect(UpperReturnLane.length(table.id), greaterThan(60));
    }
  });

  test('qualifying pulls preserve strength and follow each outlet tangent', () {
    for (final route in UpperReturnLane.routes.entries) {
      final points = route.value;
      final end = points.last - points[points.length - 2];
      var previous = 0.0;
      for (final incoming in [260.0, 350.0, 500.0, 700.0, 950.0, 1220.0]) {
        final speed = UpperReturnLane.speedFor(Offset(0, -incoming));
        expect(speed, greaterThan(previous));
        expect(speed, lessThanOrEqualTo(incoming));
        final exit = UpperReturnLane.exitVelocity(route.key, speed);
        expect(exit.distance, closeTo(speed, 1e-8));
        expect((exit / speed - end / end.distance).distance, lessThan(1e-8));
        previous = speed;
      }
    }
  });

  test('legacy capture sensor matches the actual physical shooter exit', () {
    expect(UpperReturnLane.canCapture(
      previous: const Offset(352, 202),
      current: const Offset(352, 196),
      velocity: const Offset(0, -1000),
    ), isTrue);
    expect(UpperReturnLane.canCapture(
      previous: const Offset(352, 202),
      current: const Offset(352, 196),
      velocity: const Offset(0, -80),
    ), isFalse);
    expect(UpperReturnLane.canCapture(
      previous: const Offset(352, 196),
      current: const Offset(352, 202),
      velocity: const Offset(0, 700),
    ), isFalse);
  });

  test('all elevated return routes advance deterministically by arc-length', () {
    for (final table in pinballTables) {
      final route = UpperReturnLane.routes[table.id]!;
      for (final hz in <int>[30, 60, 120, 240]) {
        var distance = 0.0;
        UpperReturnStep? last;
        for (var i = 0; i < hz; i++) {
          last = UpperReturnLane.advance(table.id, distance, 1 / hz, 500);
          distance = last.distance;
          if (last.finished) break;
        }
        expect(last!.finished, isTrue, reason: '${table.id.name} at $hz Hz');
        expect(last.position, route.last);
        expect(distance, closeTo(UpperReturnLane.length(table.id), 1e-6));
      }
    }
  });

  for (final table in pinballTables) {
    test('${table.id.name} actual 100% plunger returns into the playable field', () {
      final game = PinballGame(table: table, onGameFinished: (_) {});
      game.debugInitializePhysics();
      game.launch(strength: 1);
      var sawGuide = false;
      for (var frame = 0; frame < 500; frame++) {
        game.debugStepPhysics(1 / 120);
        if (game.debugBallInUpperReturn) {
          sawGuide = true;
        } else if (sawGuide) {
          break;
        }
      }
      expect(sawGuide, isTrue, reason: table.title);
      expect(game.debugBallInUpperReturn, isFalse);
      expect(game.debugBallPositions.single, UpperReturnLane.routes[table.id]!.last);
      final velocity = game.debugBallVelocities.single;
      expect(velocity.dx, lessThan(0));
      expect(velocity.dy, greaterThan(0));
      game.hud.dispose();
      game.developerEvents.dispose();
    });
  }
}