import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../audio/pinball_audio.dart';
import 'developer_scenarios.dart';
import 'citadel_ball_lock.dart';
import 'approved_board_geometry.dart';
import 'artwork_ramp_network.dart';
import 'flipper_art_profile.dart';
import 'upper_return_lane.dart';
import 'machine_passages.dart';
import 'arcade_objectives.dart';
import 'rollover_bank.dart';
import 'spinner_target.dart';
import 'kickout_saucer.dart';
import 'arcade_contact.dart';
import 'multiball_contact.dart';
import 'brass_switchyard.dart';
import 'plunger_model.dart';
import 'moonbridge_ramp.dart';
import 'shooter_lane.dart';
import 'lower_playfield.dart';
import 'swept_rail.dart';
import 'table_data.dart';

const double _boardWidth = 400;
const double _boardHeight = 760;
const double _ballRadius = 7.5;
const double _flipperRadius = 9.5;

class PinballHud {
  const PinballHud({
    required this.score,
    required this.balls,
    required this.mode,
    required this.isReady,
    required this.isPaused,
    required this.isMultiball,
    required this.awardLabel,
    this.objectiveLabel = '',
  });

  final int score;
  final int balls;
  final String mode;
  final bool isReady;
  final bool isPaused;
  final bool isMultiball;
  final String awardLabel;
  final String objectiveLabel;
}

class _Ball {
  _Ball(this.position, this.velocity);

  Offset position;
  Offset velocity;
  bool inShooter = false;
  bool inShooterLane = false;
  double portalCooldown = 0;
  double? launchPower;
  // Raised Moonbridge travel is a distinct, collider-free flight state.
  double moonbridgeDistance = -1;
  double moonbridgeCooldown = 0;
  // Separate raised route state for the approved painted side ramps.
  int artworkRampIndex = -1;
  double artworkRampDistance = 0;
  double artworkRampCooldown = 0;
  // A separate upper launch-channel state. The physical plunger still moves
  // straight up; the raised return directs the ball onto each unique board.
  double upperReturnDistance = -1;
  double upperReturnSpeed = 0;
  // Independent elevated travel state for Brass Labyrinth's two tunnel routes.
  int switchyardLane = -1;
  double switchyardDistance = 0;
  double switchyardCooldown = 0;
  int passageIndex = -1;
  double passageDistance = 0;
  double passageSpeed = 0;
  double passageCooldown = 0;
  double saucerReleaseAt = -1;
  double saucerCooldown = 0;
  final List<Offset> trail = <Offset>[];
  final Map<int, double> lastBumperHit = <int, double>{};

  bool get onFreeDeck => !inShooter && !inShooterLane &&
      moonbridgeDistance < 0 && artworkRampIndex < 0 &&
      upperReturnDistance < 0 && switchyardLane < 0 && passageIndex < 0 &&
      saucerReleaseAt < 0;
}

class _Segment {
  const _Segment(this.a, this.b, {this.width = 1.5, this.kicker = false});

  final Offset a;
  final Offset b;
  final double bounce = 0.84;
  final double width;
  final bool kicker;
}

class _Bumper {
  const _Bumper(this.center, this.radius, this.value);

  final Offset center;
  final double radius;
  final int value;
}

class _Impact {
  _Impact(this.center, this.color, {this.size = 1});
  final Offset center;
  final Color color;
  final double duration = 0.32;
  final double size;
  double age = 0;
}

/// Early playable interaction prototype. The final physics implementation will
/// use Forge2D bodies and joints after a Codespace compile/playtest pass.
class PinballGame extends FlameGame {
  PinballGame({required this.table, required this.onGameFinished, this.audio})
    : hud = ValueNotifier<PinballHud>(
        PinballHud(
          score: 0,
          balls: 3,
          mode: table.modeNames.first,
          isReady: true,
          isPaused: false,
          isMultiball: false,
          awardLabel: '',
        ),
      );

  final PinballTableInfo table;
  // Every machine has independently traced physics from the original approved
  // cover. Never substitute the same obstacle layout across variants.
  late final ApprovedBoardGeometry _approvedGeometry =
      ApprovedArtworkCatalog.forTable(table.id);
  // Geometry-first cabinet: no painted-in mechanical parts in gameplay.
  // The legacy renderer remains available for rollback/reference only.
  final bool _geometryFirst = true;
  bool get _approvedArtworkEnabled => true;
  late final FlipperArtProfile _flipperProfile =
      FlipperArtProfile.forUniverse(table.universe);
  Offset get _leftPivot => _flipperProfile.leftPivot;
  Offset get _rightPivot => _flipperProfile.rightPivot;
  late final LowerPlayfield _lowerDeck = LowerPlayfield(_leftPivot, _rightPivot);
  late final List<ArtworkRamp> _artworkRamps =
      ArtworkRampNetwork.forTable(table.id);
  late final ArcadeObjectives _objectives = ArcadeObjectives(table);
  late final RolloverBank _rolloverBank = RolloverBank(table.id);
  late final SpinnerTarget? _spinner = SpinnerTarget.forBoard(table.id);
  late final KickoutSaucer? _saucer = KickoutSaucer.forBoard(table.id);
  @visibleForTesting
  KickoutSaucer? get debugSaucer => _saucer;
  @visibleForTesting
  bool get debugBallInSaucer => _balls.any((b) => b.saucerReleaseAt >= 0);
  @visibleForTesting
  SpinnerTarget? get debugSpinner => _spinner;
  @visibleForTesting
  RolloverBank get debugRolloverBank => _rolloverBank;
  late final List<MachinePassage> _machinePassages =
      MachinePassageCatalog.forBoard(table.id);
  @visibleForTesting
  List<MachinePassage> get debugMachinePassages => _machinePassages;
  @visibleForTesting
  bool get debugBallInMachinePassage =>
      _balls.any((ball) => ball.passageIndex >= 0);
  @visibleForTesting
  int get debugLastMachinePassageExit => _lastMachinePassageExit;

  @visibleForTesting
  ArcadeObjectives get debugObjectives => _objectives;
  bool get _arcadeLayout => table.id == PinballTableId.astralOrrery;
  final ValueChanged<int> onGameFinished;
  final PinballAudio? audio;
  final ValueNotifier<PinballHud> hud;
  /// Bounded, event-driven evidence from the real solver, not fake test scores.
  /// The DEV panel observes this without causing a rebuild every physics tick.
  final ValueNotifier<List<String>> developerEvents =
      ValueNotifier<List<String>>(<String>[]);
  final PlungerModel plunger = PlungerModel();
  static const ShooterLane _shooterLane = ShooterLane();

  // Deterministic physics harness: tests can exercise actual gameplay rules
  // without decoding large artwork or launching a browser.
  @visibleForTesting
  void debugInitializePhysics() {
    if (_rails.isNotEmpty || _balls.isNotEmpty) {
      throw StateError('Physics must be initialized only once.');
    }
    _configureTable();
    _prepareBall();
  }

  @visibleForTesting
  void debugStepPhysics(double dt) {
    if (!_paused && !_finished) _simulate(dt);
  }

  @visibleForTesting
  List<Offset> get debugBallPositions =>
      List<Offset>.unmodifiable(_balls.map((ball) => ball.position));

  @visibleForTesting
  List<Offset> get debugBallVelocities =>
      List<Offset>.unmodifiable(_balls.map((ball) => ball.velocity));

  @visibleForTesting
  bool get debugBallInTube => _balls.any((ball) => ball.inShooterLane);

  @visibleForTesting
  bool get debugBallInUpperReturn =>
      _balls.any((ball) => ball.upperReturnDistance >= 0);

  @visibleForTesting
  bool get debugBallInMoonbridge =>
      _balls.any((ball) => ball.moonbridgeDistance >= 0);

  @visibleForTesting
  bool get debugBallInArtworkRamp =>
      _balls.any((ball) => ball.artworkRampIndex >= 0);

  @visibleForTesting
  int get debugLastArtworkRampExit => _lastArtworkRampExit;

  @visibleForTesting
  List<ArtworkRamp> get debugArtworkRamps => _artworkRamps;

  @visibleForTesting
  bool get debugBallInSwitchyard =>
      _balls.any((ball) => ball.switchyardLane >= 0);

  @visibleForTesting
  int get debugSwitchyardLastExitSide => _switchyardLastExitSide;

  @visibleForTesting
  bool get debugSwitchyardOpenLeft => BrassSwitchyard.leftOpen(_time);

  @visibleForTesting
  int get debugCitadelLockedBalls => _citadelLockedBalls;

  @visibleForTesting
  bool get debugCitadelReleased => _citadelReleased;


  @visibleForTesting
  void debugPlaceBall(Offset position, Offset velocity) {
    _balls
      ..clear()
      ..add(_Ball(position, velocity));
    _notifyHud();
  }

  /// Repeat real contact scenarios without restarting the app. No points are
  /// injected directly: the physics collision or drain must actually occur.
  bool runDeveloperScenario(PinballDeveloperScenario scenario) {
    if (_rails.isEmpty || !scenario.supports(table.id)) return false;
    developerSession = true;
    if (_paused) togglePause();
    if (_finished) restart();
    _logDeveloperEvent('TEST ${scenario.label}');
    switch (scenario) {
      case PinballDeveloperScenario.weakLaunch:
        restart();
        launch(strength: 0.05);
      case PinballDeveloperScenario.skillLaunch:
        restart();
        launch(strength: 0.17);
      case PinballDeveloperScenario.mediumLaunch:
        restart();
        launch(strength: 0.6);
      case PinballDeveloperScenario.fullLaunch:
        restart();
        launch(strength: 1);
      case PinballDeveloperScenario.leftFlipper:
        _aimDeveloperFlipperContact(true);
        leftPressed = true;
        rightPressed = false;
      case PinballDeveloperScenario.rightFlipper:
        _aimDeveloperFlipperContact(false);
        leftPressed = false;
        rightPressed = true;
      case PinballDeveloperScenario.bumperContact:
        final bumper = _bumpers.first;
        // Approach from the open lower face. On Chrono Citadel the upper
        // guide crosses directly above this bumper, so a top-down test ball
        // hits the rail first and never exercises the bumper collider.
        debugPlaceBall(
          Offset(bumper.center.dx, bumper.center.dy + bumper.radius + 30),
          const Offset(0, -450),
        );
        leftPressed = false;
        rightPressed = false;
      case PinballDeveloperScenario.moonbridgeRamp:
        if (table.id != PinballTableId.moonfallSanctuary) return false;
        // Enter through the real ramp sensor on the following physics frame.
        debugPlaceBall(const Offset(290, 529), const Offset(0, -480));
        leftPressed = false;
        rightPressed = false;
      case PinballDeveloperScenario.citadelLock:
        if (table.id != PinballTableId.chronoCitadel) return false;
        // Advance into the next naturally OPEN gate phase. The ball must
        // physically enter the vault; the button never gives free points.
        _advanceDeveloperGatePhase(3.0);
        debugPlaceBall(const Offset(198, 496), const Offset(0, 330));
        leftPressed = false;
        rightPressed = false;
      case PinballDeveloperScenario.citadelRelease:
        if (table.id != PinballTableId.chronoCitadel) return false;
        // Aim a moving test ball at the real CLOSED gate collision segment.
        _advanceDeveloperGatePhase(0.1);
        debugPlaceBall(const Offset(200, 445), const Offset(0, 550));
        leftPressed = false;
        rightPressed = false;
      case PinballDeveloperScenario.brassLeftRoute:
      case PinballDeveloperScenario.brassRightRoute:
        if (table.id != PinballTableId.brassLabyrinth) return false;
        final left = scenario == PinballDeveloperScenario.brassLeftRoute;
        _advanceDeveloperSwitchyardPhase(left ? 0.6 : 3.8);
        debugPlaceBall(Offset(left ? 176 : 226, 366), const Offset(0, 820));
        leftPressed = false;
        rightPressed = false;
      case PinballDeveloperScenario.artLeftRamp:
      case PinballDeveloperScenario.artRightRamp:
        final side = scenario == PinballDeveloperScenario.artLeftRamp ? 0 : 1;
        final mouth = _artworkRamps[side].entrance;
        debugPlaceBall(mouth + const Offset(0, 13), const Offset(0, -620));
        leftPressed = false;
        rightPressed = false;
      case PinballDeveloperScenario.testMachineTunnel:
      case PinballDeveloperScenario.testMachineLoop:
        final side = scenario == PinballDeveloperScenario.testMachineTunnel
            ? 0 : 1;
        final route = _machinePassages[side];
        final tangent = route.entryDirection / route.entryDirection.distance;
        debugPlaceBall(
          route.entrance - tangent * 14,
          tangent * 530,
        );
        leftPressed = false;
        rightPressed = false;
      case PinballDeveloperScenario.dropTargetBank:
        final index = _objectives.targets.indexWhere(
          (t) => _objectives.healthAt(_objectives.targets.indexOf(t)) > 0,
        );
        if (index < 0) return false;
        final target = _objectives.targets[index];
        debugPlaceBall(
          target.center + Offset(0, target.radius + _ballRadius - 0.5),
          const Offset(0, -420),
        );
        leftPressed = false;
        rightPressed = false;
      case PinballDeveloperScenario.rolloverContact:
        final index = _rolloverBank.switches.indexWhere(
          (s) => !_rolloverBank.isLit(_rolloverBank.switches.indexOf(s)),
        );
        if (index < 0) return false;
        final center = _rolloverBank.switches[index].center;
        debugPlaceBall(center - const Offset(0, 3), const Offset(0, 500));
        leftPressed = false;
        rightPressed = false;
      case PinballDeveloperScenario.spinnerContact:
        final spinner = _spinner!;
        debugPlaceBall(spinner.center - const Offset(0, 3),
            const Offset(0, 700));
        leftPressed = false;
        rightPressed = false;
      case PinballDeveloperScenario.saucerContact:
        final saucer = _saucer!;
        debugPlaceBall(saucer.center - const Offset(0, 12),
            const Offset(0, 400));
        leftPressed = false;
        rightPressed = false;
      case PinballDeveloperScenario.drain:
        debugPlaceBall(const Offset(200, 750), const Offset(0, 400));
        leftPressed = false;
        rightPressed = false;
      case PinballDeveloperScenario.resetRound:
        restart();
    }
    return true;
  }

  void _advanceDeveloperGatePhase(double phase) {
    final cycle = (_time / CitadelBallLock.period).floor();
    var target = cycle * CitadelBallLock.period + phase;
    if (target <= _time) target += CitadelBallLock.period;
    _time = target;
  }

  void _aimDeveloperFlipperContact(bool left) {
    // The developer harness must use the exact same illustrated pivot,
    // length and rotation as actual physical/flipper rendering.
    final pivot = left ? _leftPivot : _rightPivot;
    final raisedTip = _flipperTip(pivot, left, 1);
    final midpoint = Offset.lerp(pivot, raisedTip, 0.5)!;
    debugPlaceBall(midpoint - const Offset(0, 18), const Offset(0, 430));
  }

  void _advanceDeveloperSwitchyardPhase(double phase) {
    final cycle = (_time / BrassSwitchyard.cycleSeconds).floor();
    var target = cycle * BrassSwitchyard.cycleSeconds + phase;
    if (target <= _time) target += BrassSwitchyard.cycleSeconds;
    _time = target;
  }

  /// Move exactly one fixed physics frame while PAUSED. The running game,
  /// sound settings, table, and current ball remain in place.
  bool developerStepPausedPhysics() {
    if (!_paused || _finished || _rails.isEmpty) return false;
    developerSession = true;
    _simulate(1 / 120);
    _logDeveloperEvent('STEP 1/120');
    return true;
  }

  void clearDeveloperEvents() => developerEvents.value = <String>[];

  void _logDeveloperEvent(String detail) {
    if (!developerSession) return;
    final entry = '${_time.toStringAsFixed(2)}s  $detail';
    final recent = developerEvents.value;
    developerEvents.value = <String>[
      ...recent.skip(recent.length > 9 ? recent.length - 9 : 0),
      entry,
    ];
  }

  /// Diagnostic layer uses real solver coordinates; never final playfield art.
  bool developerCollisionOverlay = false;

  /// Diagnostic injections must never enter the player's high-score record.
  bool developerSession = false;

  final List<_Ball> _balls = <_Ball>[];
  final List<_Segment> _rails = <_Segment>[];
  final List<_Bumper> _bumpers = <_Bumper>[];
  final List<_Impact> _impacts = <_Impact>[];
  final Map<int, double> _bumperLastGlow = <int, double>{};
  ui.Image? _ballSprite;
  ui.Image? _bumperSprite;
  // Batch 014: top-down artwork shares the existing circular bumper collider.
  ui.Image? _astralBumperSprite;
  ui.Image? _astralBumperHitSprite;
  ui.Image? _moonbridgeIdleSprite;
  ui.Image? _moonbridgeActiveSprite;
  ui.Image? _leftFlipperArtwork;
  ui.Image? _rightFlipperArtwork;
  final List<ui.Image?> _citadelLockSprites = List<ui.Image?>.filled(3, null);
  ui.Image? _citadelGateClosedSprite;
  ui.Image? _citadelGateOpenSprite;
  ui.Image? _brassTrackSprite;
  ui.Image? _brassLeftActiveSprite;
  ui.Image? _brassRightActiveSprite;
  ui.Image? _brassGateOpenSprite;
  ui.Image? _brassGateClosedSprite;
  // Batch 019: sprites warped into the exact existing slingshot rail triangles.
  ui.Image? _slingLeftIdle;
  ui.Image? _slingLeftHit;
  ui.Image? _slingRightIdle;
  ui.Image? _slingRightHit;
  double _slingLeftFlashUntil = -1;
  double _slingRightFlashUntil = -1;
  ui.Image? _backplateSprite;
  ui.Image? _hazardSprite;
  bool _spritesReleased = false;

  bool leftPressed = false;
  bool rightPressed = false;
  bool _paused = false;
  bool _finished = false;
  bool _multiballAwarded = false;
  int _citadelLockedBalls = 0;
  bool _citadelReleased = false;
  int _lastArtworkRampExit = -1;
  int _lastMachinePassageExit = -1;
  int _switchyardLastExitSide = -1;
  int _score = 0;
  int _ballsToPlay = 3;
  int _hits = 0;
  double _time = 0;
  double _accumulator = 0;
  double _leftLift = 0;
  double _rightLift = 0;
  double _cinematicTime = -1;
  double _shake = 0;
  double _scoreBoostUntil = 0;
  double _lastBankGlow = -100;
  double _ballSaverUntil = 0;
  double _awardTextUntil = 0;
  double _lastRailImpact = -100;
  String _awardText = '';
  bool reducedMotion = false;

  @override
  Color backgroundColor() => const Color(0xFF02040C);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _configureTable();
    _ballSprite = await _loadSprite('assets/gameplay/steel_ball.png', 128);
    if (_geometryFirst) {
      if (!_spritesReleased) _prepareBall();
      return;
    }
    // Artwork already contains its own physical bumper shells. Preserve
    // scoring and hit flashes without decoding unused duplicate housing art.
    if (!_approvedArtworkEnabled) {
      _bumperSprite = await _loadSprite(
        'assets/gameplay/bumper_${table.universe.name}.png', 192,
      );
    }
    if (_arcadeLayout && !_approvedArtworkEnabled) {
      _astralBumperSprite = await _loadSprite(
        'assets/gameplay/mechanical/pop_bumper_blue_idle.png',
        128,
      );
      _astralBumperHitSprite = await _loadSprite(
        'assets/gameplay/mechanical/pop_bumper_blue_hit.png',
        128,
      );
      _slingLeftIdle = await _loadSprite(
        'assets/gameplay/mechanical/slingshot_left_idle_aligned.png', 96,
      );
      _slingLeftHit = await _loadSprite(
        'assets/gameplay/mechanical/slingshot_left_hit_aligned.png', 96,
      );
      _slingRightIdle = await _loadSprite(
        'assets/gameplay/mechanical/slingshot_right_idle_aligned.png', 96,
      );
      _slingRightHit = await _loadSprite(
        'assets/gameplay/mechanical/slingshot_right_hit_aligned.png', 96,
      );
    }
    if (table.id == PinballTableId.moonfallSanctuary &&
        !_approvedArtworkEnabled) {
      _moonbridgeIdleSprite = await _loadSprite(
        'assets/gameplay/mechanical/moonbridge_ramp_idle.png', 600,
      );
      _moonbridgeActiveSprite = await _loadSprite(
        'assets/gameplay/mechanical/moonbridge_ramp_active.png', 600,
      );
    }
    if (table.id == PinballTableId.chronoCitadel) {
      for (var i = 0; i < _citadelLockSprites.length; i++) {
        _citadelLockSprites[i] = await _loadSprite(
          'assets/gameplay/mechanical/citadel_lock_$i.png', 184,
        );
      }
      _citadelGateClosedSprite = await _loadSprite(
        'assets/gameplay/mechanical/citadel_gate_closed.png', 336,
      );
      _citadelGateOpenSprite = await _loadSprite(
        'assets/gameplay/mechanical/citadel_gate_open.png', 336,
      );
    }
    if (table.id == PinballTableId.brassLabyrinth) {
      _brassTrackSprite = await _loadSprite(
        'assets/gameplay/mechanical/brass_switchyard_track.png', 600,
      );
      _brassLeftActiveSprite = await _loadSprite(
        'assets/gameplay/mechanical/brass_switchyard_left_active.png', 600,
      );
      _brassRightActiveSprite = await _loadSprite(
        'assets/gameplay/mechanical/brass_switchyard_right_active.png', 600,
      );
      _brassGateOpenSprite = await _loadSprite(
        'assets/gameplay/mechanical/brass_switchyard_gate_open.png', 180,
      );
      _brassGateClosedSprite = await _loadSprite(
        'assets/gameplay/mechanical/brass_switchyard_gate_closed.png', 180,
      );
    }
    // Gameplay uses a cover with baked-in paddles removed. The active flipper
    // sprites are cut from the very same original approved artwork.
    _backplateSprite = await _loadSprite(
      'assets/gameplay/board_rebuild/${table.id.name}_mechanical.webp',
      1024,
    );
    if (_backplateSprite != null) {
      _leftFlipperArtwork = await _loadSprite(
        'assets/gameplay/flippers/${table.universe.name}_left_flipper.png',
        256,
      );
      _rightFlipperArtwork = await _loadSprite(
        'assets/gameplay/flippers/${table.universe.name}_right_flipper.png',
        256,
      );
    } else {
      // Keep an image fallback if a browser cannot decode the new WebP.
      _backplateSprite = await _loadSprite(_approvedGeometry.coverAsset, 1024);
    }
    final hazardAsset = switch (table.universe) {
      PinballUniverseId.celestial when table.variant == 0 =>
        'assets/gameplay/mechanical/capture_hole_violet.png',
      PinballUniverseId.neon when table.variant == 2 =>
        'assets/gameplay/reactor_neon.png',
      PinballUniverseId.clockwork when table.variant != 1 =>
        'assets/gameplay/gear_clockwork.png',
      _ => null,
    };
    if (hazardAsset != null && !_approvedArtworkEnabled) {
      _hazardSprite = await _loadSprite(hazardAsset, 192);
    }
    if (_spritesReleased) return;
    _prepareBall();
  }

  Future<ui.Image?> _loadSprite(String asset, int targetWidth) async {
    try {
      final data = await rootBundle.load(asset);
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
        targetWidth: targetWidth,
      );
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (_spritesReleased) {
        frame.image.dispose();
        return null;
      }
      return frame.image;
    } catch (error) {
      // Keep playable fallbacks, but surface missing asset declarations in logs.
      debugPrint('PINBALL ASSET FAILED: $asset ($error)');
      return null;
    }
  }

  void releaseSprites() {
    _spritesReleased = true;
    _ballSprite?.dispose();
    _bumperSprite?.dispose();
    _astralBumperSprite?.dispose();
    _astralBumperHitSprite?.dispose();
    _moonbridgeIdleSprite?.dispose();
    _moonbridgeActiveSprite?.dispose();
    _leftFlipperArtwork?.dispose();
    _rightFlipperArtwork?.dispose();
    for (final image in _citadelLockSprites) { image?.dispose(); }
    _citadelGateClosedSprite?.dispose();
    _citadelGateOpenSprite?.dispose();
    _brassTrackSprite?.dispose();
    _brassLeftActiveSprite?.dispose();
    _brassRightActiveSprite?.dispose();
    _brassGateOpenSprite?.dispose();
    _brassGateClosedSprite?.dispose();
    _slingLeftIdle?.dispose();
    _slingLeftHit?.dispose();
    _slingRightIdle?.dispose();
    _slingRightHit?.dispose();
    _backplateSprite?.dispose();
    _hazardSprite?.dispose();
    _ballSprite = null;
    _bumperSprite = null;
    _astralBumperSprite = null;
    _astralBumperHitSprite = null;
    _moonbridgeIdleSprite = null;
    _moonbridgeActiveSprite = null;
    _leftFlipperArtwork = null;
    _rightFlipperArtwork = null;
    for (var i = 0; i < _citadelLockSprites.length; i++) {
      _citadelLockSprites[i] = null;
    }
    _citadelGateClosedSprite = null;
    _citadelGateOpenSprite = null;
    _brassTrackSprite = null;
    _brassLeftActiveSprite = null;
    _brassRightActiveSprite = null;
    _brassGateOpenSprite = null;
    _brassGateClosedSprite = null;
    _slingLeftIdle = null;
    _slingLeftHit = null;
    _slingRightIdle = null;
    _slingRightHit = null;
    _backplateSprite = null;
    _hazardSprite = null;
  }

  void _configureTable() {
    _rails.clear();
    _bumpers.clear();
    // Shared cabinet perimeter/shooter geometry is mechanical, not the table
    // obstacle layout. Everything inside it comes from this board's own map.
    _rails.addAll(const <_Segment>[
      _Segment(Offset(31, 690), Offset(31, 116)),
      _Segment(Offset(31, 116), Offset(63, 57)),
      _Segment(Offset(63, 57), Offset(330, 57)),
      _Segment(Offset(330, 57), Offset(369, 109)),
      _Segment(Offset(369, 109), Offset(369, 695)),
      _Segment(Offset(336, 205), Offset(336, 695)),
      _Segment(Offset(369, 105), Offset(315, 145)),
    ]);
    if (_geometryFirst) {
      // Inlane guides feed the outside ends of the paddles; outlanes remain
      // open. These very same segments are rendered as the real metal rails.
      for (final left in [true, false]) {
        final guide = _lowerDeck.feedGuide(left);
        for (var i = 1; i < guide.length; i++) {
          _rails.add(_Segment(guide[i - 1], guide[i],
              width: LowerPlayfield.railHalfWidth));
        }
      }
    }
    for (final target in _approvedGeometry.bumpers) {
      _bumpers.add(_Bumper(target.center, target.radius, target.value));
    }
    for (final guide in _approvedGeometry.guides) {
      _rails.add(_Segment(
        guide.a, guide.b, width: guide.width, kicker: guide.kicker,
      ));
    }
  }

  void _prepareBall() {
    if (_finished) return;
    final ball = _Ball(
      Offset(_shooterLane.centerX, _shooterLane.readyY),
      Offset.zero,
    )..inShooter = true;
    _balls.add(ball);
    _notifyHud();
  }

  /// Power is the ONLY shot variable. The ball remains on the shooter centerline
  /// until it reaches the real exit guide at the top of the tube.
  void launch({double strength = 1}) {
    if (_paused || _finished) return;
    var didLaunch = false;
    for (final ball in _balls) {
      if (!ball.inShooter) continue;
      ball.inShooter = false;
      ball.inShooterLane = true;
      ball.position = Offset(_shooterLane.centerX, _shooterLane.readyY);
      ball.velocity = Offset(0, _shooterLane.launchVelocityY(strength));
      ball.launchPower = strength;
      didLaunch = true;
    }
    if (didLaunch && !reducedMotion) _cinematicTime = 0;
    if (didLaunch) _pulse(const Offset(352, 651), table.accent, size: 1.8);
    if (didLaunch) audio?.play(PinballSound.launch);
    if (didLaunch) _logDeveloperEvent('PLUNGER ${(strength * 100).round()}%');
    _notifyHud();
  }

  void togglePause() {
    if (_finished) return;
    _paused = !_paused;
    _notifyHud();
  }

  void restart() {
    _balls.clear();
    _score = 0;
    _hits = 0;
    _objectives.reset();
    _rolloverBank.reset();
    _spinner?.reset();
    _lastBankGlow = -100;
    _ballsToPlay = 3;
    _finished = false;
    _paused = false;
    _multiballAwarded = false;
    _citadelLockedBalls = 0;
    _citadelReleased = false;
    _switchyardLastExitSide = -1;
    _lastArtworkRampExit = -1;
    _lastMachinePassageExit = -1;
    _impacts.clear();
    _bumperLastGlow.clear();
    _slingLeftFlashUntil = -1;
    _slingRightFlashUntil = -1;
    _cinematicTime = -1;
    _scoreBoostUntil = 0;
    _ballSaverUntil = 0;
    _awardTextUntil = 0;
    _awardText = '';
    _shake = 0;
    leftPressed = false;
    rightPressed = false;
    plunger.cancel();
    _prepareBall();
  }

  void _notifyHud() {
    if (_finished && hud.value.balls == 0) return;
    final modeIndex = _hits < 4
        ? 0
        : _hits < 10
        ? 1
        : _hits < 18
        ? 2
        : 3;
    hud.value = PinballHud(
      score: _score,
      balls: _ballsToPlay,
      mode: table.modeNames[modeIndex],
      isReady: _balls.any((ball) => ball.inShooter),
      isPaused: _paused,
      isMultiball: _balls.length > 1,
      awardLabel: _awardTextUntil > _time ? _awardText : '',
      objectiveLabel: '${_objectives.hudLabel}  •  LANES ${_rolloverBank.litCount}/3',
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_paused || _finished) return;
    _accumulator += math.min(dt, 0.05);
    const step = 1 / 120;
    var steps = 0;
    while (_accumulator >= step && steps < 6) {
      _simulate(step);
      _accumulator -= step;
      steps++;
    }
  }

  void _simulate(double dt) {
    _time += dt;
    final bankClear = !_balls.any((ball) => ball.onFreeDeck &&
        _objectives.targets.any((target) =>
            (ball.position - target.center).distance <=
                target.radius + _ballRadius + 2));
    if (_objectives.tick(_time, canRestore: bankClear)) _notifyHud();
    if (_rolloverBank.tick(_time)) _notifyHud();
    _advanceSpinner(dt);
    if (_awardText.isNotEmpty && _time >= _awardTextUntil) {
      _awardText = '';
      _notifyHud();
    }
    if (_cinematicTime >= 0) {
      _cinematicTime += dt;
      if (_cinematicTime > 1.35) _cinematicTime = -1;
    }
    _shake = math.max(0.0, _shake - dt * 6);
    for (final impact in List<_Impact>.of(_impacts)) {
      impact.age += dt;
      if (impact.age >= impact.duration) _impacts.remove(impact);
    }
    final previousLeftLift = _leftLift;
    final previousRightLift = _rightLift;
    _leftLift = _approach(_leftLift, leftPressed ? 1 : 0, dt * 16);
    _rightLift = _approach(_rightLift, rightPressed ? 1 : 0, dt * 16);

    final freeDeckStarts = <_Ball, Offset>{};
    for (final ball in List<_Ball>.of(_balls)) {
      if (ball.inShooter) continue;
      if (ball.saucerReleaseAt >= 0) {
        if (_time >= ball.saucerReleaseAt) {
          ball.saucerReleaseAt = -1;
          ball.saucerCooldown = KickoutSaucer.cooldownSeconds;
          ball.velocity = _saucer!.exitVelocity;
          _pulse(ball.position, table.secondary, size: 1.3);
          audio?.play(PinballSound.gate);
          _logDeveloperEvent('SAUCER KICKOUT');
        }
        continue;
      }
      ball.saucerCooldown = math.max(0.0, ball.saucerCooldown - dt);
      // Independent machine height layer. A covered ball moves continuously
      // along the inbuilt path, never striking unrelated guides below it.
      if (ball.passageIndex >= 0) {
        final side = ball.passageIndex;
        final passage = _machinePassages[side];
        final result = passage.advance(
          ball.passageDistance, dt, ball.passageSpeed,
        );
        ball.position = result.position;
        ball.passageDistance = result.distance;
        ball.velocity = Offset.zero;
        if (result.complete) {
          ball.passageIndex = -1;
          ball.passageCooldown = MachinePassage.cooldownSeconds;
          ball.velocity = passage.releaseVelocity(ball.passageSpeed);
          _lastMachinePassageExit = side;
          _registerHit(passage.award);
          final routeLabel = switch (passage.kind) {
            PassageKind.tunnel => 'UNDERPASS',
            PassageKind.loop => 'LOOP',
            PassageKind.doorway => 'DOORWAY',
            PassageKind.portal => 'PORTAL',
          };
          final chain = _objectives.passageExit(side, _time);
          if (chain != null) {
            _applyArcadeReward(chain, passage.exit);
          } else {
            _announce('$routeLabel +${passage.award}', seconds: 1.6);
          }
          _pulse(passage.exit, table.accent, size: 2.0);
          _logDeveloperEvent('MACHINE PASSAGE EXIT ${passage.id}');
          audio?.play(PinballSound.award);
        }
        // Never leave an exposed afterimage across a solid tunnel roof.
        if (passage.hiddenAt(result.distance)) {
          ball.trail.clear();
        } else {
          ball.trail.add(ball.position);
          if (ball.trail.length > 7) ball.trail.removeAt(0);
        }
        continue;
      }
      ball.passageCooldown =
          math.max(0, ball.passageCooldown - dt);
      // Illustrated side ramps are real upper layers: no lower-deck bounce or
      // drain events while riding the exact original art centerline.
      if (ball.artworkRampIndex >= 0) {
        final side = ball.artworkRampIndex;
        final route = _artworkRamps[side];
        final frame = route.advance(ball.artworkRampDistance, dt);
        ball.artworkRampDistance = frame.distance;
        ball.position = frame.position;
        ball.velocity = Offset.zero;
        if (frame.finished) {
          ball.artworkRampIndex = -1;
          ball.artworkRampCooldown = ArtworkRamp.recaptureCooldown;
          ball.velocity = route.exitVelocity;
          _lastArtworkRampExit = side;
          _registerHit(route.award);
          final chain = _objectives.rampExit(side, _time);
          if (chain != null) {
            _applyArcadeReward(chain, route.exit);
          } else {
            _announce('${route.title} +${route.award}', seconds: 1.6);
          }
          _pulse(route.exit, table.accent, size: 1.8);
          _logDeveloperEvent('ART RAMP EXIT ${route.id} +${route.award}');
          audio?.play(PinballSound.award);
        }
        ball.trail.add(ball.position);
        if (ball.trail.length > 7) ball.trail.removeAt(0);
        continue;
      }
      ball.artworkRampCooldown =
          math.max(0.0, ball.artworkRampCooldown - dt);
      // While the ball is under the raised return cover, it follows a
      // continuous route rather than colliding with unrelated lower rails.
      if (ball.upperReturnDistance >= 0) {
        final step = UpperReturnLane.advance(
          table.id, ball.upperReturnDistance, dt, ball.upperReturnSpeed,
        );
        ball.position = step.position;
        ball.upperReturnDistance = step.distance;
        ball.velocity = Offset.zero;
        if (step.finished) {
          ball.upperReturnDistance = -1;
          ball.velocity = UpperReturnLane.exitVelocity(
            table.id, ball.upperReturnSpeed,
          );
          if (ball.launchPower != null) {
            final skill = _objectives.successfulLaunchReturn(ball.launchPower!);
            if (skill != null) _applyArcadeReward(skill, ball.position);
            ball.launchPower = null;
          }
          _logDeveloperEvent('UPPER RETURN EXIT ${table.id.name}');
        }
        ball.trail.add(ball.position);
        if (ball.trail.length > 7) ball.trail.removeAt(0);
        continue;
      }
      // A raised switchyard ball must never collide with rails/bumpers below.
      // The actual 85-point artwork curves are the physics source of truth.
      if (table.id == PinballTableId.brassLabyrinth &&
          ball.switchyardLane >= 0) {
        final side = ball.switchyardLane;
        final travel = BrassSwitchyard.advance(
          side, ball.switchyardDistance, dt,
        );
        ball.switchyardDistance = travel.distance;
        ball.position = travel.position;
        ball.velocity = Offset.zero;
        if (travel.finished) {
          ball.switchyardLane = -1;
          ball.switchyardCooldown = BrassSwitchyard.cooldownSeconds;
          ball.velocity = BrassSwitchyard.exitVelocity(side);
          _switchyardLastExitSide = side;
          _registerHit(BrassSwitchyard.exitPoints(side));
          _announce(side == 0 ? 'LEFT TUNNEL +650' : 'RIGHT TUNNEL +850',
              seconds: 1.8);
          _pulse(ball.position, table.accent, size: 2.0);
          _logDeveloperEvent('SWITCHYARD EXIT ${side == 0 ? "LEFT" : "RIGHT"}');
          audio?.play(PinballSound.award);
        }
        ball.trail.add(ball.position);
        if (ball.trail.length > 7) ball.trail.removeAt(0);
        continue;
      }
      ball.switchyardCooldown =
          math.max(0.0, ball.switchyardCooldown - dt);
      // An elevated ramp must not hit the physical rails and bumpers below it.
      // Use exactly the same centerline as the 2D artwork and return the ball
      // to the lower deck with a distinct exit impulse only after traversal.
      if (table.id == PinballTableId.moonfallSanctuary &&
          ball.moonbridgeDistance >= 0) {
        final step = MoonbridgeRamp.advance(ball.moonbridgeDistance, dt);
        ball.moonbridgeDistance = step.distance;
        ball.position = step.position;
        ball.velocity = Offset.zero;
        if (step.finished) {
          ball.moonbridgeDistance = -1;
          ball.moonbridgeCooldown = MoonbridgeRamp.cooldownSeconds;
          ball.velocity = MoonbridgeRamp.exitVelocity;
          _registerHit(MoonbridgeRamp.exitBonus);
          _announce('MOONBRIDGE +700', seconds: 1.5);
          _pulse(MoonbridgeRamp.exit, table.accent, size: 1.8);
          _logDeveloperEvent('MOONBRIDGE EXIT +700');
          audio?.play(PinballSound.award);
        }
        ball.trail.add(ball.position);
        if (ball.trail.length > 7) ball.trail.removeAt(0);
        continue;
      }
      ball.moonbridgeCooldown =
          math.max(0.0, ball.moonbridgeCooldown - dt);
      var flightDt = dt;
      // A very soft shot can barely clear the divider and fall back into the
      // tube. Recapture instead of draining a ball that never reached play.
      if (!ball.inShooterLane &&
          ball.velocity.dy > 0 &&
          (ball.position.dx - _shooterLane.centerX).abs() < 8 &&
          ball.position.dy >= _shooterLane.exitY &&
          ball.position.dy < _shooterLane.readyY) {
        ball.inShooterLane = true;
        ball.velocity = Offset(0, ball.velocity.dy);
      }
      if (ball.inShooterLane) {
        // The captive lane is a separate physical state: no random sideways
        // impulse, generic rail collisions, scoring, portal or drain here.
        final shot = _shooterLane.advance(
          y: ball.position.dy,
          velocityY: ball.velocity.dy,
          dt: dt,
        );
        ball.position = Offset(_shooterLane.centerX, shot.y);
        ball.velocity = Offset(0, shot.velocityY);
        if (shot.phase == ShooterPhase.rearmed) {
          ball.inShooter = true;
          ball.inShooterLane = false;
          ball.launchPower = null;
          ball.velocity = Offset.zero;
          ball.trail.clear();
          _logDeveloperEvent('SHOOTER REARMED');
          _notifyHud();
          continue;
        } else if (shot.phase == ShooterPhase.exited) {
          // A near-miss hits the raised return lip too slowly. It falls back
          // inside the same straight tube rather than being magically pulled
          // onto a ramp. No loss of ball and no free points.
          if (-shot.velocityY < -UpperReturnLane.minEntranceVelocityY) {
            final reflected = _shooterLane.rejectAtLip(shot);
            ball.position = Offset(_shooterLane.centerX, reflected.y);
            ball.velocity = Offset(0, reflected.velocityY);
            _logDeveloperEvent('WEAK PLUNGE REJECTED AT UPPER LIP');
            continue;
          }
          // Handoff at the exact same (352, 198) tube exit, with NO frame of
          // free flight or unexplained jump to a second entrance.
          // Integrate the unspent subframe into the raised visible rail.
          ball.inShooterLane = false;
          final speed = UpperReturnLane.speedFor(ball.velocity);
          final transfer = UpperReturnLane.advance(
            table.id, 0, shot.remainingDt, speed,
          );
          ball.upperReturnSpeed = speed;
          ball.upperReturnDistance = transfer.distance;
          ball.position = transfer.position;
          ball.velocity = Offset.zero;
          ball.trail.add(ball.position);
          if (ball.trail.length > 7) ball.trail.removeAt(0);
          _logDeveloperEvent(
            'CONTINUOUS SHOOTER RETURN ${table.id.name}',
          );
          continue;
        } else {
          ball.trail.add(ball.position);
          if (ball.trail.length > 7) ball.trail.removeAt(0);
          continue;
        }
      }
      ball.portalCooldown = math.max(0.0, ball.portalCooldown - flightDt);
      ball.velocity = Offset(
        ball.velocity.dx * 0.9994,
        ball.velocity.dy + 670 * flightDt,
      );
      final speed = ball.velocity.distance;
      if (speed > 1600) ball.velocity = ball.velocity * (1600 / speed);
      final flightStart = ball.position;
      var previousPosition = flightStart;
      ball.position += ball.velocity * flightDt;
      // Side-ramp mouths must be checked before decorative rail contacts,
      // otherwise a player can never launch the ball onto the painted road.
      for (var i = 0; i < _artworkRamps.length; i++) {
        final route = _artworkRamps[i];
        if (!route.canCapture(
          previous: previousPosition,
          current: ball.position,
          velocity: ball.velocity,
          cooldown: ball.artworkRampCooldown,
        )) continue;
        ball.artworkRampIndex = i;
        ball.artworkRampDistance = 0;
        ball.position = route.entrance;
        ball.velocity = Offset.zero;
        ball.trail.clear();
        _pulse(route.entrance, table.secondary, size: 1.2);
        _logDeveloperEvent('ART RAMP ENTRY ${route.id}');
        break;
      }
      if (ball.artworkRampIndex >= 0) continue;
      // Captures happen BEFORE the lower deck's collision rails. Covered
      // tunnel mouths have actual entrance geometry and usable outlets.
      for (var i = 0; i < _machinePassages.length; i++) {
        final passage = _machinePassages[i];
        if (!passage.canEnter(
          previous: previousPosition,
          current: ball.position,
          velocity: ball.velocity,
          cooldown: ball.passageCooldown,
        )) continue;
        ball.passageIndex = i;
        ball.passageDistance = 0;
        ball.passageSpeed = passage.speedFor(ball.velocity);
        ball.position = passage.entrance;
        ball.velocity = Offset.zero;
        ball.trail.clear();
        _pulse(passage.entrance, table.secondary, size: 1.5);
        _logDeveloperEvent('MACHINE PASSAGE ENTER ${passage.id}');
        if (passage.kind == PassageKind.portal) {
          audio?.play(PinballSound.portal);
        } else {
          audio?.play(PinballSound.gate);
        }
        break;
      }
      if (ball.passageIndex >= 0) continue;
      if (table.id == PinballTableId.moonfallSanctuary &&
          MoonbridgeRamp.canEnter(
            ball.position, ball.velocity, cooldown: ball.moonbridgeCooldown,
          )) {
        ball.position = MoonbridgeRamp.entrance;
        ball.velocity = Offset.zero;
        ball.moonbridgeDistance = 0;
        ball.trail.clear();
        _pulse(MoonbridgeRamp.entrance, table.secondary, size: 1.4);
        _logDeveloperEvent('MOONBRIDGE CAPTURE');
        // No under-track or lower-deck contacts on this fixed step.
        continue;
      }
      // Active drop targets have their own real ball collision envelopes.
      // Test before decorative guide rails so art-matched jewels are hittable.
      final beforeTargets = ball.position;
      _resolveArcadeDropTargets(ball, previousPosition);
      if (ball.position != beforeTargets) previousPosition = ball.position;
      for (var ri = 0; ri < _rails.length; ri++) {
        final rail = _rails[ri];
        final incomingVelocity = ball.velocity;
        if (_collideSegment(
          ball,
          rail.a,
          rail.b,
          rail.bounce,
          width: rail.width,
          previousPosition: previousPosition,
        )) {
          if (rail.kicker && _time - (ball.lastBumperHit[-1000-ri] ?? -100) > 0.18) {
            final axis = rail.b - rail.a;
            final u = (_dot(ball.position-rail.a, axis)/_dot(axis,axis)).clamp(0.0,1.0).toDouble();
            final delta = ball.position - (rail.a + axis*u);
            if (delta.distance > 0.001) {
              final normal = delta/delta.distance;
              final sideReady = rail.a.dx < _boardWidth / 2
                  ? _time >= _slingLeftFlashUntil
                  : _time >= _slingRightFlashUntil;
              if (sideReady && _dot(incomingVelocity, normal) < -70 &&
                  _dot(ball.velocity, normal) > 0) {
                ball.lastBumperHit[-1000-ri] = _time;
                if (rail.a.dx < _boardWidth / 2) {
                  _slingLeftFlashUntil = _time + 0.16;
                } else {
                  _slingRightFlashUntil = _time + 0.16;
                }
                ball.velocity += normal*220;
                final kickedSpeed = ball.velocity.distance;
                if (kickedSpeed > 1600) {
                  ball.velocity *= 1600 / kickedSpeed;
                }
                _pulse(ball.position, table.secondary, size: 1.2);
                audio?.play(PinballSound.rail);
                _registerHit(100);
                _logDeveloperEvent('SLINGSHOT +100');
              }
            }
          }
          previousPosition = ball.position;
        }
      }
      if (_collideFlipper(ball, left: true, previousLift: previousLeftLift, dt: dt)) {
        previousPosition = ball.position;
      }
      if (_collideFlipper(ball, left: false, previousLift: previousRightLift, dt: dt)) {
        previousPosition = ball.position;
      }

      for (var i = 0; i < _bumpers.length; i++) {
        final bumper = _bumpers[i];
        final contact = resolvePopBumper(
          previous: previousPosition,
          current: ball.position,
          velocity: ball.velocity,
          center: bumper.center,
          radius: bumper.radius + _ballRadius,
          armed: _time - (ball.lastBumperHit[i] ?? -100) > 0.12,
        );
        if (contact == null) continue;
        ball.position = contact.position;
        ball.velocity = contact.velocity;
        previousPosition = ball.position;
        if (contact.activated) {
          ball.lastBumperHit[i] = _time;
          _bumperLastGlow[i] = _time;
          _pulse(bumper.center, table.secondary, size: 1.6);
          _shake = reducedMotion ? 0.0 : math.max(_shake, 0.16);
          audio?.play(switch (table.universe) {
            PinballUniverseId.celestial => PinballSound.bumperCelestial,
            PinballUniverseId.neon => PinballSound.bumperNeon,
            PinballUniverseId.clockwork => PinballSound.bumperClockwork,
          });
          final oldScore = _score;
          _registerHit(bumper.value);
          final frenzy = _objectives.bumperContact(_time);
          if (frenzy != null) _applyArcadeReward(frenzy, bumper.center);
          _logDeveloperEvent(
            'BUMPER ${i + 1} +${_score - oldScore}'
            ' @(${bumper.center.dx.round()},${bumper.center.dy.round()})',
          );
        }
      }
      _resolveRolloverSwitches(previousPosition, ball.position);
      _resolveSpinner(ball, previousPosition);
      if (_captureSaucer(ball, previousPosition)) continue;
      if (_captureCitadelBall(ball)) continue;
      if (_resolveBrassSwitchyard(ball, previousPosition)) continue;
      final beforeSpecial = ball.position;
      final velocityBeforeSpecial = ball.velocity;
      _specialBehavior(ball);
      if (ball.onFreeDeck) {
        freeDeckStarts[ball] = previousPosition == flightStart &&
                ball.position == beforeSpecial && ball.velocity == velocityBeforeSpecial
            ? flightStart : ball.position;
      }

      final outlaneDrain = _geometryFirst
          ? _lowerDeck.isDrain(ball.position)
          : _arcadeLayout && ball.position.dy > 690 &&
              (ball.position.dx < 75 ||
                  (ball.position.dx > 294 && ball.position.dx < 336));
      if (outlaneDrain || ball.position.dy > 745 ||
          ball.position.dx < -50 ||
          ball.position.dx > 450) {
        _logDeveloperEvent(
          'DRAIN @(${ball.position.dx.round()},${ball.position.dy.round()})',
        );
        _balls.remove(ball);
        audio?.play(PinballSound.drain);
      }

      ball.trail.add(ball.position);
      if (ball.trail.length > 7) ball.trail.removeAt(0);
    }

    _resolveMultiballContacts(freeDeckStarts);
    if (_balls.isEmpty && !_finished) {
      _objectives.clearPassageChain();
      _spinner?.stop();
      if (_ballSaverUntil > _time) {
        _ballSaverUntil = 0;
        _announce('BALL SAVED', seconds: 1.8);
        _logDeveloperEvent('BALL SAVED');
        audio?.play(PinballSound.award);
        _pulse(const Offset(200, 678), table.accent, size: 2.8);
        _prepareBall();
        return;
      }
      _ballsToPlay--;
      _logDeveloperEvent('BALL LOST • $_ballsToPlay LEFT');
      if (_ballsToPlay <= 0) {
        _finished = true;
        hud.value = PinballHud(
          score: _score,
          balls: 0,
          mode: table.modeNames.last,
          isReady: false,
          isPaused: false,
          isMultiball: false,
          awardLabel: '',
        );
        onGameFinished(_score);
      } else {
        _prepareBall();
      }
    }
  }

  bool _captureSaucer(_Ball ball, Offset previous) {
    final saucer = _saucer;
    if (saucer == null || !saucer.canCapture(
        previous: previous, current: ball.position,
        velocity: ball.velocity, cooldown: ball.saucerCooldown,
        occupied: _balls.any((b) => b.saucerReleaseAt >= 0))) return false;
    ball.position = saucer.center;
    ball.velocity = Offset.zero;
    ball.trail.clear();
    ball.saucerReleaseAt = _time + KickoutSaucer.holdSeconds;
    _registerHit(KickoutSaucer.points);
    _announce('SAUCER +${KickoutSaucer.points}', seconds: 1.4);
    _pulse(saucer.center, table.accent, size: 1.5);
    audio?.play(PinballSound.gate);
    _logDeveloperEvent('SAUCER CAPTURE');
    _notifyHud();
    return true;
  }

  void _resolveSpinner(_Ball ball, Offset previous) {
    final spinner = _spinner;
    if (spinner == null ||
        !spinner.strike(previous, ball.position, ball.velocity, _time)) return;
    // A freely rotating plate slows the normal component without stopping
    // the ball or manufacturing another launch impulse.
    ball.velocity = Offset(ball.velocity.dx, ball.velocity.dy * 0.85);
    _pulse(spinner.center, table.secondary, size: 0.7);
    audio?.play(PinballSound.gate);
    _logDeveloperEvent('SPINNER CONTACT');
  }

  void _advanceSpinner(double dt) {
    final spinner = _spinner;
    if (spinner == null) return;
    final turns = spinner.advance(dt);
    if (turns == 0) return;
    // Each physical revolution closes the score switch, but does not count
    // as another major hardware hit toward automatic multiball.
    final points = turns * SpinnerTarget.pointsPerTurn *
        (_scoreBoostUntil > _time ? 2 : 1);
    _score += points;
    _announce('SPINNER +$points', seconds: 0.8);
    _logDeveloperEvent('SPINNER ${spinner.turns} TURNS +$points');
    _notifyHud();
  }

  void _resolveRolloverSwitches(Offset previous, Offset current) {
    for (var index = 0; index < _rolloverBank.switches.length; index++) {
      final award = _rolloverBank.cross(index, previous, current, _time);
      if (award == null) continue;
      final center = _rolloverBank.switches[index].center;
      _registerHit(award.points);
      _announce(award.completed
          ? 'LANE BANK COMPLETE +${award.points}'
          : 'ROLLOVER ${index + 1} +${award.points}');
      _pulse(center, table.accent, size: award.completed ? 2.3 : 0.8);
      audio?.play(PinballSound.gate);
      _logDeveloperEvent('ROLLOVER ${index + 1} +${award.points}');
      _notifyHud();
    }
  }

  void _resolveMultiballContacts(Map<_Ball, Offset> starts) {
    final deck = _balls.where((b) => b.onFreeDeck && starts.containsKey(b))
        .toList(growable: false);
    for (var i = 0; i < deck.length; i++) {
      for (var j = i + 1; j < deck.length; j++) {
        final a = deck[i];
        final b = deck[j];
        // A rail rebound or prior pair contact changes the trajectory:
        // do not sweep a fictitious straight line across the table.
        final swept = starts[a] != a.position && starts[b] != b.position;
        final contact = resolveBallPair(
          firstPrevious: swept ? starts[a]! : a.position,
          secondPrevious: swept ? starts[b]! : b.position,
          firstPosition: a.position, secondPosition: b.position,
          firstVelocity: a.velocity, secondVelocity: b.velocity,
          diameter: 2 * _ballRadius,
        );
        if (contact == null) continue;
        a.position = contact.firstPosition;
        b.position = contact.secondPosition;
        a.velocity = contact.firstVelocity;
        b.velocity = contact.secondVelocity;
        starts[a] = a.position;
        starts[b] = b.position;
        if (a.trail.isNotEmpty) a.trail[a.trail.length - 1] = a.position;
        if (b.trail.isNotEmpty) b.trail[b.trail.length - 1] = b.position;
        // Steel-to-steel contact is not a scoring switch.
        if (contact.impulse > 200) {
          _railImpactSound((a.position + b.position) / 2, -contact.impulse);
        }
      }
    }
  }

  bool _captureCitadelBall(_Ball ball) {
    if (table.id != PinballTableId.chronoCitadel ||
        !CitadelBallLock.canCapture(
          position: ball.position,
          velocity: ball.velocity,
          elapsed: _time,
          lockedBalls: _citadelLockedBalls,
          alreadyReleased: _citadelReleased,
        )) return false;
    // Store the actual playfield ball, not a fake visual counter. A lock is
    // never charged as a drain, and the shooter rearms the replacement ball.
    _balls.remove(ball);
    _citadelLockedBalls++;
    _registerHit(CitadelBallLock.lockPoints);
    _announce('VAULT ${_citadelLockedBalls}/2 LOCKED', seconds: 2.3);
    _pulse(CitadelBallLock.mouth, table.secondary, size: 2.0);
    _logDeveloperEvent('CITADEL LOCK ${_citadelLockedBalls}/2');
    audio?.play(PinballSound.gate);
    _prepareBall();
    return true;
  }

  void _releaseCitadelBalls() {
    if (_citadelReleased || _citadelLockedBalls != CitadelBallLock.capacity) return;
    _citadelLockedBalls = 0;
    _citadelReleased = true;
    _multiballAwarded = true;
    for (var i = 0; i < CitadelBallLock.capacity; i++) {
      _balls.add(_Ball(
        CitadelBallLock.releasedPositions[i],
        CitadelBallLock.releasedVelocities[i],
      ));
    }
    _registerHit(CitadelBallLock.releasePoints);
    _announce('CITADEL 3-BALL RELEASE +1500', seconds: 3);
    _pulse(CitadelBallLock.mouth, table.accent, size: 4);
    _logDeveloperEvent('CITADEL MULTIBALL 3 BALLS');
    _shake = reducedMotion ? 0 : math.max(_shake, 0.32);
    audio?.play(PinballSound.multiball);
    _notifyHud();
  }

  bool _resolveBrassSwitchyard(_Ball ball, Offset previousPosition) {
    if (table.id != PinballTableId.brassLabyrinth) return false;
    // Match the physical sliding gate collision segment. The old moving
    // placeholder barrier is removed from this table, not merely hidden.
    final closedSide = BrassSwitchyard.leftOpen(_time) ? 1 : 0;
    final gateHit = _collideSegment(
      ball,
      BrassSwitchyard.gateA(closedSide),
      BrassSwitchyard.gateB(closedSide),
      0.90,
      width: 3,
      previousPosition: previousPosition,
    );
    if (gateHit) {
      if (_time - (ball.lastBumperHit[-4200] ?? -100) >= 0.20) {
        ball.lastBumperHit[-4200] = _time;
        _registerHit(BrassSwitchyard.closedGatePoints);
        _pulse(ball.position, table.secondary, size: 1.25);
        audio?.play(PinballSound.gate);
        _logDeveloperEvent('SWITCHYARD CLOSED GATE +125');
      }
      return false;
    }
    final lane = BrassSwitchyard.detectEntry(
      previous: previousPosition,
      current: ball.position,
      velocity: ball.velocity,
      elapsed: _time,
      cooldown: ball.switchyardCooldown,
    );
    if (lane == null) return false;
    ball.switchyardLane = lane;
    ball.switchyardDistance = 0;
    ball.position = BrassSwitchyard.entrance(lane);
    ball.velocity = Offset.zero;
    ball.trail.clear();
    _pulse(ball.position, table.accent, size: 1.4);
    _logDeveloperEvent('SWITCHYARD ENTER ${lane == 0 ? "LEFT" : "RIGHT"}');
    // No lower-deck trigger, drain or bumper contacts this frame.
    return true;
  }

  void _specialBehavior(_Ball ball) {
    switch (table.universe) {
      case PinballUniverseId.celestial:
        if (table.variant == 0) {
          // The illustrated violet gateway is now served by its continuously
          // traversed machine passage. No instant ball teleport is allowed.
        } else if (table.variant == 1) {
          _gravityWell(ball, const Offset(114, 359), radius: 115, pull: 255);
          _gravityWell(ball, const Offset(285, 187), radius: 80, pull: 160);
        } else {
          final x = 200.0 + 52 * math.sin(_time * 1.6);
          _movingBarrier(ball, Offset(x - 34, 438), Offset(x + 34, 438));
        }
      case PinballUniverseId.neon:
        if (table.variant == 0) {
          if (ball.position.dy > 390 &&
              ball.position.dy < 402 &&
              ball.position.dx > 150 &&
              ball.position.dx < 250 &&
              ball.velocity.dy > 30) {
            ball.velocity = Offset(ball.velocity.dx * 1.15, -740);
            if (ball.portalCooldown == 0) {
              ball.portalCooldown = 0.55;
              _pulse(const Offset(200, 391), table.accent, size: 2);
              audio?.play(PinballSound.boost);
              _registerHit(350);
            }
          }
        } else if (table.variant == 1) {
          // Quantum relay doorways use the measured covered passage instead
          // of jumping directly between disconnected points.
        } else {
          _gravityWell(ball, const Offset(200, 297), radius: 110, pull: 190);
          final x = 200.0 + 46 * math.sin(_time * 1.9);
          _movingBarrier(ball, Offset(x - 22, 474), Offset(x + 22, 474));
        }
      case PinballUniverseId.clockwork:
        if (table.variant == 0) {
          _movingGear(ball, Offset(200 + 36 * math.sin(_time * 1.5), 433));
        } else if (table.variant == 1) {
          if (CitadelBallLock.isGateClosed(_time)) {
            final gateContact = _movingBarrier(
              ball, CitadelBallLock.gateA, CitadelBallLock.gateB,
            );
            if (CitadelBallLock.canRelease(
              actualGateContact: gateContact,
              elapsed: _time,
              lockedBalls: _citadelLockedBalls,
              alreadyReleased: _citadelReleased,
            )) {
              _releaseCitadelBalls();
            }
          }
        } else {
          // Brass Labyrinth now uses two real elevated passage gates.
          // Keep the gear obstacle; remove the conflicting phantom barrier.
          final shift = 38 * math.sin(_time * 1.22);
          _movingGear(ball, Offset(255 - shift * 0.6, 471));
        }
    }
  }

  void _gravityWell(
    _Ball ball,
    Offset center, {
    required double radius,
    required double pull,
  }) {
    final delta = center - ball.position;
    final distance = delta.distance;
    if (distance < 18 || distance > radius) return;
    final factor = 1 - distance / radius;
    ball.velocity += delta / distance * (pull * factor / 120);
    if (distance < radius * 0.35) audio?.play(PinballSound.gravity);
  }

  bool _movingBarrier(_Ball ball, Offset a, Offset b) {
    if (!_collideSegment(ball, a, b, 0.95, width: 5)) return false;
    if (ball.portalCooldown > 0) return false;
    ball.portalCooldown = 0.45;
    _pulse((a + b) / 2, table.secondary, size: 1.4);
    audio?.play(PinballSound.gate);
    _registerHit(450);
    return true;
  }

  void _movingGear(_Ball ball, Offset center) {
    final delta = ball.position - center;
    final distance = delta.distance;
    if (distance > 21 + _ballRadius || distance < 0.1) return;
    final normal = delta / distance;
    ball.position = center + normal * (21 + _ballRadius);
    ball.velocity = normal * 550;
    if (ball.portalCooldown > 0) return;
    ball.portalCooldown = 0.4;
    _pulse(center, table.secondary, size: 1.6);
    audio?.play(PinballSound.gear);
    _registerHit(400);
  }

  void _applyArcadeReward(ArcadeReward reward, Offset position) {
    _registerHit(reward.points);
    _announce(reward.label, seconds: reward.jackpot ? 3.2 : 2.0);
    _pulse(position, reward.jackpot ? table.accent : table.secondary,
        size: reward.jackpot ? 4.5 : 2.0);
    _shake = reducedMotion
        ? 0
        : math.max(_shake, reward.jackpot ? 0.32 : 0.12);
    if (reward.jackpot) {
      audio?.play(PinballSound.jackpot);
    } else {
      audio?.play(PinballSound.award);
    }
    _logDeveloperEvent('OBJECTIVE ${reward.label}');
  }

  void _resolveArcadeDropTargets(_Ball ball, Offset previousPosition) {
    final targets = _objectives.targets;
    for (var index = 0; index < targets.length; index++) {
      if (_objectives.healthAt(index) <= 0) continue;
      final target = targets[index];
      final contact = resolveDropTarget(
        previous: previousPosition,
        current: ball.position,
        velocity: ball.velocity,
        center: target.center,
        radius: target.radius + _ballRadius,
      );
      if (contact == null) continue;
      ball.position = contact.position;
      ball.velocity = contact.velocity;
      previousPosition = ball.position;
      if (!contact.activated) continue;
      final reward = _objectives.hitTarget(index, _time);
      if (reward != null) {
        if (_objectives.healthAt(index) == 0) {
          _pulse(target.center, table.accent, size: 2.8);
        }
        if (_objectives.brokenCount == targets.length) {
          _lastBankGlow = _time;
        }
        _applyArcadeReward(reward, target.center);
      }
    }
  }

  void _registerHit(int points) {
    _score += _scoreBoostUntil > _time ? points * 2 : points;
    _hits++;
    if (_hits == 5) {
      _scoreBoostUntil = _time + 13;
      _announce('2X SCORE • 13 SEC', seconds: 3);
      audio?.play(PinballSound.boost);
      _pulse(const Offset(200, 375), table.accent, size: 3);
    } else if (_hits == 9) {
      _ballSaverUntil = _time + 17;
      _announce('BALL SAVE ACTIVATED', seconds: 3);
      audio?.play(PinballSound.award);
      _pulse(const Offset(200, 663), table.secondary, size: 2.8);
    } else if (_hits == 17) {
      _ballsToPlay++;
      _announce('EXTRA BALL AWARDED', seconds: 3);
      audio?.play(PinballSound.extraBall);
      _pulse(const Offset(200, 385), table.accent, size: 4);
    } else if (_hits == 24) {
      _score += 10000;
      _announce('SUPER JACKPOT +10,000', seconds: 3.5);
      audio?.play(PinballSound.jackpot);
      _pulse(const Offset(200, 300), table.secondary, size: 5);
      _shake = reducedMotion ? 0 : 0.45;
    }
    // Chrono Citadel requires two physically trapped balls and an actual
    // gate strike; it must never gain fake balls from the global hit counter.
    if (table.id != PinballTableId.chronoCitadel &&
        !_multiballAwarded && _hits >= 12) {
      _multiballAwarded = true;
      _balls.add(_Ball(const Offset(182, 182), const Offset(-190, 320)));
      _balls.add(_Ball(const Offset(222, 182), const Offset(190, 320)));
      _announce('3-BALL MULTIBALL', seconds: 3);
      audio?.play(PinballSound.multiball);
      _pulse(const Offset(200, 220), table.accent, size: 4.8);
    }
    _notifyHud();
  }

  void _announce(String text, {double seconds = 2}) {
    _awardText = text;
    _awardTextUntil = _time + seconds;
  }

  void _pulse(Offset point, Color color, {double size = 1}) {
    // Restrained and bounded: never flood the screen during multiball.
    if (_impacts.length >= 28) _impacts.removeAt(0);
    _impacts.add(_Impact(point, color, size: size));
  }

  bool _collideFlipper(_Ball ball, {
    required bool left,
    required double previousLift,
    required double dt,
  }) {
    final a = left ? _leftPivot : _rightPivot;
    final lift = left ? _leftLift : _rightLift;
    final b = _flipperTip(a, left, lift);
    final previousTip = _flipperTip(a, left, previousLift);
    final incoming = ball.velocity;
    if (!_collideSegment(ball, a, b, 0.78, width: _flipperRadius)) return false;
    final axis = b - a;
    final leverage = (_dot(ball.position - a, axis) / _dot(axis, axis))
        .clamp(0.0, 1.0).toDouble();
    final delta = ball.position - (a + axis * leverage);
    final normal = delta.distance > 0.0001
        ? delta / delta.distance : const Offset(0, -1);
    final surfaceVelocity = dt > 0
        ? (b - previousTip) * (leverage / dt) : Offset.zero;
    final key = left ? -1 : -2;
    if (ball.position.dy < a.dy + 18 &&
        _time - (ball.lastBumperHit[key] ?? -100) > 0.10 &&
        canPowerFlipper(
          pressed: left ? leftPressed : rightPressed,
          previousLift: previousLift, lift: lift,
          ballVelocity: incoming,
          surfaceVelocity: surfaceVelocity, normal: normal,
        )) {
      ball.velocity = aimedFlipperKick(ball.velocity, left, leverage);
      ball.lastBumperHit[key] = _time;
      _score += 10;
      _logDeveloperEvent(
        '${left ? 'LEFT' : 'RIGHT'} FLIPPER HIT vY=${ball.velocity.dy.toStringAsFixed(0)}',
      );
      audio?.play(PinballSound.flipper);
      _notifyHud();
    } else if ((left ? leftPressed : rightPressed) &&
        lift >= 0.98 && (lift - previousLift).abs() < 0.000001) {
      final cushioned = cushionHeldFlipper(incoming, normal, leverage);
      if (cushioned != incoming) ball.velocity = cushioned;
    }
    return true;
  }

  bool _collideSegment(
    _Ball ball,
    Offset a,
    Offset b,
    double bounce, {
    double width = 0,
    Offset? previousPosition,
  }) {
    if (previousPosition != null) {
      final hit = sweepRail(
        fromX: previousPosition.dx,
        fromY: previousPosition.dy,
        toX: ball.position.dx,
        toY: ball.position.dy,
        ax: a.dx,
        ay: a.dy,
        bx: b.dx,
        by: b.dy,
        radius: _ballRadius + width,
      );
      if (hit != null) {
        final normal = Offset(hit.normalX, hit.normalY);
        ball.position = Offset(
          hit.x + hit.normalX * 0.02,
          hit.y + hit.normalY * 0.02,
        );
        final incoming = _dot(ball.velocity, normal);
        if (incoming < 0) ball.velocity -= normal * ((1 + bounce) * incoming);
        _railImpactSound(ball.position, incoming);
        return true;
      }
    }
    final v = b - a;
    final sq = _dot(v, v);
    final projection = sq < 0.001
        ? 0.0
        : (_dot(ball.position - a, v) / sq).clamp(0.0, 1.0).toDouble();
    final closest = a + v * projection;
    final delta = ball.position - closest;
    final distance = delta.distance;
    final minDistance = _ballRadius + width;
    if (distance >= minDistance) return false;
    final normal = distance < 0.0001 ? const Offset(0, -1) : delta / distance;
    ball.position = closest + normal * minDistance;
    final incoming = _dot(ball.velocity, normal);
    if (incoming < 0) ball.velocity -= normal * ((1 + bounce) * incoming);
    _railImpactSound(closest, incoming);
    return true;
  }

  void _railImpactSound(Offset contact, double incoming) {
    if (incoming >= -260 || _time - _lastRailImpact <= 0.10) return;
    _lastRailImpact = _time;
    _logDeveloperEvent(
      'RAIL @(${contact.dx.round()},${contact.dy.round()}) '
      'impact=${incoming.abs().round()}',
    );
    _pulse(contact, table.accent, size: 0.75);
    audio?.play(PinballSound.rail);
  }

  double _dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;

  double _approach(double current, double target, double maxDelta) =>
      current + (target - current).clamp(-maxDelta, maxDelta).toDouble();

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final viewWidth = size.x;
    final viewHeight = size.y;
    if (viewWidth <= 0 || viewHeight <= 0) return;
    final scale = math.min(viewWidth / _boardWidth, viewHeight / _boardHeight);
    var zoom = 1.0;
    const focus = Offset(200, 380);
    // Machine cabinet stays anchored while launching. The old 34% pan/zoom
    // followed the speeding ball and made continuous motion look like jumps.
    // Preserve a subtle eased launch pulse without moving the entire table.
    if (_cinematicTime >= 0 && !reducedMotion) {
      final rampIn = (_cinematicTime / 0.16).clamp(0.0, 1.0).toDouble();
      final rampOut =
          (1 - (_cinematicTime - 0.16) / 0.74).clamp(0.0, 1.0).toDouble();
      zoom = 1 + 0.035 * rampIn * rampOut;
    }
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, viewWidth, viewHeight));
    canvas.translate(viewWidth / 2, viewHeight / 2);
    canvas.scale(scale * zoom);
    canvas.translate(-focus.dx, -focus.dy);
    if (_shake > 0 && !reducedMotion) {
      canvas.translate(
        math.sin(_time * 63) * _shake * 2.2,
        math.cos(_time * 71) * _shake * 2.2,
      );
    }
    if (_geometryFirst) {
      _renderMechanicalCabinet(canvas);
    } else {
      _renderBoard(canvas);
    }
    if (developerCollisionOverlay) _renderDeveloperCollisionOverlay(canvas);
    canvas.restore();
  }

  void _renderDeveloperCollisionOverlay(Canvas c) {
    final envelope = Paint()
      ..color = const Color(0x6637F2BE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = _ballRadius * 2;
    final outline = Paint()
      ..color = const Color(0xEE37F2BE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (final rail in _rails) {
      envelope.strokeWidth = (_ballRadius+rail.width)*2;
      c.drawLine(rail.a, rail.b, envelope);
      c.drawLine(rail.a, rail.b, outline);
    }
    final bumperPaint = Paint()
      ..color = const Color(0xDDFF8AC9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    for (final bumper in _bumpers) {
      c.drawCircle(
        bumper.center,
        bumper.radius + _ballRadius,
        bumperPaint,
      );
    }
    final sensor = Paint()
      ..color = const Color(0xFF69BFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final lane in _rolloverBank.switches) {
      c.drawLine(lane.center - Offset(lane.halfWidth, 0),
          lane.center + Offset(lane.halfWidth, 0), sensor);
    }
    final spinner = _spinner;
    if (spinner != null) {
      c.drawLine(spinner.center - const Offset(SpinnerTarget.halfWidth, 0),
          spinner.center + const Offset(SpinnerTarget.halfWidth, 0), sensor);
    }
    final saucer = _saucer;
    if (saucer != null) {
      c.drawCircle(saucer.center, KickoutSaucer.mouthRadius, sensor);
    }
    for (var i = 0; i < _objectives.targets.length; i++) {
      if (_objectives.healthAt(i) == 0) continue;
      final target = _objectives.targets[i];
      c.drawCircle(target.center, target.radius + _ballRadius, bumperPaint);
    }
    for (final route in _machinePassages) {
      for (var i = 1; i < route.points.length; i++) {
        c.drawLine(route.points[i - 1], route.points[i], sensor);
      }
      c.drawCircle(route.entrance, 4, sensor);
      c.drawCircle(route.exit, 4, sensor);
    }
    for (final left in <bool>[true, false]) {
      final pivot = left ? _leftPivot : _rightPivot;
      final lift = left ? _leftLift : _rightLift;
      final tip = _flipperTip(pivot,left,lift);
      c.drawLine(
        pivot,
        tip,
        Paint()
          ..color = const Color(0x55FFD378)
          ..strokeWidth = 2 * (_ballRadius + _flipperRadius)
          ..strokeCap = StrokeCap.round,
      );
      c.drawLine(
        pivot,
        tip,
        Paint()
          ..color = const Color(0xFFFFD378)
          ..strokeWidth = 1.5,
      );
    }
    c.drawLine(
      Offset(_shooterLane.centerX, _shooterLane.readyY),
      Offset(_shooterLane.centerX, _shooterLane.exitY),
      Paint()
        ..color = const Color(0xCCFFFF70)
        ..strokeWidth = 1.5,
    );
    c.drawCircle(
      Offset(_shooterLane.centerX, _shooterLane.exitY),
      _ballRadius,
      Paint()
        ..color = const Color(0xFFFFFF70)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }


  // All playable hardware below is drawn directly from the solver's own
  // coordinates. Artwork is limited to flat, non-colliding deck engravings.
  // The same renderer builds nine genuinely distinct mechanical layouts.
  @visibleForTesting
  void debugRenderMechanicalCabinet(Canvas canvas) =>
      _renderMechanicalCabinet(canvas);

  void _renderMechanicalCabinet(Canvas c) {
    final frame = RRect.fromRectAndRadius(
        const Rect.fromLTWH(12, 12, 376, 736), const Radius.circular(22));
    final inside = RRect.fromRectAndRadius(
        const Rect.fromLTWH(23, 23, 354, 714), const Radius.circular(15));
    c.drawRRect(frame, Paint()..shader = LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [const Color(0xFF161923), _hardwareMetal,
        const Color(0xFF343840), _hardwareMetal, const Color(0xFF10141D)],
      stops: const [0, .20, .48, .77, 1],
    ).createShader(frame.outerRect));
    c.drawRRect(frame.deflate(3), Paint()..style = PaintingStyle.stroke
      ..strokeWidth = 1.4..color = const Color(0xFFF1E3C9));
    c.drawRRect(inside, Paint()..shader = RadialGradient(
      center: const Alignment(-.25, -.3), radius: 1.05,
      colors: [Color.lerp(table.base, table.secondary, .15)!,
        table.base, const Color(0xFF04060B)],
      stops: const [0, .47, 1],
    ).createShader(inside.outerRect));
    c.save();
    c.clipRRect(inside);
    _engraveDeck(c);
    // Recessed straight launch channel: x=352 is the actual tube center.
    final lane = RRect.fromRectAndRadius(
        const Rect.fromLTRB(337.5, 198, 367.5, 733), const Radius.circular(6));
    c.drawRRect(lane, Paint()..shader = const LinearGradient(
      colors: [Color(0xFF090C12), Color(0xFF39424B), Color(0xFF14191F),
        Color(0xFF070A10)], stops: [0, .24, .75, 1],
    ).createShader(lane.outerRect));
    c.drawRRect(lane.deflate(2), Paint()..style = PaintingStyle.stroke
      ..strokeWidth = .8..color = _hardwareMetal.withValues(alpha: .7));
    // Dark openings mark the actual three lower-deck drain paths. Side
    // pockets extend to the earlier outlane threshold; the middle remains
    // open between the two paddles and falls into the recessed trough.
    for (final opening in const [LowerPlayfield.leftDrain,
        LowerPlayfield.centerDrain, LowerPlayfield.rightDrain]) {
      final shape = RRect.fromRectAndRadius(opening, const Radius.circular(5));
      c.drawRRect(shape, Paint()..shader = const LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0xFF22242B), Color(0xFF07090E), Color(0xFF030407)],
        stops: [0, .35, 1],
      ).createShader(opening));
      c.drawLine(opening.topLeft, opening.topRight,
        Paint()..strokeWidth = .8..color = _hardwareMetal.withValues(alpha: .65));
    }
    // Actual rail segments, including kickers, form the complete lower deck.
    for (final rail in _rails) {
      _machinedRail(c, rail.a, rail.b, rail.width,
        kicker: rail.kicker);
    }
    for (var i = 0; i < _bumpers.length; i++) {
      _machinedBumper(c, _bumpers[i], i);
    }
    _drawRolloverInserts(c);
    _drawSpinnerHardware(c);
    _drawSaucerHardware(c);
    _drawArcadeDropTargets(c);
    _drawLiveMechanisms(c);
    _drawPhysicalPlunger(c);
    _machinedFlipper(c, true, _leftLift);
    _machinedFlipper(c, false, _rightLift);
    _drawImpacts(c);
    // Lower-deck balls go behind raised hardware, never over a tunnel roof.
    for (final ball in _balls) {
      if (ball.onFreeDeck || ball.inShooter || ball.inShooterLane ||
          ball.saucerReleaseAt >= 0) {
        _drawMechanicalBall(c, ball);
      }
    }
    // The continuous route centerlines are identical to those used for
    // motion, including endpoints, rather than independently painted pipes.
    for (var i = 0; i < _artworkRamps.length; i++) {
      final route = _artworkRamps[i];
      _machinedRoute(c, route.centerline, width: 23,
        active: _balls.any((b) => b.artworkRampIndex == i));
    }
    _machinedRoute(c, UpperReturnLane.routes[table.id]!, width: 24,
      active: debugBallInUpperReturn, entryMouth: false);
    for (var i = 0; i < _machinePassages.length; i++) {
      final route = _machinePassages[i];
      _machinedRoute(c, route.points, width: 21, covered: route.isCovered,
        active: _balls.any((b) => b.passageIndex == i));
    }
    if (table.id == PinballTableId.moonfallSanctuary) {
      _machinedRoute(c, MoonbridgeRamp.centerline, width: 22,
        active: debugBallInMoonbridge);
    }
    if (table.id == PinballTableId.brassLabyrinth) {
      for (var i = 0; i < 2; i++) {
        _machinedRoute(c, BrassSwitchyard.path(i), width: 21,
          active: BrassSwitchyard.openSide(_time) == i);
        if (BrassSwitchyard.openSide(_time) != i) {
          _machinedRail(c, BrassSwitchyard.gateA(i),
            BrassSwitchyard.gateB(i), 3, kicker: true);
        }
      }
    }
    for (final ball in _balls) {
      if (ball.onFreeDeck || ball.inShooter || ball.inShooterLane ||
          ball.saucerReleaseAt >= 0) continue;
      if (ball.passageIndex >= 0 &&
          _machinePassages[ball.passageIndex].hiddenAt(ball.passageDistance)) {
        c.drawCircle(ball.position, 2.8,
          Paint()..color = table.accent.withValues(alpha: .85));
      } else {
        _drawMechanicalBall(c, ball);
      }
    }
    c.restore();
    for (final p in const [Offset(22, 35), Offset(378, 35),
        Offset(22, 725), Offset(378, 725)]) {
      _fastener(c, p, 2.7);
    }
  }

  void _engraveDeck(Canvas c) {
    final ink = table.accent.withValues(alpha: .13);
    final secondaryInk = table.secondary.withValues(alpha: .15);
    final fine = Paint()..color = ink..style = PaintingStyle.stroke
      ..strokeWidth = .65;
    final center = Offset(184, 365 + table.variant * 12.0);
    switch (table.universe) {
      case PinballUniverseId.celestial:
        for (final r in [45.0, 76.0, 110.0, 143.0]) {
          c.drawCircle(center, r, fine);
        }
        for (var i = 0; i < 24; i++) {
          final a = i * math.pi / 12;
          final unit = Offset(math.cos(a), math.sin(a));
          c.drawLine(center + unit * 111, center + unit * 143, fine);
          if (i % 3 == 0) {
            c.drawLine(center + unit * 12, center + unit * 76, fine);
          }
        }
        for (var i = 0; i < 115; i++) {
          final p = Offset(39.0 + (i * 79 + table.variant * 13) % 291,
            54.0 + (i * 137) % 636);
          c.drawCircle(p, i % 9 == 0 ? 1.25 : .55,
              Paint()..color = i % 9 == 0 ? secondaryInk : ink);
        }
      case PinballUniverseId.neon:
        for (var i = 0; i < 11; i++) {
          final x = 44.0 + i * 27;
          final y = 99.0 + (i * 73 + table.variant * 31) % 480;
          final p = Path()..moveTo(x, 63)..lineTo(x, y)
            ..lineTo(x + (i.isEven ? 13 : -13), y + 13)
            ..lineTo(x + (i.isEven ? 13 : -13), 690);
          c.drawPath(p, fine);
          c.drawCircle(Offset(x, y), 2.5, fine);
        }
        for (var i = 0; i < 4; i++) {
          final r = 24.0 + i * 15;
          c.drawRRect(RRect.fromRectAndRadius(
            Rect.fromCenter(center: center, width: r * 2, height: r * 2),
            const Radius.circular(8)), fine);
        }
      case PinballUniverseId.clockwork:
        for (var k = 0; k < 3; k++) {
          final p = Offset(85 + k * 91.0, 245 + (k % 2) * 120.0 +
            table.variant * 17);
          final r = 36 + k * 9.0;
          c.drawCircle(p, r, fine);
          c.drawCircle(p, r - 10, fine);
          for (var j = 0; j < 18; j++) {
            final a = j * math.pi / 9;
            final unit = Offset(math.cos(a), math.sin(a));
            c.drawLine(p + unit * r, p + unit * (r + 6), fine);
          }
        }
    }
    // Flat printing is intentionally subdued and contains no fake rails,
    // bumpers, plungers or openings.
    _cabinetLabel(c, table.title, const Offset(184, 74), size: 10,
        color: _hardwareMetal.withValues(alpha: .82));
    _cabinetLabel(c, table.subtitle.toUpperCase(), const Offset(184, 89),
        size: 6.5, color: table.accent.withValues(alpha: .58));
    _cabinetLabel(c, 'SHOOTER', const Offset(352, 604), size: 6.0,
        color: _hardwareMetal.withValues(alpha: .72));
    _cabinetLabel(c, 'DRAIN', const Offset(184, 723), size: 7,
        color: _hardwareMetal.withValues(alpha: .55));
  }

  void _cabinetLabel(Canvas c, String value, Offset center,
      {required double size, required Color color}) {
    final painter = TextPainter(
      text: TextSpan(text: value, style: TextStyle(color: color,
          fontSize: size, fontWeight: FontWeight.w700, letterSpacing: 1.0)),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(c, center - Offset(painter.width / 2, painter.height / 2));
    painter.dispose();
  }

  void _fastener(Canvas c, Offset p, double r) {
    c.drawCircle(p, r + .6, Paint()..color = const Color(0xFF11151C));
    c.drawCircle(p, r, Paint()..color = _hardwareMetal);
    c.drawLine(p - Offset(r * .55, r * .55),
      p + Offset(r * .55, r * .55),
      Paint()..strokeWidth = .7..color = const Color(0xFF282A2D));
  }

  void _machinedRail(Canvas c, Offset a, Offset b, double halfWidth,
      {bool kicker = false}) {
    final width = halfWidth * 2;
    final normal = b - a;
    if (normal.distance < .001) return;
    final edge = Offset(-normal.dy, normal.dx) / normal.distance;
    Paint stroke(double w, Color color) => Paint()..color = color
      ..strokeWidth = w..strokeCap = StrokeCap.round;
    c.drawLine(a + const Offset(1.5, 2), b + const Offset(1.5, 2),
      stroke(width + 3, const Color(0xB9000000)));
    c.drawLine(a, b, stroke(width, kicker ?
      const Color(0xFF22262F) : _hardwareMetal));
    c.drawLine(a + edge * halfWidth * .46, b + edge * halfWidth * .46,
      stroke(math.max(.7, width * .2), kicker ?
        table.secondary : const Color(0xFFE8E0D2)));
    if ((b-a).distance > 20) {
      _fastener(c, a + (b-a) * .12, math.min(1.7, halfWidth));
      _fastener(c, a + (b-a) * .88, math.min(1.7, halfWidth));
    }
  }

  void _machinedBumper(Canvas c, _Bumper bumper, int index) {
    final p = bumper.center, r = bumper.radius;
    final lit = _time - (_bumperLastGlow[index] ?? -100) < .18;
    c.drawCircle(p + const Offset(2, 4), r + 2,
      Paint()..color = const Color(0xCC000000));
    c.drawCircle(p, r, Paint()..shader = RadialGradient(
      center: const Alignment(-.5, -.6),
      colors: [const Color(0xFFEEE7DA), _hardwareMetal,
        const Color(0xFF35343A)], stops: const [0, .58, 1],
    ).createShader(Rect.fromCircle(center: p, radius: r)));
    c.drawCircle(p, r * .79, Paint()..color = const Color(0xFF11151E));
    c.drawCircle(p, r * .68, Paint()..shader = RadialGradient(
      center: const Alignment(-.35, -.4),
      colors: [lit ? Colors.white : table.accent,
        table.secondary, table.base], stops: const [0, .45, 1],
    ).createShader(Rect.fromCircle(center: p, radius: r * .68)));
    c.drawCircle(p, r * .83, Paint()..style = PaintingStyle.stroke
      ..strokeWidth = lit ? 2.6 : 1.1
      ..color = table.accent.withValues(alpha: lit ? 1 : .55));
    final spokes = switch(table.universe) {
      PinballUniverseId.celestial => 6,
      PinballUniverseId.neon => 4,
      PinballUniverseId.clockwork => 10,
    };
    for (var i = 0; i < spokes; i++) {
      final a = i * math.pi * 2 / spokes;
      final unit = Offset(math.cos(a), math.sin(a));
      c.drawLine(p + unit * (r * .38), p + unit * (r * .62),
        Paint()..strokeWidth = .9..color = const Color(0xCCF5F4EE));
    }
    _cabinetLabel(c, '${bumper.value}', p, size: math.min(7.0, r * .35),
      color: const Color(0xFFFEFAF0));
  }

  void _machinedRoute(Canvas c, List<Offset> points,
      {required double width, bool covered = false, bool active = false,
      bool entryMouth = true}) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) { path.lineTo(p.dx, p.dy); }
    Paint line(double w, Color col) => Paint()..color = col
      ..style = PaintingStyle.stroke..strokeWidth = w
      ..strokeCap = StrokeCap.butt..strokeJoin = StrokeJoin.round;
    // Open trough with a dark center and solid metal edges.
    c.drawPath(path.shift(const Offset(2.5, 3.5)),
      line(width + 5, const Color(0xBF000000)));
    c.drawPath(path, line(width, _hardwareMetal));
    c.drawPath(path, line(width - 3, const Color(0xFFD3C8B7)));
    c.drawPath(path, line(width - 6, const Color(0xFF151D29)));
    c.drawPath(path, line(width - 8, Color.lerp(
        const Color(0xFF121824), table.accent, active ? .30 : .10)!));
    // Directional inlays on the actual travel path, not extra barriers.
    for (final metric in path.computeMetrics()) {
      for (var d = 14.0; d < metric.length - 12; d += 30) {
        final t = metric.getTangentForOffset(d);
        if (t == null) continue;
        final v = t.vector;
        final n = Offset(-v.dy, v.dx);
        final tip = t.position + v * 3.5;
        final mark = Path()..moveTo((tip-v*7+n*3).dx,(tip-v*7+n*3).dy)
          ..lineTo(tip.dx,tip.dy)
          ..lineTo((tip-v*7-n*3).dx,(tip-v*7-n*3).dy);
        c.drawPath(mark, line(1.25,
          table.accent.withValues(alpha: active ? .92 : .42)));
      }
      if (covered) {
        // MachinePassage.hiddenAt uses these same arc-length percentages.
        final roof = metric.extractPath(metric.length * .12, metric.length * .88);
        c.drawPath(roof, line(width - 1, const Color(0xFF202630)));
        c.drawPath(roof, line(width - 5, _hardwareMetal));
        c.drawPath(roof, line(width - 9, Color.lerp(
          _hardwareMetal, const Color(0xFF242A34), .38)!));
        for (var d = metric.length * .18; d < metric.length * .86; d += 22) {
          final t = metric.getTangentForOffset(d);
          if (t == null) continue;
          final n = Offset(-t.vector.dy, t.vector.dx) * (width * .38);
          c.drawLine(t.position - n, t.position + n,
            Paint()..strokeWidth = .9..color = const Color(0xFF34333A));
        }
      }
    }
    void mouth(Offset p, Offset inward, bool entry) {
      if (inward.distance < .001) return;
      final u = inward / inward.distance;
      final n = Offset(-u.dy, u.dx);
      final r = width / 2;
      final shape = Path()..moveTo((p+n*r).dx,(p+n*r).dy)
        ..lineTo((p+u*8+n*r).dx,(p+u*8+n*r).dy)
        ..moveTo((p-n*r).dx,(p-n*r).dy)
        ..lineTo((p+u*8-n*r).dx,(p+u*8-n*r).dy);
      c.drawPath(shape, line(2.2, entry ? table.accent : _hardwareMetal));
      _fastener(c, p + n * r, 1.7);
      _fastener(c, p - n * r, 1.7);
    }
    if (entryMouth) mouth(points.first, points[1]-points.first, true);
    mouth(points.last, points[points.length-2]-points.last, false);
  }

  void _drawLiveMechanisms(Canvas c) {
    void field(Offset p, double radius) {
      c.drawCircle(p, radius, Paint()..style = PaintingStyle.stroke
        ..strokeWidth = .8..color = table.secondary.withValues(alpha: .28));
      c.drawCircle(p, radius * .48, Paint()..style = PaintingStyle.stroke
        ..strokeWidth = 1.2..color = table.accent.withValues(alpha: .42));
    }
    void gear(Offset p) {
      const r = 21.0;
      c.drawCircle(p + const Offset(2, 3), r + 2,
        Paint()..color = const Color(0xA9000000));
      c.drawCircle(p, r, Paint()..color = _hardwareMetal);
      c.drawCircle(p, r * .64, Paint()..color = const Color(0xFF222832));
      for (var i=0; i<12; i++) {
        final a = _time * 1.5 + i * math.pi / 6;
        final u = Offset(math.cos(a), math.sin(a));
        c.drawLine(p+u*15,p+u*r,
          Paint()..strokeWidth = 4..color = const Color(0xFF4C4540));
      }
      _fastener(c,p,5);
    }
    switch (table.universe) {
      case PinballUniverseId.celestial:
        if (table.variant == 1) {
          field(const Offset(114,359),115);
          field(const Offset(285,187),80);
        } else if (table.variant == 2) {
          final x=200+52*math.sin(_time*1.6);
          _machinedRail(c,Offset(x-34,438),Offset(x+34,438),5,kicker:true);
        }
      case PinballUniverseId.neon:
        if (table.variant == 0) {
          final rect=RRect.fromRectAndRadius(
            const Rect.fromLTRB(150,390,250,402),const Radius.circular(3));
          c.drawRRect(rect,Paint()..color=table.accent.withValues(alpha:.38));
          _cabinetLabel(c,'BOOST',const Offset(200,396),size:7,color:Colors.white);
        } else if (table.variant == 2) {
          field(const Offset(200,297),110);
          final x=200+46*math.sin(_time*1.9);
          _machinedRail(c,Offset(x-22,474),Offset(x+22,474),5,kicker:true);
        }
      case PinballUniverseId.clockwork:
        if (table.variant == 0) {
          gear(Offset(200+36*math.sin(_time*1.5),433));
        } else if (table.variant == 1) {
          c.drawCircle(CitadelBallLock.mouth, 20,
            Paint()..color=const Color(0xFF11151C));
          c.drawCircle(CitadelBallLock.mouth, 19,
            Paint()..style=PaintingStyle.stroke..strokeWidth=2..color=_hardwareMetal);
          for (var i=0;i<_citadelLockedBalls;i++) {
            c.drawCircle(CitadelBallLock.mouth+Offset(i*12.0-6,0),5.5,
              Paint()..color=table.accent);
          }
          if (CitadelBallLock.isGateClosed(_time)) {
            _machinedRail(c,CitadelBallLock.gateA,CitadelBallLock.gateB,5);
          }
        } else {
          gear(Offset(255-38*math.sin(_time*1.22)*.6,471));
        }
    }
  }

  void _drawPhysicalPlunger(Canvas c) {
    final pull = plunger.charge;
    final top = 663 + pull * 23;
    final knob = 710 + pull * 17;
    final metal = Paint()..shader = const LinearGradient(
      colors: [Color(0xFF555A60),Color(0xFFF3F5F5),Color(0xFF5B6268)],
    ).createShader(const Rect.fromLTRB(348,660,356,733));
    c.drawRect(Rect.fromLTRB(348,top,356,knob),metal);
    for (var i=0;i<9;i++) {
      final y=top+ i*(708-top)/9;
      c.drawLine(Offset(343,y),Offset(361,y+2),
        Paint()..strokeWidth=2..color=const Color(0xFFC5CDD2));
      c.drawLine(Offset(343,y+1.5),Offset(361,y+3.5),
        Paint()..strokeWidth=.6..color=const Color(0xFF323B42));
    }
    final handle=RRect.fromRectAndRadius(
      Rect.fromCenter(center:Offset(352,knob),width:23,height:12),
      const Radius.circular(5));
    c.drawRRect(handle,Paint()..shader=LinearGradient(
      begin:Alignment.topCenter,end:Alignment.bottomCenter,
      colors:[const Color(0xFFEDE5D2),_hardwareMetal,const Color(0xFF363239)],
    ).createShader(handle.outerRect));
    c.drawRRect(handle.deflate(2),Paint()..style=PaintingStyle.stroke
      ..strokeWidth=1..color=table.accent.withValues(alpha:.35+pull*.65));
  }

  void _machinedFlipper(Canvas c,bool left,double lift) {
    final pivot=left?_leftPivot:_rightPivot;
    final tip=_flipperTip(pivot,left,lift);
    Paint line(double width,Color color)=>Paint()..color=color
      ..strokeWidth=width..strokeCap=StrokeCap.round;
    c.drawLine(pivot+const Offset(2,3),tip+const Offset(2,3),
      line(_flipperRadius*2+2,const Color(0xCC000000)));
    c.drawLine(pivot,tip,line(_flipperRadius*2,const Color(0xFF292C35)));
    c.drawLine(pivot,tip,line(_flipperRadius*2-4,_hardwareMetal));
    c.drawLine(pivot,tip,line(_flipperRadius*2-8,const Color(0xFFE5E1D6)));
    c.drawLine(pivot,tip,line(2.0,table.accent.withValues(alpha:.7)));
    _fastener(c,pivot,4.5);
  }

  void _drawMechanicalBall(Canvas c,_Ball ball) {
    final p=ball.position;
    final r=ball.saucerReleaseAt>=0?_ballRadius*.72:_ballRadius;
    c.drawCircle(p+const Offset(1.8,2.8),r+1,
      Paint()..color=const Color(0xAA000000));
    if (_ballSprite case final sprite?) {
      _drawCenteredSprite(c,sprite,p,r);
    } else {
      c.drawCircle(p,r,Paint()..shader=const RadialGradient(
        center:Alignment(-.45,-.5),
        colors:[Colors.white,Color(0xFFA9BCCB),Color(0xFF263442)],
      ).createShader(Rect.fromCircle(center:p,radius:r)));
    }
  }

  void _renderBoard(Canvas c) {
    final board = RRect.fromRectAndRadius(
      const Rect.fromLTWH(12, 12, 376, 736),
      const Radius.circular(26),
    );
    c.drawRRect(
      board,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[table.base, const Color(0xFF04050A), table.base],
        ).createShader(const Rect.fromLTWH(0, 0, 400, 760)),
    );
    final backplate = _backplateSprite;
    if (backplate != null) {
      // Keep every machine feature visible: the old cover-vs-backplate bug
      // left real ramps, lanes and gates visible only on the selection cards.
      // Map ALL source pixels into this rectangle and use the SAME transform
      // for its independently authored physical bumper/rail coordinates.
      const dest = ApprovedArtworkCatalog.imageDrawRect;
      c.save();
      c.clipRRect(board);
      c.drawImageRect(
        backplate,
        Rect.fromLTWH(0, 0, backplate.width.toDouble(),
            backplate.height.toDouble()),
        dest,
        Paint()..filterQuality = FilterQuality.high,
      );
      // Thin dark glass, never obscure the approved premium mechanical art.
      c.drawRect(dest, Paint()..color = const Color(0x08000308));
      c.restore();
    }
    c.drawRRect(
      board,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = table.accent.withValues(alpha: 0.5),
    );
    c.drawRRect(
      board,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.55),
    );

    if (!_approvedArtworkEnabled) {
      _drawMachineDeck(c);
      _drawAlignedSlingshots(c);
      _drawTableDecor(c);
    }

    // The precise physical shooter return, loops and covered passages are
    // engraved directly into THIS table's rebuilt artwork—not floating
    // Flutter overlays over an unrelated picture.
    _drawIntegratedSpringCharge(c);

    for (final rail in _rails) {
      _drawMachineRail(c,rail);
    }
    // Old giant cyan Moonbridge overlay hid the illustrated metal ramps.
    // Its legacy physics remains testable, but never cover the approved art.
    if (table.id == PinballTableId.moonfallSanctuary &&
        !_approvedArtworkEnabled) {
      final rampImage = (debugBallInMoonbridge
              ? _moonbridgeActiveSprite : null) ?? _moonbridgeIdleSprite;
      if (rampImage != null) {
        c.drawImageRect(
          rampImage,
          Rect.fromLTWH(0, 0, rampImage.width.toDouble(),
              rampImage.height.toDouble()),
          const Rect.fromLTWH(0, 0, _boardWidth, _boardHeight),
          Paint()..filterQuality = FilterQuality.high,
        );
      }
    }
    _drawCitadelVaultHardware(c);
    _drawBrassSwitchyardHardware(c);
    for (var i = 0; i < _bumpers.length; i++) {
      final bumper = _bumpers[i];
      final sinceHit = _time - (_bumperLastGlow[i] ?? -100);
      // A real solver contact triggers the bright impact state; the
      // three existing bumper colliders remain the source of truth.
      // The cover ALREADY shows real crystal, neon or brass targets.
      // Never paint generic chrome discs over their approved artwork.
      if (!_approvedArtworkEnabled) {
        final sprite = (_arcadeLayout && sinceHit < 0.15
                ? _astralBumperHitSprite : null) ??
            _astralBumperSprite ?? _bumperSprite;
        _drawBumperHousing(c, bumper);
        if (sprite != null) {
          _drawCenteredSprite(c, sprite, bumper.center, bumper.radius);
        } else {
          _glowCircle(c, bumper.center, bumper.radius, table.secondary);
        }
      } else if (sinceHit >= 0.3) {
        // A faint edge marks the collider without obscuring the original art.
        c.drawCircle(
          bumper.center, bumper.radius,
          Paint()
            ..color = table.accent.withValues(alpha: 0.13)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
      }
      if (sinceHit < 0.30) {
        final strength = (1 - sinceHit / 0.30).clamp(0.0, 1.0).toDouble();
        _drawRing(
          c,
          bumper.center,
          bumper.radius + 7 + sinceHit * 45,
          table.accent.withValues(alpha: strength * 0.8),
          4,
        );
      }
    }

    _drawRolloverInserts(c);
    _drawSpinnerHardware(c);
    _drawSaucerHardware(c);
    _drawArcadeDropTargets(c);
    _drawImpacts(c);

    // Move the approved art paddles around their REAL illustrated hinges.
    _drawArtworkFlipper(c, true, _leftLift);
    _drawArtworkFlipper(c, false, _rightLift);

    // The approved covers already paint the spring/plunger. Do not render a
    // second generic gray spring over the existing premium machine art.
    if (!_approvedArtworkEnabled) _drawPlunger(c);

    for (final ball in _balls) {
      if (ball.saucerReleaseAt >= 0) {
        c.drawCircle(ball.position, _ballRadius * 0.72,
            Paint()..color = const Color(0xFF9AA7B5));
        continue;
      }
      if (ball.passageIndex >= 0 &&
          _machinePassages[ball.passageIndex]
              .hiddenAt(ball.passageDistance)) {
        // Covered-level travel shows a small embedded lane indicator, never
        // a ball apparently sitting on top of a solid tunnel roof.
        c.drawCircle(
          ball.position, 3.0,
          Paint()..color=table.secondary.withValues(alpha:0.55),
        );
        continue;
      }
      for (var i = 0; i < ball.trail.length; i++) {
        final alpha = (i + 1) / (ball.trail.length + 1) * 0.22;
        c.drawCircle(
          ball.trail[i],
          3 + alpha * 14,
          Paint()..color = table.accent.withValues(alpha: alpha),
        );
      }
      c.drawCircle(
        ball.position + const Offset(2, 3),
        _ballRadius + 2,
        Paint()..color = Colors.black.withValues(alpha: 0.70),
      );
      final sprite = _ballSprite;
      if (sprite != null) {
        _drawCenteredSprite(c, sprite, ball.position, _ballRadius);
      } else {
        c.drawCircle(
          ball.position,
          _ballRadius,
          Paint()
            ..shader =
                const RadialGradient(
                  center: Alignment(-0.5, -0.6),
                  colors: <Color>[
                    Colors.white,
                    Color(0xFFA8C8E0),
                    Color(0xFF26344B),
                  ],
                ).createShader(
                  Rect.fromCircle(center: ball.position, radius: _ballRadius),
                ),
        );
        c.drawCircle(
          ball.position + const Offset(-2, -3),
          2.2,
          Paint()..color = Colors.white,
        );
      }
    }
  }

  void _drawCenteredSprite(
    Canvas canvas,
    ui.Image image,
    Offset center,
    double radius,
  ) {
    // Keeps circular bumpers round even when a source canvas is widescreen.
    final side = math.min(image.width, image.height).toDouble();
    final source = Rect.fromLTWH(
      (image.width - side) / 2,
      (image.height - side) / 2,
      side,
      side,
    );
    canvas.drawImageRect(
      image,
      source,
      Rect.fromCircle(center: center, radius: radius),
      Paint()..filterQuality = FilterQuality.high,
    );
  }

  void _drawRotatingSprite(
    Canvas canvas,
    ui.Image image,
    Offset center,
    double radius,
    double angle,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    _drawCenteredSprite(canvas, image, Offset.zero, radius);
    canvas.restore();
  }

  void _drawSaucerHardware(Canvas c) {
    final saucer = _saucer;
    if (saucer == null) return;
    final p = saucer.center;
    c.drawCircle(p, 15, Paint()..color = _hardwareMetal);
    c.drawCircle(p, 12.5, Paint()..color = const Color(0xFF22252D));
    c.drawCircle(p, 10.5, Paint()..shader = const RadialGradient(
        colors: [Color(0xFF050609), Color(0xFF191D28)])
        .createShader(Rect.fromCircle(center: p, radius: 10.5)));
    c.drawArc(Rect.fromCircle(center: p, radius: 14),
        0.3, math.pi * 1.25, false, Paint()
          ..style = PaintingStyle.stroke..strokeWidth = 1.4
          ..color = table.accent.withValues(
              alpha: debugBallInSaucer ? 0.9 : 0.3));
  }

  void _drawSpinnerHardware(Canvas c) {
    final spinner = _spinner;
    if (spinner == null) return;
    final p = spinner.center;
    final w = SpinnerTarget.halfWidth;
    final axle = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.0
      ..color = _hardwareMetal;
    c.drawLine(p - Offset(w + 3, 0), p + Offset(w + 3, 0), axle);
    final face = math.cos(spinner.angle);
    final height = math.max(1.5, face.abs() * 11);
    final blade = Rect.fromCenter(center: p, width: w * 1.8, height: height);
    final shape = RRect.fromRectAndRadius(blade, const Radius.circular(1.5));
    c.drawRRect(shape.shift(const Offset(0, 2)),
        Paint()..color = const Color(0x88000000));
    c.drawRRect(shape, Paint()..shader = LinearGradient(
        colors: [const Color(0xFFF4E8D4), _hardwareMetal,
          const Color(0xFF242A35)]).createShader(blade));
    c.drawLine(p - Offset(w * 0.65, 0), p + Offset(w * 0.65, 0),
        Paint()..strokeWidth = 1.2..color = table.accent
            .withValues(alpha: face >= 0 ? 0.85 : 0.30));
    for (final dx in [-w - 3, w + 3]) {
      c.drawCircle(p + Offset(dx, 0), 3.0,
          Paint()..color = const Color(0xFF22252D));
      c.drawCircle(p + Offset(dx, 0), 1.6, axle);
    }
  }

  void _drawRolloverInserts(Canvas c) {
    for (var i = 0; i < _rolloverBank.switches.length; i++) {
      final lane = _rolloverBank.switches[i];
      final rect = Rect.fromCenter(center: lane.center,
          width: lane.halfWidth * 2, height: 6);
      final rim = RRect.fromRectAndRadius(rect, const Radius.circular(3));
      c.drawRRect(rim, Paint()..color = const Color(0xFF282C35));
      c.drawRRect(rim.deflate(1.1), Paint()..color = table.accent
          .withValues(alpha: _rolloverBank.isLit(i) ? 0.95 : 0.22));
    }
  }

  void _drawArcadeDropTargets(Canvas c) {
    final lit = _objectives.jackpotLit;
    final glow = (_time - _lastBankGlow < 0.6);
    for (var index = 0; index < _objectives.targets.length; index++) {
      final t = _objectives.targets[index];
      final health = _objectives.healthAt(index);
      final color = lit ? table.accent : table.secondary;
      if (health == 0) {
        // Dropped targets no longer obstruct the ball. Leave a low socket.
        c.drawCircle(t.center, t.radius * 0.6,
            Paint()..color = const Color(0xFF05060F).withValues(alpha: 0.42));
        continue;
      }
      // A small jewel inset belongs to the existing art: metallic collar and
      // lit inner target. Damage reveals a fractured, half-illuminated state.
      c.drawCircle(t.center, t.radius + 2.4,
          Paint()..color = Colors.black.withValues(alpha: 0.46));
      c.drawCircle(t.center, t.radius + 0.4,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = health == 2 ? 2.1 : 1.25
            ..color = color.withValues(alpha: glow ? 1.0 : 0.72));
      final gem = Path()
        ..moveTo(t.center.dx, t.center.dy - t.radius * 0.72)
        ..lineTo(t.center.dx + t.radius * 0.67, t.center.dy)
        ..lineTo(t.center.dx, t.center.dy + t.radius * 0.72)
        ..lineTo(t.center.dx - t.radius * 0.67, t.center.dy)
        ..close();
      c.drawPath(gem, Paint()
        ..color = color.withValues(alpha: health == 2 ? 0.55 : 0.22));
      if (health == 1) {
        c.drawLine(
          t.center + const Offset(-4, -6),
          t.center + const Offset(3, 5),
          Paint()..strokeWidth = 1.3..color = Colors.white,
        );
      }
    }
  }

  void _drawImpacts(Canvas c) {
    for (final impact in _impacts) {
      final progress = impact.age / impact.duration;
      final fading = (1 - progress).clamp(0.0, 1.0).toDouble();
      final radius = (7 + 30 * progress) * impact.size;
      c.drawCircle(
        impact.center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 * fading
          ..color = impact.color.withValues(alpha: 0.58 * fading),
      );
      // Sparse radial spark lines: readable even during multiball.
      for (var i = 0; i < 7; i++) {
        final angle = i * (math.pi * 2 / 7);
        final inner =
            impact.center +
            Offset(
              math.cos(angle) * radius * 0.52,
              math.sin(angle) * radius * 0.52,
            );
        final outer =
            impact.center +
            Offset(
              math.cos(angle) * radius * 0.82,
              math.sin(angle) * radius * 0.82,
            );
        c.drawLine(
          inner,
          outer,
          Paint()
            ..strokeWidth = fading * 2
            ..strokeCap = StrokeCap.round
            ..color = impact.color.withValues(alpha: fading * 0.72),
        );
      }
    }
  }

  void _drawTableDecor(Canvas c) {
    switch (table.universe) {
      case PinballUniverseId.celestial:
        for (var i = 0; i < 24; i++) {
          final x = 43.0 + (i * 79 % 310);
          final y = 72.0 + (i * 137 % 555);
          c.drawCircle(
            Offset(x, y),
            1.2,
            Paint()..color = Colors.white.withValues(alpha: 0.6),
          );
        }
        _drawRing(c, const Offset(200, 163), 49, table.accent, 1.4);
        _drawRing(c, const Offset(200, 163), 38, table.secondary, 2);
        if (!_arcadeLayout) _drawRing(c, const Offset(200, 531), 52, table.accent, 1);
        for (var i = 0; i < 8; i++) {
          final angle = i * math.pi / 4 + _time * 0.17;
          final a =
              const Offset(200, 163) +
              Offset(math.cos(angle) * 32, math.sin(angle) * 32);
          final b =
              const Offset(200, 163) +
              Offset(math.cos(angle) * 48, math.sin(angle) * 48);
          _glowLine(c, a, b, table.secondary, 1.2);
        }
        if (table.variant == 0) {
          final sprite = _hazardSprite;
          if (sprite != null) {
            _drawRotatingSprite(
              c,
              sprite,
              const Offset(111, 404),
              28,
              _time * 0.32,
            );
            _drawRotatingSprite(
              c,
              sprite,
              const Offset(289, 156),
              28,
              -_time * 0.28,
            );
          } else {
            _drawRing(c, const Offset(111, 404), 22, table.secondary, 3);
            _drawRing(c, const Offset(289, 156), 22, table.accent, 3);
          }
        } else if (table.variant == 1) {
          _drawRing(c, const Offset(114, 359), 72, table.secondary, 1.5);
          _drawRing(c, const Offset(285, 187), 41, table.accent, 2);
        } else if (table.variant == 2) {
          final x = 200.0 + 52 * math.sin(_time * 1.6);
          _glowLine(
            c,
            Offset(x - 34, 438),
            Offset(x + 34, 438),
            table.secondary,
            7,
          );
        }
      case PinballUniverseId.neon:
        for (var i = 0; i < 14; i++) {
          final y = 99.0 + i * 39;
          _glowLine(
            c,
            Offset(53, y),
            Offset(324, y),
            table.accent.withValues(alpha: 0.16),
            0.6,
          );
        }
        for (var i = 0; i < 7; i++) {
          final x = 63.0 + i * 42;
          _glowLine(
            c,
            Offset(x, 84),
            Offset(x, 621),
            table.secondary.withValues(alpha: 0.13),
            0.6,
          );
        }
        _drawRing(c, const Offset(200, 391), 46, table.secondary, 3);
        _drawRing(c, const Offset(200, 391), 28, table.accent, 2);
        _glowLine(
          c,
          const Offset(144, 390),
          const Offset(256, 390),
          table.secondary,
          5,
        );
        if (table.variant == 1) {
          _drawRing(c, const Offset(100, 392), 24, table.secondary, 3);
          _drawRing(c, const Offset(280, 147), 24, table.accent, 3);
        } else if (table.variant == 2) {
          if (_hazardSprite case final reactor?) {
            _drawCenteredSprite(c, reactor, const Offset(200, 297), 47);
          }
          _drawRing(c, const Offset(200, 297), 74, table.accent, 2);
          final x = 200.0 + 46 * math.sin(_time * 1.9);
          _glowLine(
            c,
            Offset(x - 22, 474),
            Offset(x + 22, 474),
            table.secondary,
            6,
          );
        }
      case PinballUniverseId.clockwork:
        for (final center in <Offset>[
          const Offset(200, 154),
          const Offset(97, 474),
          const Offset(298, 475),
        ]) {
          final radius = center.dx == 200 ? 48.0 : 32.0;
          _drawRing(c, center, radius, table.accent, 2.5);
          _drawRing(c, center, radius - 13, table.secondary, 1.2);
          for (var i = 0; i < 12; i++) {
            final angle = i * math.pi / 6 + _time * 0.14;
            _glowLine(
              c,
              center +
                  Offset(
                    math.cos(angle) * (radius - 3),
                    math.sin(angle) * (radius - 3),
                  ),
              center +
                  Offset(
                    math.cos(angle) * (radius + 6),
                    math.sin(angle) * (radius + 6),
                  ),
              table.accent,
              3,
            );
          }
        }
        if (table.variant == 0) {
          final center = Offset(200 + 36 * math.sin(_time * 1.5), 433);
          if (_hazardSprite case final gear?) {
            _drawRotatingSprite(c, gear, center, 23, _time * 1.9);
          } else {
            _drawRing(c, center, 21, table.secondary, 6);
          }
        } else if (table.variant == 1) {
          // Fallback only: the premium gate sprites share this collider.
          if (_citadelGateClosedSprite == null &&
              CitadelBallLock.isGateClosed(_time)) {
            _glowLine(c, CitadelBallLock.gateA,
                CitadelBallLock.gateB, table.accent, 7);
          }
        } else if (table.variant == 2) {
          final shift = 38 * math.sin(_time * 1.22);
          final center = Offset(255 - shift * 0.6, 471);
          if (_hazardSprite case final gear?) {
            _drawRotatingSprite(c, gear, center, 23, -_time * 1.4);
          } else {
            _drawRing(c, center, 21, table.accent, 3);
          }
        }
    }
  }

  void _drawBrassSwitchyardHardware(Canvas c) {
    if (table.id != PinballTableId.brassLabyrinth) return;
    if (_approvedArtworkEnabled) {
      // Do not put thick flat black/cyan tunnels across the approved brass
      // machinery. Keep gate feedback, but let the carved metal rails show.
      for (final side in <int>[0, 1]) {
        final isClosed = side != BrassSwitchyard.openSide(_time);
        if (!isClosed) continue;
        c.drawLine(
          BrassSwitchyard.gateA(side), BrassSwitchyard.gateB(side),
          Paint()
            ..strokeWidth = 2.2
            ..strokeCap = StrokeCap.round
            ..color = table.accent.withValues(alpha: 0.60),
        );
      }
      return;
    }
    void drawSprite(ui.Image? sprite, Rect rect) {
      if (sprite == null) return;
      c.drawImageRect(
        sprite,
        Rect.fromLTWH(0, 0, sprite.width.toDouble(),
            sprite.height.toDouble()),
        rect,
        Paint()..filterQuality = FilterQuality.high,
      );
    }
    const boardRect = Rect.fromLTWH(0, 0, _boardWidth, _boardHeight);
    drawSprite(_brassTrackSprite, boardRect);
    final leftRaised = _balls.any((b) => b.switchyardLane == 0);
    final rightRaised = _balls.any((b) => b.switchyardLane == 1);
    if (BrassSwitchyard.leftOpen(_time) || leftRaised) {
      drawSprite(_brassLeftActiveSprite, boardRect);
    }
    if (!BrassSwitchyard.leftOpen(_time) || rightRaised) {
      drawSprite(_brassRightActiveSprite, boardRect);
    }
    for (final side in <int>[0, 1]) {
      final open = side == BrassSwitchyard.openSide(_time);
      final sprite = open ? _brassGateOpenSprite : _brassGateClosedSprite;
      drawSprite(sprite, side == 0
          ? BrassSwitchyard.leftGateArtwork : BrassSwitchyard.rightGateArtwork);
      if (sprite == null && !open) {
        _glowLine(c, BrassSwitchyard.gateA(side),
            BrassSwitchyard.gateB(side), table.accent, 6);
      }
    }
  }

  void _drawCitadelVaultHardware(Canvas c) {
    if (table.id != PinballTableId.chronoCitadel) return;
    if (_approvedArtworkEnabled) {
      // Small inlaid ball-lock indicators keep the actual gear artwork visible.
      for (var i = 0; i < _citadelLockedBalls; i++) {
        c.drawCircle(CitadelBallLock.mouth + Offset((i * 12 - 6).toDouble(), 0),
          5.5, Paint()..color = table.secondary.withValues(alpha: 0.90));
      }
      if (CitadelBallLock.isGateClosed(_time)) {
        c.drawLine(CitadelBallLock.gateA, CitadelBallLock.gateB,
          Paint()..strokeWidth = 2.2
            ..color = table.accent.withValues(alpha: 0.60));
      }
      return;
    }
    void drawAsset(ui.Image? sprite, Rect rect) {
      if (sprite == null) return;
      c.drawImageRect(
        sprite,
        Rect.fromLTWH(0, 0, sprite.width.toDouble(),
            sprite.height.toDouble()),
        rect,
        Paint()..filterQuality = FilterQuality.high,
      );
    }
    final vault = _citadelLockSprites[_citadelLockedBalls];
    if (vault != null) {
      drawAsset(vault, CitadelBallLock.lockVisualRect);
    } else {
      _drawRing(c, CitadelBallLock.mouth, 21, table.accent, 4);
    }
    drawAsset(
      CitadelBallLock.isGateClosed(_time)
          ? _citadelGateClosedSprite : _citadelGateOpenSprite,
      CitadelBallLock.gateVisualRect,
    );
  }

  void _drawRing(
    Canvas c,
    Offset center,
    double radius,
    Color color,
    double width,
  ) {
    c.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width * 3
        ..color = color.withValues(alpha: 0.08),
    );
    c.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = color.withValues(alpha: 0.77),
    );
  }

  void _glowCircle(Canvas c, Offset center, double radius, Color color) {
    c.drawCircle(
      center,
      radius + 9,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[color.withValues(alpha: 0.45), Colors.transparent],
        ).createShader(Rect.fromCircle(center: center, radius: radius + 11)),
    );
    c.drawCircle(
      center,
      radius,
      Paint()
        ..color = color.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    c.drawCircle(
      center,
      radius - 5,
      Paint()..color = Colors.white.withValues(alpha: 0.22),
    );
  }

  void _glowLine(Canvas c, Offset a, Offset b, Color color, double width) {
    c.drawLine(
      a,
      b,
      Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width * 4
        ..color = color.withValues(alpha: 0.10),
    );
    c.drawLine(
      a,
      b,
      Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width
        ..color = color.withValues(alpha: 0.88),
    );
  }

  Offset _flipperTip(Offset pivot, bool left, double lift) {
    final angle = left
        ? _flipperProfile.leftAngle - lift * 0.94
        : math.pi - _flipperProfile.rightAngle + lift * 0.94;
    final length = left
        ? _flipperProfile.leftLength : _flipperProfile.rightLength;
    return pivot + Offset(math.cos(angle), math.sin(angle)) * length;
  }
  Color get _hardwareMetal => switch(table.universe) {
    PinballUniverseId.celestial => const Color(0xFFC8A56B),
    PinballUniverseId.neon => const Color(0xFFAAC2CC),
    PinballUniverseId.clockwork => const Color(0xFFC78E49),
  };
  void _drawMachineRail(Canvas c,_Segment rail) {
    if (_approvedArtworkEnabled) {
      // The realistic metal tracks are already painted in the approved cover.
      // Only a subtle highlight marks their interactive collision edges.
      c.drawLine(rail.a, rail.b,
          Paint()..strokeCap=StrokeCap.round..strokeWidth=1.1
            ..color=table.accent.withValues(alpha:0.24));
      return;
    }
    final a=rail.a,b=rail.b,w=rail.width*2;
    c.drawLine(a+const Offset(2,3),b+const Offset(2,3),Paint()..strokeCap=StrokeCap.round..strokeWidth=w+4..color=const Color(0xA9000000));
    c.drawLine(a,b,Paint()..strokeCap=StrokeCap.round..strokeWidth=w..color=rail.kicker?const Color(0xFF34333D):_hardwareMetal);
    c.drawLine(a-const Offset(0.7,0.7),b-const Offset(0.7,0.7),Paint()..strokeCap=StrokeCap.round..strokeWidth=math.max(1.0,w*0.24)..color=rail.kicker?table.secondary:const Color(0xFFF8E8CE));
  }
  void _drawBumperHousing(Canvas c,_Bumper bumper) {
    final p=bumper.center,r=bumper.radius;
    c.drawCircle(p+const Offset(2,4),r+2,Paint()..color=const Color(0xA9000000));
    c.drawCircle(p,r,Paint()..color=const Color(0xFF20252D));
    c.drawCircle(p,r-2,Paint()..shader=RadialGradient(center:const Alignment(-0.4,-0.5),colors:[const Color(0xFFF9EBD2),_hardwareMetal,const Color(0xFF584736)],stops:const [0.1,0.65,1]).createShader(Rect.fromCircle(center:p,radius:r)));
  }
  void _drawMachineDeck(Canvas c) {
    final trough=RRect.fromRectAndRadius(const Rect.fromLTRB(337.5,205,367.5,695),const Radius.circular(4));
    c.drawRRect(trough,Paint()..shader=const LinearGradient(colors:[Color(0xFF11151E),Color(0xFF4A4C50),Color(0xFF141922)],stops:[0,0.48,1]).createShader(trough.outerRect));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(100,700,300,740),const Radius.circular(5)),Paint()..color=const Color(0xDD111419));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(179,687,221,747),const Radius.circular(6)),Paint()..color=const Color(0xFF030407));
    if (!_arcadeLayout) return;
    for(final points in <List<Offset>>[
      const [Offset(108,518),Offset(158,574),Offset(128,604)],
      const [Offset(258,518),Offset(223,574),Offset(252,604)],
    ]) {
      final path=Path()..addPolygon(points,true);
      c.drawPath(path.shift(const Offset(2,4)),Paint()..color=const Color(0xBB000000));
      c.drawPath(path,Paint()..shader=LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[table.base,_hardwareMetal,const Color(0xFF23232C)]).createShader(path.getBounds()));
      for(final p in points) {
        c.drawCircle(p,3,Paint()..color=const Color(0xFF201D25));
        c.drawCircle(p,1.6,Paint()..color=const Color(0xFFF6E8D1));
      }
    }

  }
  void _drawAlignedSlingshots(Canvas c) {
    if (!_arcadeLayout) return;
    // Pre-aligned transparent PNGs occupy the original physical rail
    // triangle envelopes, with unchanged flippers, colliders and bounce.
    void drawSling(ui.Image? image, Rect destination) {
      if (image == null) return; // Existing metal triangles stay as fallback.
      c.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        destination,
        Paint()..filterQuality = FilterQuality.high,
      );
    }
    drawSling(
      _time < _slingLeftFlashUntil ? _slingLeftHit ?? _slingLeftIdle
          : _slingLeftIdle,
      const Rect.fromLTWH(98, 508, 96, 112),
    );
    drawSling(
      _time < _slingRightFlashUntil ? _slingRightHit ?? _slingRightIdle
          : _slingRightIdle,
      const Rect.fromLTWH(210, 508, 96, 112),
    );
  }

  void _drawIntegratedSpringCharge(Canvas c) {
    final charge = plunger.charge;
    if (charge <= 0) return;
    // The original machine's spring, shaft and knob remain in its own art.
    // A tiny row of charged coil reflections is the entire feedback display:
    // no UI overlay, duplicated spring, or separate draggable rectangle.
    final segments = (charge * 6).ceil();
    for (var i = 0; i < segments; i++) {
      final y = 652.0 - i * 10.0;
      c.drawCircle(
        Offset(362, y), 1.7 + (charge * 1.2),
        Paint()..color = table.accent.withValues(alpha: 0.75),
      );
    }
  }

  void _drawArtworkFlipper(Canvas c, bool left, double lift) {
    final art = left ? _leftFlipperArtwork : _rightFlipperArtwork;
    final hinge = left ? _leftPivot : _rightPivot;
    if (art == null) {
      _drawFlipper(c, hinge, left, lift);
      return;
    }
    final rect = left
        ? _flipperProfile.leftWorldRect : _flipperProfile.rightWorldRect;
    c.save();
    c.translate(hinge.dx, hinge.dy);
    c.rotate((left ? -1 : 1) * lift * 0.94);
    c.translate(-hinge.dx, -hinge.dy);
    c.drawImageRect(
      art,
      Rect.fromLTWH(0, 0, art.width.toDouble(), art.height.toDouble()),
      rect,
      Paint()..filterQuality = FilterQuality.high,
    );
    c.restore();
  }

  void _drawPlunger(Canvas c) {
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(342,660,362,713),const Radius.circular(4)),Paint()..color=const Color(0xFF1E2229));
    c.drawRect(const Rect.fromLTRB(349,664,355,712),Paint()..color=_hardwareMetal);
    for(var i=0;i<7;i++) {
      final y=668.0+i*5;
      c.drawLine(Offset(344,y),Offset(360,y+3),Paint()..strokeWidth=2..color=const Color(0xFFD7D8D8));
    }
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(342,707,362,719),const Radius.circular(4)),Paint()..color=_hardwareMetal);
  }
  void _drawFlipper(Canvas c,Offset pivot,bool left,double lift) {
    final tip=_flipperTip(pivot,left,lift);
    c.drawLine(pivot+const Offset(2,4),tip+const Offset(2,4),Paint()..strokeCap=StrokeCap.round..strokeWidth=18..color=const Color(0xB9000000));
    c.drawLine(pivot,tip,Paint()..strokeCap=StrokeCap.round..strokeWidth=_flipperRadius*2..color=const Color(0xFF24232B));
    c.drawLine(pivot,tip,Paint()..strokeCap=StrokeCap.round..strokeWidth=10..color=_hardwareMetal);
    c.drawLine(pivot-const Offset(0,1),tip-const Offset(0,1),Paint()..strokeCap=StrokeCap.round..strokeWidth=3..color=const Color(0xFFF9EBD2));
    c.drawCircle(pivot,4.5,Paint()..color=const Color(0xFF363B44));
    c.drawCircle(pivot,2.5,Paint()..color=const Color(0xFFEDE9E3));
  }
}

