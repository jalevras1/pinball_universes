// GENERATED from build_blueprints.py. Coordinates are traced on the actual
// approved universe cover art, NOT shared placeholders. 1024 x 1536 source
// pixels map into the complete, uncropped cabinet playfield drawing rect.
import 'dart:ui';
import 'table_data.dart';

class ApprovedBumper {
  const ApprovedBumper(this.center, this.radius, this.value);
  final Offset center;
  final double radius;
  final int value;
}
class ApprovedGuide {
  const ApprovedGuide(this.a, this.b, this.width, {this.kicker = false});
  final Offset a;
  final Offset b;
  final double width;
  final bool kicker;
}
class ApprovedBoardGeometry {
  const ApprovedBoardGeometry({required this.id, required this.universe,
    required this.feature, required this.bumpers, required this.guides,
    required this.landmarks});
  final PinballTableId id;
  final PinballUniverseId universe;
  final String feature;
  final List<ApprovedBumper> bumpers;
  final List<ApprovedGuide> guides;
  // Decorative references are not automatically considered colliders.
  final List<Offset> landmarks;
  String get coverAsset => 'assets/universe_covers/${universe.name}.png';
}

class ApprovedArtworkCatalog {
  static const Rect imageDrawRect = Rect.fromLTWH(12, 12, 376, 736);
  static const int sourceWidth = 1024;
  static const int sourceHeight = 1536;
  static Offset sourcePixelToWorld(num x, num y) => Offset(
    imageDrawRect.left + x * imageDrawRect.width / sourceWidth,
    imageDrawRect.top + y * imageDrawRect.height / sourceHeight,
  );
  static double pixelRadiusToWorld(num radius) =>
      radius * 0.419456804; // geometric mean of x/y image scale
  static ApprovedBoardGeometry forTable(PinballTableId id) => switch (id) {
    PinballTableId.astralOrrery => ApprovedBoardGeometry(
      id: PinballTableId.astralOrrery, universe: PinballUniverseId.celestial,
      feature: "Starfield crystal triangle / orbital side channels",
      bumpers: <ApprovedBumper>[
        ApprovedBumper(sourcePixelToWorld(399, 486), pixelRadiusToWorld(44), 500),
        ApprovedBumper(sourcePixelToWorld(597, 487), pixelRadiusToWorld(44), 700),
        ApprovedBumper(sourcePixelToWorld(496, 591), pixelRadiusToWorld(49), 850),
      ],
      guides: <ApprovedGuide>[
        ApprovedGuide(sourcePixelToWorld(974, 326), sourcePixelToWorld(812, 198), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(820, 247), sourcePixelToWorld(650, 359), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(83, 380), sourcePixelToWorld(125, 330), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(125, 330), sourcePixelToWorld(180, 355), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(180, 355), sourcePixelToWorld(252, 412), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(252, 412), sourcePixelToWorld(265, 482), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(751, 360), sourcePixelToWorld(800, 300), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(800, 300), sourcePixelToWorld(856, 285), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(856, 285), sourcePixelToWorld(908, 335), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(824, 335), sourcePixelToWorld(840, 436), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(133, 790), sourcePixelToWorld(250, 903), 5 * 376 / 1024, kicker: true),
        ApprovedGuide(sourcePixelToWorld(250, 903), sourcePixelToWorld(142, 890), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(881, 790), sourcePixelToWorld(776, 904), 5 * 376 / 1024, kicker: true),
        ApprovedGuide(sourcePixelToWorld(776, 904), sourcePixelToWorld(869, 889), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(140, 980), sourcePixelToWorld(141, 1100), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(141, 1100), sourcePixelToWorld(290, 1170), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(884, 980), sourcePixelToWorld(881, 1101), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(881, 1101), sourcePixelToWorld(728, 1170), 5 * 376 / 1024, kicker: false),
      ],
      landmarks: <Offset>[
        sourcePixelToWorld(512, 215), // ORRERY
        sourcePixelToWorld(868, 331), // STAR PORTAL
        sourcePixelToWorld(161, 818), // CONSTELLATION TARGET
      ],
    ),
    PinballTableId.moonfallSanctuary => ApprovedBoardGeometry(
      id: PinballTableId.moonfallSanctuary, universe: PinballUniverseId.celestial,
      feature: "Asymmetric lunar upper arc / inclined moonbridge",
      bumpers: <ApprovedBumper>[
        ApprovedBumper(sourcePixelToWorld(396, 478), pixelRadiusToWorld(42), 650),
        ApprovedBumper(sourcePixelToWorld(602, 483), pixelRadiusToWorld(40), 700),
        ApprovedBumper(sourcePixelToWorld(490, 599), pixelRadiusToWorld(50), 1050),
      ],
      guides: <ApprovedGuide>[
        ApprovedGuide(sourcePixelToWorld(99, 225), sourcePixelToWorld(136, 190), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(136, 190), sourcePixelToWorld(251, 184), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(251, 184), sourcePixelToWorld(305, 244), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(727, 193), sourcePixelToWorld(810, 154), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(810, 154), sourcePixelToWorld(900, 202), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(900, 202), sourcePixelToWorld(943, 295), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(135, 711), sourcePixelToWorld(213, 671), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(213, 671), sourcePixelToWorld(299, 706), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(693, 670), sourcePixelToWorld(788, 719), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(145, 983), sourcePixelToWorld(183, 1076), 5 * 376 / 1024, kicker: true),
        ApprovedGuide(sourcePixelToWorld(183, 1076), sourcePixelToWorld(283, 1140), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(838, 986), sourcePixelToWorld(798, 1085), 5 * 376 / 1024, kicker: true),
        ApprovedGuide(sourcePixelToWorld(798, 1085), sourcePixelToWorld(708, 1146), 5 * 376 / 1024, kicker: false),
      ],
      landmarks: <Offset>[
        sourcePixelToWorld(750, 253), // MOON ARC
        sourcePixelToWorld(251, 671), // TIDAL WELL
        sourcePixelToWorld(512, 904), // MOONBRIDGE EXIT
      ],
    ),
    PinballTableId.nebulaTempest => ApprovedBoardGeometry(
      id: PinballTableId.nebulaTempest, universe: PinballUniverseId.celestial,
      feature: "Storm diagonals / twin offset stellar channels",
      bumpers: <ApprovedBumper>[
        ApprovedBumper(sourcePixelToWorld(365, 471), pixelRadiusToWorld(41), 550),
        ApprovedBumper(sourcePixelToWorld(633, 490), pixelRadiusToWorld(42), 650),
        ApprovedBumper(sourcePixelToWorld(410, 637), pixelRadiusToWorld(39), 650),
        ApprovedBumper(sourcePixelToWorld(676, 739), pixelRadiusToWorld(39), 750),
      ],
      guides: <ApprovedGuide>[
        ApprovedGuide(sourcePixelToWorld(967, 335), sourcePixelToWorld(808, 199), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(836, 237), sourcePixelToWorld(637, 361), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(92, 192), sourcePixelToWorld(175, 252), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(175, 252), sourcePixelToWorld(286, 316), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(740, 183), sourcePixelToWorld(827, 252), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(827, 252), sourcePixelToWorld(854, 352), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(72, 516), sourcePixelToWorld(143, 590), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(143, 590), sourcePixelToWorld(230, 620), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(932, 491), sourcePixelToWorld(858, 580), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(858, 580), sourcePixelToWorld(770, 629), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(138, 935), sourcePixelToWorld(201, 1035), 5 * 376 / 1024, kicker: true),
        ApprovedGuide(sourcePixelToWorld(201, 1035), sourcePixelToWorld(306, 1118), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(890, 974), sourcePixelToWorld(839, 1060), 5 * 376 / 1024, kicker: true),
        ApprovedGuide(sourcePixelToWorld(839, 1060), sourcePixelToWorld(739, 1130), 5 * 376 / 1024, kicker: false),
      ],
      landmarks: <Offset>[
        sourcePixelToWorld(509, 266), // STORM CORE
        sourcePixelToWorld(235, 655), // LEFT STORM
        sourcePixelToWorld(801, 655), // RIGHT STORM
      ],
    ),
    PinballTableId.circuitVelocity => ApprovedBoardGeometry(
      id: PinballTableId.circuitVelocity, universe: PinballUniverseId.neon,
      feature: "Five neon pop targets / acceleration arrow chute",
      bumpers: <ApprovedBumper>[
        ApprovedBumper(sourcePixelToWorld(394, 219), pixelRadiusToWorld(43), 600),
        ApprovedBumper(sourcePixelToWorld(626, 218), pixelRadiusToWorld(43), 600),
        ApprovedBumper(sourcePixelToWorld(316, 359), pixelRadiusToWorld(42), 650),
        ApprovedBumper(sourcePixelToWorld(510, 370), pixelRadiusToWorld(46), 1000),
        ApprovedBumper(sourcePixelToWorld(717, 358), pixelRadiusToWorld(42), 650),
      ],
      guides: <ApprovedGuide>[
        ApprovedGuide(sourcePixelToWorld(971, 322), sourcePixelToWorld(814, 199), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(844, 236), sourcePixelToWorld(645, 363), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(102, 275), sourcePixelToWorld(159, 343), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(159, 343), sourcePixelToWorld(229, 419), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(915, 277), sourcePixelToWorld(863, 345), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(863, 345), sourcePixelToWorld(787, 417), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(151, 598), sourcePixelToWorld(202, 614), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(202, 614), sourcePixelToWorld(241, 784), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(859, 600), sourcePixelToWorld(794, 629), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(794, 629), sourcePixelToWorld(762, 784), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(169, 1026), sourcePixelToWorld(276, 1195), 5 * 376 / 1024, kicker: true),
        ApprovedGuide(sourcePixelToWorld(855, 1029), sourcePixelToWorld(750, 1195), 5 * 376 / 1024, kicker: true),
        ApprovedGuide(sourcePixelToWorld(391, 1152), sourcePixelToWorld(438, 1280), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(635, 1153), sourcePixelToWorld(584, 1280), 5 * 376 / 1024, kicker: false),
      ],
      landmarks: <Offset>[
        sourcePixelToWorld(514, 748), // CENTRAL ACCELERATOR
        sourcePixelToWorld(515, 1185), // TURBO ARROWS
      ],
    ),
    PinballTableId.quantumGrid => ApprovedBoardGeometry(
      id: PinballTableId.quantumGrid, universe: PinballUniverseId.neon,
      feature: "Diagonal phase relays / offset pads",
      bumpers: <ApprovedBumper>[
        ApprovedBumper(sourcePixelToWorld(320, 342), pixelRadiusToWorld(38), 650),
        ApprovedBumper(sourcePixelToWorld(710, 368), pixelRadiusToWorld(41), 750),
        ApprovedBumper(sourcePixelToWorld(511, 774), pixelRadiusToWorld(57), 1050),
      ],
      guides: <ApprovedGuide>[
        ApprovedGuide(sourcePixelToWorld(971, 331), sourcePixelToWorld(808, 200), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(844, 245), sourcePixelToWorld(651, 368), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(79, 298), sourcePixelToWorld(146, 353), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(146, 353), sourcePixelToWorld(251, 420), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(927, 302), sourcePixelToWorld(868, 354), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(868, 354), sourcePixelToWorld(745, 435), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(169, 579), sourcePixelToWorld(263, 622), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(263, 622), sourcePixelToWorld(328, 705), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(846, 597), sourcePixelToWorld(771, 665), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(771, 665), sourcePixelToWorld(718, 748), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(165, 1029), sourcePixelToWorld(232, 1166), 5 * 376 / 1024, kicker: true),
        ApprovedGuide(sourcePixelToWorld(844, 1030), sourcePixelToWorld(782, 1169), 5 * 376 / 1024, kicker: true),
        ApprovedGuide(sourcePixelToWorld(370, 940), sourcePixelToWorld(464, 984), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(652, 952), sourcePixelToWorld(554, 992), 5 * 376 / 1024, kicker: false),
      ],
      landmarks: <Offset>[
        sourcePixelToWorld(217, 675), // LEFT PHASE
        sourcePixelToWorld(827, 673), // RIGHT PHASE
        sourcePixelToWorld(510, 735), // RELAY CORE
      ],
    ),
    PinballTableId.reactorRush => ApprovedBoardGeometry(
      id: PinballTableId.reactorRush, universe: PinballUniverseId.neon,
      feature: "Heavy central reactor / perimeter surge targets",
      bumpers: <ApprovedBumper>[
        ApprovedBumper(sourcePixelToWorld(510, 756), pixelRadiusToWorld(102), 1500),
        ApprovedBumper(sourcePixelToWorld(316, 360), pixelRadiusToWorld(43), 600),
        ApprovedBumper(sourcePixelToWorld(717, 364), pixelRadiusToWorld(43), 600),
        ApprovedBumper(sourcePixelToWorld(515, 198), pixelRadiusToWorld(41), 700),
      ],
      guides: <ApprovedGuide>[
        ApprovedGuide(sourcePixelToWorld(974, 337), sourcePixelToWorld(808, 205), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(835, 231), sourcePixelToWorld(649, 361), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(107, 211), sourcePixelToWorld(188, 273), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(188, 273), sourcePixelToWorld(240, 378), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(920, 209), sourcePixelToWorld(827, 310), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(827, 310), sourcePixelToWorld(784, 386), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(105, 850), sourcePixelToWorld(179, 798), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(179, 798), sourcePixelToWorld(257, 871), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(918, 850), sourcePixelToWorld(837, 801), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(837, 801), sourcePixelToWorld(770, 872), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(190, 1007), sourcePixelToWorld(272, 1182), 5 * 376 / 1024, kicker: true),
        ApprovedGuide(sourcePixelToWorld(833, 1011), sourcePixelToWorld(749, 1186), 5 * 376 / 1024, kicker: true),
      ],
      landmarks: <Offset>[
        sourcePixelToWorld(510, 762), // REACTOR CORE
        sourcePixelToWorld(514, 1170), // OVERDRIVE CHUTE
      ],
    ),
    PinballTableId.grandMechanism => ApprovedBoardGeometry(
      id: PinballTableId.grandMechanism, universe: PinballUniverseId.clockwork,
      feature: "Three brass domes / monumental turning gear",
      bumpers: <ApprovedBumper>[
        ApprovedBumper(sourcePixelToWorld(356, 202), pixelRadiusToWorld(51), 650),
        ApprovedBumper(sourcePixelToWorld(510, 131), pixelRadiusToWorld(51), 850),
        ApprovedBumper(sourcePixelToWorld(665, 203), pixelRadiusToWorld(52), 650),
      ],
      guides: <ApprovedGuide>[
        ApprovedGuide(sourcePixelToWorld(61, 294), sourcePixelToWorld(110, 216), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(110, 216), sourcePixelToWorld(194, 179), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(194, 179), sourcePixelToWorld(269, 235), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(937, 286), sourcePixelToWorld(886, 213), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(886, 213), sourcePixelToWorld(807, 185), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(807, 185), sourcePixelToWorld(758, 239), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(164, 760), sourcePixelToWorld(239, 825), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(239, 825), sourcePixelToWorld(301, 857), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(861, 757), sourcePixelToWorld(797, 829), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(797, 829), sourcePixelToWorld(745, 859), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(143, 956), sourcePixelToWorld(187, 1062), 5 * 376 / 1024, kicker: true),
        ApprovedGuide(sourcePixelToWorld(187, 1062), sourcePixelToWorld(292, 1150), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(853, 953), sourcePixelToWorld(804, 1066), 5 * 376 / 1024, kicker: true),
        ApprovedGuide(sourcePixelToWorld(804, 1066), sourcePixelToWorld(707, 1150), 5 * 376 / 1024, kicker: false),
      ],
      landmarks: <Offset>[
        sourcePixelToWorld(511, 429), // MASTER CLOCK
        sourcePixelToWorld(515, 990), // CROWN GEAR
      ],
    ),
    PinballTableId.chronoCitadel => ApprovedBoardGeometry(
      id: PinballTableId.chronoCitadel, universe: PinballUniverseId.clockwork,
      feature: "Timed vault gate / two trapped balls / clock face",
      bumpers: <ApprovedBumper>[
        ApprovedBumper(sourcePixelToWorld(357, 202), pixelRadiusToWorld(50), 650),
        ApprovedBumper(sourcePixelToWorld(665, 206), pixelRadiusToWorld(50), 650),
        ApprovedBumper(sourcePixelToWorld(515, 759), pixelRadiusToWorld(39), 750),
      ],
      guides: <ApprovedGuide>[
        ApprovedGuide(sourcePixelToWorld(96, 168), sourcePixelToWorld(175, 122), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(175, 122), sourcePixelToWorld(285, 134), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(920, 184), sourcePixelToWorld(836, 122), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(836, 122), sourcePixelToWorld(751, 130), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(153, 575), sourcePixelToWorld(243, 616), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(243, 616), sourcePixelToWorld(321, 685), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(862, 572), sourcePixelToWorld(777, 621), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(777, 621), sourcePixelToWorld(701, 694), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(114, 1006), sourcePixelToWorld(209, 1049), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(209, 1049), sourcePixelToWorld(303, 1165), 5 * 376 / 1024, kicker: true),
        ApprovedGuide(sourcePixelToWorld(899, 1005), sourcePixelToWorld(814, 1058), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(814, 1058), sourcePixelToWorld(717, 1165), 5 * 376 / 1024, kicker: true),
      ],
      landmarks: <Offset>[
        sourcePixelToWorld(512, 435), // TIME DIAL
        sourcePixelToWorld(508, 1000), // MULTIBALL VAULT
        sourcePixelToWorld(510, 926), // RELEASE GATE
      ],
    ),
    PinballTableId.brassLabyrinth => ApprovedBoardGeometry(
      id: PinballTableId.brassLabyrinth, universe: PinballUniverseId.clockwork,
      feature: "Two independently gated brass tunnels / labyrinth keys",
      bumpers: <ApprovedBumper>[
        ApprovedBumper(sourcePixelToWorld(355, 206), pixelRadiusToWorld(47), 450),
        ApprovedBumper(sourcePixelToWorld(667, 207), pixelRadiusToWorld(47), 450),
        ApprovedBumper(sourcePixelToWorld(342, 764), pixelRadiusToWorld(30), 500),
        ApprovedBumper(sourcePixelToWorld(687, 763), pixelRadiusToWorld(30), 500),
      ],
      guides: <ApprovedGuide>[
        ApprovedGuide(sourcePixelToWorld(63, 335), sourcePixelToWorld(130, 282), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(130, 282), sourcePixelToWorld(199, 328), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(951, 327), sourcePixelToWorld(871, 288), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(871, 288), sourcePixelToWorld(795, 340), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(134, 545), sourcePixelToWorld(194, 620), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(194, 620), sourcePixelToWorld(254, 671), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(895, 535), sourcePixelToWorld(828, 623), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(828, 623), sourcePixelToWorld(767, 682), 6 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(149, 899), sourcePixelToWorld(180, 924), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(250, 1050), sourcePixelToWorld(282, 1112), 5 * 376 / 1024, kicker: true),
        ApprovedGuide(sourcePixelToWorld(859, 899), sourcePixelToWorld(828, 924), 5 * 376 / 1024, kicker: false),
        ApprovedGuide(sourcePixelToWorld(765, 1050), sourcePixelToWorld(728, 1114), 5 * 376 / 1024, kicker: true),
      ],
      landmarks: <Offset>[
        sourcePixelToWorld(249, 908), // LEFT SHIFT GATE
        sourcePixelToWorld(747, 908), // RIGHT SHIFT GATE
        sourcePixelToWorld(512, 962), // GEAR LABYRINTH
      ],
    ),
  };
}