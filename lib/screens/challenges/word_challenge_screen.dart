import 'dart:math';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class WordChallengeScreen extends StatefulWidget {
  final String difficulty;
  final VoidCallback onSuccess;
  final VoidCallback onMistake;
  final VoidCallback onStepSuccess;

  const WordChallengeScreen({
    Key? key,
    required this.difficulty,
    required this.onSuccess,
    required this.onMistake,
    required this.onStepSuccess,
  }) : super(key: key);

  @override
  State<WordChallengeScreen> createState() => _WordChallengeScreenState();
}

class _WordChallengeScreenState extends State<WordChallengeScreen> {
  final List<Map<String, String>> _wordsPool = [
    {'word': 'AWAKE', 'hint': 'No longer sleeping'},
    {'word': 'SHINE', 'hint': 'What the morning sun does'},
    {'word': 'FOCUS', 'hint': 'Center of attention and clarity'},
    {'word': 'RISE', 'hint': 'Get up out of bed'},
    {'word': 'ALERT', 'hint': 'Quick to notice and active'},
    {'word': 'FRESH', 'hint': 'Crisp and full of clean energy'},
  ];

  late String _targetWord;
  late String _hint;
  List<String> _scrambledLetters = [];
  final List<String> _selectedLetters = [];
  final List<int> _selectedIndices = [];
  int _lives = 3;
  int _currentStep = 1;
  final int _totalSteps = 2;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadWord();
  }

  void _loadWord() {
    final rand = Random();
    final item = _wordsPool[rand.nextInt(_wordsPool.length)];
    _targetWord = item['word']!;
    _hint = item['hint']!;

    _scrambledLetters = _targetWord.split('')..shuffle();
    // Ensure it's not identical to target
    if (_scrambledLetters.join('') == _targetWord) {
      _scrambledLetters.shuffle();
    }

    _selectedLetters.clear();
    _selectedIndices.clear();
    _errorMessage = null;
  }

  void _onLetterTap(int index) {
    if (_selectedIndices.contains(index)) return;

    setState(() {
      _selectedIndices.add(index);
      _selectedLetters.add(_scrambledLetters[index]);
      _errorMessage = null;
    });
  }

  void _onBackspace() {
    if (_selectedLetters.isNotEmpty) {
      setState(() {
        _selectedLetters.removeLast();
        _selectedIndices.removeLast();
        _errorMessage = null;
      });
    }
  }

  void _onShuffle() {
    setState(() {
      _selectedLetters.clear();
      _selectedIndices.clear();
      _scrambledLetters.shuffle();
      _errorMessage = null;
    });
  }

  void _submitWord() {
    final formed = _selectedLetters.join('');
    if (formed == _targetWord) {
      widget.onStepSuccess();
      if (_currentStep >= _totalSteps) {
        widget.onSuccess();
      } else {
        setState(() {
          _currentStep++;
          _loadWord();
        });
      }
    } else {
      widget.onMistake();
      setState(() {
        _lives = (_lives - 1).clamp(0, 3);
        _errorMessage = 'Incorrect word! Try again.';
        _selectedLetters.clear();
        _selectedIndices.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        children: [
          // Header info matching Figma Screen 30
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Lives (hearts)
              Row(
                children: List.generate(3, (i) {
                  return Icon(
                    i < _lives ? Icons.favorite : Icons.favorite_border,
                    color: AppTheme.accentPink,
                    size: 20,
                  );
                }),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: Text(
                  'Step $_currentStep/$_totalSteps',
                  style: TextStyle(
                    color: AppTheme.primaryLight,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'WORD',
                  style: TextStyle(
                    color: AppTheme.primaryLight,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Title
          Text(
            'Unscramble the Word',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap letters to form the hidden morning word',
            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 24),

          // Word slots display
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_targetWord.length, (i) {
              final hasLetter = i < _selectedLetters.length;
              return Container(
                width: 48,
                height: 56,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: hasLetter
                      ? AppTheme.primary.withOpacity(0.2)
                      : AppTheme.surfaceLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: hasLetter ? AppTheme.primary : AppTheme.cardBorder,
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Text(
                    hasLetter ? _selectedLetters[i] : '',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),

          // Hint chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.cardBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lightbulb_outline,
                  color: AppTheme.accentAmber,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  'Hint: $_hint (${_targetWord.length} letters)',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 10),
            Text(
              _errorMessage!,
              style: TextStyle(
                color: AppTheme.errorRed,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
          const Spacer(),

          // Available Letter Chips to tap
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: List.generate(_scrambledLetters.length, (i) {
              final isUsed = _selectedIndices.contains(i);
              return GestureDetector(
                onTap: () => _onLetterTap(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: isUsed ? Colors.transparent : AppTheme.surfaceLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isUsed ? Colors.white12 : AppTheme.primaryLight,
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      _scrambledLetters[i],
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: isUsed
                            ? AppTheme.textPrimary.withValues(alpha: 0.24)
                            : AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 20),

          // Shuffle and Backspace buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton.icon(
                onPressed: _onShuffle,
                icon: Icon(
                  Icons.shuffle,
                  size: 18,
                  color: AppTheme.textSecondary,
                ),
                label: Text(
                  'Shuffle',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ),
              const SizedBox(width: 24),
              TextButton.icon(
                onPressed: _onBackspace,
                icon: Icon(
                  Icons.backspace_outlined,
                  size: 18,
                  color: AppTheme.textSecondary,
                ),
                label: Text(
                  'Backspace',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Submit Word Button
          Container(
            width: double.infinity,
            height: 54,
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(16),
            ),
            child: ElevatedButton(
              onPressed: _selectedLetters.length == _targetWord.length
                  ? _submitWord
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
              ),
              child: Text(
                'Submit Word →',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
