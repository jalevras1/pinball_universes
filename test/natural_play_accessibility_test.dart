import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/pinball_game.dart';
import 'package:premium_pinball/game/table_data.dart';

/// Natural-play coverage probe: every shot starts in the real shooter tube.
/// No ball placement, direct route entry, score injection or obstacle removal.
/// Each board must demonstrate a complete trip through every ramp and passage.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final table in pinballTables) {
    test('${table.id.name}: natural launch and flipper accessibility audit', () {
      final game = PinballGame(table: table, onGameFinished: (_) {});
      game.debugInitializePhysics();
      game.developerSession = true;
      final completedPassages = <String>{};
      final completedRamps = <String>{};
      final contacts = <String>{};
      var freePlayRuns = 0;
      var maximumScore = 0;
      var longestPlay = 0;
      var entered = false;
      void collect() {
        final events = game.developerEvents.value;
        if (events.isEmpty) return;
        final event = events.last;
        if (event.endsWith('UPPER RETURN EXIT ${table.id.name}')) entered = true;
        const passage = 'MACHINE PASSAGE EXIT ';
        const ramp = 'ART RAMP EXIT ';
        if (event.contains(passage)) {
          completedPassages.add(event.split(passage).last);
        }
        if (event.contains(ramp)) {
          completedRamps.add(event.split(ramp).last.split(' ').first);
        }
        for (final hardware in ['BUMPER ', 'FLIPPER HIT', 'SLINGSHOT',
          'ROLLOVER ', 'SPINNER CONTACT', 'SAUCER CAPTURE', 'TARGET BROKEN']) {
          if (event.contains(hardware)) contacts.add(hardware.trim());
        }
      }

      game.developerEvents.addListener(collect);
      // Different plunger powers and four timed, non-teleporting policies.
      // The latter vary paddle timing rather than simulating perfect aim.
      for (final power in [0.35, 0.48, 0.60, 0.72, 0.85, 1.0]) {
        for (var policy = 0; policy < 4; policy++) {
          game.restart();
          game.clearDeveloperEvents();
          game.launch(strength: power);
          entered = false;
          for (var frame = 0; frame < 2400; frame++) {
            final positions = game.debugBallPositions;
            final velocities = game.debugBallVelocities;
            var left = false;
            var right = false;
            for (var i = 0; i < positions.length; i++) {
              final p = positions[i];
              final v = velocities[i];
              if (policy == 0 || p.dy < 560 || v.dy < 0) continue;
              final threshold = 570.0 + policy * 13;
              final ready = p.dy >= threshold && (frame % 19) < 12;
              if (ready && p.dx < 215) left = true;
              if (ready && p.dx >= 185 && p.dx < 334) right = true;
            }
            game.leftPressed = left;
            game.rightPressed = right;
            game.debugStepPhysics(1 / 120);
            for (final p in game.debugBallPositions) {
              expect(p.dx.isFinite && p.dy.isFinite, isTrue,
                  reason: '${table.id.name}, power=$power policy=$policy');
            }
            for (final v in game.debugBallVelocities) {
              expect(v.dx.isFinite && v.dy.isFinite, isTrue);
            }
            if (game.hud.value.score > maximumScore) {
              maximumScore = game.hud.value.score;
            }
            if (frame > longestPlay) longestPlay = frame;
            if (game.hud.value.isReady || game.hud.value.balls == 0) break;
          }
          if (entered) freePlayRuns++;
        }
      }
      game.developerEvents.removeListener(collect);
      final missing = game.debugMachinePassages
          .map((route) => route.id)
          .where((id) => !completedPassages.contains(id)).toList();
      debugPrintSynchronously('NATURAL_PLAY ${table.id.name} '
          'freePlay=$freePlayRuns/24 passages=${completedPassages.join(",")} '
          'unobserved=${missing.join(",")} ramps=${completedRamps.join(",")} '
          'contacts=${contacts.join(",")} maxScore=$maximumScore '
          'maxFrames=$longestPlay');
      expect(missing, isEmpty, reason: '${table.title} passage coverage');
      expect(completedRamps, unorderedEquals(game.debugArtworkRamps.map((r) => r.id)),
          reason: '${table.title} ramp coverage');
      game.hud.dispose();
      game.developerEvents.dispose();
      expect(freePlayRuns, 24,
          reason: '${table.id.name} must release all six qualifying pulls under all four flipper policies');
    });
  }
}
