import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/alarm_model.dart';
import '../../providers/alarm_provider.dart';
import '../../services/audio_service.dart';
import '../../services/native_alarm_service.dart';
import '../../providers/app_settings_provider.dart';
import '../../theme/app_theme.dart';

class AlarmEditScreen extends StatefulWidget {
  final AlarmModel? alarm;

  const AlarmEditScreen({Key? key, this.alarm}) : super(key: key);

  @override
  State<AlarmEditScreen> createState() => _AlarmEditScreenState();
}

class _AlarmEditScreenState extends State<AlarmEditScreen> {
  late int _hour;
  late int _minute;
  late String _period; // "AM" or "PM"
  late TextEditingController _labelController;
  final List<String> _daysOfWeek = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
  final List<String> _dayNames = [
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];
  final Set<String> _selectedDays = {};
  late String _selectedSound;
  String? _selectedSoundUri;
  late String _selectedChallenge;
  late String _selectedDifficulty;
  late int _snoozeLimit;
  late int _snoozeDurationMinutes;
  bool _defaultsLoaded = true;
  bool _vibrate = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final a = widget.alarm;
    if (a != null) {
      _labelController = TextEditingController(text: a.label);
      _selectedSound = a.sound;
      _selectedSoundUri = a.soundUri;
      _selectedChallenge = a.challengeType;
      _selectedDifficulty = a.difficulty;
      _snoozeLimit = a.snoozeLimit;
      _snoozeDurationMinutes = a.snoozeDurationMinutes;
      _vibrate = a.vibrate;

      // Parse time string e.g. "07:00 AM"
      try {
        final parts = a.time.split(' ');
        final timeParts = parts[0].split(':');
        _hour = int.parse(timeParts[0]);
        _minute = int.parse(timeParts[1]);
        _period = parts.length > 1 ? parts[1] : 'AM';
      } catch (_) {
        _hour = 7;
        _minute = 0;
        _period = 'AM';
      }

      for (var day in _dayNames) {
        if (a.repeatDays.contains(day)) {
          _selectedDays.add(day);
        }
      }
    } else {
      _hour = 7;
      _minute = 0;
      _period = 'AM';
      _labelController = TextEditingController();
      final settings = Provider.of<AppSettingsProvider>(context, listen: false);
      _selectedSound = settings.sound;
      _selectedSoundUri = null;
      _selectedChallenge = 'math';
      _selectedDifficulty = settings.difficulty;
      _snoozeLimit = settings.snoozeLimit;
      _snoozeDurationMinutes = settings.snoozeDurationMinutes;
      _vibrate = settings.vibration;
      _selectedDays.addAll(['Mon', 'Tue', 'Wed', 'Thu', 'Fri']);
    }
  }

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving || !_defaultsLoaded) return;
    setState(() => _isSaving = true);

    final timeStr =
        '${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')} $_period';
    final repeatDaysStr = _selectedDays.isEmpty
        ? 'Once'
        : _selectedDays.join(',');

    final alarmProvider = Provider.of<AlarmProvider>(context, listen: false);

    try {
      final permissionGranted =
          await NativeAlarmService.requestExactAlarmPermission();
      if (!permissionGranted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Allow Alarms & reminders access, then save this alarm again.',
              ),
            ),
          );
        }
        return;
      }

      if (widget.alarm == null) {
        final newAlarm = AlarmModel(
          time: timeStr,
          label: _labelController.text.trim().isEmpty
              ? 'Alarm'
              : _labelController.text.trim(),
          isEnabled: true,
          repeatDays: repeatDaysStr,
          sound: _selectedSound,
          soundUri: _selectedSoundUri,
          challengeType: _selectedChallenge,
          difficulty: _selectedDifficulty,
          snoozeLimit: _snoozeLimit,
          snoozeDurationMinutes: _snoozeDurationMinutes,
          vibrate: _vibrate,
        );
        await alarmProvider.addAlarm(newAlarm);
      } else {
        final updated = widget.alarm!.copyWith(
          time: timeStr,
          label: _labelController.text.trim().isEmpty
              ? 'Alarm'
              : _labelController.text.trim(),
          repeatDays: repeatDaysStr,
          sound: _selectedSound,
          soundUri: _selectedSoundUri,
          clearSoundUri: _selectedSoundUri == null,
          challengeType: _selectedChallenge,
          difficulty: _selectedDifficulty,
          snoozeLimit: _snoozeLimit,
          snoozeDurationMinutes: _snoozeDurationMinutes,
          vibrate: _vibrate,
        );
        await alarmProvider.updateAlarm(updated);
      }

      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not save alarm: $error')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _chooseTime() async {
    final initialHour = (_hour % 12) + (_period == 'PM' ? 12 : 0);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initialHour, minute: _minute),
      initialEntryMode: TimePickerEntryMode.dial,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
            primary: AppTheme.primary,
            onPrimary: Colors.white,
            surface: AppTheme.surfaceLight,
            onSurface: AppTheme.textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _hour = picked.hourOfPeriod == 0 ? 12 : picked.hourOfPeriod;
      _minute = picked.minute;
      _period = picked.period == DayPeriod.am ? 'AM' : 'PM';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          widget.alarm == null ? 'Set Alarm' : 'Edit Alarm',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            onPressed: _defaultsLoaded && !_isSaving ? _save : null,
            iconSize: 26,
            tooltip: 'Save alarm',
            icon: _isSaving
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.primaryLight,
                    ),
                  )
                : Icon(Icons.check, color: AppTheme.primaryLight, size: 26),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tap the displayed time to select an exact hour and minute.
            Material(
              color: AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(24),
              child: InkWell(
                onTap: _chooseTime,
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppTheme.cardBorder),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            color: AppTheme.accentPink,
                            size: 30,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')} $_period',
                            style: TextStyle(
                              fontSize: 38,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tap to choose time',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Repeat Days Pills (S M T W T F S) matching Figma Screen 2
            Text(
              'REPEAT',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppTheme.textMuted,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final itemSize = ((constraints.maxWidth - 42) / 7).clamp(
                  28.0,
                  42.0,
                );
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(7, (i) {
                    final dayLetter = _daysOfWeek[i];
                    final dayName = _dayNames[i];
                    final isSelected = _selectedDays.contains(dayName);

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedDays.remove(dayName);
                          } else {
                            _selectedDays.add(dayName);
                          }
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: itemSize,
                        height: itemSize,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.primary
                              : AppTheme.surfaceLight,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? AppTheme.primaryLight
                                : AppTheme.cardBorder,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            dayLetter,
                            style: TextStyle(
                              color: isSelected
                                  ? AppTheme.textPrimary
                                  : AppTheme.textSecondary,
                              fontWeight: FontWeight.bold,
                              fontSize: itemSize > 34 ? 14 : 12,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
            const SizedBox(height: 24),

            // Label Input
            Text(
              'ALARM LABEL',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppTheme.textMuted,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _labelController,
              style: TextStyle(color: AppTheme.textPrimary),
              decoration: InputDecoration(
                hintText: 'e.g. Morning Alarm',
                prefixIcon: Icon(
                  Icons.edit_outlined,
                  color: AppTheme.primaryLight,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Sound Picker
            _buildOptionTile(
              title: 'Sound',
              value: _selectedSound,
              icon: Icons.music_note_outlined,
              onTap: () => _pickSound(),
            ),
            const SizedBox(height: 14),

            // Wake-Up Challenge Picker
            _buildOptionTile(
              title: 'Wake-up Challenge',
              value: _selectedChallenge.toUpperCase(),
              icon: Icons.military_tech_outlined,
              onTap: () => _pickChallenge(),
            ),
            const SizedBox(height: 24),

            // Difficulty Selector matching Figma Screen 2
            Text(
              'DIFFICULTY',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppTheme.textMuted,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _buildDifficultyChip('Easy', '*'),
                const SizedBox(width: 8),
                _buildDifficultyChip('Medium', '**'),
                const SizedBox(width: 8),
                _buildDifficultyChip('Hard', '***'),
                const SizedBox(width: 8),
                _buildDifficultyChip('Nightmare', 'MAX'),
              ],
            ),
            const SizedBox(height: 24),

            // Snooze Limit Picker
            _buildOptionTile(
              title: 'Snooze Limit',
              value: _snoozeLimit == 0 ? 'No Snoozing' : '$_snoozeLimit times',
              icon: Icons.snooze,
              onTap: () => _pickSnoozeLimit(),
            ),
            const SizedBox(height: 14),
            _buildOptionTile(
              title: 'Snooze Duration',
              value: '$_snoozeDurationMinutes min',
              icon: Icons.timer_outlined,
              onTap: _pickSnoozeDuration,
            ),
            const SizedBox(height: 32),

            // Save Alarm Button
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
                onPressed: _defaultsLoaded && !_isSaving ? _save : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Save Alarm',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildDifficultyChip(String diff, String stars) {
    final isSelected = _selectedDifficulty == diff;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedDifficulty = diff),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.primary.withOpacity(0.2)
                : AppTheme.surfaceLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? AppTheme.primary : AppTheme.cardBorder,
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Text(
                stars,
                style: TextStyle(
                  color: isSelected ? AppTheme.accentPink : AppTheme.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  diff,
                  style: TextStyle(
                    color: isSelected
                        ? AppTheme.textPrimary
                        : AppTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionTile({
    required String title,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppTheme.surfaceLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppTheme.cardBorder),
      ),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Icon(icon, color: AppTheme.primaryLight, size: 22),
        title: Text(
          title,
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: TextStyle(
                color: AppTheme.primaryLight,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right, color: AppTheme.textMuted, size: 20),
          ],
        ),
      ),
    );
  }

  void _pickSound() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Choose Ringtone',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            for (final sound in [
              'Cheerful Morning',
              'Energetic Radar',
              'Gentle Chimes',
            ])
              ListTile(
                title: Text(
                  sound,
                  style: TextStyle(color: AppTheme.textPrimary),
                ),
                leading: IconButton(
                  tooltip: 'Preview $sound',
                  icon: Icon(
                    Icons.play_circle_outline,
                    color: AppTheme.primaryLight,
                  ),
                  onPressed: () =>
                      AudioService().previewAlarmSound(sound: sound),
                ),
                trailing: _selectedSound == sound && _selectedSoundUri == null
                    ? Icon(Icons.check, color: AppTheme.primary)
                    : null,
                onTap: () {
                  AudioService().stopAlarmRingtone();
                  setState(() {
                    _selectedSound = sound;
                    _selectedSoundUri = null;
                  });
                  Navigator.pop(context);
                },
              ),
            if (_selectedSoundUri != null)
              ListTile(
                title: Text(
                  _selectedSound,
                  style: TextStyle(color: AppTheme.textPrimary),
                ),
                subtitle: Text(
                  'Selected custom ringtone',
                  style: TextStyle(color: AppTheme.textMuted),
                ),
                leading: IconButton(
                  tooltip: 'Preview $_selectedSound',
                  icon: Icon(
                    Icons.play_circle_outline,
                    color: AppTheme.primaryLight,
                  ),
                  onPressed: () => AudioService().previewAlarmSound(
                    sound: _selectedSound,
                    soundUri: _selectedSoundUri,
                  ),
                ),
                trailing: Icon(Icons.check, color: AppTheme.primary),
              ),
            Divider(color: AppTheme.textMuted),
            ListTile(
              leading: Icon(
                Icons.library_music_outlined,
                color: AppTheme.primaryLight,
              ),
              title: Text(
                'Choose from device',
                style: TextStyle(color: AppTheme.textPrimary),
              ),
              subtitle: Text(
                'Preview it in the system ringtone picker',
                style: TextStyle(color: AppTheme.textMuted),
              ),
              onTap: () {
                Navigator.pop(context);
                _chooseCustomRingtone();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _chooseCustomRingtone() async {
    try {
      final selected = await NativeAlarmService.chooseRingtone(
        existingUri: _selectedSoundUri,
      );
      if (selected == null || !mounted) return;
      AudioService().stopAlarmRingtone();
      setState(() {
        _selectedSound = selected['name']!;
        _selectedSoundUri = selected['uri']!;
      });
      await AudioService().previewAlarmSound(
        sound: _selectedSound,
        soundUri: _selectedSoundUri,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open ringtone picker: $error')),
      );
    }
  }

  void _pickChallenge() {
    final challenges = [
      {'key': 'math', 'name': 'Math Problem', 'icon': Icons.calculate},
      {'key': 'memory', 'name': 'Memory Pattern', 'icon': Icons.psychology},
      {'key': 'word', 'name': 'Word Unscramble', 'icon': Icons.spellcheck},
      {'key': 'puzzle', 'name': 'Tile Puzzle', 'icon': Icons.extension},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Choose Wake-up Challenge',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            for (final c in challenges)
              ListTile(
                leading: Icon(
                  c['icon'] as IconData,
                  color: AppTheme.primaryLight,
                ),
                title: Text(
                  c['name'] as String,
                  style: TextStyle(color: AppTheme.textPrimary),
                ),
                trailing: _selectedChallenge == c['key']
                    ? Icon(Icons.check, color: AppTheme.primary)
                    : null,
                onTap: () {
                  setState(() => _selectedChallenge = c['key'] as String);
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _pickSnoozeLimit() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Select Snooze Limit',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            for (final limit in [0, 1, 2, 3, 5])
              ListTile(
                title: Text(
                  limit == 0 ? 'No Snoozing (Strict Mode)' : '$limit times',
                  style: TextStyle(color: AppTheme.textPrimary),
                ),
                trailing: _snoozeLimit == limit
                    ? Icon(Icons.check, color: AppTheme.primary)
                    : null,
                onTap: () {
                  setState(() => _snoozeLimit = limit);
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _pickSnoozeDuration() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SizedBox(
        height: 420,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Select Snooze Duration',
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
                      '$minutes minute${minutes == 1 ? '' : 's'}',
                      style: TextStyle(color: AppTheme.textPrimary),
                    ),
                    trailing: _snoozeDurationMinutes == minutes
                        ? Icon(Icons.check, color: AppTheme.primary)
                        : null,
                    onTap: () {
                      setState(() => _snoozeDurationMinutes = minutes);
                      Navigator.pop(context);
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
