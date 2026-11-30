import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio/pinball_audio.dart';
import 'developer_console.dart';
import 'game/developer_scenarios.dart';
import 'game/pinball_game.dart';
import 'game/table_data.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ]);
  runApp(const PremiumPinballApp());
}

class PremiumPinballApp extends StatelessWidget {
  const PremiumPinballApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Premium Pinball Collection',
    theme: ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFF030710),
      fontFamily: 'Roboto',
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF7AE5FF),
        brightness: Brightness.dark,
      ),
    ),
    home: const TableSelectionScreen(),
  );
}

class TableSelectionScreen extends StatefulWidget {
  const TableSelectionScreen({super.key});

  @override
  State<TableSelectionScreen> createState() => _TableSelectionScreenState();
}

class _TableSelectionScreenState extends State<TableSelectionScreen> {
  PinballUniverseId _universe = PinballUniverseId.celestial;
  PinballTableId _selected = PinballTableId.astralOrrery;
  bool _reducedMotion = false;
  bool _soundEnabled = true;
  final Map<PinballTableId, int> _bests = <PinballTableId, int>{};

  @override
  void initState() {
    super.initState();
    _loadScores();
  }

  Future<void> _loadScores() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _reducedMotion = preferences.getBool('pinball_reduced_motion') ?? false;
      _soundEnabled = preferences.getBool('pinball_sfx_enabled') ?? true;
      for (final table in pinballTables) {
        _bests[table.id] = preferences.getInt(table.storageKey) ?? 0;
      }
    });
  }

  Future<void> _launch() async {
    final table = tableById(_selected);
    final result = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        builder: (_) => PinballPlayScreen(
          table: table,
          reducedMotion: _reducedMotion,
          soundEnabled: _soundEnabled,
        ),
      ),
    );
    if (!mounted) return;
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _soundEnabled =
          preferences.getBool('pinball_sfx_enabled') ?? _soundEnabled;
    });
    if (result == null) return;
    final prior = _bests[table.id] ?? 0;
    if (result <= prior) return;
    setState(() => _bests[table.id] = result);
    await preferences.setInt(table.storageKey, result);
  }

  @override
  Widget build(BuildContext context) {
    final active = tableById(_selected);
    final availableTables = tablesInUniverse(_universe);
    final universeInfo = pinballUniverses.firstWhere(
      (universe) => universe.id == _universe,
    );
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Color(0xFF09152A),
              Color(0xFF050711),
              Color(0xFF180D1E),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'EXPLORE THE UNIVERSES',
                      style: TextStyle(
                        fontSize: 12,
                        letterSpacing: 5,
                        color: Colors.white.withValues(alpha: 0.54),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: <Widget>[
                        const Expanded(
                          child: Text(
                            'PINBALL',
                            style: TextStyle(
                              fontSize: 42,
                              height: 1.08,
                              letterSpacing: 5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () async {
                            setState(() => _soundEnabled = !_soundEnabled);
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.setBool(
                              'pinball_sfx_enabled',
                              _soundEnabled,
                            );
                          },
                          icon: Icon(
                            _soundEnabled
                                ? Icons.volume_up_rounded
                                : Icons.volume_off_rounded,
                          ),
                          tooltip: _soundEnabled
                              ? 'Mute sound effects'
                              : 'Enable sound effects',
                        ),
                        IconButton(
                          onPressed: () async {
                            setState(() => _reducedMotion = !_reducedMotion);
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.setBool(
                              'pinball_reduced_motion',
                              _reducedMotion,
                            );
                          },
                          icon: Icon(
                            _reducedMotion
                                ? Icons.motion_photos_off
                                : Icons.motion_photos_on,
                          ),
                          tooltip: _reducedMotion
                              ? 'Enable cinematic camera'
                              : 'Reduce camera motion',
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Choose a universe, then a machine',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.67),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  children: pinballUniverses
                      .map((universe) {
                        final activeUniverse = universe.id == _universe;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8, bottom: 7),
                          child: ChoiceChip(
                            label: Text(
                              universe.id.name.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 10,
                                letterSpacing: 0.9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            selected: activeUniverse,
                            selectedColor: universe.accent.withValues(
                              alpha: 0.35,
                            ),
                            onSelected: (_) => setState(() {
                              _universe = universe.id;
                              _selected = tablesInUniverse(universe.id)
                                  .first
                                  .id;
                            }),
                          ),
                        );
                      })
                      .toList(growable: false),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(19, 0, 19, 11),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            universeInfo.title,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                              color: universeInfo.accent,
                            ),
                          ),
                          Text(
                            universeInfo.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white.withValues(alpha: 0.56),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${availableTables.length} TABLES',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                  itemCount: availableTables.length,
                  itemBuilder: (context, index) {
                    final table = availableTables[index];
                    final selected = table.id == _selected;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 13),
                      child: _TableCard(
                        table: table,
                        selected: selected,
                        best: _bests[table.id] ?? 0,
                        onTap: () => setState(() => _selected = table.id),
                      ),
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                decoration: BoxDecoration(
                  color: const Color(0xFF050914).withValues(alpha: 0.93),
                  border: Border(
                    top: BorderSide(
                      color: active.accent.withValues(alpha: 0.35),
                      width: 1,
                    ),
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton(
                    onPressed: _launch,
                    style: FilledButton.styleFrom(
                      backgroundColor: active.accent,
                      foregroundColor: const Color(0xFF07111E),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'LAUNCH SELECTED TABLE',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.3,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TableCard extends StatelessWidget {
  const _TableCard({
    required this.table,
    required this.selected,
    required this.best,
    required this.onTap,
  });

  final PinballTableInfo table;
  final bool selected;
  final int best;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 190),
      height: 158,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected
              ? table.accent.withValues(alpha: 0.92)
              : Colors.white.withValues(alpha: 0.16),
          width: selected ? 2 : 1,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[table.base, const Color(0xFF090B12)],
        ),
        boxShadow: selected
            ? <BoxShadow>[
                BoxShadow(
                  color: table.accent.withValues(alpha: 0.17),
                  blurRadius: 22,
                ),
              ]
            : null,
      ),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 118,
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(15),
                bottomLeft: Radius.circular(15),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Image.asset(
                    table.coverAsset,
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.medium,
                    cacheWidth: 384,
                    errorBuilder: (_, __, ___) => CustomPaint(
                      painter: _CardPreviewPainter(table),
                      child: const SizedBox.expand(),
                    ),
                  ),
                  Align(
                    alignment: Alignment.topLeft,
                    child: Container(
                      margin: const EdgeInsets.all(6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF020612).withValues(alpha: 0.82),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'BOARD 0${table.variant + 1}',
                        style: const TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    table.title,
                    maxLines: 2,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    table.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: table.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'BEST  ${_formatScore(best)}',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 0.7,
                      color: Colors.white.withValues(alpha: 0.75),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    selected ? '● SELECTED' : 'TAP TO SELECT',
                    style: TextStyle(
                      fontSize: 9,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w800,
                      color: selected
                          ? table.accent
                          : Colors.white.withValues(alpha: 0.45),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _CardPreviewPainter extends CustomPainter {
  const _CardPreviewPainter(this.table);

  final PinballTableInfo table;

  @override
  void paint(Canvas canvas, Size size) {
    final field = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawRect(
      field,
      Paint()
        ..shader = LinearGradient(
          colors: <Color>[table.base, table.secondary.withValues(alpha: 0.26)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(field),
    );
    final border = RRect.fromRectAndRadius(
      Rect.fromLTWH(8, 8, size.width - 16, size.height - 16),
      const Radius.circular(15),
    );
    canvas.drawRRect(
      border,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = table.accent.withValues(alpha: 0.66),
    );

    for (var i = 0; i < 3; i++) {
      final x = size.width * (0.25 + i * 0.25);
      final y = size.height * (i.isEven ? 0.36 : 0.48);
      canvas.drawCircle(
        Offset(x, y),
        size.width * 0.11,
        Paint()..color = table.secondary.withValues(alpha: 0.25),
      );
      canvas.drawCircle(
        Offset(x, y),
        size.width * 0.07,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..color = table.accent,
      );
    }
    final center = Offset(size.width / 2, size.height * 0.20);
    canvas.drawCircle(
      center,
      21,
      Paint()..color = table.secondary.withValues(alpha: 0.18),
    );
    canvas.drawCircle(
      center,
      18,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = table.accent,
    );
    for (final origin in <Offset>[
      Offset(size.width * 0.18, size.height * 0.80),
      Offset(size.width * 0.82, size.height * 0.80),
    ]) {
      final left = origin.dx < size.width / 2;
      canvas.drawLine(
        origin,
        origin.translate(left ? 23 : -23, -7),
        Paint()
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round
          ..color = table.accent,
      );
    }
    if (table.universe == PinballUniverseId.clockwork) {
      for (var i = 0; i < 12; i++) {
        final a = i * math.pi / 6;
        final p = center + Offset(math.cos(a) * 24, math.sin(a) * 24);
        canvas.drawCircle(p, 2.3, Paint()..color = table.secondary);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CardPreviewPainter oldDelegate) =>
      oldDelegate.table.id != table.id;
}

class PinballPlayScreen extends StatefulWidget {
  const PinballPlayScreen({
    super.key,
    required this.table,
    required this.reducedMotion,
    required this.soundEnabled,
  });

  final PinballTableInfo table;
  final bool reducedMotion;
  final bool soundEnabled;

  @override
  State<PinballPlayScreen> createState() => _PinballPlayScreenState();
}

class _PinballPlayScreenState extends State<PinballPlayScreen> {
  late final PinballGame _game;
  late final PinballAudio _audio;
  final Map<int, bool> _pointers = <int, bool>{};
  int _peakScore = 0;
  bool _resultDialogShown = false;
  bool _developerOpen = false;
  int _developerPulseToken = 0;
  late bool _soundEnabled;

  @override
  void initState() {
    super.initState();
    _soundEnabled = widget.soundEnabled;
    _audio = PinballAudio(enabled: _soundEnabled);
    _game = PinballGame(
      table: widget.table,
      onGameFinished: _onGameFinished,
      audio: _audio,
    )..reducedMotion = widget.reducedMotion;
    unawaited(_audio.preload());
  }

  void _toggleAudio() {
    setState(() => _soundEnabled = !_soundEnabled);
    _audio.enabled = _soundEnabled;
    unawaited(
      SharedPreferences.getInstance().then(
        (prefs) => prefs.setBool('pinball_sfx_enabled', _soundEnabled),
      ),
    );
    if (_soundEnabled) _audio.play(PinballSound.award);
  }

  void _onGameFinished(int score) {
    if (!_game.developerSession) _peakScore = math.max(_peakScore, score);
    if (_resultDialogShown) return;
    _resultDialogShown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: const Color(0xFF111928),
          title: Text(_game.developerSession ? 'DEV RUN COMPLETE' : 'GAME OVER'),
          content: Text(
            'Final score: ${_formatScore(score)}'
            '${_game.developerSession ? ' (not saved)' : ''}',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).pop(_peakScore);
              },
              child: const Text('CHOOSE TABLE'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _resultDialogShown = false;
                _game.restart();
              },
              child: const Text('PLAY AGAIN'),
            ),
          ],
        ),
      );
    });
  }

  void _handleDown(PointerDownEvent event, double width, double height) {
    if (event.localPosition.dy < height * 0.43) return;
    final left = event.localPosition.dx < width / 2;
    _pointers[event.pointer] = left;
    _syncFlippers();
  }

  void _handleUp(int pointer) {
    _pointers.remove(pointer);
    _syncFlippers();
  }

  void _syncFlippers() {
    final wasLeft = _game.leftPressed;
    final wasRight = _game.rightPressed;
    _game.leftPressed = _pointers.values.any((left) => left);
    _game.rightPressed = _pointers.values.any((left) => !left);
    if ((!wasLeft && _game.leftPressed) || (!wasRight && _game.rightPressed)) {
      _audio.play(PinballSound.flipper);
    }
  }

  void _exitToTables() {
    if (!_game.developerSession) {
      _peakScore = math.max(_peakScore, _game.hud.value.score);
    }
    Navigator.of(context).pop(_peakScore);
  }

  void _toggleDeveloperConsole() {
    _developerPulseToken++;
    _pointers.clear();
    _syncFlippers();
    setState(() => _developerOpen = !_developerOpen);
  }

  void _runDeveloperScenario(PinballDeveloperScenario scenario) {
    final pulseToken = ++_developerPulseToken;
    _pointers.clear();
    _syncFlippers();
    if (!_game.runDeveloperScenario(scenario)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Playfield is still loading')),
      );
      return;
    }
    // Release the simulated press; players still test real two-thumb timing
    // separately with the ordinary playfield touch zones.
    if (scenario == PinballDeveloperScenario.leftFlipper ||
        scenario == PinballDeveloperScenario.rightFlipper) {
      Future<void>.delayed(const Duration(milliseconds: 180), () {
        if (!mounted || pulseToken != _developerPulseToken) return;
        _game.leftPressed = false;
        _game.rightPressed = false;
      });
    }
    setState(() {});
  }

  void _switchDeveloperTable(PinballTableId id) {
    if (id == widget.table.id) return;
    _pointers.clear();
    _syncFlippers();
    Navigator.of(context).pushReplacement<void, int>(
      MaterialPageRoute<void>(
        builder: (_) => PinballPlayScreen(
          table: tableById(id),
          reducedMotion: widget.reducedMotion,
          soundEnabled: _soundEnabled,
        ),
      ),
    );
  }

  void _stepDeveloperFrame() {
    if (!_game.developerStepPausedPhysics()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pause the running table before stepping one frame.'),
        ),
      );
    }
    setState(() {});
  }

  @override
  void dispose() {
    _game.pauseEngine();
    _game.releaseSprites();
    _game.hud.dispose();
    _game.developerEvents.dispose();
    unawaited(_audio.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    return Scaffold(
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (event) =>
                  _handleDown(event, screen.width, screen.height),
              onPointerUp: (event) => _handleUp(event.pointer),
              onPointerCancel: (event) => _handleUp(event.pointer),
              child: GameWidget(game: _game),
            ),
          ),
          SafeArea(
            child: ValueListenableBuilder<PinballHud>(
              valueListenable: _game.hud,
              builder: (context, state, _) => Column(
                children: <Widget>[
                  Container(
                    margin: const EdgeInsets.fromLTRB(9, 5, 9, 0),
                    padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF020612).withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: widget.table.accent.withValues(alpha: 0.40),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        IconButton(
                          onPressed: _exitToTables,
                          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                          tooltip: 'Choose another table',
                          visualDensity: VisualDensity.compact,
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                _formatScore(state.score),
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.5,
                                ),
                              ),
                              Text(
                                state.mode.toUpperCase(),
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 9,
                                  color: widget.table.accent,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              Text(
                                state.objectiveLabel,
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w700,
                                  color: widget.table.secondary.withValues(
                                    alpha: 0.88,
                                  ),
                                  letterSpacing: 0.1,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          'BALL ${state.balls}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(width: 3),
                        IconButton(
                          onPressed: _toggleDeveloperConsole,
                          icon: Icon(
                            Icons.build_circle_outlined,
                            color: _developerOpen ? widget.table.accent : null,
                          ),
                          tooltip: 'Developer test controls',
                          visualDensity: VisualDensity.compact,
                        ),
                        IconButton(
                          onPressed: _toggleAudio,
                          icon: Icon(
                            _soundEnabled
                                ? Icons.volume_up_rounded
                                : Icons.volume_off_rounded,
                          ),
                          tooltip: _soundEnabled
                              ? 'Mute pinball sounds'
                              : 'Enable pinball sounds',
                        ),
                        IconButton(
                          onPressed: _game.togglePause,
                          icon: Icon(
                            state.isPaused ? Icons.play_arrow : Icons.pause,
                          ),
                          tooltip: state.isPaused ? 'Resume' : 'Pause',
                        ),
                      ],
                    ),
                  ),
                  if (state.isMultiball)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'MULTIBALL!',
                        style: TextStyle(
                          color: widget.table.secondary,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  if (state.awardLabel.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xFF030711)
                              .withValues(alpha: 0.88),
                          border: Border.all(
                            color: widget.table.accent.withValues(alpha: 0.6),
                          ),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          child: Text(
                            state.awardLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                              color: widget.table.accent,
                            ),
                          ),
                        ),
                      ),
                    ),
                  // The big center-screen launch card hid the real ramps.
                  // Launch is now a small vertical handle next to the tube.
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: <Widget>[
                        _FlipperHint(color: widget.table.accent, label: 'LEFT'),
                        _FlipperHint(
                          color: widget.table.accent,
                          label: 'RIGHT',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            // Grip anchored beside the real lower-right machine spring,
            // instead of floating across the mid-board targets.
            right: 1,
            bottom: MediaQuery.paddingOf(context).bottom + 41,
            child: ValueListenableBuilder<PinballHud>(
              valueListenable: _game.hud,
              builder: (context, state, _) => state.isReady
                  ? _PlungerControl(game: _game, color: widget.table.accent)
                  : const SizedBox.shrink(),
            ),
          ),
          if (_developerOpen)
            Positioned(
              top: MediaQuery.paddingOf(context).top + 86,
              left: 10,
              right: 10,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: screen.height * 0.48),
                child: PinballDeveloperConsole(
                  accent: widget.table.accent,
                  currentTable: widget.table.id,
                  collisionOverlayVisible: _game.developerCollisionOverlay,
                  scoreNotSaved: _game.developerSession,
                  eventFeed: _game.developerEvents,
                  onScenario: _runDeveloperScenario,
                  onStepFrame: _stepDeveloperFrame,
                  onClearEvents: _game.clearDeveloperEvents,
                  onOverlayChanged: (visible) => setState(
                    () => _game.developerCollisionOverlay = visible,
                  ),
                  onTableSelected: _switchDeveloperTable,
                  onClose: _toggleDeveloperConsole,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FlipperHint extends StatelessWidget {
  const _FlipperHint({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border.all(color: color.withValues(alpha: 0.25)),
      borderRadius: BorderRadius.circular(6),
      color: const Color(0xFF010409).withValues(alpha: 0.55),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: Text(
        'TAP $label',
        style: TextStyle(
          fontSize: 9,
          letterSpacing: 1,
          color: color.withValues(alpha: 0.7),
        ),
      ),
    ),
  );
}

String _formatScore(int score) {
  final raw = score.toString();
  return raw.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
}

/// Captures a single separate pointer so two-thumb flipper inputs remain free.
/// Downward drag charges the spring, release launches; tap/cancel do nothing.
class _PlungerControl extends StatefulWidget {
  const _PlungerControl({required this.game, required this.color});

  final PinballGame game;
  final Color color;

  @override
  State<_PlungerControl> createState() => _PlungerControlState();
}

class _PlungerControlState extends State<_PlungerControl> {
  int? _activePointer;
  double _startY = 0;
  double _charge = 0;

  void _finish(int pointer, {required bool canceled}) {
    if (_activePointer != pointer) return;
    final strength = canceled ? null : widget.game.plunger.release();
    if (canceled) widget.game.plunger.cancel();
    setState(() {
      _activePointer = null;
      _charge = 0;
    });
    if (strength != null) widget.game.launch(strength: strength);
  }

  @override
  void dispose() {
    widget.game.plunger.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: (event) {
      if (_activePointer != null) return;
      widget.game.plunger.cancel();
      _activePointer = event.pointer;
      _startY = event.position.dy;
      setState(() => _charge = 0);
    },
    onPointerMove: (event) {
      if (_activePointer != event.pointer) return;
      widget.game.plunger.pull(event.position.dy - _startY);
      setState(() => _charge = widget.game.plunger.charge);
    },
    onPointerUp: (event) => _finish(event.pointer, canceled: false),
    onPointerCancel: (event) => _finish(event.pointer, canceled: true),
    child: Semantics(
      label: 'Pull the spring plunger down and release to launch the ball',
      button: true,
      child: SizedBox(
        width: 63,
        height: 152,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFF030A12).withValues(alpha: 0.42),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: widget.color.withValues(alpha: 0.48),
                    width: 1.1,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 9,
              left: 0,
              right: 0,
              child: Text(
                _activePointer == null
                    ? 'PLUNGE'
                    : '${(_charge * 100).round()}%',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: widget.color,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.1,
                ),
              ),
            ),
            // Engraved spring rod. The finger moves the metal thumb down it,
            // making pull distance and launch power immediately obvious.
            Positioned(
              top: 37,
              bottom: 15,
              left: 28,
              child: Container(
                width: 7,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: <Color>[
                      Color(0xFF243348),
                      Color(0xFFADCAD7),
                      Color(0xFF273749),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
            Positioned(
              top: 36 + _charge * 67,
              left: 7,
              child: Container(
                width: 49,
                height: 31,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: <Color>[
                      const Color(0xFF2A3646),
                      widget.color.withValues(alpha: 0.92),
                      const Color(0xFF24344D),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: const Color(0xFFF1F7FC).withValues(alpha: 0.66),
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.65),
                      blurRadius: 4,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.keyboard_double_arrow_down_rounded,
                  size: 22,
                  color: Color(0xFF061120),
                ),
              ),
            ),
            Positioned(
              bottom: 3,
              left: 0,
              right: 0,
              child: Text(
                _activePointer == null ? 'DRAG ↓' : 'LET GO',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: widget.color.withValues(alpha: 0.86),
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
