import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/alarm_model.dart';
import '../../providers/alarm_provider.dart';
import '../../providers/stats_provider.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../celebration/challenge_success_screen.dart';
import 'math_challenge_screen.dart';
import 'memory_challenge_screen.dart';
import 'word_challenge_screen.dart';
import 'puzzle_challenge_screen.dart';

class ChallengeContainerScreen extends StatefulWidget {
  final AlarmModel alarm;
  final bool isPracticeMode;

  const ChallengeContainerScreen({
    Key? key,
    required this.alarm,
    this.isPracticeMode = false,
  }) : super(key: key);

  @override
  State<ChallengeContainerScreen> createState() =>
      _ChallengeContainerScreenState();
}

class _ChallengeContainerScreenState extends State<ChallengeContainerScreen> {
  int _secondsElapsed = 0;
  Timer? _stopwatchTimer;
  int _mistakes = 0;
  int _totalAttempts = 0;

  @override
  void initState() {
    super.initState();
    _stopwatchTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() => _secondsElapsed++);
    });
  }

  @override
  void dispose() {
    _stopwatchTimer?.cancel();
    super.dispose();
  }

  void _onMistake() {
    setState(() {
      _mistakes++;
      _totalAttempts++;
    });
  }

  void _onSuccessAttempt() {
    setState(() {
      _totalAttempts++;
    });
  }

  Future<void> _handleChallengeCompleted({
    bool usedAccessibleAlternative = false,
  }) async {
    _stopwatchTimer?.cancel();

    final alarmProvider = Provider.of<AlarmProvider>(context, listen: false);
    final statsProvider = Provider.of<StatsProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    // Stop ringtone and dismiss alarm
    alarmProvider.dismissActiveAlarm();

    // Calculate accuracy
    int accuracy = 100;
    if (_totalAttempts > 0) {
      accuracy = (((_totalAttempts - _mistakes) / _totalAttempts) * 100)
          .round()
          .clamp(50, 100);
    }
    if (usedAccessibleAlternative) {
      accuracy = 80;
    }

    final timeTaken = _secondsElapsed.clamp(5, 600);
    final snoozeCount = alarmProvider.currentSnoozeCount;

    // Record in backend & SQL
    final result = await statsProvider.completeChallenge(
      alarmId: widget.alarm.id,
      alarmTime: widget.alarm.time,
      alarmLabel: widget.alarm.label,
      challengeType: widget.alarm.challengeType,
      difficulty: widget.alarm.difficulty,
      timeTakenSeconds: timeTaken,
      accuracyPercent: accuracy,
      snoozeCount: snoozeCount,
      status: usedAccessibleAlternative ? 'Accessible Override' : 'Completed',
    );

    // Update Auth user stats if available
    authProvider.updateUserStats(
      streak: statsProvider.currentStreak,
      bestStreak: statsProvider.bestStreak,
      xp: statsProvider.xp,
      level: statsProvider.level,
    );

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ChallengeSuccessScreen(
            timeSeconds: timeTaken,
            accuracy: accuracy,
            streak: statsProvider.currentStreak,
            xpEarned: result['xp_earned'] ?? 40,
            challengeType: widget.alarm.challengeType,
            isPracticeMode: widget.isPracticeMode,
          ),
        ),
      );
    }
  }

  void _showAccessibleAlternativeDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppTheme.cardBorder),
        ),
        title: Row(
          children: [
            Icon(
              Icons.accessibility_new,
              color: AppTheme.primaryLight,
              size: 28,
            ),
            SizedBox(width: 10),
            Text(
              'Accessible Exit',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Text(
          'If you feel unwell, have an injury, or cannot complete this challenge half-asleep, you can safely turn off the alarm now.\n\nU Up? prioritizes your wellbeing.',
          style: TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 14,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Keep Trying',
              style: TextStyle(color: AppTheme.textMuted),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _handleChallengeCompleted(usedAccessibleAlternative: true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentPink,
              minimumSize: const Size(120, 42),
            ),
            child: Text(
              'Turn Off Alarm',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget challengeBody;

    switch (widget.alarm.challengeType.toLowerCase()) {
      case 'memory':
        challengeBody = MemoryChallengeScreen(
          difficulty: widget.alarm.difficulty,
          onSuccess: _handleChallengeCompleted,
          onMistake: _onMistake,
          onStepSuccess: _onSuccessAttempt,
        );
        break;
      case 'word':
        challengeBody = WordChallengeScreen(
          difficulty: widget.alarm.difficulty,
          onSuccess: _handleChallengeCompleted,
          onMistake: _onMistake,
          onStepSuccess: _onSuccessAttempt,
        );
        break;
      case 'puzzle':
        challengeBody = PuzzleChallengeScreen(
          difficulty: widget.alarm.difficulty,
          onSuccess: _handleChallengeCompleted,
          onMistake: _onMistake,
          onStepSuccess: _onSuccessAttempt,
        );
        break;
      case 'math':
      default:
        challengeBody = MathChallengeScreen(
          difficulty: widget.alarm.difficulty,
          onSuccess: _handleChallengeCompleted,
          onMistake: _onMistake,
          onStepSuccess: _onSuccessAttempt,
        );
        break;
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.surfaceLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.cardBorder),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.timer_outlined,
                    color: AppTheme.accentCyan,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${_secondsElapsed}s',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.isPracticeMode ? 'Practice Mode' : widget.alarm.label,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: _showAccessibleAlternativeDialog,
            icon: Icon(
              Icons.accessibility,
              color: AppTheme.accentPink,
              size: 18,
            ),
            label: Text(
              'Safe Exit',
              style: TextStyle(color: AppTheme.accentPink, fontSize: 12),
            ),
          ),
        ],
      ),
      body: SafeArea(child: challengeBody),
    );
  }
}
