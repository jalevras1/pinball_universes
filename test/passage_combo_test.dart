import 'package:flutter_test/flutter_test.dart';
import 'package:premium_pinball/game/arcade_objectives.dart';
import 'package:premium_pinball/game/table_data.dart';

void main() {
  for (final table in pinballTables) {
    test('${table.id.name}: only distinct completed routes earn a combo', () {
      final rules = ArcadeObjectives(table);
      expect(rules.passageExit(0, 1), isNull);
      expect(rules.passageExit(0, 2), isNull);
      final reward = rules.passageExit(1, 4);
      expect(reward?.points, 1800);
      expect(rules.passageExit(0, 5), isNull);
      expect(rules.passageExit(1, 13), isNotNull);
      expect(rules.passageExit(1, 14), isNull);
      expect(rules.passageExit(0, 22.01), isNull);
      rules.clearPassageChain();
      expect(rules.passageExit(1, 23), isNull);
      rules.reset();
      expect(rules.passageExit(0, 24), isNull);
      expect(() => rules.passageExit(2, 25), throwsArgumentError);
    });
  }
}
