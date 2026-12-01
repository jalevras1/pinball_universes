import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/pinball_game.dart';
import 'package:premium_pinball/game/table_data.dart';

Future<int> fingerprint(PinballGame game) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  game.debugRenderMechanicalCabinet(canvas);
  final picture = recorder.endRecording();
  final image = await picture.toImage(400, 760);
  final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  // Deterministic sampling of the full playfield, not just title text.
  var hash = 17;
  for (var y = 100; y < 735; y += 3) {
    for (var x = 25; x < 375; x += 3) {
      final pixel = data.getUint32((y * 400 + x) * 4);
      hash = ((hash * 31) ^ pixel) & 0x7fffffff;
    }
  }
  image.dispose();
  picture.dispose();
  return hash;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('every mechanical cabinet renders distinctly without a backplate image',
      () async {
    final fingerprints = <int>{};
    for (final table in pinballTables) {
      final game = PinballGame(table: table, onGameFinished: (_) {});
      game.debugInitializePhysics();
      final resting = await fingerprint(game);
      expect(fingerprints.add(resting), isTrue, reason: table.title);
      game.plunger.pull(96);
      final charged = await fingerprint(game);
      expect(charged, isNot(resting), reason: '${table.title}: spring moves');
      game.plunger.cancel();
      game.hud.dispose();
      game.developerEvents.dispose();
    }
    expect(fingerprints.length, 9);
  });
}
