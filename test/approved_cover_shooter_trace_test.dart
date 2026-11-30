import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/pinball_game.dart';
import 'package:premium_pinball/game/table_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final id in <PinballTableId>[
    PinballTableId.astralOrrery,
    PinballTableId.nebulaTempest,
    PinballTableId.circuitVelocity,
    PinballTableId.quantumGrid,
    PinballTableId.reactorRush,
  ]) {
    test('TRACE SOURCE COVER PHYSICAL SHOOTER: ${id.name}', () {
      final game = PinballGame(
        table: tableById(id), onGameFinished: (_) {},
      );
      game.debugInitializePhysics();
      game.launch(strength: 1);
      var minXAbove = 1000.0;
      var minY = 1000.0;
      var maxX = -1000.0;
      var didExit = false;
      var sawLeft = false;
      final samples = <String>[];
      var frameExited = -1;
      for (var i = 0; i < 600; i++) {
        game.debugStepPhysics(1 / 120);
        if (game.debugBallPositions.isEmpty) break;
        final p = game.debugBallPositions.first;
        final v = game.debugBallVelocities.first;
        minY = minY < p.dy ? minY : p.dy;
        maxX = maxX > p.dx ? maxX : p.dx;
        if (!game.debugBallInTube && frameExited < 0) frameExited = i;
        if (p.dy < 205 && minXAbove > p.dx) minXAbove = p.dx;
        if (p.dx < 328.5 && p.dy < 205) sawLeft = true;
        if (frameExited >= 0 && (i - frameExited) % 8 == 0 &&
            i - frameExited < 160) {
          samples.add('${i}:p=${p.dx.toStringAsFixed(1)},'
              '${p.dy.toStringAsFixed(1)} v=${v.dx.toStringAsFixed(0)},'
              '${v.dy.toStringAsFixed(0)}');
        }
        if (game.hud.value.isReady && i > 10) break;
      }
      // This is intentionally a diagnostic that cannot weaken gameplay QA.
      // Real run23 tests continue to fail if shooter routing is incorrect.
      print('COVER_LAUNCH_TRACE ${id.name} entered=$sawLeft exitFrame='
          '$frameExited minXAbove=$minXAbove minY=$minY maxX=$maxX '
          'samples=${samples.join(" ; ")} '
          'events=${game.developerEvents.value.join(" ; ")}');
      game.hud.dispose();
      game.developerEvents.dispose();
    });
  }
}
