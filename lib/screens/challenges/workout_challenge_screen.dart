import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/mascot_avatar.dart';

class WorkoutChallengeScreen extends StatefulWidget {
  final String difficulty;
  final VoidCallback onSuccess;
  final VoidCallback onStepSuccess;

  const WorkoutChallengeScreen({
    Key? key,
    required this.difficulty,
    required this.onSuccess,
    required this.onStepSuccess,
  }) : super(key: key);

  @override
  State<WorkoutChallengeScreen> createState() => _WorkoutChallengeScreenState();
}

class _WorkoutChallengeScreenState extends State<WorkoutChallengeScreen>
    with SingleTickerProviderStateMixin {
  int _targetReps = 15;
  int _completedReps = 0;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _targetReps = widget.difficulty == 'Hard'
        ? 20
        : (widget.difficulty == 'Nightmare' ? 30 : 10);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _logRep() {
    if (_completedReps < _targetReps) {
      setState(() {
        _completedReps++;
      });
      widget.onStepSuccess();

      if (_completedReps >= _targetReps) {
        Future.delayed(const Duration(milliseconds: 400), () {
          widget.onSuccess();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    double progress = (_completedReps / _targetReps).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        children: [
          // Header info matching Figma Screen 31
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.favorite, color: AppTheme.accentPink, size: 20),
                  Icon(Icons.favorite, color: AppTheme.accentPink, size: 20),
                  Icon(Icons.favorite, color: AppTheme.accentPink, size: 20),
                ],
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
                  '1/1 WORKOUT',
                  style: TextStyle(
                    color: AppTheme.primaryLight,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Title
          Text(
            'Do $_targetReps Squats',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Hold phone at chest level or tap button to log each rep',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 24),

          // Workout graphic & Mascot in center
          Expanded(
            child: Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 12,
                      backgroundColor: AppTheme.surfaceLight,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppTheme.accentPink,
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const MascotAvatar(size: 70, mood: MascotMood.ringing),
                      const SizedBox(height: 12),
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: '$_completedReps ',
                              style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            TextSpan(
                              text: '/ $_targetReps',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        'SQUATS COMPLETED',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textSecondary,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Sensor Status Pill matching Figma
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFF10B981).withOpacity(0.4),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_circle_outline,
                  color: Color(0xFF10B981),
                  size: 16,
                ),
                SizedBox(width: 8),
                Text(
                  'Motion sensor active • Good form detected!',
                  style: TextStyle(
                    color: Color(0xFF10B981),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // "Tap to Log Rep (Test)" Button
          Container(
            width: double.infinity,
            height: 56,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFF5E8A), Color(0xFFE11D48)],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.accentPink.withOpacity(0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ElevatedButton.icon(
              onPressed: _logRep,
              icon: Icon(Icons.check, size: 20),
              label: Text(
                'Tap to Log Rep (Test)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
