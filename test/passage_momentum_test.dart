import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/machine_passages.dart';
import 'package:premium_pinball/game/table_data.dart';

void main() {
  for (final table in pinballTables) {
    for (final route in MachinePassageCatalog.forBoard(table.id)) {
      test('${route.id}: guide and outlet retain but never add energy', () {
        final direction = route.entryDirection / route.entryDirection.distance;
        var last = 0.0;
        for (final speed in [105.0, 150.0, 300.0, 530.0, 900.0, 1600.0]) {
          final travel = route.speedFor(direction * speed);
          final release = route.releaseVelocity(travel);
          expect(travel, greaterThanOrEqualTo(last));
          expect(travel, lessThanOrEqualTo(speed));
          expect(travel, lessThanOrEqualTo(545));
          expect(release.distance, lessThanOrEqualTo(travel + 0.0001));
          expect(release.dy, greaterThan(0));
          expect(release.dx * route.exitVelocity.dx +
              release.dy * route.exitVelocity.dy, greaterThan(0));
          last = travel;
        }
      });

      test('${route.id}: capture only genuine approach motion', () {
        final d = route.entryDirection / route.entryDirection.distance;
        final mouth = route.entrance;
        bool enter(Offset from, Offset to, Offset velocity) =>
            route.canEnter(previous: from, current: to,
                velocity: velocity, cooldown: 0);
        expect(enter(mouth - d * 30, mouth + d * 30, d * 600), isTrue);
        expect(enter(mouth - d * 10, mouth - d * 10, d * 600), isFalse);
        expect(enter(mouth + d * 2, mouth + d * 10, d * 600), isFalse);
        expect(enter(mouth - d * 3, mouth - d * 12, d * 600), isFalse);
        expect(enter(mouth - d * 12, mouth - d * 2, d * 90), isFalse);
      });
    }
  }
}
