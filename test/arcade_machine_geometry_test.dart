import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/pinball_game.dart';
import 'package:premium_pinball/game/approved_board_geometry.dart';
import 'package:premium_pinball/game/table_data.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late PinballGame game;
  setUp(() {
    game = PinballGame(table: tableById(PinballTableId.astralOrrery), onGameFinished: (_) {});
    game.debugInitializePhysics();
  });
  tearDown(() => game.hud.dispose());
  test('resting flippers leave genuine center drain', () {
    game.debugPlaceBall(const Offset(200,650), const Offset(0,400));
    for(var i=0;i<60&&!game.hud.value.isReady;i++) {game.debugStepPhysics(1/120);}
    expect(game.hud.value.isReady,true); expect(game.hud.value.balls,2);
  });
  test('left outlane drains independently', () {
    game.debugPlaceBall(const Offset(52,678), const Offset(0,380));
    for(var i=0;i<30&&!game.hud.value.isReady;i++) {game.debugStepPhysics(1/120);}
    expect(game.hud.value.isReady,true); expect(game.hud.value.balls,2);
  });
  test('premium illustrated crystal target is a functioning bumper', () {
    final crystal = ApprovedArtworkCatalog.forTable(
      PinballTableId.astralOrrery,
    ).bumpers.first;
    game.debugPlaceBall(crystal.center + Offset(0, crystal.radius + 4),
        const Offset(0, -350));
    game.debugStepPhysics(1/120);
    expect(game.hud.value.score, greaterThanOrEqualTo(500));
    expect(game.debugBallVelocities.single.dy, greaterThan(0));
  });
  test('overlap recovery alone does not trigger bumper scoring', () {
    final crystal = ApprovedArtworkCatalog.forTable(
      PinballTableId.astralOrrery,
    ).bumpers.first;
    game.debugPlaceBall(crystal.center + Offset(0, crystal.radius + 4),
        Offset.zero);
    game.debugStepPhysics(1/120);
    expect(game.hud.value.score, 0);
    expect((game.debugBallPositions.single - crystal.center).distance,
        greaterThanOrEqualTo(crystal.radius + 7.5));
  });
  test('rollover lane crossing scores', () {
    game.debugPlaceBall(const Offset(200,84), const Offset(0,400));
    for(var i=0;i<12&&game.hud.value.score==0;i++) {game.debugStepPhysics(1/120);}
    expect(game.hud.value.score,greaterThanOrEqualTo(150));
  });
}
