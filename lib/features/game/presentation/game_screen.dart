import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../models/game_models.dart';
import '../../levels/data/level_api.dart';
import '../../levels/domain/game_level.dart';
import '../../progress/presentation/widgets/level_result_dialog.dart';

/// Saves a finished game and resolves to the server's response, or null when the
/// result could not be saved (for example the player is not signed in).
typedef ResultSaver = Future<Map<String, dynamic>?> Function(GameResult result);

class _BoardTile {
  _BoardTile({
    required this.char,
    required this.isDependent,
    this.cleared = false,
  });

  final String char;
  final bool isDependent;
  bool cleared;

  _BoardTile copy() =>
      _BoardTile(char: char, isDependent: isDependent, cleared: cleared);
}

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.level,
    this.hasNextLevel = false,
    this.levelApi,
    this.onResult,
  });

  final GameLevel level;
  final bool hasNextLevel;
  final LevelApi? levelApi;

  /// Called once when a level is cleared or time runs out.
  final ResultSaver? onResult;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  static const String _dottedCircle = '\u25CC'; // ◌
  static const Set<String> _leftVowels = {'េ', 'ែ', 'ៃ', 'ោ', 'ៅ'};

  late final LevelApi _api;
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
  List<int> _hintIndices = [];
  int _addRowsRemaining = 1;
  int _hintsRemaining = 1;
  int _score = 0;
  int _pairsMatched = 0;
  WordEntry? _lastMatchedWord;

  @override
  void initState() {
    super.initState();
    _ownsApi = widget.levelApi == null;
    _api = widget.levelApi ?? LevelApi();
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
        _showTimeUpDialog();
      } else {
        setState(() {
          _secondsRemaining--;
        });
      }
    });
  }

  String get _formattedTime {
    final mins = (_secondsRemaining ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsRemaining % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _initGame() async {
    _timer?.cancel();
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _api.fetchLevelDetail(widget.level.id),
        _api.fetchWords(),
      ]);

      final detail = results[0] as GameLevel;
      final words = results[1] as List<WordEntry>;

      final dictMap = <String, WordEntry>{};
      for (final w in words) {
        dictMap[_cleanKhmer(w.word)] = w;
      }

      if (!mounted) return;
      setState(() {
        _level = detail;
        _dictionary = dictMap;
        _tiles = detail.tiles
            .map((t) => _BoardTile(char: t.char, isDependent: t.isDependent))
            .toList();
        _addRowsRemaining = detail.maxAddRows;
        _hintsRemaining = 1;
        _selectedIndex = null;
        _hintIndices = [];
        _score = 0;
        _pairsMatched = 0;
        _lastMatchedWord = null;
        _isLoading = false;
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

  /// Checks both A+B and B+A against the 60-word Khmer dictionary
  WordEntry? _findMatchedWord(int idxA, int idxB) {
    final forward = _cleanKhmer(_tiles[idxA].char + _tiles[idxB].char);
    if (_dictionary.containsKey(forward)) return _dictionary[forward];

    final reverse = _cleanKhmer(_tiles[idxB].char + _tiles[idxA].char);
    if (_dictionary.containsKey(reverse)) return _dictionary[reverse];

    return null;
  }

  /// True if two tiles form a valid Khmer word OR are identical tiles
  bool _canPair(int idxA, int idxB) {
    if (_findMatchedWord(idxA, idxB) != null) return true;
    return _cleanKhmer(_tiles[idxA].char) == _cleanKhmer(_tiles[idxB].char) &&
        _tiles[idxA].isDependent == _tiles[idxB].isDependent;
  }

  void _onTileTap(int index) {
    if (_isGameOver || _tiles[index].cleared) return;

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

      if (_canPair(idxA, idxB)) {
        final matchedWord = _findMatchedWord(idxA, idxB);
        _tiles[idxA].cleared = true;
        _tiles[idxB].cleared = true;
        _pairsMatched++;

        if (matchedWord != null) {
          _lastMatchedWord = matchedWord;
          _score += 100;
        } else {
          _score += 50;
        }

        _collapseFullRows();
        _checkLevelComplete();
      }
    });
  }

  void _collapseFullRows() {
    final cols = _level.gridColumns;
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
      _addRowsRemaining--;
      _tiles.addAll(activeClones);
      _hintIndices = [];
    });
  }

  void _showHint() {
    if (_isGameOver || _hintsRemaining <= 0) return;

    // 1. Prioritize any valid Khmer dictionary word anywhere on the board
    for (int i = 0; i < _tiles.length; i++) {
      if (_tiles[i].cleared) continue;
      for (int j = i + 1; j < _tiles.length; j++) {
        if (_tiles[j].cleared) continue;
        if (_findMatchedWord(i, j) != null) {
          setState(() {
            _hintsRemaining--;
            _hintIndices = [i, j];
          });
          return;
        }
      }
    }

    // 2. Fallback to identical tile pairs if no dictionary word remains
    for (int i = 0; i < _tiles.length; i++) {
      if (_tiles[i].cleared) continue;
      for (int j = i + 1; j < _tiles.length; j++) {
        if (_tiles[j].cleared) continue;
        if (_canPair(i, j)) {
          setState(() {
            _hintsRemaining--;
            _hintIndices = [i, j];
          });
          return;
        }
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('No matches left — tap Add Rows!'),
        duration: Duration(seconds: 2),
      ),
    );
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
        timeSpentSeconds: (_level.timeLimitSeconds - _secondsRemaining).clamp(
          0,
          _level.timeLimitSeconds,
        ),
        wordsMatched: _pairsMatched,
        totalWords: _level.pieceCount ~/ 2,
        isCompleted: completed,
        isTargetReached: score >= _level.targetScore,
      ),
    );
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

  void _showTimeUpDialog() {
    final saved = _saveResult(completed: false, score: _score);
    unawaited(_showResult(completed: false, timeBonus: 0, saved: saved));
  }

  void _checkLevelComplete() {
    if (_tiles.every((t) => t.cleared)) {
      _timer?.cancel();
      _isGameOver = true;
      final timeBonus = _secondsRemaining * 5;
      final saved = _saveResult(completed: true, score: _score + timeBonus);
      unawaited(
        _showResult(completed: true, timeBonus: timeBonus, saved: saved),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.level.title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.level.title)),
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
                const SizedBox(height: 16),
                FilledButton(onPressed: _initGame, child: const Text('Retry')),
              ],
            ),
          ),
        ),
      );
    }

    final isLowTime = _secondsRemaining <= 15;

    return Scaffold(
      appBar: AppBar(
        title: Text(_level.title),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isLowTime ? Colors.red.shade100 : Colors.blueGrey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isLowTime ? Colors.red : Colors.blueGrey.shade200,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 16,
                  color: isLowTime ? Colors.red : Colors.black87,
                ),
                const SizedBox(width: 4),
                Text(
                  _formattedTime,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isLowTime ? Colors.red : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _initGame,
            tooltip: 'Restart level',
            icon: const Icon(Icons.replay_rounded),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Text(
                '$_score pts',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_lastMatchedWord != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.teal.shade300),
                ),
                child: Column(
                  children: [
                    Text(
                      '${_lastMatchedWord!.word} (${_lastMatchedWord!.romanization})',
                      style: const TextStyle(
                        fontFamily: 'Khmer OS Siemreap',
                        fontFamilyFallback: [
                          'Noto Sans Khmer',
                          'Leelawadee UI',
                        ],
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_lastMatchedWord!.meaningKm} — ${_lastMatchedWord!.meaningEn}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Khmer OS Siemreap',
                        fontFamilyFallback: [
                          'Noto Sans Khmer',
                          'Leelawadee UI',
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: GridView.builder(
                  itemCount: _tiles.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: _level.gridColumns,
                    crossAxisSpacing: 4,
                    mainAxisSpacing: 4,
                  ),
                  itemBuilder: (context, index) {
                    final tile = _tiles[index];
                    final isSelected = _selectedIndex == index;
                    final isHinted = _hintIndices.contains(index);
                    final label = _formatTileLabel(tile);

                    Color bgColor = Colors.white;
                    Color borderColor = Colors.grey.shade400;
                    if (tile.cleared) {
                      bgColor = Colors.grey.shade200;
                      borderColor = Colors.grey.shade300;
                    } else if (isSelected) {
                      bgColor = Colors.amber.shade200;
                      borderColor = Colors.amber.shade800;
                    } else if (isHinted) {
                      bgColor = Colors.teal.shade100;
                      borderColor = Colors.teal.shade700;
                    }

                    return GestureDetector(
                      onTap: () => _onTileTap(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: borderColor,
                            width: (isSelected || isHinted) ? 2 : 1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          label,
                          style: TextStyle(
                            fontFamily: 'Khmer OS Siemreap',
                            fontFamilyFallback: const [
                              'Noto Sans Khmer',
                              'Leelawadee UI',
                            ],
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: tile.cleared
                                ? Colors.grey.shade400
                                : Colors.black87,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  FilledButton.icon(
                    onPressed: _addRowsRemaining > 0 ? _addMoreRows : null,
                    icon: const Icon(Icons.add_rounded),
                    label: Text('Add Rows ($_addRowsRemaining)'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _showHint,
                    icon: const Icon(Icons.lightbulb_outline_rounded),
                    label: const Text('Hint'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
