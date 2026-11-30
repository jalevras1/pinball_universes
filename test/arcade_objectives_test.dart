import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/arcade_objectives.dart';
import 'package:premium_pinball/game/pinball_game.dart';
import 'package:premium_pinball/game/developer_scenarios.dart';
import 'package:premium_pinball/game/table_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('all 9 machines have their own three art-matched breakable targets', () {
    final keys = <String>{};
    for (final board in pinballTables) {
      final objective = ArcadeObjectives(board);
      expect(objective.targets, hasLength(3));
      final coords = objective.targets.map((t) =>
          '${t.center.dx.toStringAsFixed(3)},${t.center.dy.toStringAsFixed(3)}')
          .join('|');
      expect(keys.add(coords), isTrue,
          reason: '${board.id.name} must not reuse another bank layout');
      for (final target in objective.targets) {
        expect(target.center.dx, inInclusiveRange(40, 333));
        expect(target.center.dy, inInclusiveRange(100, 660));
      }
      expect(objective.brokenCount, 0);
      expect(objective.hudLabel, contains('BANK 0/3'));
    }
  });

  test('two physical impacts break a target; cooldown blocks duplicate frames', () {
    final bank = ArcadeObjectives(pinballTables.first);
    final first = bank.hitTarget(0, 1.0);
    expect(first, isNotNull);
    expect(first!.points, 150);
    expect(bank.healthAt(0), 1);
    expect(bank.hitTarget(0, 1.05), isNull);
    expect(bank.healthAt(0), 1);
    final second = bank.hitTarget(0, 1.3);
    expect(second!.points, 650);
    expect(bank.healthAt(0), 0);
    expect(bank.hitTarget(0, 1.6), isNull);
  });

  test('distinct target hits within four seconds score timed combos', () {
    final bank = ArcadeObjectives(pinballTables.first);
    expect(bank.hitTarget(0, 0)!.points, 150);
    expect(bank.hitTarget(1, 0.3)!.points, 300);
    expect(bank.combo, 2);
    expect(bank.hitTarget(2, 0.6)!.points, 450);
    expect(bank.combo, 3);
    expect(bank.hitTarget(2, 5.0)!.points, 650);
    expect(bank.combo, 1);
  });

  test('bank only lights jackpot after all six real target hits', () {
    final bank = ArcadeObjectives(pinballTables.first);
    for (var i = 0; i < 5; i++) {
      final award = bank.hitTarget(i % 3, i * 0.3);
      expect(award, isNotNull);
      expect(bank.jackpotLit, isFalse);
    }
    final last = bank.hitTarget(2, 1.7)!;
    expect(bank.brokenCount, 3);
    expect(bank.jackpotLit, isTrue);
    expect(last.points, greaterThan(3000));
    expect(last.label, contains('BANK CLEARED'));
    expect(bank.tick(8.0), isFalse);
    expect(bank.tick(8.8), isTrue);
    expect(bank.brokenCount, 0);
    expect(bank.jackpotLit, isTrue);
  });

  test('opposite ramp chain earns progressive jackpot only when lit', () {
    final bank = ArcadeObjectives(pinballTables.first);
    expect(bank.rampExit(0, 0), isNull);
    expect(bank.rampExit(0, 2.0), isNull);
    expect(bank.rampExit(1, 3.0)!.points, 2200);
    for (var i = 0; i < 6; i++) {
      bank.hitTarget(i % 3, 10.0 + i * 0.3);
    }
    expect(bank.jackpotLit, isTrue);
    expect(bank.rampExit(1, 13.6), isNull);
    expect(bank.rampExit(0, 14.0)!.points, 6000);
    expect(bank.jackpotLit, isFalse);
    expect(bank.jackpotsCollected, 1);
    expect(bank.rampExit(1, 14.5)!.points, 2200);
    // New bank can be completed after target reset; jackpot grows.
    bank.tick(20.0);
    for (var i = 0; i < 6; i++) {
      bank.hitTarget(i % 3, 20.5 + i * 0.3);
    }
    bank.rampExit(0, 24.0);
    expect(bank.rampExit(1, 24.5)!.points, 8500);
  });

  test('bumper frenzy requires four actual contacts in five seconds', () {
    final bank = ArcadeObjectives(pinballTables.first);
    expect(bank.bumperContact(1), isNull);
    expect(bank.bumperContact(2), isNull);
    expect(bank.bumperContact(3), isNull);
    expect(bank.bumperContact(4)!.points, 1250);
    expect(bank.bumperContact(11), isNull); // timeout resets streak
  });

  test('precision launch only pays once when the return route finishes', () {
    final bank = ArcadeObjectives(pinballTables.first);
    expect(bank.successfulLaunchReturn(0.3), isNull);
    expect(bank.successfulLaunchReturn(0.58)!.points, 1800);
    expect(bank.successfulLaunchReturn(0.68)!.label,
        contains('SKILL SHOT'));
    expect(bank.successfulLaunchReturn(0.73), isNull);
  });

  test('developer button requires an actual target collision to earn points', () {
    final game = PinballGame(
      table: tableById(PinballTableId.astralOrrery),
      onGameFinished: (_) {},
    );
    game.debugInitializePhysics();
    expect(game.hud.value.objectiveLabel, contains('BANK 0/3'));
    expect(game.runDeveloperScenario(
        PinballDeveloperScenario.dropTargetBank), isTrue);
    expect(game.hud.value.score, 0);
    for (var i = 0; i < 5 && game.hud.value.score == 0; i++) {
      game.debugStepPhysics(1 / 120);
    }
    expect(game.hud.value.score, greaterThan(0));
    expect(game.debugObjectives.healthAt(0), 1);
    game.hud.dispose();
    game.developerEvents.dispose();
  });
}
