import 'dart:math';

import 'package:flutter/material.dart';

import '../../levels/data/level_api.dart';
import '../../levels/domain/game_level.dart';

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
  const GameScreen({super.key, required this.level, this.levelApi});

  final GameLevel level;
  final LevelApi? levelApi;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  // ◌

  late final LevelApi _api;
  late final bool _ownsApi;

  bool _isLoading = true;
  String? _error;

  late GameLevel _level;
  List<_BoardTile> _tiles = [];
  Map<String, WordEntry> _dictionary = {};

  int? _selectedIndex;
  List<int> _hintIndices = [];
  int _addRowsRemaining = 3;
  int _score = 0;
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
    if (_ownsApi) {
      _api.close();
    }
    super.dispose();
  }

  Future<void> _initGame() async {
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
        _selectedIndex = null;
        _hintIndices = [];
        _score = 0;
        _lastMatchedWord = null;
        _isLoading = false;
      });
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

  void _onTileTap(int index) {
    if (_tiles[index].cleared) return;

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

      if (_isValidMatch(idxA, idxB)) {
        final combined = _cleanKhmer(_tiles[idxA].char + _tiles[idxB].char);
        _tiles[idxA].cleared = true;
        _tiles[idxB].cleared = true;
        if (_dictionary.containsKey(combined)) {
          _lastMatchedWord = _dictionary[combined];
          _score += 100;
        } else {
          _score += 50;
        }
        _collapseFullRows();
        _checkLevelComplete();
      }

      if (_isPathClear(idxA, idxB) && _isValidMatch(idxA, idxB)) {
        final combined = _cleanKhmer(_tiles[idxA].char + _tiles[idxB].char);
        _tiles[idxA].cleared = true;
        _tiles[idxB].cleared = true;
        if (_dictionary.containsKey(combined)) {
          _lastMatchedWord = _dictionary[combined];
          _score += 100;
        } else {
          _score += 50; // Identical pair clear bonus
        }
        _collapseFullRows();
        _checkLevelComplete();
      }
    });
  }

  bool _isPathClear(int idxA, int idxB) {
    final cols = _level.gridColumns;
    final low = min(idxA, idxB);
    final high = max(idxA, idxB);

    final rowA = low ~/ cols;
    final colA = low % cols;
    final rowB = high ~/ cols;
    final colB = high % cols;

    // 1. Horizontal
    if (rowA == rowB && _areStepsClear(low, high, 1)) return true;

    // 2. Vertical
    if (colA == colB && _areStepsClear(low, high, cols)) return true;

    // 3. Diagonal
    final dRow = (rowB - rowA).abs();
    final dCol = (colB - colA).abs();
    if (dRow == dCol) {
      final step = (colB > colA) ? (cols + 1) : (cols - 1);
      if (_areStepsClear(low, high, step)) return true;
    }

    // 4. Line-Wrap (reading order)
    if (_areStepsClear(low, high, 1)) return true;

    return false;
  }

  bool _isValidMatch(int idxA, int idxB) {
    final tileA = _tiles[idxA];
    final tileB = _tiles[idxB];

    // 1. Valid Khmer dictionary word (A + B)
    final combined = _cleanKhmer(tileA.char + tileB.char);
    if (_dictionary.containsKey(combined)) {
      return true;
    }

    // 2. Identical tile pair (classic Number Match rule — prevents stranded tiles)
    if (_cleanKhmer(tileA.char) == _cleanKhmer(tileB.char) &&
        tileA.isDependent == tileB.isDependent) {
      return true;
    }

    return false;
  }

  bool _areStepsClear(int start, int end, int step) {
    for (int curr = start + step; curr < end; curr += step) {
      if (!_tiles[curr].cleared) return false;
    }
    return true;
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
    if (_addRowsRemaining <= 0) return;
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
    // 1. Prioritize valid Khmer dictionary words first
    for (int i = 0; i < _tiles.length; i++) {
      if (_tiles[i].cleared) continue;
      for (int j = 0; j < _tiles.length; j++) {
        if (i == j || _tiles[j].cleared) continue;
        final combined = _cleanKhmer(_tiles[i].char + _tiles[j].char);
        if (_dictionary.containsKey(combined)) {
          setState(() => _hintIndices = [i, j]);
          return;
        }
      }
    }

    // 2. Fallback to identical tile pairs if no dictionary word remains
    for (int i = 0; i < _tiles.length; i++) {
      if (_tiles[i].cleared) continue;
      for (int j = i + 1; j < _tiles.length; j++) {
        if (_tiles[j].cleared) continue;
        if (_isValidMatch(i, j)) {
          setState(() => _hintIndices = [i, j]);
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

  void _checkLevelComplete() {
    if (_tiles.every((t) => t.cleared)) {
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Level Completed!'),
          content: Text('You cleared ${_level.title} with $_score points.'),
          actions: [
            FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop();
              },
              child: const Text('Back to Levels'),
            ),
          ],
        ),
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

    return Scaffold(
      appBar: AppBar(
        title: Text(_level.title),
        actions: [
          IconButton(
            onPressed: _initGame,
            tooltip: 'Restart level',
            icon: const Icon(Icons.replay_rounded),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                'Score: $_score',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Matched Khmer Word Discovery Banner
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
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_lastMatchedWord!.meaningKm} — ${_lastMatchedWord!.meaningEn}',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

            // 9-Column Grid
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
                    final label = tile.isDependent
                        ? '\u00A0${tile.char}'
                        : tile.char;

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

            // Bottom Controls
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
