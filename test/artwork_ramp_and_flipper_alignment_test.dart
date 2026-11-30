import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/artwork_ramp_network.dart';
import 'package:premium_pinball/game/flipper_art_profile.dart';
import 'package:premium_pinball/game/approved_board_geometry.dart';
import 'package:premium_pinball/game/developer_scenarios.dart';
import 'package:premium_pinball/game/pinball_game.dart';
import 'package:premium_pinball/game/table_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final universe in PinballUniverseId.values) {
    test('${universe.name}: cover is cleaned and movable flipper art is bundled',
        () async {
      final cleaned = await rootBundle.load(
          'assets/gameplay/clean_covers/${universe.name}_clean.webp');
      expect(cleaned.lengthInBytes, greaterThan(100000));
      expect(cleaned.getUint8(0), 0x52); // RIFF/WebP
      expect(cleaned.getUint8(1), 0x49);
      expect(cleaned.getUint8(8), 0x57);
      expect(cleaned.getUint8(9), 0x45);
      for (final side in ['left', 'right']) {
        final sprite = await rootBundle.load(
            'assets/gameplay/flippers/${universe.name}_${side}_flipper.png');
        expect(sprite.lengthInBytes, greaterThan(15000));
        expect(sprite.getUint32(0), 0x89504e47); // PNG signature
      }
    });

    test('${universe.name}: both animated hinges match cover source pixels', () {
      final p = FlipperArtProfile.forUniverse(universe);
      final left = ApprovedArtworkCatalog.sourcePixelToWorld(
          p.leftPivotPx.dx, p.leftPivotPx.dy);
      final right = ApprovedArtworkCatalog.sourcePixelToWorld(
          p.rightPivotPx.dx, p.rightPivotPx.dy);
      expect(p.leftPivot, left);
      expect(p.rightPivot, right);
      expect(p.leftLength, inInclusiveRange(53.0, 82.0));
      expect(p.rightLength, inInclusiveRange(53.0, 82.0));
      expect(p.leftAngle, greaterThan(0.25));
      expect(p.rightAngle, greaterThan(0.25));
      expect(p.leftWorldRect.contains(p.leftPivot), isTrue);
      expect(p.rightWorldRect.contains(p.rightPivot), isTrue);
    });
  }

  test('all nine tables have two finite source-art routes', () {
    final ids = <String>{};
    for (final table in pinballTables) {
      final ramps = ArtworkRampNetwork.forTable(table.id);
      expect(ramps.length, 2, reason: table.id.name);
      for (final ramp in ramps) {
        expect(ids.add(ramp.id), isTrue);
        expect(ramp.sourcePoints.length, greaterThanOrEqualTo(8));
        expect(ramp.length, greaterThan(140));
        expect(ramp.entrance.dy, greaterThan(ramp.exit.dy));
        for (final p in ramp.centerline) {
          expect(p.dx, inInclusiveRange(12.0, 388.0));
          expect(p.dy, inInclusiveRange(12.0, 748.0));
        }
        expect(
          ramp.canCapture(
            previous: ramp.entrance + const ui.Offset(0, 14),
            current: ramp.entrance + const ui.Offset(0, 5),
            velocity: const ui.Offset(0, -600),
            cooldown: 0,
          ),
          isTrue,
        );
        expect(
          ramp.canCapture(
            previous: ramp.entrance + const ui.Offset(0, -5),
            current: ramp.entrance + const ui.Offset(0, 5),
            velocity: const ui.Offset(0, 500),
            cooldown: 0,
          ),
          isFalse,
        );
        expect(
          ramp.canCapture(
            previous: ramp.entrance + const ui.Offset(0, 14),
            current: ramp.entrance + const ui.Offset(0, 5),
            velocity: const ui.Offset(0, -600),
            cooldown: 0.2,
          ),
          isFalse,
        );
      }
    }
    expect(ids.length, 18);
  });

  for (final table in pinballTables) {
    for (var side = 0; side < 2; side++) {
      test('${table.id.name} illustrated ramp ${side == 0 ? "left" : "right"} works in the real solver',
          () {
        final game = PinballGame(table: table, onGameFinished: (_) {});
        game.debugInitializePhysics();
        final scenario = side == 0
            ? PinballDeveloperScenario.artLeftRamp
            : PinballDeveloperScenario.artRightRamp;
        final ramp = ArtworkRampNetwork.forTable(table.id)[side];
        expect(game.runDeveloperScenario(scenario), isTrue);
        expect(game.hud.value.score, 0); // a debug button cannot mint points
        for (var i = 0; i < 5 && !game.debugBallInArtworkRamp; i++) {
          game.debugStepPhysics(1 / 120);
        }
        expect(game.debugBallInArtworkRamp, isTrue,
            reason: '${table.id.name}: real entrance trigger must capture');
        expect(game.hud.value.score, 0); // only award upon exit

        for (var i = 0; i < 320 && game.debugBallInArtworkRamp; i++) {
          game.debugStepPhysics(1 / 120);
        }
        expect(game.debugBallInArtworkRamp, isFalse);
        expect(game.debugLastArtworkRampExit, side);
        expect(game.hud.value.score, ramp.award);
        expect(game.debugBallPositions.single.dx, closeTo(ramp.exit.dx, 1));
        expect(game.debugBallPositions.single.dy, closeTo(ramp.exit.dy, 1));
        game.debugStepPhysics(1 / 120);
        expect(game.debugBallInArtworkRamp, isFalse,
            reason: 'exit cooldown prevents a recapture loop');
        game.hud.dispose();
        game.developerEvents.dispose();
      });
    }
  }

  test('ramp progress is independent of physics update cadence', () {
    final route = ArtworkRampNetwork.forTable(PinballTableId.astralOrrery)[0];
    ui.Offset positionAt(int frames, double dt) {
      var distance = 0.0;
      var pos = route.entrance;
      for (var i = 0; i < frames; i++) {
        final move = route.advance(distance, dt);
        distance = move.distance;
        pos = move.position;
      }
      return pos;
    }
    final fine = positionAt(72, 1/120); // 0.6 sec
    final coarse = positionAt(18, 1/30); // same elapsed time
    expect(fine.dx, closeTo(coarse.dx, 0.01));
    expect(fine.dy, closeTo(coarse.dy, 0.01));
  });
}
