import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/alarm_provider.dart';
import '../../providers/app_settings_provider.dart';
import '../../providers/stats_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/mascot_avatar.dart';
import '../../models/alarm_model.dart';
import '../alarm/alarm_edit_screen.dart';
import '../alarm/alarm_ringing_screen.dart';
import '../challenges/challenge_container_screen.dart';
import '../stats/stats_screen.dart';
import '../history/history_screen.dart';
import '../settings/settings_screen.dart';
import '../profile/profile_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AlarmProvider>(context, listen: false).loadAlarms();
      Provider.of<StatsProvider>(context, listen: false).loadStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    final alarmProvider = Provider.of<AlarmProvider>(context);
    final appSettings = Provider.of<AppSettingsProvider>(context);

    // If alarm is actively ringing, show AlarmRingingScreen immediately!
    if (alarmProvider.isRinging && alarmProvider.activeRingingAlarm != null) {
      return AlarmRingingScreen(alarm: alarmProvider.activeRingingAlarm!);
    }

    final pages = [
      _buildHomeDashboard(context),
      const HistoryScreen(),
      const StatsScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: pages[_currentIndex],
      bottomNavigationBar: _buildBottomNavigationBar(appSettings),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AlarmEditScreen()),
                );
              },
              backgroundColor: AppTheme.primary,
              child: Icon(Icons.add, color: Colors.white, size: 28),
            )
          : null,
    );
  }

  Widget _buildBottomNavigationBar(AppSettingsProvider appSettings) {
    final destinations = [
      _NavDestination(Icons.home_outlined, Icons.home, 'Home'),
      _NavDestination(Icons.history_outlined, Icons.history, 'History'),
      _NavDestination(Icons.bar_chart_outlined, Icons.bar_chart, 'Stats'),
      _NavDestination(Icons.person_outline, Icons.person, 'Profile'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border(top: BorderSide(color: AppTheme.cardBorder, width: 0.7)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: List.generate(destinations.length, (index) {
              final destination = destinations[index];
              final selected = index == _currentIndex;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 6,
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppTheme.primary.withValues(alpha: 0.10)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: selected
                          ? [
                              BoxShadow(
                                color: AppTheme.primary.withValues(alpha: 0.20),
                                blurRadius: 12,
                                spreadRadius: 0,
                                offset: const Offset(0, 3),
                              ),
                            ]
                          : const [],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        splashColor: AppTheme.primary.withValues(alpha: 0.12),
                        highlightColor: Colors.transparent,
                        onTap: () {
                          if (!selected) setState(() => _currentIndex = index);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 180),
                                switchInCurve: Curves.easeOut,
                                switchOutCurve: Curves.easeIn,
                                transitionBuilder: (child, animation) =>
                                    FadeTransition(
                                      opacity: animation,
                                      child: ScaleTransition(
                                        scale: animation,
                                        child: child,
                                      ),
                                    ),
                                child: Icon(
                                  selected
                                      ? destination.selectedIcon
                                      : destination.icon,
                                  key: ValueKey('$index-$selected'),
                                  color: selected
                                      ? AppTheme.primaryLight
                                      : AppTheme.textMuted,
                                  size: 23,
                                ),
                              ),
                              const SizedBox(height: 3),
                              AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOut,
                                style: TextStyle(
                                  color: selected
                                      ? AppTheme.primaryLight
                                      : AppTheme.textMuted,
                                  fontSize: selected ? 11 : 10,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                                child: Text(
                                  appSettings.translate(destination.label),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildHomeDashboard(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final alarms = Provider.of<AlarmProvider>(context);
    final stats = Provider.of<StatsProvider>(context);

    final userName = auth.user?.name;
    final displayName = (userName != null && userName.trim().isNotEmpty)
        ? userName.trim().split(' ')[0]
        : 'Hero';
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good Morning'
        : hour < 17
        ? 'Good Afternoon'
        : 'Good Evening';
    final next = alarms.nextAlarm;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          await alarms.loadAlarms(forceRefresh: true);
          await stats.loadStats(forceRefresh: true);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header matching Figma Screen 6
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$greeting, $displayName!',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Ready to smash today's goals?",
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const MascotAvatar(size: 44, mood: MascotMood.happy),
                ],
              ),
              const SizedBox(height: 24),

              // "NEXT ALARM" Card matching Figma Screen 6
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF6366F1).withOpacity(0.35),
                      const Color(0xFF8B5CF6).withOpacity(0.20),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppTheme.primary.withOpacity(0.5),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primary.withOpacity(0.2),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'NEXT ALARM',
                            style: TextStyle(
                              color: AppTheme.primaryLight,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                        const MascotAvatar(
                          size: 36,
                          mood: MascotMood.happy,
                          animate: false,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      next != null ? next.time : '--:--',
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.textPrimary,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      next != null
                          ? '${next.repeatDays} • ${next.label}'
                          : 'No active alarm scheduled',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Icon(
                                Icons.local_fire_department_rounded,
                                color: Color(0xFFFF7A00),
                                size: 20,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Current Streak: ${stats.currentStreak} Days',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.orangeAccent,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () {
                            if (next != null) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AlarmEditScreen(alarm: next),
                                ),
                              );
                            }
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Details',
                                style: TextStyle(
                                  color: AppTheme.primaryLight,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              SizedBox(width: 4),
                              Icon(
                                Icons.arrow_forward_ios,
                                size: 12,
                                color: AppTheme.primaryLight,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // QUICK ACTIONS matching Figma Screen 6
              Text(
                'QUICK ACTIONS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textMuted,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildQuickActionButton(
                    icon: Icons.alarm_add,
                    label: 'Set Alarm',
                    color: const Color(0xFF8B5CF6),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AlarmEditScreen(),
                        ),
                      );
                    },
                  ),
                  _buildQuickActionButton(
                    icon: Icons.extension_outlined,
                    label: 'Challenges',
                    color: const Color(0xFFFF5E8A),
                    onTap: () => _showChallengePracticeModal(context),
                  ),
                  _buildQuickActionButton(
                    icon: Icons.bar_chart,
                    label: 'Stats',
                    color: const Color(0xFF00E5FF),
                    onTap: () => setState(() => _currentIndex = 2),
                  ),
                  _buildQuickActionButton(
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    color: const Color(0xFF10B981),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SettingsScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Tip Banner matching Figma Screen 6
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline_rounded,
                      color: AppTheme.accentAmber,
                      size: 22,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Small steps in the morning, big wins in the day!',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // "YOUR ALARMS" Section matching Figma Screen 6
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'YOUR ALARMS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textMuted,
                      letterSpacing: 1.2,
                    ),
                  ),
                  Text(
                    '${alarms.alarms.length} Scheduled',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.primaryLight,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Alarms list
              if (alarms.isLoading)
                const Center(child: CircularProgressIndicator())
              else if (alarms.alarms.isEmpty)
                Container(
                  padding: const EdgeInsets.all(28),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceLight,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'No alarms set yet.\nTap "+" to create your first wake-up alarm!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.textMuted, height: 1.4),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: alarms.alarms.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final a = alarms.alarms[index];
                    return _buildAlarmCard(context, a, alarms);
                  },
                ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: color.withOpacity(0.18),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: color.withOpacity(0.4), width: 1.2),
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlarmCard(
    BuildContext context,
    AlarmModel alarm,
    AlarmProvider provider,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: alarm.isEnabled
              ? AppTheme.primary.withOpacity(0.4)
              : AppTheme.cardBorder,
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        Text(
                          alarm.time,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: alarm.isEnabled
                                ? AppTheme.textPrimary
                                : AppTheme.textMuted,
                          ),
                        ),
                        Text(
                          alarm.repeatDays,
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      alarm.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: alarm.isEnabled
                            ? AppTheme.textSecondary
                            : AppTheme.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch(
                value: alarm.isEnabled,
                activeColor: AppTheme.primary,
                activeTrackColor: AppTheme.primaryLight.withOpacity(0.4),
                onChanged: (val) => provider.toggleAlarm(alarm.id!),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: AppTheme.cardBorder, height: 1),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${alarm.challengeType.toUpperCase()} • ${alarm.difficulty}',
                        style: TextStyle(
                          color: AppTheme.primaryLight,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      '${alarm.snoozeLimit} snoozes max',
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Test Alarm Ringing Button (Immediate testing as per Req 13)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(),
                    icon: Icon(
                      Icons.play_circle_outline,
                      color: AppTheme.accentPink,
                      size: 22,
                    ),
                    tooltip: 'Test Alarm Ringing',
                    onPressed: () {
                      provider.triggerAlarm(alarm);
                    },
                  ),
                  const SizedBox(width: 4),
                  // Edit
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(),
                    icon: Icon(
                      Icons.edit_outlined,
                      color: AppTheme.textMuted,
                      size: 20,
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AlarmEditScreen(alarm: alarm),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 4),
                  // Delete
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(),
                    icon: Icon(
                      Icons.delete_outline,
                      color: AppTheme.textMuted,
                      size: 20,
                    ),
                    onPressed: () {
                      provider.deleteAlarm(alarm.id!);
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showChallengePracticeModal(BuildContext context) {
    final challenges = [
      {
        'key': 'math',
        'name': 'Math Challenge',
        'desc': 'Fast mental arithmetic',
        'icon': Icons.calculate,
        'diff': 'Medium',
      },
      {
        'key': 'memory',
        'name': 'Memory Sequence',
        'desc': 'Simon says visual flash',
        'icon': Icons.psychology,
        'diff': 'Medium',
      },
      {
        'key': 'word',
        'name': 'Word Unscramble',
        'desc': 'Morning vocabulary unscramble',
        'icon': Icons.spellcheck,
        'diff': 'Medium',
      },
      {
        'key': 'puzzle',
        'name': 'Sliding Puzzle',
        'desc': 'Number tile sorting',
        'icon': Icons.extension,
        'diff': 'Medium',
      },
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Practice Wake-up Challenges',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Train your brain anytime without waiting for an alarm',
                style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 16),
              for (final c in challenges)
                ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      c['icon'] as IconData,
                      color: AppTheme.primaryLight,
                      size: 22,
                    ),
                  ),
                  title: Text(
                    c['name'] as String,
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    c['desc'] as String,
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
                  ),
                  trailing: Icon(
                    Icons.arrow_forward_ios,
                    color: AppTheme.textMuted,
                    size: 14,
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    final testAlarm = AlarmModel(
                      time: 'Practice',
                      label: c['name'] as String,
                      challengeType: c['key'] as String,
                      difficulty: 'Medium',
                    );
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChallengeContainerScreen(
                          alarm: testAlarm,
                          isPracticeMode: true,
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavDestination {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const _NavDestination(this.icon, this.selectedIcon, this.label);
}
