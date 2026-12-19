import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/stats_provider.dart';
import '../../theme/app_theme.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({Key? key}) : super(key: key);

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<StatsProvider>(context, listen: false).loadStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    final stats = Provider.of<StatsProvider>(context);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Alarm History',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: stats.isLoading
          ? const Center(child: CircularProgressIndicator())
          : stats.history.isEmpty
          ? Center(
              child: Text(
                'No completed alarms yet.\nYour wake-up history will appear here!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              itemCount: stats.history.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = stats.history[index];
                final isComplete = item.status == 'Completed';

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceLight,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.cardBorder),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isComplete
                              ? const Color(0xFF10B981).withOpacity(0.18)
                              : AppTheme.accentPink.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Icon(
                            isComplete ? Icons.alarm_on : Icons.accessibility,
                            color: isComplete
                                ? const Color(0xFF10B981)
                                : AppTheme.accentPink,
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  item.alarmTime,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                Text(
                                  '+${item.xpEarned} XP',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primaryLight,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.alarmLabel,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Text(
                                  '${item.challengeType.toUpperCase()} (${item.difficulty})',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textMuted,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  ' • ',
                                  style: TextStyle(color: AppTheme.textMuted),
                                ),
                                Text(
                                  '${item.timeTakenSeconds}s',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.accentCyan,
                                  ),
                                ),
                                Text(
                                  ' • ',
                                  style: TextStyle(color: AppTheme.textMuted),
                                ),
                                Text(
                                  item.snoozeCount == 0
                                      ? '0 snoozes'
                                      : '${item.snoozeCount} snoozes',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: item.snoozeCount == 0
                                        ? const Color(0xFF10B981)
                                        : Colors.orangeAccent,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
