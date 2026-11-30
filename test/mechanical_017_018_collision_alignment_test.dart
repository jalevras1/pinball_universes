import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/pinball_game.dart';
import 'package:premium_pinball/game/approved_board_geometry.dart';
import 'package:premium_pinball/game/table_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Batch 018 vortex art keeps the original portal hit coordinates', () {
    final game = PinballGame(
      table: tableById(PinballTableId.astralOrrery),
      onGameFinished: (_) {},
    );
    game.debugInitializePhysics();
    final entry = ApprovedArtworkCatalog.sourcePixelToWorld(161, 818);
    final exit = ApprovedArtworkCatalog.sourcePixelToWorld(868, 331);
    game.debugPlaceBall(entry, Offset.zero);
    game.debugStepPhysics(1 / 120);
    expect(game.debugBallPositions.single.dx, closeTo(exit.dx, 2));
    expect(game.debugBallPositions.single.dy, closeTo(exit.dy, 2));
    expect(game.hud.value.score, greaterThanOrEqualTo(1200));
    final scoreAfterTeleport = game.hud.value.score;
    game.debugStepPhysics(1 / 120);
    // Cooldown prevents duplicate teleport awards on the next frame.
    expect(game.hud.value.score, scoreAfterTeleport);
    game.hud.dispose();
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
        Offset.zero);
    game.debugStepPhysics(1 / 120);
    expect(game.debugBallPositions.single.dy,
        greaterThan(crystal.center.dy + crystal.radius + 5));
    expect(game.hud.value.score, greaterThanOrEqualTo(500));
    game.hud.dispose();
  });
}
