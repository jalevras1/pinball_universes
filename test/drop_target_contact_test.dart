import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/arcade_contact.dart';
import 'package:premium_pinball/game/arcade_objectives.dart';
import 'package:premium_pinball/game/table_data.dart';

ArcadeContact? hit(Offset from, Offset to, Offset velocity) =>
    resolveDropTarget(previous: from, current: to, velocity: velocity,
        center: Offset.zero, radius: 19);

void main() {
  test('fast ball cannot skip a live target and loses normal energy', () {
    final result = hit(const Offset(-25, 0), const Offset(25, 0),
        const Offset(1500, 0))!;
    expect(result.activated, isTrue);
    expect(result.position.dx, closeTo(-19.02, 0.001));
    expect(result.velocity.dx, closeTo(-1020, 0.001));
  });

  test('weak inward brush bounces without damaging the target', () {
    final result = hit(const Offset(-20, 0), const Offset(-18, 0),
        const Offset(50, 0))!;
    expect(result.activated, isFalse);
    expect(result.velocity.dx, closeTo(-34, 0.001));
  });

  test('outgoing overlap does not score or add energy', () {
    const velocity = Offset(180, 10);
    final result = hit(const Offset(17, 0), const Offset(18, 0), velocity)!;
    expect(result.activated, isFalse);
    expect(result.velocity, velocity);
    expect(result.position.distance, greaterThan(19));
  });

  test('glancing miss never activates target', () {
    expect(hit(const Offset(-25, 20), const Offset(25, 20),
        const Offset(1000, 0)), isNull);
  });

  test('passive target preserves tangential momentum', () {
    final result = hit(const Offset(-20, 0), const Offset(-18, 0),
        const Offset(300, 80))!;
    expect(result.velocity.dy, 80);
    expect(result.velocity.dx, closeTo(-204, 0.001));
  });

  for (final table in pinballTables) {
    test('${table.id.name}: bank waits for clear sockets before rearming', () {
      final bank = ArcadeObjectives(table);
      for (var i = 0; i < 6; i++) {
        expect(bank.hitTarget(i % 3, i * 0.3), isNotNull);
      }
      expect(bank.brokenCount, 3);
      expect(bank.jackpotLit, isTrue);
      expect(bank.tick(9, canRestore: false), isFalse);
      expect(bank.hitTarget(0, 9.1), isNull);
      expect(bank.brokenCount, 3);
      expect(bank.tick(9.2), isTrue);
      expect(bank.brokenCount, 0);
      expect(bank.jackpotLit, isTrue);
    });
  }
}
