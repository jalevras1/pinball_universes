import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/artwork_ramp_network.dart';
import 'package:premium_pinball/game/flipper_art_profile.dart';
import 'package:premium_pinball/game/lower_playfield.dart';
import 'package:premium_pinball/game/pinball_game.dart';
import 'package:premium_pinball/game/shooter_lane.dart';
import 'package:premium_pinball/game/table_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('upper lip reflects a marginal shot and consumes the remaining tick', () {
    const lane = ShooterLane();
    final crossing = lane.advance(y: 200, velocityY: -200, dt: .03);
    expect(crossing.phase, ShooterPhase.exited);
    expect(crossing.remainingDt, greaterThan(0));
    final reflected = lane.rejectAtLip(crossing);
    expect(reflected.y, greaterThan(lane.exitY));
    expect(reflected.velocityY, greaterThan(0));
    expect(reflected.phase, ShooterPhase.traveling);
  });

  for (final table in pinballTables) {
    test('${table.id.name}: marginal plunge stays in tube and rearms', () {
      final game = PinballGame(table: table, onGameFinished: (_) {});
      game.debugInitializePhysics();
      game.launch(strength: .18);
      var reachedLip = false;
      for (var frame = 0; frame < 600; frame++) {
        game.debugStepPhysics(1 / 120);
        final p = game.debugBallPositions.single;
        expect(p.dx, closeTo(352, 1e-7));
        expect(p.dy, greaterThanOrEqualTo(198 - 1e-7));
        if (p.dy < 203) reachedLip = true;
        expect(game.debugBallInUpperReturn, isFalse);
        if (game.hud.value.isReady) break;
      }
      expect(reachedLip, isTrue);
      expect(game.hud.value.isReady, isTrue);
      expect(game.hud.value.balls, 3);
      expect(game.hud.value.score, 0);
      game.hud.dispose();
      game.developerEvents.dispose();
    });

    test('${table.id.name}: flipper guides leave open return lanes and drain', () {
      final profile = FlipperArtProfile.forUniverse(table.universe);
      final lower = LowerPlayfield(profile.leftPivot, profile.rightPivot);
      final left = lower.feedGuide(true);
      final right = lower.feedGuide(false);
      for (final path in [left, right]) {
        expect(path.length, 3);
        expect(path[0].dy, lessThan(path[1].dy));
        expect(path[1].dy, lessThan(path[2].dy));
      }
      // One full 15-unit diameter ball fits between each outer guide and
      // cabinet/shooter wall after subtracting both rail half-widths.
      expect(left.first.dx - 31 - 1.5 - LowerPlayfield.railHalfWidth,
          greaterThan(15));
      expect(336 - right.first.dx - 1.5 - LowerPlayfield.railHalfWidth,
          greaterThan(15));
      expect((left.last - profile.leftPivot).distance, closeTo(5, 1e-7));
      expect((right.last - profile.rightPivot).distance, closeTo(5, 1e-7));
      expect(lower.isDrain(const Offset(52, 691)), isTrue);
      expect(lower.isDrain(const Offset(320, 691)), isTrue);
      expect(lower.isDrain(const Offset(185, 691)), isFalse);
      expect(lower.isDrain(const Offset(185, 746)), isTrue);
      expect(lower.isDrain(const Offset(352, 691)), isFalse);
    });

    test('${table.id.name}: ramp entrances accept approaching shots only', () {
      for (final ramp in ArtworkRampNetwork.forTable(table.id)) {
        final mouth = ramp.entrance;
        expect(ramp.canCapture(
          previous: mouth + const Offset(0, 13),
          current: mouth + const Offset(0, 5),
          velocity: const Offset(0, -500), cooldown: 0,
        ), isTrue, reason: ramp.id);
        expect(ramp.canCapture(
          previous: mouth - const Offset(0, 5),
          current: mouth - const Offset(0, 12),
          velocity: const Offset(0, -500), cooldown: 0,
        ), isFalse, reason: ramp.id);
        expect(ramp.canCapture(
          previous: mouth, current: mouth,
          velocity: const Offset(0, -500), cooldown: 0,
        ), isFalse);
      }
    });
  }
}
