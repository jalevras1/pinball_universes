import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/approved_board_geometry.dart';
import 'package:premium_pinball/game/arcade_objectives.dart';
import 'package:premium_pinball/game/machine_passages.dart';
import 'package:premium_pinball/game/table_data.dart';
import 'package:premium_pinball/game/upper_return_lane.dart';

const ballRadius = 7.5;
const clearanceMargin = 7.5;

double dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;

double segmentDistance(Offset point, Offset a, Offset b) {
  final axis = b - a;
  final squared = dot(axis, axis);
  if (squared <= 1e-9) return (point - a).distance;
  final t = (dot(point - a, axis) / squared).clamp(0.0, 1.0).toDouble();
  return (point - (a + axis * t)).distance;
}

double staticClearance(PinballTableInfo table, Offset point) {
  final geometry = ApprovedArtworkCatalog.forTable(table.id);
  final objectives = ArcadeObjectives(table);
  var clearance = <double>[
    point.dx - 40, 325 - point.dx, point.dy - 68, 650 - point.dy,
  ].reduce(math.min);
  for (final bumper in geometry.bumpers) {
    clearance = math.min(clearance,
        (point - bumper.center).distance - bumper.radius - ballRadius);
  }
  for (final rail in geometry.guides) {
    clearance = math.min(clearance,
        segmentDistance(point, rail.a, rail.b) - rail.width - ballRadius);
  }
  for (final target in objectives.targets) {
    clearance = math.min(clearance,
        (point - target.center).distance - target.radius - ballRadius);
  }
  return clearance;
}

void checkCorridor(PinballTableInfo table, Offset origin, Offset direction,
    double length, String label) {
  final unit = direction / direction.distance;
  for (var i = 0; i <= 100; i++) {
    final p = origin + unit * (length * i / 100);
    expect(staticClearance(table, p), greaterThanOrEqualTo(clearanceMargin),
        reason: '${table.id.name}: $label at $p');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final table in pinballTables) {
    test('${table.id.name} shooter exit has clear lower-deck corridor', () {
      final points = UpperReturnLane.routes[table.id]!;
      final tangent = points.last - points[points.length - 2];
      expect(tangent.dx, lessThan(0));
      expect(tangent.dy, greaterThan(0));
      checkCorridor(table, points.last, tangent, 28, 'shooter release');
    });
    test('${table.id.name} passages have open mouths and tangent exits', () {
      expect(MachinePassageCatalog.audit(table.id), isEmpty);
      for (final route in MachinePassageCatalog.forBoard(table.id)) {
        checkCorridor(table, route.entrance, route.entryDirection * -1,
            22, '${route.id} entry');
        checkCorridor(table, route.exit, route.exitVelocity,
            26, '${route.id} exit');
        final first = route.points[1] - route.points.first;
        final last = route.points.last - route.points[route.points.length - 2];
        expect(dot(first / first.distance,
            route.entryDirection / route.entryDirection.distance),
            greaterThan(.9999));
        expect(dot(last / last.distance,
            route.exitVelocity / route.exitVelocity.distance),
            greaterThan(.9999));
      }
    });
  }
}
