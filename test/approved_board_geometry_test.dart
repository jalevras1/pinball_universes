import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/approved_board_geometry.dart';
import 'package:premium_pinball/game/table_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every one of nine machines has independent calibrated physics', () {
    final signatures = <String>{};
    var totalGuides = 0;
    for (final table in pinballTables) {
      final board = ApprovedArtworkCatalog.forTable(table.id);
      expect(board.id, table.id);
      expect(board.universe, table.universe);
      expect(board.bumpers.length, greaterThanOrEqualTo(3));
      expect(board.guides.length, greaterThanOrEqualTo(10));
      expect(board.landmarks, isNotEmpty);
      expect(board.coverAsset, 'assets/universe_covers/${table.universe.name}.png');
      totalGuides += board.guides.length;
      final signature = <String>[
        ...board.bumpers.map((b) => '${b.center.dx}:${b.center.dy}:${b.radius}'),
        ...board.guides.map((g) => '${g.a}:${g.b}:${g.kicker}'),
      ].join('|');
      expect(signatures.add(signature), isTrue,
          reason: '${table.id} must not reuse a different board\'s layout');
    }
    expect(signatures.length, 9);
    expect(totalGuides, greaterThanOrEqualTo(100));
  });

  test('all traced colliders lie inside their approved cover image bounds', () {
    final bounds = ApprovedArtworkCatalog.imageDrawRect;
    for (final table in pinballTables) {
      final board = ApprovedArtworkCatalog.forTable(table.id);
      for (final bumper in board.bumpers) {
        expect(bounds.contains(bumper.center), isTrue, reason: table.title);
        expect(bumper.radius, inInclusiveRange(10, 50), reason: table.title);
        expect(bumper.value, greaterThan(0));
      }
      for (final rail in board.guides) {
        expect(bounds.contains(rail.a), isTrue, reason: table.title);
        expect(bounds.contains(rail.b), isTrue, reason: table.title);
        expect((rail.a - rail.b).distance, greaterThan(5));
        expect(rail.width, greaterThan(0));
      }
    }
  });

  test('actual approved artwork pixels map consistently to game units', () {
    final p = ApprovedArtworkCatalog.sourcePixelToWorld(0, 0);
    final q = ApprovedArtworkCatalog.sourcePixelToWorld(1024, 1536);
    expect(p.dx, 12);
    expect(p.dy, 12);
    expect(q.dx, 388);
    expect(q.dy, 748);
    final astral = ApprovedArtworkCatalog.forTable(PinballTableId.astralOrrery);
    final center = ApprovedArtworkCatalog.sourcePixelToWorld(399, 486);
    expect(astral.bumpers.first.center, center);
    final neon = ApprovedArtworkCatalog.forTable(PinballTableId.circuitVelocity);
    expect(neon.bumpers.length, 5);
    final clock = ApprovedArtworkCatalog.forTable(PinballTableId.grandMechanism);
    expect(clock.bumpers.length, 3);
  });

  test('original approved artwork is truly bundled for all three universes', () async {
    for (final universe in PinballUniverseId.values) {
      final data = await rootBundle.load('assets/universe_covers/${universe.name}.png');
      expect(data.lengthInBytes, greaterThan(100000));
      expect(data.getUint32(0), 0x89504e47);
      expect(data.getUint32(16), 1024);
      expect(data.getUint32(20), 1536);
    }
  });
}