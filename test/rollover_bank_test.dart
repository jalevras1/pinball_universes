import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/pinball_game.dart';
import 'package:premium_pinball/game/rollover_bank.dart';
import 'package:premium_pinball/game/table_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const s = RolloverSwitch(Offset(100, 100));
  test('interpolates crossing instead of using frame endpoint', () {
    expect(s.crossed(const Offset(80, 90), const Offset(120, 110)), isTrue);
    expect(s.crossed(const Offset(50, 90), const Offset(100, 110)), isFalse);
    expect(s.crossed(const Offset(100, 110), const Offset(100, 90)), isTrue);
  });
  test('exact endpoint counts once and stationary ball cannot trigger', () {
    expect(s.crossed(const Offset(100, 90), s.center), isTrue);
    expect(s.crossed(s.center, const Offset(100, 110)), isFalse);
    expect(s.crossed(s.center, s.center), isFalse);
  });
  for (final table in pinballTables) {
    test('${table.id.name}: all three distinct switches complete the bank', () {
      final bank = RolloverBank(table.id);
      RolloverAward? cross(int i, double now) {
        final c = bank.switches[i].center;
        return bank.cross(i, c - const Offset(0, 8),
            c + const Offset(0, 8), now);
      }
      expect(bank.litCount, 0);
      expect(cross(0, 1)?.points, 150);
      expect(cross(0, 1.2), isNull);
      expect(cross(1, 2)?.points, 150);
      final award = cross(2, 3)!;
      expect(award.completed, isTrue);
      expect(award.points, 1650);
      expect(bank.completedBanks, 1);
      expect(bank.tick(4.4), isFalse);
      expect(cross(2, 4.4), isNull);
      expect(bank.tick(4.5), isTrue);
      expect(bank.litCount, 0);
      expect(cross(2, 4.6)?.points, 150);
      bank.reset();
      expect(bank.completedBanks, 0);
      expect(bank.litCount, 0);
    });
  }
  test('actual solver crossing lights a switch without bouncing the ball', () {
    final game = PinballGame(table: tableById(PinballTableId.astralOrrery),
        onGameFinished: (_) {});
    game.debugInitializePhysics();
    final c = game.debugRolloverBank.switches[1].center;
    game.debugPlaceBall(c - const Offset(0, 3), const Offset(0, 500));
    game.debugStepPhysics(1 / 120);
    expect(game.debugRolloverBank.isLit(1), isTrue);
    expect(game.hud.value.score, 150);
    expect(game.debugBallVelocities.single.dy, greaterThan(0));
    game.hud.dispose();
    game.developerEvents.dispose();
  });
}
