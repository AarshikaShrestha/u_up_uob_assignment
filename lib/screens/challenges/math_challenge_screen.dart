import 'dart:math';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/mascot_avatar.dart';

class MathChallengeScreen extends StatefulWidget {
  final String difficulty;
  final VoidCallback onSuccess;
  final VoidCallback onMistake;
  final VoidCallback onStepSuccess;

  const MathChallengeScreen({
    Key? key,
    required this.difficulty,
    required this.onSuccess,
    required this.onMistake,
    required this.onStepSuccess,
  }) : super(key: key);

  @override
  State<MathChallengeScreen> createState() => _MathChallengeScreenState();
}

class _MathChallengeScreenState extends State<MathChallengeScreen> {
  int _currentStep = 1;
  int _totalSteps = 3;
  late String _question;
  late int _correctAnswer;
  String _userAnswer = '';
  String? _feedbackText;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _totalSteps =
        widget.difficulty == 'Hard' || widget.difficulty == 'Nightmare' ? 3 : 2;
    _generateQuestion();
  }

  void _generateQuestion() {
    final rand = Random();
    int a, b;

    switch (widget.difficulty) {
      case 'Easy':
        a = rand.nextInt(15) + 3;
        b = rand.nextInt(15) + 2;
        _correctAnswer = a + b;
        _question = '$a + $b = ?';
        break;

      case 'Hard':
        a = rand.nextInt(40) + 12;
        b = rand.nextInt(12) + 4;
        int c = rand.nextInt(30) + 5;
        _correctAnswer = (a * b) - c;
        _question = '($a × $b) - $c = ?';
        break;

      case 'Nightmare':
        a = rand.nextInt(50) + 20;
        b = rand.nextInt(15) + 6;
        int c = rand.nextInt(80) + 20;
        _correctAnswer = (a * b) + c;
        _question = '($a × $b) + $c = ?';
        break;

      case 'Medium':
      default:
        a = rand.nextInt(25) + 8;
        b = rand.nextInt(20) + 5;
        if (rand.nextBool()) {
          _correctAnswer = a + b;
          _question = '$a + $b = ?';
        } else {
          int product = (rand.nextInt(8) + 3) * (rand.nextInt(7) + 3);
          int sub = rand.nextInt(15) + 2;
          _correctAnswer = product - sub;
          _question =
              '${product ~/ (rand.nextInt(3) + 2) * (rand.nextInt(3) + 2)} - $sub = ?';
          _question = '$a + $b = ?';
          _correctAnswer = a + b;
        }
        break;
    }

    _userAnswer = '';
    _feedbackText = null;
    _isError = false;
  }

  void _onKeyPress(String val) {
    if (_userAnswer.length < 5) {
      setState(() {
        _userAnswer += val;
        _feedbackText = null;
      });
    }
  }

  void _onBackspace() {
    if (_userAnswer.isNotEmpty) {
      setState(() {
        _userAnswer = _userAnswer.substring(0, _userAnswer.length - 1);
      });
    }
  }

  void _onClear() {
    setState(() {
      _userAnswer = '';
    });
  }

  void _checkAnswer() {
    if (_userAnswer.isEmpty) return;

    final parsed = int.tryParse(_userAnswer);
    if (parsed == _correctAnswer) {
      widget.onStepSuccess();
      if (_currentStep >= _totalSteps) {
        widget.onSuccess();
      } else {
        setState(() {
          _currentStep++;
          _generateQuestion();
        });
      }
    } else {
      widget.onMistake();
      setState(() {
        _isError = true;
        _feedbackText = 'Not quite — try again!';
        _userAnswer = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        children: [
          // Step Counter & Mascot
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
                  'Question $_currentStep of $_totalSteps',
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

          // Problem Display Box
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: _isError ? AppTheme.errorRed : AppTheme.cardBorder,
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  _question,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: 140,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppTheme.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _isError ? AppTheme.errorRed : AppTheme.primary,
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      _userAnswer.isEmpty ? '?' : _userAnswer,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: _userAnswer.isEmpty
                            ? AppTheme.textMuted
                            : AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ),
                if (_feedbackText != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _feedbackText!,
                    style: TextStyle(
                      color: AppTheme.errorRed,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Number Keypad
          Expanded(
            child: GridView.count(
              crossAxisCount: 3,
              childAspectRatio: 1.55,
              mainAxisSpacing: 10,
              crossAxisSpacing: 12,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (var i = 1; i <= 9; i++)
                  _buildKey('$i', () => _onKeyPress('$i')),
                _buildKey(
                  'C',
                  _onClear,
                  isAction: true,
                  color: Colors.orange.shade400,
                ),
                _buildKey('0', () => _onKeyPress('0')),
                _buildKey(
                  '⌫',
                  _onBackspace,
                  isAction: true,
                  color: Colors.red.shade400,
                ),
              ],
            ),
          ),

          // Check Answer Button
          Container(
            width: double.infinity,
            height: 54,
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withOpacity(0.35),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: _userAnswer.isEmpty ? null : _checkAnswer,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
              ),
              child: Text(
                'Check answer',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _buildKey(
    String text,
    VoidCallback onTap, {
    bool isAction = false,
    Color? color,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.surfaceLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.cardBorder, width: 1.2),
          ),
          child: Center(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color ?? AppTheme.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
