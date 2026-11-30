import 'dart:ui';

import 'table_data.dart';

/// A rollover is a flush, non-blocking switch in the upper playfield.
/// Score only an actual crossing of the switch line at its interpolated x.
class RolloverSwitch {
  const RolloverSwitch(this.center, {this.halfWidth = 11});
  final Offset center;
  final double halfWidth;

  bool crossed(Offset previous, Offset current) {
    final dy = current.dy - previous.dy;
    if (dy.abs() < 0.000001) return false;
    final a = previous.dy - center.dy;
    final b = current.dy - center.dy;
    // Half-open interval: a frame ending on the switch counts once.
    if (!((a < 0 && b >= 0) || (a > 0 && b <= 0))) return false;
    final x = previous.dx + (current.dx - previous.dx) * (-a / dy);
    return (x - center.dx).abs() <= halfWidth;
  }
}

class RolloverAward {
  const RolloverAward(this.points, this.completed);
  final int points;
  final bool completed;
}

/// Three distinct switches light a bank; repeats cannot advance it or score.
/// After a completed bank, a short mechanical reset prevents chatter.
class RolloverBank {
  RolloverBank(PinballTableId table)
      : switches = List.unmodifiable(_positions(table).map(RolloverSwitch.new));

  final List<RolloverSwitch> switches;
  int _mask = 0;
  double _resetAt = -1;
  int completedBanks = 0;
  int get litCount => List.generate(3, isLit).where((v) => v).length;
  bool isLit(int index) => (_mask & (1 << index)) != 0;

  void reset() {
    _mask = 0;
    _resetAt = -1;
    completedBanks = 0;
  }

  bool tick(double now) {
    if (_resetAt < 0 || now < _resetAt) return false;
    _mask = 0;
    _resetAt = -1;
    return true;
  }

  RolloverAward? cross(int index, Offset previous, Offset current, double now) {
    if (index < 0 || index >= switches.length || isLit(index) ||
        !switches[index].crossed(previous, current)) return null;
    _mask |= 1 << index;
    final completed = litCount == switches.length;
    if (completed) {
      completedBanks++;
      _resetAt = now + 1.5;
    }
    return RolloverAward(completed ? 1650 : 150, completed);
  }

  // Candidate flush-insert positions in the common upper free-play band.
  // Each variant has a different placement; final art alignment needs QA.
  static List<Offset> _positions(PinballTableId id) => switch (id) {
    PinballTableId.astralOrrery => const [Offset(142,95),Offset(200,95),Offset(258,95)],
    PinballTableId.moonfallSanctuary => const [Offset(126,88),Offset(188,96),Offset(250,88)],
    PinballTableId.nebulaTempest => const [Offset(138,104),Offset(196,87),Offset(254,103)],
    PinballTableId.circuitVelocity => const [Offset(128,83),Offset(191,83),Offset(254,83)],
    PinballTableId.quantumGrid => const [Offset(145,94),Offset(204,81),Offset(263,94)],
    PinballTableId.reactorRush => const [Offset(120,99),Offset(182,86),Offset(244,99)],
    PinballTableId.grandMechanism => const [Offset(132,92),Offset(194,92),Offset(256,92)],
    PinballTableId.chronoCitadel => const [Offset(144,84),Offset(206,98),Offset(268,84)],
    PinballTableId.brassLabyrinth => const [Offset(122,86),Offset(184,101),Offset(246,86)],
  };
}
