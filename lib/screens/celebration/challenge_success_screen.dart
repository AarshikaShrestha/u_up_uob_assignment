import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/mascot_avatar.dart';
import '../dashboard/dashboard_screen.dart';

class ChallengeSuccessScreen extends StatelessWidget {
  final int timeSeconds;
  final int accuracy;
  final int streak;
  final int xpEarned;
  final String challengeType;
  final bool isPracticeMode;

  const ChallengeSuccessScreen({
    Key? key,
    required this.timeSeconds,
    required this.accuracy,
    required this.streak,
    required this.xpEarned,
    required this.challengeType,
    this.isPracticeMode = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppTheme.background,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Top tag matching Figma Screen 8
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withOpacity(0.18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFF10B981).withOpacity(0.4),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFF10B981),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              isPracticeMode
                                  ? 'Practice Completed'
                                  : 'Alarm Dismissed',
                              style: TextStyle(
                                color: Color(0xFF10B981),
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Center mascot & celebration text
                      Column(
                        children: [
                          const MascotAvatar(
                            size: 140,
                            mood: MascotMood.celebrating,
                            animate: true,
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'You did it!',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "You're awake!",
                                style: TextStyle(
                                  fontSize: 18,
                                  color: AppTheme.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(
                                Icons.auto_awesome,
                                color: AppTheme.accentAmber,
                                size: 20,
                              ),
                            ],
                          ),
                          const SizedBox(height: 32),

                          // Metrics 2x2 Grid Card matching Figma Screen 8 & 19
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceLight,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: AppTheme.cardBorder,
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.25),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    _buildMetricItem(
                                      'TIME',
                                      '${timeSeconds} sec',
                                      AppTheme.accentCyan,
                                    ),
                                    Container(
                                      width: 1,
                                      height: 48,
                                      color: AppTheme.cardBorder,
                                    ),
                                    _buildMetricItem(
                                      'ACCURACY',
                                      '$accuracy%',
                                      const Color(0xFF10B981),
                                    ),
                                  ],
                                ),
                                Divider(color: AppTheme.cardBorder, height: 28),
                                Row(
                                  children: [
                                    _buildMetricItem(
                                      'STREAK',
                                      '$streak Days',
                                      Colors.orangeAccent,
                                      icon: Icons.local_fire_department_rounded,
                                    ),
                                    Container(
                                      width: 1,
                                      height: 48,
                                      color: AppTheme.cardBorder,
                                    ),
                                    _buildMetricItem(
                                      'REWARD',
                                      '+$xpEarned XP',
                                      AppTheme.primaryLight,
                                      icon: Icons.bolt_rounded,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      // Bottom Action Button: "Awesome! ->"
                      Container(
                        width: double.infinity,
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: AppTheme.primaryGradient,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primary.withOpacity(0.4),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const DashboardScreen(),
                              ),
                              (route) => false,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Awesome!',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward, size: 20),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetricItem(
    String label,
    String value,
    Color color, {
    IconData? icon,
  }) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppTheme.textMuted,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 6),
              ],
              Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
