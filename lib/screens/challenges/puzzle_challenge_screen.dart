import 'dart:math';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/mascot_avatar.dart';

class PuzzleChallengeScreen extends StatefulWidget {
  final String difficulty;
  final VoidCallback onSuccess;
  final VoidCallback onMistake;
  final VoidCallback onStepSuccess;

  const PuzzleChallengeScreen({
    Key? key,
    required this.difficulty,
    required this.onSuccess,
    required this.onMistake,
    required this.onStepSuccess,
  }) : super(key: key);

  @override
  State<PuzzleChallengeScreen> createState() => _PuzzleChallengeScreenState();
}

class _PuzzleChallengeScreenState extends State<PuzzleChallengeScreen> {
  // 3x3 Grid: values 1-8, and 0 representing the empty slot
  late List<int> _tiles;
  int _moveCount = 0;

  @override
  void initState() {
    super.initState();
    _resetPuzzle();
  }

  void _resetPuzzle() {
    _tiles = [1, 2, 3, 4, 5, 6, 7, 8, 0];
    _moveCount = 0;

    // Shuffle by making valid moves from solved state to guarantee solvability
    final rand = Random();
    int shuffleMoves = widget.difficulty == 'Hard'
        ? 14
        : (widget.difficulty == 'Nightmare' ? 20 : 6);
    int emptyIndex = 8;

    for (int i = 0; i < shuffleMoves; i++) {
      final validNeighbors = _getValidMoves(emptyIndex);
      final chosen = validNeighbors[rand.nextInt(validNeighbors.length)];
      _tiles[emptyIndex] = _tiles[chosen];
      _tiles[chosen] = 0;
      emptyIndex = chosen;
    }

    // Ensure it didn't end up accidentally solved
    if (_isSolved()) {
      _tiles[8] = _tiles[7];
      _tiles[7] = 0;
    }

    setState(() {});
  }

  List<int> _getValidMoves(int emptyIndex) {
    List<int> moves = [];
    int row = emptyIndex ~/ 3;
    int col = emptyIndex % 3;

    if (row > 0) moves.add(emptyIndex - 3); // Up
    if (row < 2) moves.add(emptyIndex + 3); // Down
    if (col > 0) moves.add(emptyIndex - 1); // Left
    if (col < 2) moves.add(emptyIndex + 1); // Right

    return moves;
  }

  bool _isSolved() {
    for (int i = 0; i < 8; i++) {
      if (_tiles[i] != i + 1) return false;
    }
    return _tiles[8] == 0;
  }

  void _onTileTap(int index) {
    if (_tiles[index] == 0) return;

    int emptyIndex = _tiles.indexOf(0);
    final validMoves = _getValidMoves(emptyIndex);

    if (validMoves.contains(index)) {
      setState(() {
        _tiles[emptyIndex] = _tiles[index];
        _tiles[index] = 0;
        _moveCount++;
      });

      if (_isSolved()) {
        widget.onStepSuccess();
        widget.onSuccess();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        children: [
          // Header info
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: Text(
                  'Moves: $_moveCount',
                  style: TextStyle(
                    color: AppTheme.primaryLight,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              const MascotAvatar(
                size: 44,
                mood: MascotMood.focused,
                animate: false,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Title & instruction
          Text(
            'Order the Number Tiles',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Slide tiles to arrange numbers 1 through 8 in order',
            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 24),

          // 3x3 Puzzle Board
          Expanded(
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceLight,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppTheme.cardBorder, width: 2),
                ),
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                  ),
                  itemCount: 9,
                  itemBuilder: (context, index) {
                    final value = _tiles[index];
                    if (value == 0) {
                      return const SizedBox.shrink(); // Empty slot
                    }

                    return GestureDetector(
                      onTap: () => _onTileTap(index),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppTheme.primary.withOpacity(0.85),
                              AppTheme.primaryDark,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            '$value',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Reset Button
          OutlinedButton.icon(
            onPressed: _resetPuzzle,
            icon: Icon(Icons.refresh, size: 18, color: AppTheme.textSecondary),
            label: Text(
              'Reset Puzzle',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: AppTheme.cardBorder),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
