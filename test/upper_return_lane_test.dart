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
      expect(route.last.dy, lessThan(205));
      expect(route.every((p) => p.dy < 205 && p.dx >= 250 && p.dx <= 362), isTrue);
      expect(signatures.add(route.join(' ; ')), isTrue, reason: table.id.name);
      expect(UpperReturnLane.length(table.id), greaterThan(60));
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
      var entered = false;
      for (var i = 0; i < 500 && !entered; i++) {
        game.debugStepPhysics(1 / 120);
        for (final position in game.debugBallPositions) {
          if (position.dx < 328.5 && position.dy < 205) entered = true;
        }
      }
      expect(entered, isTrue, reason: table.title);
      game.hud.dispose();
      game.developerEvents.dispose();
    });
  }
}