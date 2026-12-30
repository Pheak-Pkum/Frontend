import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../models/game_models.dart';
import '../../../services/game_service.dart';
import '../../home/presentation/home_text.dart';
import '../../home/presentation/widgets/app_nav_bar.dart';
import '../../levels/domain/game_level.dart';
import '../../progress/domain/level_name.dart';
import '../../progress/presentation/widgets/level_result_dialog.dart';
import 'widgets/continue_dialog.dart';
import 'widgets/game_popup.dart';

typedef ResultSaver = Future<Map<String, dynamic>?> Function(GameResult result);

class _BoardTile {
  _BoardTile({
    required this.char,
    required this.isDependent,
    this.style = 0,
    this.cleared = false,
  });

  final String char;
  final bool isDependent;

  /// Index into the tile color palette (looks only, no effect on matching).
  final int style;
  bool cleared;

  _BoardTile copy() => _BoardTile(
    char: char,
    isDependent: isDependent,
    style: style,
    cleared: cleared,
  );
}

/// The board as it was before a move, so the move can be undone.
class _Snapshot {
  _Snapshot({
    required this.tiles,
    required this.points,
    required this.pairsMatched,
    required this.addRowsRemaining,
  });

  final List<_BoardTile> tiles;
  final int points;
  final int pairsMatched;
  final int addRowsRemaining;
}

/// Fill, bottom edge and letter color of a board tile.
class _TileStyle {
  const _TileStyle(this.fill, this.edge, this.ink);

  final Color fill;
  final Color edge;
  final Color ink;
}

const List<_TileStyle> _tilePalette = [
  _TileStyle(Color(0xFFCDE9FF), Color(0xFFA9D5F5), AppTheme.primary),
  _TileStyle(Color(0xFFFFE29A), Color(0xFFF0C960), Color(0xFF6B4E00)),
  _TileStyle(Color(0xFFF8DCCB), Color(0xFFEBC1A7), Color(0xFFB4500F)),
  _TileStyle(Color(0xFFE3EAF0), Color(0xFFC6D1DB), Color(0xFF52606D)),
  _TileStyle(Color(0xFFCDE9FF), Color(0xFFA9D5F5), AppTheme.ink),
  _TileStyle(Color(0xFFFFE29A), Color(0xFFF0C960), AppTheme.ink),
  _TileStyle(AppTheme.secondary, AppTheme.secondaryDark, Colors.white),
  _TileStyle(AppTheme.accentYellow, AppTheme.accentYellowDark, AppTheme.ink),
  _TileStyle(AppTheme.accentOrange, AppTheme.accentOrangeDark, Colors.white),
  _TileStyle(Color(0xFFF8DCCB), Color(0xFFEBC1A7), AppTheme.ink),
];

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.level,
    this.hasNextLevel = false,
    this.gameService,
    this.onResult,
  });

  final GameLevel level;
  final bool hasNextLevel;

  /// Loads the board and the dictionary. Defaults to a new [GameService],
  /// which the screen closes when it is done.
  final GameService? gameService;

  /// Called once when a level is cleared or time runs out.
  final ResultSaver? onResult;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  static const String _dottedCircle = '\u25CC'; // ◌
  static const Set<String> _leftVowels = {'េ', 'ែ', 'ៃ', 'ោ', 'ៅ'};

  static const int _maxMistakes = 3;
  int _mistakes = 0;

  /// Points a player pays to continue after losing: one word's worth.
  static const int _continueCost = 100;

  /// A continued game always has at least this long left.
  static const int _continueSeconds = 20;
  bool _hasContinued = false;

  /// Seconds added by continuing, on top of the level's time limit.
  int _extraSeconds = 0;

  late final GameService _api;
  late final bool _ownsApi;

  Timer? _timer;
  int _secondsRemaining = 90;
  bool _isGameOver = false;

  bool _isLoading = true;
  String? _error;

  late GameLevel _level;
  List<_BoardTile> _tiles = [];
  Map<String, WordEntry> _dictionary = {};

  int? _selectedIndex;

  /// The hinted tiles, in the order to tap them.
  List<int> _hintIndices = [];
  final List<_Snapshot> _history = [];
  WordEntry? _target;
  int _addRowsRemaining = 1;
  int _hintsRemaining = 1;

  /// Points from matches. Undo takes these back, but never what was paid to
  /// continue, so the price is kept apart from them.
  int _points = 0;

  int get _score => max(0, _points - (_hasContinued ? _continueCost : 0));
  int _pairsMatched = 0;
  WordEntry? _lastMatchedWord;

  /// The message popping up over the board, if any.
  GamePopupData? _popup;
  int _popupCount = 0;

  @override
  void initState() {
    super.initState();
    _ownsApi = widget.gameService == null;
    _api = widget.gameService ?? GameService();
    _initGame();
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_ownsApi) {
      _api.close();
    }
    super.dispose();
  }

  void _startTimer(int seconds) {
    _timer?.cancel();
    _secondsRemaining = seconds;
    _isGameOver = false;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() {
          _secondsRemaining = 0;
          _isGameOver = true;
        });
        unawaited(_onLost());
      } else {
        setState(() {
          _secondsRemaining--;
        });
      }
    });
  }

  Future<void> _initGame() async {
    _timer?.cancel();
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final (detail, words) = await (
        _api.getLevelDetail(widget.level.id),
        _api.getWords(),
      ).wait;

      final dictMap = <String, WordEntry>{};
      for (final w in words) {
        dictMap[_cleanKhmer(w.word)] = w;
      }

      if (!mounted) return;
      setState(() {
        _level = detail;
        _dictionary = dictMap;
        _tiles = [
          for (final (i, t) in detail.tiles.indexed)
            _BoardTile(
              char: t.char,
              isDependent: t.isDependent,
              style: (i * 7 + t.char.runes.first) % _tilePalette.length,
            ),
        ];
        _history.clear();
        _addRowsRemaining = detail.maxAddRows;
        _hintsRemaining = 1;
        _selectedIndex = null;
        _hintIndices = [];
        _points = 0;
        _pairsMatched = 0;
        _mistakes = 0;
        _hasContinued = false;
        _extraSeconds = 0;
        _lastMatchedWord = null;
        _popup = null;
        _isLoading = false;
        _refreshTarget();
      });

      _startTimer(detail.timeLimitSeconds);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  String _cleanKhmer(String input) {
    return input.replaceAll(RegExp(r'[\u200B-\u200D\uFEFF]'), '').trim();
  }

  String _formatTileLabel(_BoardTile tile) {
    if (!tile.isDependent) return tile.char;
    // Left-side vowels show a tofu box with \u25CC on Windows; \u00A0 renders them cleanly
    if (_leftVowels.contains(tile.char)) {
      return '\u00A0${tile.char}';
    }
    return '$_dottedCircle${tile.char}';
  }

  /// The text two tiles spell in the order they were tapped, so "ម" then "ក"
  /// is "មក" but "ក" then "ម" is "កម". A vowel sign cannot start a word, so it
  /// always goes after the other tile.
  String _spell(int first, int second) {
    final a = _tiles[first];
    final b = _tiles[second];
    return a.isDependent && !b.isDependent
        ? _cleanKhmer(b.char + a.char)
        : _cleanKhmer(a.char + b.char);
  }

  /// The level word spelled by tapping [first] and then [second], if any.
  WordEntry? _findMatchedWord(int first, int second) =>
      _dictionary[_spell(first, second)];

  void _onTileTap(int index) {
    if (_isGameOver || _tiles[index].cleared) return;

    int? pairA;
    int? pairB;
    String? logTileA;
    String? logTileB;
    String? logWord;
    String? logResult;

    setState(() {
      _hintIndices = [];

      if (_selectedIndex == null) {
        _selectedIndex = index;
        return;
      }

      if (_selectedIndex == index) {
        _selectedIndex = null;
        return;
      }

      final idxA = _selectedIndex!;
      final idxB = index;
      _selectedIndex = null;

      final cleanA = _cleanKhmer(_tiles[idxA].char);
      final cleanB = _cleanKhmer(_tiles[idxB].char);

      logTileA = cleanA;
      logTileB = cleanB;

      final matchedWord = _findMatchedWord(idxA, idxB);

      if (matchedWord != null) {
        _remember();
        _tiles[idxA].cleared = true;
        _tiles[idxB].cleared = true;
        _pairsMatched++;

        _lastMatchedWord = matchedWord;
        _points += 100;
        logWord = matchedWord.word;
        logResult = 'correct_category';

        _collapseFullRows();
        _refreshTarget();
        _checkLevelComplete();
      } else {
        // Defer to Chuon Nath check outside setState
        pairA = idxA;
        pairB = idxB;
      }
    });

    if (pairA != null && pairB != null) {
      unawaited(_resolveNonTargetPair(pairA!, pairB!));
      return;
    }

    if (logResult != null &&
        logTileA != null &&
        logTileB != null &&
        logWord != null) {
      unawaited(
        _api.logMatchAttempt(
          levelId: _level.id,
          tileA: logTileA!,
          tileB: logTileB!,
          combinedWord: logWord!,
          resultType: logResult!,
        ),
      );
    }

    final word = _lastMatchedWord;
    if (word != null &&
        _selectedIndex == null &&
        !_isGameOver &&
        logResult == 'correct_category') {
      _showPopup(GamePopupData.match(word, points: 100));
    }
  }

  Future<void> _resolveNonTargetPair(int idxA, int idxB) async {
    final cleanA = _cleanKhmer(_tiles[idxA].char);
    final cleanB = _cleanKhmer(_tiles[idxB].char);
    final labelA = _formatTileLabel(_tiles[idxA]);
    final labelB = _formatTileLabel(_tiles[idxB]);
    final spelled = _spell(idxA, idxB);

    final exists = await _api.checkKhmerWord(spelled);

    if (!mounted || _isGameOver) return;

    if (exists) {
      unawaited(
        _api.logMatchAttempt(
          levelId: _level.id,
          tileA: cleanA,
          tileB: cleanB,
          combinedWord: spelled,
          resultType: 'wrong_category',
        ),
      );
      _showPopup(GamePopupData.notInLevel(spelled));
    } else {
      unawaited(
        _api.logMatchAttempt(
          levelId: _level.id,
          tileA: cleanA,
          tileB: cleanB,
          combinedWord: spelled,
          resultType: 'invalid',
        ),
      );
      setState(() {
        _mistakes++;
        if (_mistakes >= _maxMistakes) {
          _timer?.cancel();
          _isGameOver = true;
          unawaited(_onLost());
        }
      });
      // On the last life the result dialog takes over instead.
      if (!_isGameOver) {
        _showPopup(
          GamePopupData.wrong(
            WrongPair(
              first: labelA,
              second: labelB,
              livesLeft: _maxMistakes - _mistakes,
              maxLives: _maxMistakes,
            ),
          ),
        );
      }
    }
  }

  /// Number of board columns: the level's, up to 5 so tiles stay big.
  int get _columns => min(_level.gridColumns, 5);

  /// "វគ្គ ១ : គ្រួសារ និងមនុស្ស": the level number and its Khmer topic, the
  /// same name Home shows on the level card. Just "វគ្គ ១" when there is none.
  String get _headerTitle {
    final unit = 'វគ្គ ${_km(_level.id)}';
    final name = LevelName.parse(_level.title);
    final topic = HomeText.category(name.english, name.khmer);
    return topic == null || topic.isEmpty ? unit : '$unit : $topic';
  }

  void _remember() {
    _history.add(
      _Snapshot(
        tiles: [for (final t in _tiles) t.copy()],
        points: _points,
        pairsMatched: _pairsMatched,
        addRowsRemaining: _addRowsRemaining,
      ),
    );
  }

  /// Takes back the last match or added rows.
  void _undo() {
    if (_isGameOver || _history.isEmpty) return;
    final snapshot = _history.removeLast();
    setState(() {
      _popup = null;
      _tiles = snapshot.tiles;
      _points = snapshot.points;
      _pairsMatched = snapshot.pairsMatched;
      _addRowsRemaining = snapshot.addRowsRemaining;
      _selectedIndex = null;
      _hintIndices = [];
      _refreshTarget();
    });
  }

  /// The word to look for: one that can be made from the tiles still on the
  /// board. Keeps the current one while it is still possible.
  void _refreshTarget() {
    WordEntry? first;
    for (var i = 0; i < _tiles.length; i++) {
      if (_tiles[i].cleared) continue;
      for (var j = i + 1; j < _tiles.length; j++) {
        if (_tiles[j].cleared) continue;
        final word = _findMatchedWord(i, j) ?? _findMatchedWord(j, i);
        if (word == null) continue;
        if (word.id == _target?.id) return;
        first ??= word;
      }
    }
    _target = first;
  }

  /// Pops a message up over the board, replacing the one on screen.
  void _showPopup(GamePopupData popup) {
    setState(() {
      _popup = popup;
      _popupCount++;
    });
  }

  /// Removes the popup. After a match that leaves tiles but no word to make,
  /// it tells the player, who would otherwise be stuck without knowing.
  void _onPopupDone() {
    final wasMatch = _popup?.points != null;
    setState(() => _popup = null);
    if (wasMatch && _target == null && !_isGameOver) {
      _showPopup(const GamePopupData.noMatches());
    }
  }

  void _collapseFullRows() {
    final cols = _columns;
    final remaining = <_BoardTile>[];
    for (int rStart = 0; rStart < _tiles.length; rStart += cols) {
      final end = min(rStart + cols, _tiles.length);
      final slice = _tiles.sublist(rStart, end);
      if (slice.length == cols && slice.every((t) => t.cleared)) {
        continue;
      }
      remaining.addAll(slice);
    }
    _tiles = remaining;
  }

  void _addMoreRows() {
    if (_isGameOver || _addRowsRemaining <= 0) return;
    final activeClones = _tiles
        .where((t) => !t.cleared)
        .map((t) => t.copy())
        .toList();
    if (activeClones.isEmpty) return;

    setState(() {
      _remember();
      _addRowsRemaining--;
      _tiles.addAll(activeClones);
      _hintIndices = [];
      _refreshTarget();
    });
  }

  void _showHint() {
    if (_isGameOver || _hintsRemaining <= 0) return;

    // Any level word that can still be made from the tiles on the board
    for (int i = 0; i < _tiles.length; i++) {
      if (_tiles[i].cleared) continue;
      for (int j = i + 1; j < _tiles.length; j++) {
        if (_tiles[j].cleared) continue;
        for (final order in [
          [i, j],
          [j, i],
        ]) {
          if (_findMatchedWord(order[0], order[1]) == null) continue;
          setState(() {
            _hintsRemaining--;
            _hintIndices = order;
          });
          return;
        }
      }
    }

    _showPopup(const GamePopupData.noMatches());
  }

  /// Reports the finished game to the backend. Null when no saver was provided.
  Future<Map<String, dynamic>?>? _saveResult({
    required bool completed,
    required int score,
  }) {
    final saver = widget.onResult;
    if (saver == null) return null;

    return saver(
      GameResult(
        levelId: _level.id,
        score: score,
        timeSpentSeconds:
            (_level.timeLimitSeconds + _extraSeconds - _secondsRemaining).clamp(
              0,
              _level.timeLimitSeconds,
            ),
        wordsMatched: _pairsMatched,
        totalWords: _level.pieceCount ~/ 2,
        isCompleted: completed,
        isTargetReached: score >= _level.targetScore,
        starsEarned: _calculateStars(completed: completed),
      ),
    );
  }

  int _calculateStars({required bool completed}) {
    if (!completed) return 0;
    if (_hasContinued) return 1;
    final usedHint = _hintsRemaining < 1;
    final usedAddRow = _addRowsRemaining < _level.maxAddRows;

    if (_mistakes == 0 && !usedHint && !usedAddRow) {
      return 3;
    } else if (_mistakes <= 1 && !(usedHint && usedAddRow)) {
      return 2;
    }
    return 1;
  }

  /// Shows the score summary and acts on the button the player picks. The
  /// screen still pops with 'completed', 'next' or 'timeout' as before.
  Future<void> _showResult({
    required bool completed,
    required int timeBonus,
    required Future<Map<String, dynamic>?>? saved,
  }) async {
    final action = await showLevelResultDialog(
      context,
      data: LevelResultData(
        isWin: completed,
        levelTitle: _level.title,
        pairsMatched: _pairsMatched,
        totalPairs: _level.pieceCount ~/ 2,
        matchScore: _score,
        timeBonus: timeBonus,
        targetScore: _level.targetScore,
        stars: _calculateStars(completed: completed),
        failTitle: _mistakes >= _maxMistakes ? 'Out of Lives!' : "Time's Up!",
      ),
      hasNextLevel: widget.hasNextLevel,
      saved: saved,
    );
    if (!mounted) return;

    switch (action) {
      case LevelResultAction.next:
        Navigator.of(context).pop('next');
      case LevelResultAction.back:
        Navigator.of(context).pop(completed ? 'completed' : 'timeout');
      case LevelResultAction.retry:
        _initGame();
      case null:
        break;
    }
  }

  /// Out of lives or time. May offer to continue first; the result is saved
  /// only once the game is really over, so a game is never saved twice.
  Future<void> _onLost() async {
    if (!_hasContinued && _score >= _continueCost) {
      final outOfLives = _mistakes >= _maxMistakes;
      final seconds = max(_secondsRemaining, _continueSeconds);
      final extraSeconds = seconds - _secondsRemaining;
      final goOn = await showContinueDialog(
        context,
        outOfLives: outOfLives,
        extraSeconds: extraSeconds,
        cost: _continueCost,
        score: _score,
      );
      if (!mounted) return;
      if (goOn) {
        setState(() {
          _hasContinued = true;
          _extraSeconds = extraSeconds;
          if (outOfLives) _mistakes = _maxMistakes - 1;
          _selectedIndex = null;
          _popup = null;
          _startTimer(seconds);
        });
        return;
      }
    }

    final saved = _saveResult(completed: false, score: _score);
    unawaited(_showResult(completed: false, timeBonus: 0, saved: saved));
  }

  void _checkLevelComplete() {
    if (_tiles.every((t) => t.cleared)) {
      _timer?.cancel();
      _isGameOver = true;
      final timeBonus = _secondsRemaining * 5;
      final totalScore = _score + timeBonus;
      final saved = _saveResult(completed: true, score: totalScore);
      unawaited(
        _showResult(completed: true, timeBonus: timeBonus, saved: saved),
      );
    }
  }

  static const String _khmerDigits = '០១២៣៤៥៦៧៨៩';

  /// A number written with Khmer digits.
  static String _km(int n) =>
      n.toString().split('').map((d) => _khmerDigits[int.parse(d)]).join();

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.replay_rounded, color: AppTheme.ink),
              title: Text(
                'Restart level',
                style: AppTheme.kText(weight: FontWeight.w600),
              ),
              onTap: () {
                Navigator.of(sheet).pop();
                _initGame();
              },
            ),
            ListTile(
              leading: const Icon(Icons.close_rounded, color: AppTheme.ink),
              title: Text(
                'Close',
                style: AppTheme.kText(weight: FontWeight.w600),
              ),
              onTap: () => Navigator.of(sheet).pop(),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _speakTarget() {
    final word = _lastMatchedWord;
    if (word == null) return;
    _showPopup(GamePopupData.lastWord(word));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppTheme.canvas,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        backgroundColor: AppTheme.canvas,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Error loading level:\n$_error',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                CustomButton(
                  text: 'Retry',
                  onPressed: _initGame,
                  type: ButtonType.primary,
                  width: 200,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      bottomNavigationBar: const AppNavBar(currentIndex: 1),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                _topBar(),
                _targetCard(),
                Expanded(child: _boardWithPopup()),
                _timeBar(),
                _actions(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        children: [
          _RoundButton(
            icon: Icons.chevron_left_rounded,
            tooltip: 'Back',
            onTap: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFE3F2FD),
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(color: Color(0xFFC3DDF0), offset: Offset(0, 3)),
                ],
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.flag_rounded,
                      size: 16,
                      color: AppTheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _headerTitle,
                      style: AppTheme.kText(
                        size: 15,
                        weight: FontWeight.w800,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Semantics(
            label: 'Score $_score',
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.accentYellow,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: AppTheme.accentYellowDark,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star_rounded, size: 17, color: AppTheme.ink),
                  const SizedBox(width: 5),
                  Text(
                    '$_score',
                    style: AppTheme.kText(
                      size: 15,
                      weight: FontWeight.w800,
                      color: AppTheme.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Lives (3 hearts)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(_maxMistakes, (i) {
              final alive = i < (_maxMistakes - _mistakes);
              return Icon(
                alive ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                size: 18,
                color: alive ? Colors.redAccent : Colors.grey.shade400,
              );
            }),
          ),
          const SizedBox(width: 8),
          _RoundButton(
            icon: Icons.settings_rounded,
            tooltip: 'Settings',
            onTap: _openSettings,
          ),
        ],
      ),
    );
  }

  Widget _targetCard() {
    final word = _lastMatchedWord;
    final totalPairs = _level.pieceCount ~/ 2;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(color: Color(0xFFD3E5F1), offset: Offset(0, 4)),
          BoxShadow(
            color: Color(0x1A38B6FF),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: _speakTarget,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: word != null
                    ? AppTheme.primary
                    : const Color(0xFFD3E5F1),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: word != null
                        ? AppTheme.primaryDark
                        : const Color(0xFFB7CEDE),
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.volume_up_rounded,
                size: 22,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: word == null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ពាក្យដែលបានផ្គូផ្គង',
                        style: AppTheme.kText(
                          size: 11,
                          weight: FontWeight.w500,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      Text(
                        'ជ្រើសរើស ២ តួអក្សរដើម្បីផ្គូផ្គង',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.kText(
                          size: 14,
                          weight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ពាក្យដែលបានផ្គូផ្គង',
                        style: AppTheme.kText(
                          size: 11,
                          weight: FontWeight.w500,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      Text(
                        '${word.word} (${word.romanization})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.kText(
                          size: 22,
                          weight: FontWeight.w800,
                          color: AppTheme.primary,
                        ).copyWith(height: 1.15),
                      ),
                      Text(
                        '${word.meaningKm} — ${word.meaningEn}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.kText(
                          size: 12,
                          weight: FontWeight.w500,
                          color: AppTheme.ink,
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFE3F2FD),
              borderRadius: BorderRadius.circular(16),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.spellcheck_rounded,
                    size: 15,
                    color: AppTheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${_km(_pairsMatched)}/${_km(totalPairs)} ពាក្យ',
                    style: AppTheme.kText(
                      size: 12,
                      weight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The board, with game messages popping up in the middle of it.
  Widget _boardWithPopup() {
    final popup = _popup;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: _board()),
        if (popup != null)
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: GamePopup(
                    key: ValueKey(_popupCount),
                    data: popup,
                    onDone: _onPopupDone,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _board() {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      itemCount: _tiles.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _columns,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemBuilder: (context, index) {
        final tile = _tiles[index];
        return _TileView(
          label: _formatTileLabel(tile),
          style: _tilePalette[tile.style],
          cleared: tile.cleared,
          selected: _selectedIndex == index,
          hintNumber: _hintIndices.contains(index)
              ? _hintIndices.indexOf(index) + 1
              : null,
          onTap: () => _onTileTap(index),
        );
      },
    );
  }

  /// The time left: the bar drains and its star moves left as time runs out.
  Widget _timeBar() {
    final limit = max(_level.timeLimitSeconds, 1);
    final left = (_secondsRemaining / limit).clamp(0.0, 1.0);
    const knob = 28.0;
    return Semantics(
      label: '$_secondsRemaining seconds left',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: LayoutBuilder(
          builder: (context, c) {
            final x = (c.maxWidth - knob) * left;
            return SizedBox(
              height: knob,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 14,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCE6EE),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 600),
                    width: x + knob / 2,
                    height: 14,
                    decoration: BoxDecoration(
                      gradient: AppTheme.progressGradient,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 600),
                    left: x,
                    child: Container(
                      width: knob,
                      height: knob,
                      decoration: const BoxDecoration(
                        color: AppTheme.accentYellow,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.accentYellowDark,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: AppTheme.ink,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _actions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: _ActionButton(
              label: 'ជំនួយ',
              icon: Icons.lightbulb_outline_rounded,
              fill: AppTheme.accentYellow,
              edge: AppTheme.accentYellowDark,
              badge: _hintsRemaining,
              enabled: _hintsRemaining > 0 && !_isGameOver,
              onTap: _showHint,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ActionButton(
              label: 'ថែមជួរ',
              icon: Icons.add_circle_outline_rounded,
              fill: const Color(0xFFCDE9FF),
              edge: const Color(0xFF7FCFFF),
              badge: _addRowsRemaining,
              enabled: _addRowsRemaining > 0 && !_isGameOver,
              onTap: _addMoreRows,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ActionButton(
              label: 'ត្រឡប់',
              icon: Icons.undo_rounded,
              fill: AppTheme.accentOrange,
              edge: AppTheme.accentOrangeDark,
              enabled: _history.isNotEmpty && !_isGameOver,
              onTap: _undo,
            ),
          ),
        ],
      ),
    );
  }
}

/// A white round button with a soft edge (back, settings).
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: Color(0xFFD3E5F1), offset: Offset(0, 3)),
            ],
          ),
          child: Icon(icon, size: 24, color: AppTheme.ink),
        ),
      ),
    );
  }
}

/// One board tile: a lit top strip and a darker bottom edge.
class _TileView extends StatelessWidget {
  const _TileView({
    required this.label,
    required this.style,
    required this.cleared,
    required this.selected,
    required this.hintNumber,
    required this.onTap,
  });

  final String label;
  final _TileStyle style;
  final bool cleared;
  final bool selected;

  /// 1 or 2 when a hint says to tap this tile first or second.
  final int? hintNumber;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (cleared) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFFEAF0F5),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const SizedBox.expand(),
      );
    }

    final outline = selected
        ? AppTheme.primary
        : hintNumber != null
        ? AppTheme.success
        : null;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: selected ? 1.08 : 1,
        duration: const Duration(milliseconds: 120),
        child: Container(
          decoration: BoxDecoration(
            color: style.fill,
            borderRadius: BorderRadius.circular(10),
            border: outline == null
                ? null
                : Border.all(color: outline, width: 3),
            boxShadow: [
              BoxShadow(color: style.edge, offset: const Offset(0, 4)),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                top: 4,
                left: 6,
                right: 6,
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: AppTheme.kText(
                      size: 26,
                      weight: FontWeight.w800,
                      color: style.ink,
                    ),
                  ),
                ),
              ),
              if (hintNumber != null)
                Positioned(
                  top: 2,
                  right: 2,
                  child: Container(
                    width: 20,
                    height: 20,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppTheme.success,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$hintNumber',
                      style: AppTheme.kText(
                        size: 12,
                        weight: FontWeight.w800,
                        color: Colors.white,
                      ).copyWith(height: 1),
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

/// A big chunky action button: Hint, Add rows, Undo.
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.fill,
    required this.edge,
    required this.enabled,
    required this.onTap,
    this.badge,
  });

  final String label;
  final IconData icon;
  final Color fill;
  final Color edge;
  final bool enabled;
  final VoidCallback onTap;

  /// How many uses are left, when it is limited.
  final int? badge;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 5))],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.55),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 22, color: AppTheme.ink),
                    ),
                    if (badge != null)
                      Positioned(
                        right: -6,
                        top: -4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.ink,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$badge',
                            style: AppTheme.kText(
                              size: 11,
                              weight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: AppTheme.kText(
                    size: 13,
                    weight: FontWeight.w800,
                    color: AppTheme.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
