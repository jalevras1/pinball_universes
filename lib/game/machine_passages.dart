import 'dart:math' as math;
import 'dart:ui';

import 'table_data.dart';

/// A traversable, height-aware physical passage. All points use the same
/// logical cabinet space as the photographed machine and its collision map.
/// Covered tunnel and portal sections hide the ball while moving it; they
/// never teleport or reset its location. On release, real free-play resumes.
enum PassageKind { tunnel, loop, doorway, portal }

class PassageFrame {
  const PassageFrame(this.distance, this.position, this.complete);
  final double distance;
  final Offset position;
  final bool complete;
}

class MachinePassage {
  MachinePassage({
    required this.id,
    required this.kind,
    required this.points,
    required this.entryDirection,
    required this.exitVelocity,
    required this.award,
  }) : assert(points.length >= 6) {
    _distances.add(0);
    for (var i = 1; i < points.length; i++) {
      final segment = (points[i] - points[i - 1]).distance;
      if (segment <= 0.01) {
        throw ArgumentError('Passage has zero-length segment: $id');
      }
      _distances.add(_distances.last + segment);
    }
  }

  final String id;
  final PassageKind kind;
  final List<Offset> points;
  final Offset entryDirection;
  final Offset exitVelocity;
  final int award;
  final List<double> _distances = <double>[];
  static const double mouthRadius = 16.0;
  static const double cooldownSeconds = 1.5;
  static const double minimumEntrySpeed = 105.0;
  Offset get entrance => points.first;
  Offset get exit => points.last;
  double get length => _distances.last;
  bool get isCovered => kind != PassageKind.loop;

  bool hiddenAt(double distance) {
    if (!isCovered) return false;
    final progress = (distance / length).clamp(0.0, 1.0);
    return progress >= 0.12 && progress <= 0.88;
  }

  bool canEnter({
    required Offset previous,
    required Offset current,
    required Offset velocity,
    required double cooldown,
  }) {
    if (cooldown > 0 || velocity.distance < minimumEntrySpeed) return false;
    final directionLength = entryDirection.distance;
    if (directionLength < 0.5) return false;
    final inDirection = entryDirection / directionLength;
    if (velocity.dx * inDirection.dx + velocity.dy * inDirection.dy < 80) {
      return false;
    }
    // Swept sensor: a fast ball may pass both sides of the mouth in one
    // 120-Hz physics frame and must not skip the physical entrance.
    final delta = current - previous;
    final lengthSq = delta.dx * delta.dx + delta.dy * delta.dy;
    if (lengthSq < 0.00001 ||
        delta.dx * inDirection.dx + delta.dy * inDirection.dy <= 0) {
      return false;
    }
    final toward = entrance - previous;
    final along = toward.dx * delta.dx + toward.dy * delta.dy;
    // Do not catch a ball that is already moving away from the mouth.
    if (along < 0) return false;
    final t = (along / lengthSq).clamp(0.0, 1.0).toDouble();
    return (previous + delta * t - entrance).distance <= mouthRadius;
  }

  /// Retain incoming momentum with a modest guide loss and a safety cap.
  /// No artificial minimum that accelerates a barely qualified shot.
  double speedFor(Offset incoming) =>
      math.min(incoming.distance * 0.82, 545.0);

  PassageFrame advance(double previous, double dt, double speed) {
    if (!previous.isFinite || !dt.isFinite || !speed.isFinite ||
        previous < 0 || dt < 0 || speed < 0) {
      throw ArgumentError('Non-finite or negative passage state');
    }
    final d = math.min(length, previous + speed * dt);
    if (d >= length) return PassageFrame(length, exit, true);
    var segment = 1;
    while (segment < _distances.length - 1 &&
        _distances[segment] < d) {
      segment++;
    }
    final a = _distances[segment - 1];
    final width = _distances[segment] - a;
    final t = width <= 1e-8 ? 1.0 : (d - a) / width;
    return PassageFrame(d,
        Offset.lerp(points[segment - 1], points[segment], t)!, false);
  }

  /// All exits are mapped onto the lower deck with a playable downward
  /// outward release, never inside the plunger tube or an imaginary portal.
  Offset releaseVelocity(double travelSpeed) {
    if (!travelSpeed.isFinite || travelSpeed < 0) {
      throw ArgumentError.value(travelSpeed, 'travelSpeed');
    }
    final magnitude = exitVelocity.distance;
    if (magnitude == 0) return Offset.zero;
    // Preserve the authored outlet direction without creating extra energy.
    final speed = math.min(travelSpeed * 0.90, magnitude * 1.55);
    return exitVelocity * (speed / magnitude);
  }
}

/// A separate route graph is authored for each selected machine rather
/// than copying one world-space graph across the three artwork styles.
class MachinePassageCatalog {
  MachinePassageCatalog._();

  static final Map<PinballTableId, List<MachinePassage>> _routes = {
    PinballTableId.astralOrrery: <MachinePassage>[
      MachinePassage(
        id: 'astralOrrery_0', kind: PassageKind.tunnel,
        points: <Offset>[Offset(91.000, 414.000),Offset(100.000, 396.000),Offset(132.000, 380.000),Offset(174.000, 358.000),Offset(208.000, 323.000),Offset(247.000, 291.000),Offset(272.000, 262.000)],
        entryDirection: const Offset(1, -1),
        exitVelocity: const Offset(-80, 260), award: 450,
      ),
      MachinePassage(
        id: 'astralOrrery_1', kind: PassageKind.loop,
        points: <Offset>[Offset(240.000, 315.000),Offset(265.000, 289.000),Offset(266.000, 253.000),Offset(238.000, 228.000),Offset(207.000, 221.000),Offset(164.000, 242.000),Offset(127.000, 270.000),Offset(118.000, 303.000)],
        entryDirection: const Offset(1, -1),
        exitVelocity: const Offset(-140, 250), award: 600,
      ),
    ],
    PinballTableId.moonfallSanctuary: <MachinePassage>[
      MachinePassage(
        id: 'moonfallSanctuary_0', kind: PassageKind.tunnel,
        points: <Offset>[Offset(94.000, 438.000),Offset(103.000, 411.000),Offset(139.000, 398.000),Offset(182.000, 370.000),Offset(215.000, 339.000),Offset(252.000, 305.000),Offset(287.000, 291.000)],
        entryDirection: const Offset(1, -1),
        exitVelocity: const Offset(-150, 265), award: 450,
      ),
      MachinePassage(
        id: 'moonfallSanctuary_1', kind: PassageKind.doorway,
        points: <Offset>[Offset(285.000, 405.000),Offset(272.000, 377.000),Offset(252.000, 347.000),Offset(220.000, 313.000),Offset(171.000, 275.000),Offset(137.000, 258.000)],
        entryDirection: const Offset(-1, -1),
        exitVelocity: const Offset(-130, 250), award: 650,
      ),
    ],
    PinballTableId.nebulaTempest: <MachinePassage>[
      MachinePassage(
        id: 'nebulaTempest_0', kind: PassageKind.tunnel,
        points: <Offset>[Offset(89.000, 403.000),Offset(110.000, 385.000),Offset(147.000, 374.000),Offset(190.000, 353.000),Offset(217.000, 312.000),Offset(244.000, 275.000),Offset(272.000, 246.000)],
        entryDirection: const Offset(1, -1),
        exitVelocity: const Offset(-70, 270), award: 450,
      ),
      MachinePassage(
        id: 'nebulaTempest_1', kind: PassageKind.loop,
        points: <Offset>[Offset(289.000, 400.000),Offset(303.000, 355.000),Offset(297.000, 304.000),Offset(265.000, 268.000),Offset(232.000, 260.000),Offset(190.000, 284.000),Offset(161.000, 318.000)],
        entryDirection: const Offset(-1, -1),
        exitVelocity: const Offset(-160, 300), award: 700,
      ),
    ],
    PinballTableId.circuitVelocity: <MachinePassage>[
      MachinePassage(
        id: 'circuitVelocity_0', kind: PassageKind.tunnel,
        points: <Offset>[Offset(94.000, 444.000),Offset(119.000, 420.000),Offset(151.000, 383.000),Offset(183.000, 356.000),Offset(222.000, 326.000),Offset(267.000, 295.000)],
        entryDirection: const Offset(1, -1),
        exitVelocity: const Offset(-115, 255), award: 450,
      ),
      MachinePassage(
        id: 'circuitVelocity_1', kind: PassageKind.loop,
        points: <Offset>[Offset(284.000, 415.000),Offset(304.000, 370.000),Offset(308.000, 335.000),Offset(292.000, 292.000),Offset(269.000, 269.000),Offset(234.000, 270.000),Offset(211.000, 302.000)],
        entryDirection: const Offset(1, -1),
        exitVelocity: const Offset(-180, 290), award: 600,
      ),
    ],
    PinballTableId.quantumGrid: <MachinePassage>[
      MachinePassage(
        id: 'quantumGrid_0', kind: PassageKind.tunnel,
        points: <Offset>[Offset(105.000, 470.000),Offset(120.000, 429.000),Offset(147.000, 407.000),Offset(192.000, 379.000),Offset(239.000, 356.000),Offset(270.000, 313.000)],
        entryDirection: const Offset(1, -1),
        exitVelocity: const Offset(-90, 268), award: 450,
      ),
      MachinePassage(
        id: 'quantumGrid_1', kind: PassageKind.portal,
        points: <Offset>[Offset(282.000, 424.000),Offset(280.000, 396.000),Offset(259.000, 377.000),Offset(221.000, 353.000),Offset(182.000, 315.000),Offset(142.000, 279.000),Offset(115.000, 249.000)],
        entryDirection: const Offset(-1, -1),
        exitVelocity: const Offset(-160, 255), award: 750,
      ),
    ],
    PinballTableId.reactorRush: <MachinePassage>[
      MachinePassage(
        id: 'reactorRush_0', kind: PassageKind.tunnel,
        points: <Offset>[Offset(90.000, 471.000),Offset(114.000, 445.000),Offset(149.000, 419.000),Offset(173.000, 381.000),Offset(207.000, 343.000),Offset(249.000, 309.000)],
        entryDirection: const Offset(1, -1),
        exitVelocity: const Offset(-115, 265), award: 450,
      ),
      MachinePassage(
        id: 'reactorRush_1', kind: PassageKind.doorway,
        points: <Offset>[Offset(287.000, 433.000),Offset(276.000, 395.000),Offset(245.000, 362.000),Offset(218.000, 336.000),Offset(182.000, 309.000),Offset(145.000, 272.000)],
        entryDirection: const Offset(-1, -1),
        exitVelocity: const Offset(-115, 285), award: 700,
      ),
    ],
    PinballTableId.grandMechanism: <MachinePassage>[
      MachinePassage(
        id: 'grandMechanism_0', kind: PassageKind.tunnel,
        points: <Offset>[Offset(95.000, 441.000),Offset(117.000, 417.000),Offset(153.000, 390.000),Offset(191.000, 358.000),Offset(238.000, 336.000),Offset(265.000, 299.000)],
        entryDirection: const Offset(1, -1),
        exitVelocity: const Offset(-125, 245), award: 450,
      ),
      MachinePassage(
        id: 'grandMechanism_1', kind: PassageKind.loop,
        points: <Offset>[Offset(277.000, 408.000),Offset(298.000, 368.000),Offset(293.000, 330.000),Offset(261.000, 305.000),Offset(213.000, 299.000),Offset(173.000, 326.000),Offset(142.000, 348.000)],
        entryDirection: const Offset(1, -1),
        exitVelocity: const Offset(-140, 265), award: 600,
      ),
    ],
    PinballTableId.chronoCitadel: <MachinePassage>[
      MachinePassage(
        id: 'chronoCitadel_0', kind: PassageKind.tunnel,
        points: <Offset>[Offset(101.000, 444.000),Offset(127.000, 422.000),Offset(163.000, 392.000),Offset(199.000, 372.000),Offset(241.000, 349.000),Offset(284.000, 313.000)],
        entryDirection: const Offset(1, -1),
        exitVelocity: const Offset(-130, 255), award: 450,
      ),
      MachinePassage(
        id: 'chronoCitadel_1', kind: PassageKind.doorway,
        points: <Offset>[Offset(290.000, 416.000),Offset(279.000, 387.000),Offset(257.000, 351.000),Offset(225.000, 323.000),Offset(183.000, 302.000),Offset(149.000, 283.000)],
        entryDirection: const Offset(-1, -1),
        exitVelocity: const Offset(-120, 300), award: 750,
      ),
    ],
    PinballTableId.brassLabyrinth: <MachinePassage>[
      MachinePassage(
        id: 'brassLabyrinth_0', kind: PassageKind.tunnel,
        points: <Offset>[Offset(97.000, 451.000),Offset(110.000, 419.000),Offset(143.000, 399.000),Offset(185.000, 371.000),Offset(221.000, 336.000),Offset(254.000, 310.000)],
        entryDirection: const Offset(1, -1),
        exitVelocity: const Offset(-110, 290), award: 450,
      ),
      MachinePassage(
        id: 'brassLabyrinth_1', kind: PassageKind.loop,
        points: <Offset>[Offset(291.000, 419.000),Offset(307.000, 382.000),Offset(303.000, 345.000),Offset(276.000, 313.000),Offset(236.000, 299.000),Offset(198.000, 312.000),Offset(165.000, 337.000)],
        entryDirection: const Offset(-1, -1),
        exitVelocity: const Offset(-145, 250), award: 700,
      ),
    ],
  };

  static List<MachinePassage> forBoard(PinballTableId board) => _routes[board]!;

  /// Static QA makes every route end in a valid machine field and guarantees
  /// the two independent passages actually have different entrance/exit nodes.
  static List<String> audit(PinballTableId board) {
    final issues = <String>[];
    final graph = forBoard(board);
    if (graph.length != 2) issues.add('Expected two usable passages');
    final nodes = <String>{};
    for (final r in graph) {
      if (r.length < 65) issues.add('${r.id} is too short');
      if ((r.entrance - r.exit).distance < 30) {
        issues.add('${r.id} entrance overlaps exit');
      }
      for (final node in <Offset>[r.entrance, r.exit]) {
        if (node.dx < 45 || node.dx > 325 || node.dy < 180 || node.dy > 660) {
          issues.add('${r.id} invalid entry or lower-deck exit: $node');
        }
      }
      for (final p in r.points) {
        if (p.dx < 40 || p.dx > 329 || p.dy < 175 || p.dy > 670) {
          issues.add('${r.id} outside playfield: $p');
        }
      }
      final signature = '${r.entrance}-${r.exit}';
      if (!nodes.add(signature)) issues.add('Duplicate route $signature');
    }
    return issues;
  }
}