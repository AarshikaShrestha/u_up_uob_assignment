import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/mascot_avatar.dart';

class MemoryChallengeScreen extends StatefulWidget {
  final String difficulty;
  final VoidCallback onSuccess;
  final VoidCallback onMistake;
  final VoidCallback onStepSuccess;

  const MemoryChallengeScreen({
    Key? key,
    required this.difficulty,
    required this.onSuccess,
    required this.onMistake,
    required this.onStepSuccess,
  }) : super(key: key);

  @override
  State<MemoryChallengeScreen> createState() => _MemoryChallengeScreenState();
}

class _MemoryChallengeScreenState extends State<MemoryChallengeScreen> {
  final List<int> _sequence = [];
  final List<int> _playerInput = [];
  int? _activeHighlightPad;
  bool _isPlayingSequence = false;
  int _targetRounds = 3;
  int _currentRound = 1;
  String _statusMessage = 'Watch the pattern closely...';

  final List<Color> _padColors = [
    const Color(0xFF8B5CF6), // Purple
    const Color(0xFF10B981), // Emerald
    const Color(0xFFFF5E8A), // Pink
    const Color(0xFF00E5FF), // Cyan
  ];

  @override
  void initState() {
    super.initState();
    _targetRounds = widget.difficulty == 'Hard'
        ? 4
        : (widget.difficulty == 'Nightmare' ? 5 : 3);
    _startRound();
  }

  void _startRound() async {
    _playerInput.clear();
    _sequence.clear();
    final rand = Random();
    int sequenceLength = 2 + _currentRound; // 3, 4, 5...

    for (int i = 0; i < sequenceLength; i++) {
      _sequence.add(rand.nextInt(4));
    }

    setState(() {
      _isPlayingSequence = true;
      _statusMessage = 'Watch the pattern closely...';
    });

    await Future.delayed(const Duration(milliseconds: 700));
    _playSequence();
  }

  void _playSequence() async {
    for (int i = 0; i < _sequence.length; i++) {
      if (!mounted) return;
      setState(() => _activeHighlightPad = _sequence[i]);
      await Future.delayed(const Duration(milliseconds: 450));
      if (!mounted) return;
      setState(() => _activeHighlightPad = null);
      await Future.delayed(const Duration(milliseconds: 200));
    }

    if (mounted) {
      setState(() {
        _isPlayingSequence = false;
        _statusMessage = 'Your turn! Tap in the same order.';
      });
    }
  }

  void _onPadTap(int padIndex) {
    if (_isPlayingSequence) return;

    setState(() {
      _activeHighlightPad = padIndex;
    });

    Future.delayed(const Duration(milliseconds: 180), () {
      if (mounted) setState(() => _activeHighlightPad = null);
    });

    _playerInput.add(padIndex);
    int currentStep = _playerInput.length - 1;

    if (_playerInput[currentStep] != _sequence[currentStep]) {
      // Mistake!
      widget.onMistake();
      setState(() {
        _statusMessage = 'Incorrect pattern! Try again.';
      });
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) _startRound();
      });
      return;
    }

    // Finished current sequence
    if (_playerInput.length == _sequence.length) {
      widget.onStepSuccess();
      if (_currentRound >= _targetRounds) {
        widget.onSuccess();
      } else {
        setState(() {
          _currentRound++;
          _statusMessage = 'Nice! Round $_currentRound coming up...';
        });
        Future.delayed(const Duration(milliseconds: 900), () {
          if (mounted) _startRound();
        });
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
                  'Round $_currentRound of $_targetRounds',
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

          // Instruction card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.cardBorder),
            ),
            child: Text(
              _statusMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // 2x2 Glowing Memory Grid
          Expanded(
            child: AspectRatio(
              aspectRatio: 1,
              child: GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                physics: const NeverScrollableScrollPhysics(),
                children: List.generate(4, (index) {
                  final isLit = _activeHighlightPad == index;
                  final color = _padColors[index];

                  return GestureDetector(
                    onTap: () => _onPadTap(index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      decoration: BoxDecoration(
                        color: isLit ? color : color.withOpacity(0.25),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: isLit ? Colors.white : color.withOpacity(0.6),
                          width: isLit ? 3.5 : 2,
                        ),
                        boxShadow: isLit
                            ? [
                                BoxShadow(
                                  color: color.withOpacity(0.8),
                                  blurRadius: 28,
                                  spreadRadius: 4,
                                ),
                              ]
                            : [],
                      ),
                      child: Center(
                        child: Icon(
                          index == 0
                              ? Icons.star
                              : (index == 1
                                    ? Icons.favorite
                                    : (index == 2
                                          ? Icons.circle
                                          : Icons.square)),
                          size: 42,
                          color: isLit ? Colors.white : color.withOpacity(0.8),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
