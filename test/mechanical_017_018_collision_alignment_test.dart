import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/pinball_game.dart';
import 'package:premium_pinball/game/approved_board_geometry.dart';
import 'package:premium_pinball/game/machine_passages.dart';
import 'package:premium_pinball/game/developer_scenarios.dart';
import 'package:premium_pinball/game/table_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Celestial portal becomes a fully traversable continuous loop', () {
    final game = PinballGame(
      table: tableById(PinballTableId.astralOrrery),
      onGameFinished: (_) {},
    );
    game.debugInitializePhysics();
    final passage = MachinePassageCatalog
        .forBoard(PinballTableId.astralOrrery)[1];
    expect(passage.kind, PassageKind.loop);
    expect(game.runDeveloperScenario(
      PinballDeveloperScenario.testMachineLoop,
    ), isTrue);
    expect(game.hud.value.score, 0);
    for (var i = 0; i < 5 && !game.debugBallInMachinePassage; i++) {
      game.debugStepPhysics(1 / 120);
    }
    expect(game.debugBallInMachinePassage, isTrue);
    expect(game.hud.value.score, 0);
    for (var i = 0; i < 300 && game.debugBallInMachinePassage; i++) {
      game.debugStepPhysics(1 / 120);
    }
    expect(game.debugBallInMachinePassage, isFalse);
    expect(game.debugBallPositions.single.dx, closeTo(passage.exit.dx, 1));
    expect(game.debugBallPositions.single.dy, closeTo(passage.exit.dy, 1));
    expect(game.hud.value.score, passage.award);
    game.hud.dispose();
    game.developerEvents.dispose();
  });

  test('Batch 017 bumper art retains the existing physical bumper hitbox', () {
    final game = PinballGame(
      table: tableById(PinballTableId.astralOrrery),
      onGameFinished: (_) {},
    );
    game.debugInitializePhysics();
    // Collide with the FIRST CRYSTAL in the original approved Celestial art.
    final crystal = ApprovedArtworkCatalog.forTable(
      PinballTableId.astralOrrery,
    ).bumpers.first;
    game.debugPlaceBall(crystal.center + Offset(0, crystal.radius + 4),
        const Offset(0, -350));
    game.debugStepPhysics(1 / 120);
    expect(game.debugBallPositions.single.dy,
        greaterThan(crystal.center.dy + crystal.radius + 5));
    expect(game.hud.value.score, greaterThanOrEqualTo(500));
    game.hud.dispose();
  });
}
