import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/approved_board_geometry.dart';
import 'package:premium_pinball/game/arcade_objectives.dart';
import 'package:premium_pinball/game/artwork_ramp_network.dart';
import 'package:premium_pinball/game/machine_passages.dart';
import 'package:premium_pinball/game/pinball_game.dart';
import 'package:premium_pinball/game/spinner_target.dart';
import 'package:premium_pinball/game/table_data.dart';

bool strike(SpinnerTarget spinner, double speed, double now) =>
    spinner.strike(
        spinner.center - Offset(0, speed.sign * 8),
        spinner.center + Offset(0, speed.sign * 8),
        Offset(0, speed), now);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('idle, weak, and off-center shots do not award turns', () {
    final spinner = SpinnerTarget(Offset.zero);
    expect(spinner.advance(10), 0);
    expect(strike(spinner, 100, 1), isFalse);
    expect(spinner.strike(const Offset(30, -8), const Offset(30, 8),
        const Offset(0, 900), 2), isFalse);
    expect(spinner.turns, 0);
  });

  test('faster strikes create more completed revolutions', () {
    final slow = SpinnerTarget(Offset.zero);
    final fast = SpinnerTarget(Offset.zero);
    expect(strike(slow, 400, 1), isTrue);
    expect(strike(fast, 1000, 1), isTrue);
    expect(slow.turns, 0);
    expect(fast.turns, 0);
    expect(fast.advance(4), greaterThan(slow.advance(4)));
    expect(fast.angularVelocity, 0);
    expect(fast.advance(4), 0);
  });

  test('drag and scoring are independent of fixed frame size', () {
    SpinnerTarget run(int frames, double dt) {
      final spinner = SpinnerTarget(Offset.zero);
      strike(spinner, -1000, 1);
      for (var i = 0; i < frames; i++) {
        spinner.advance(dt);
      }
      return spinner;
    }
    final a = run(360, 1 / 120);
    final b = run(90, 1 / 30);
    expect(a.turns, b.turns);
    expect(a.angle, closeTo(b.angle, 0.000001));
  });

  test('cooldown, speed cap and round reset prevent repeated awards', () {
    final spinner = SpinnerTarget(Offset.zero);
    expect(strike(spinner, 1600, 1), isTrue);
    expect(spinner.angularVelocity, 80);
    expect(strike(spinner, 1600, 1.05), isFalse);
    spinner.advance(2);
    expect(spinner.turns, greaterThan(0));
    spinner.stop();
    expect(spinner.advance(5), 0);
    spinner.reset();
    expect(spinner.turns, 0);
    expect(spinner.angle, 0);
  });

  test('spinner placements have clearance from known static hardware', () {
    final equipped = <PinballTableId>[];
    for (final table in pinballTables) {
      final spinner = SpinnerTarget.forBoard(table.id);
      if (spinner == null) continue;
      equipped.add(table.id);
      final geometry = ApprovedArtworkCatalog.forTable(table.id);
      for (final bumper in geometry.bumpers) {
        expect((spinner.center - bumper.center).distance,
            greaterThan(bumper.radius + 35));
      }
      for (final target in ArcadeObjectives(table).targets) {
        expect((spinner.center - target.center).distance,
            greaterThan(target.radius + 35));
      }
      for (final guide in geometry.guides) {
        final d = guide.b - guide.a;
        final p = spinner.center - guide.a;
        final t = ((p.dx * d.dx + p.dy * d.dy) / d.distanceSquared)
            .clamp(0.0, 1.0).toDouble();
        expect((p - d * t).distance, greaterThan(guide.width + 35));
      }
      for (final route in MachinePassageCatalog.forBoard(table.id)) {
        expect((spinner.center - route.entrance).distance, greaterThan(45));
      }
      for (final ramp in ArtworkRampNetwork.forTable(table.id)) {
        expect((spinner.center - ramp.entrance).distance, greaterThan(45));
      }
    }
    expect(equipped, [PinballTableId.nebulaTempest,
      PinballTableId.circuitVelocity, PinballTableId.grandMechanism]);
  });

  for (final table in pinballTables.where(
      (table) => SpinnerTarget.forBoard(table.id) != null)) {
    test('${table.id.name}: live solver drives spinner without instant points', () {
      final game = PinballGame(table: table, onGameFinished: (_) {});
      game.debugInitializePhysics();
      final spinner = game.debugSpinner!;
      game.debugPlaceBall(spinner.center - const Offset(0, 3),
          const Offset(0, 700));
      game.debugStepPhysics(1 / 120);
      expect(spinner.angularVelocity, greaterThan(0));
      expect(spinner.turns, 0);
      expect(game.hud.value.score, 0);
      expect(game.debugBallVelocities.single.dy, greaterThan(0));
      expect(game.debugBallVelocities.single.dy, lessThan(700));
      game.hud.dispose();
      game.developerEvents.dispose();
    });
  }
}
