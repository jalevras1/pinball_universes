import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/cabinet_plunger_input.dart';
import 'package:premium_pinball/game/developer_scenarios.dart';
import 'package:premium_pinball/game/machine_passages.dart';
import 'package:premium_pinball/game/pinball_game.dart';
import 'package:premium_pinball/game/table_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('invisible cabinet touch zone maps the actual shooter handle', () {
    const width = 708.0;
    const height = 1250.0;
    final scale = CabinetPlungerInput.viewScale(width, height);
    final original = const Offset(361, 653);
    final screen = Offset(width / 2 + (original.dx - 200) * scale,
        height / 2 + (original.dy - 380) * scale);
    expect(CabinetPlungerInput.hitViewport(screen,
        viewWidth: width, viewHeight: height), isTrue);
    expect(CabinetPlungerInput.hitWorld(const Offset(200, 650)), isFalse);
    expect(CabinetPlungerInput.pullFromDrag(96 * scale,
        viewWidth: width, viewHeight: height), closeTo(96, 0.01));
    expect(CabinetPlungerInput.pullFromDrag(-20,
        viewWidth: width, viewHeight: height), 0);
  });

  test('low grips reach full power and preserve the deliberate pull threshold', () {
    for (final travel in [23.0, 48.0, 96.0, 176.0]) {
      double pull(double d) => CabinetPlungerInput.mapPull(d,
          available: travel, minimum: 8, full: 96);
      expect(pull(0), 0);
      expect(pull(7), 7);
      expect(pull(8), 8);
      final end = travel < 96 ? travel : 96.0;
      expect(pull((8 + end) / 2), closeTo(52, 0.0001));
      expect(pull(end), closeTo(96, 0.0001));
    }
  });

  test('all nine boards have usable independent machine route graphs', () {
    final unique = <String>{};
    for (final table in pinballTables) {
      final graph = MachinePassageCatalog.forBoard(table.id);
      expect(graph, hasLength(2));
      expect(MachinePassageCatalog.audit(table.id), isEmpty);
      for (final route in graph) {
        expect(unique.add(route.id), isTrue);
        expect(route.length, greaterThan(65));
        expect(route.entrance.dx, lessThan(330));
        expect(route.exit.dx, lessThan(330));
        final tangent = route.entryDirection / route.entryDirection.distance;
        expect(route.canEnter(
          previous: route.entrance - tangent * 15,
          current: route.entrance - tangent * 5,
          velocity: tangent * 450,
          cooldown: 0,
        ), isTrue);
        expect(route.canEnter(
          previous: route.entrance - tangent * 15,
          current: route.entrance - tangent * 5,
          velocity: -tangent * 450,
          cooldown: 0,
        ), isFalse);
        expect(route.canEnter(
          previous: route.entrance - tangent * 15,
          current: route.entrance - tangent * 5,
          velocity: tangent * 450,
          cooldown: 0.2,
        ), isFalse);
        final count = route.isCovered;
        if (count) {
          expect(route.hiddenAt(route.length * 0.50), isTrue);
          expect(route.hiddenAt(0), isFalse);
        }
      }
    }
    expect(unique, hasLength(18));
  });

  test('covered routes do not teleport and have frame-independent motion', () {
    final route = MachinePassageCatalog
        .forBoard(PinballTableId.quantumGrid)[1];
    expect(route.kind, PassageKind.portal);
    expect(route.advance(0, 0, 370).position, route.entrance);
    Offset run(int count, double dt) {
      var current = 0.0;
      var position = route.entrance;
      for (var i = 0; i < count; i++) {
        final step = route.advance(current, dt, 370);
        current = step.distance;
        position = step.position;
      }
      return position;
    }
    final high = run(72, 1 / 120);
    final low = run(18, 1 / 30);
    expect(high.dx, closeTo(low.dx, 0.001));
    expect(high.dy, closeTo(low.dy, 0.001));
    expect((high - route.entrance).distance, greaterThan(30));
  });

  for (final table in pinballTables) {
    test('${table.id.name} low-grip full stroke feeds the playfield', () {
      final game = PinballGame(table: table, onGameFinished: (_) {});
      game.debugInitializePhysics();
      game.plunger.pull(CabinetPlungerInput.mapPull(23,
          available: 23, minimum: game.plunger.minimumPullPixels,
          full: game.plunger.fullPullPixels));
      game.launch(strength: game.plunger.release()!);
      var traversedReturn = false;
      for (var i = 0; i < 360; i++) {
        game.debugStepPhysics(1 / 120);
        if (game.debugBallInUpperReturn) traversedReturn = true;
        if (traversedReturn && !game.debugBallInUpperReturn) break;
      }
      expect(traversedReturn, isTrue);
      expect(game.debugBallInUpperReturn, isFalse);
      expect(game.debugBallPositions.single.dx, lessThan(336));
      final exit = game.debugBallPositions.single;
      game.debugStepPhysics(1 / 120);
      expect(game.debugBallPositions.single, isNot(exit));
      game.hud.dispose();
      game.developerEvents.dispose();
    });

    for (var side = 0; side < 2; side++) {
      test('${table.id.name} has a playable, testable machine passage $side',
          () {
        final game = PinballGame(
            table: table, onGameFinished: (_) {});
        game.debugInitializePhysics();
        final route = MachinePassageCatalog.forBoard(table.id)[side];
        expect(game.runDeveloperScenario(
          side == 0
              ? PinballDeveloperScenario.testMachineTunnel
              : PinballDeveloperScenario.testMachineLoop,
        ), isTrue);
        expect(game.hud.value.score, 0);
        for (var i = 0; i < 6 && !game.debugBallInMachinePassage; i++) {
          game.debugStepPhysics(1 / 120);
        }
        expect(game.debugBallInMachinePassage, isTrue,
            reason:'Actual moving ball must touch the entrance sensor');
        expect(game.hud.value.score, 0);
        for (var i = 0; i < 310 && game.debugBallInMachinePassage; i++) {
          game.debugStepPhysics(1 / 120);
        }
        expect(game.debugBallInMachinePassage, isFalse,
            reason: 'Ball cannot remain trapped beneath a roof or in a loop');
        expect(game.debugLastMachinePassageExit, side);
        expect(game.hud.value.score, route.award);
        expect(game.debugBallPositions.single.dx, closeTo(route.exit.dx, 1));
        expect(game.debugBallPositions.single.dy, closeTo(route.exit.dy, 1));
        game.debugStepPhysics(1 / 120);
        expect(game.debugBallInMachinePassage, isFalse);
        game.hud.dispose();
        game.developerEvents.dispose();
      });
    }
  }
}
