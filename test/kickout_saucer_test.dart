import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/kickout_saucer.dart';
import 'package:premium_pinball/game/pinball_game.dart';
import 'package:premium_pinball/game/table_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const saucer = KickoutSaucer(Offset.zero, Offset(60, 350));

  bool enter(double speed, {bool occupied = false, double cooldown = 0,
      double x = 0}) => saucer.canCapture(
        previous: Offset(x, -12), current: Offset(x, -8),
        velocity: Offset(0, speed), cooldown: cooldown, occupied: occupied);

  test('moderate inward shot captures while fast, weak and off-axis shots pass', () {
    expect(enter(320), isTrue);
    expect(enter(600), isFalse);
    expect(enter(50), isFalse);
    expect(enter(320, x: 11), isFalse);
    expect(enter(-320), isFalse);
  });

  test('occupied saucer and kickout cooldown reject repeat capture', () {
    expect(enter(320, occupied: true), isFalse);
    expect(enter(320, cooldown: 0.1), isFalse);
    expect(saucer.canCapture(previous: Offset.zero,
        current: const Offset(0, 4), velocity: const Offset(0, 320),
        cooldown: 0, occupied: false), isFalse);
  });

  test('only selected machines have saucers', () {
    expect(pinballTables.where((t) => KickoutSaucer.forBoard(t.id) != null)
        .map((t) => t.id), [
      PinballTableId.moonfallSanctuary, PinballTableId.reactorRush,
    ]);
  });

  for (final table in pinballTables.where(
      (t) => KickoutSaucer.forBoard(t.id) != null)) {
    test('${table.id.name}: captured ball is retained and released exactly once', () {
      final game = PinballGame(table: table, onGameFinished: (_) {});
      game.debugInitializePhysics();
      final s = game.debugSaucer!;
      game.debugPlaceBall(s.center - const Offset(0, 12),
          const Offset(0, 400));
      game.debugStepPhysics(1 / 120);
      expect(game.debugBallInSaucer, isTrue);
      expect(game.debugBallPositions.single, s.center);
      expect(game.debugBallVelocities.single, Offset.zero);
      expect(game.hud.value.score, KickoutSaucer.points);
      for (var i = 0; i < 60; i++) {
        game.debugStepPhysics(1 / 120);
      }
      expect(game.debugBallInSaucer, isTrue);
      for (var i = 0; i < 30 && game.debugBallInSaucer; i++) {
        game.debugStepPhysics(1 / 120);
      }
      expect(game.debugBallInSaucer, isFalse);
      expect(game.debugBallVelocities.single, s.exitVelocity);
      expect(game.hud.value.score, KickoutSaucer.points);
      game.debugStepPhysics(1 / 120);
      expect(game.debugBallPositions.single.dy, greaterThan(s.center.dy));
      expect(game.debugBallInSaucer, isFalse);
      game.hud.dispose();
      game.developerEvents.dispose();
    });
  }
}
