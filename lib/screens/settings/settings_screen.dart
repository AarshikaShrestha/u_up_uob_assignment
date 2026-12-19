import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/app_settings_provider.dart';
import '../../theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();
    final tr = settings.translate;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        elevation: 0,
        title: Text(
          tr('Settings'),
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        children: [
          _buildNavTile(
            icon: Icons.volume_up_outlined,
            title: tr('Sound'),
            subtitle: settings.sound,
            onTap: () => _pickOption(
              context,
              tr('Sound'),
              const ['Cheerful Morning', 'Energetic Radar', 'Gentle Chimes'],
              settings.sound,
              settings.setSound,
              tr,
            ),
          ),
          const SizedBox(height: 12),
          _buildToggleTile(
            icon: Icons.vibration,
            title: tr('Vibration'),
            value: settings.vibration,
            onChanged: settings.setVibration,
          ),
          const SizedBox(height: 12),
          _buildNavTile(
            icon: Icons.snooze,
            title: tr('Default Snooze Limit'),
            subtitle: settings.snoozeLimit == 0
                ? tr('No Snoozing')
                : '${settings.snoozeLimit} ${tr('times')}',
            onTap: () {
              final current = settings.snoozeLimit == 0
                  ? 'No Snoozing'
                  : '${settings.snoozeLimit} ${settings.snoozeLimit == 1 ? 'time' : 'times'}';
              _pickOption(
                context,
                tr('Snooze Limit'),
                const [
                  'No Snoozing',
                  '1 time',
                  '2 times',
                  '3 times',
                  '5 times',
                ],
                current,
                (value) => settings.setSnoozeLimit(
                  value == 'No Snoozing'
                      ? 0
                      : int.parse(value.split(' ').first),
                ),
                tr,
              );
            },
          ),
          const SizedBox(height: 12),
          _buildNavTile(
            icon: Icons.timer_outlined,
            title: tr('Default Snooze Duration'),
            subtitle: '${settings.snoozeDurationMinutes} ${tr('min')}',
            onTap: () => _pickSnoozeDuration(context, settings, tr),
          ),
          const SizedBox(height: 12),
          _buildNavTile(
            icon: Icons.military_tech_outlined,
            title: tr('Challenge Difficulty'),
            subtitle: tr(settings.difficulty),
            onTap: () => _pickOption(
              context,
              tr('Challenge Difficulty'),
              const ['Easy', 'Medium', 'Hard', 'Nightmare'],
              settings.difficulty,
              settings.setDifficulty,
              tr,
            ),
          ),
          const SizedBox(height: 12),
          _buildToggleTile(
            icon: Icons.dark_mode_outlined,
            title: tr('Dark Mode'),
            value: settings.darkMode,
            onChanged: settings.setDarkMode,
          ),
          const SizedBox(height: 12),
          _buildNavTile(
            icon: Icons.bedtime_outlined,
            title: tr('Reminder'),
            subtitle: tr(settings.reminder),
            onTap: () => _pickOption(
              context,
              tr('Reminder'),
              const [
                'Disabled',
                'Before Alarm (30 min)',
                'Bedtime 22:30',
                'Bedtime 23:00',
              ],
              settings.reminder,
              settings.setReminder,
              tr,
            ),
          ),
          const SizedBox(height: 12),
          _buildNavTile(
            icon: Icons.translate,
            title: tr('Language'),
            subtitle: settings.language == 'Nepali' ? 'नेपाली' : 'English',
            onTap: () => _pickOption(
              context,
              tr('Language'),
              const ['English', 'Nepali'],
              settings.language,
              settings.setLanguage,
              tr,
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildNavTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppTheme.surfaceLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppTheme.cardBorder),
      ),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        leading: Icon(icon, color: AppTheme.primaryLight, size: 22),
        title: Text(
          title,
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              subtitle,
              style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
            ),
            const SizedBox(width: 6),
            Icon(Icons.arrow_forward_ios, color: AppTheme.textMuted, size: 14),
          ],
        ),
      ),
    );
  }

  Widget _buildToggleTile({
    required IconData icon,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Material(
      color: AppTheme.surfaceLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppTheme.cardBorder),
      ),
      child: ListTile(
        onTap: () => onChanged(!value),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        leading: Icon(icon, color: AppTheme.primaryLight, size: 22),
        title: Text(
          title,
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        trailing: Switch(
          value: value,
          activeColor: AppTheme.primary,
          activeTrackColor: AppTheme.primaryLight.withOpacity(0.4),
          onChanged: onChanged,
        ),
      ),
    );
  }

  void _pickOption(
    BuildContext context,
    String title,
    List<String> options,
    String current,
    ValueChanged<String> onSelect,
    String Function(String) translate,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              for (final option in options)
                ListTile(
                  title: Text(
                    translate(option),
                    style: TextStyle(color: AppTheme.textPrimary),
                  ),
                  trailing: current == option
                      ? const Icon(Icons.check, color: AppTheme.primary)
                      : null,
                  onTap: () {
                    onSelect(option);
                    Navigator.pop(sheetContext);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _pickSnoozeDuration(
    BuildContext context,
    AppSettingsProvider settings,
    String Function(String) translate,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.card,
      builder: (sheetContext) => SizedBox(
        height: 420,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                translate('Default Snooze Duration'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: 60,
                itemBuilder: (context, index) {
                  final minutes = index + 1;
                  return ListTile(
                    title: Text(
                      '$minutes ${translate(minutes == 1 ? 'minute' : 'minutes')}',
                      style: TextStyle(color: AppTheme.textPrimary),
                    ),
                    trailing: settings.snoozeDurationMinutes == minutes
                        ? const Icon(Icons.check, color: AppTheme.primary)
                        : null,
                    onTap: () {
                      settings.setSnoozeDuration(minutes);
                      Navigator.pop(sheetContext);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
