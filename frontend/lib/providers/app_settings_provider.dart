import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_theme.dart';
import '../services/native_alarm_service.dart';

class AppSettingsProvider extends ChangeNotifier {
  static const _soundKey = 'default_alarm_sound';
  static const _vibrationKey = 'default_vibration';
  static const _snoozeLimitKey = 'default_snooze_limit';
  static const _snoozeDurationKey = 'default_snooze_duration_minutes';
  static const _difficultyKey = 'default_challenge_difficulty';
  static const _darkModeKey = 'dark_mode';
  static const _reminderKey = 'bedtime_reminder';
  static const _languageKey = 'app_language';

  String sound = 'Cheerful Morning';
  bool vibration = true;
  int snoozeLimit = 3;
  int snoozeDurationMinutes = 5;
  String difficulty = 'Medium';
  bool darkMode = true;
  String reminder = 'Before Alarm (30 min)';
  String language = 'English';

  static const _nepaliText = <String, String>{
    'Settings': 'सेटिङहरू',
    'Sound': 'ध्वनि',
    'Vibration': 'कम्पन',
    'Default Snooze Limit': 'स्नुजको अधिकतम संख्या',
    'Snooze Limit': 'स्नुजको संख्या',
    'No Snoozing': 'स्नुज नगर्ने',
    'time': 'पटक',
    'times': 'पटक',
    'Default Snooze Duration': 'स्नुज अवधि',
    'min': 'मिनेट',
    'minute': 'मिनेट',
    'minutes': 'मिनेट',
    'Challenge Difficulty': 'चुनौतीको कठिनाइ',
    'Easy': 'सजिलो',
    'Medium': 'मध्यम',
    'Hard': 'कठिन',
    'Nightmare': 'अति कठिन',
    'Dark Mode': 'डार्क मोड',
    'Reminder': 'स्मरणपत्र',
    'Disabled': 'बन्द',
    'Before Alarm (30 min)': 'अलार्मभन्दा ३० मिनेटअघि',
    'Bedtime 22:30': 'सुत्ने समय २२:३०',
    'Bedtime 23:00': 'सुत्ने समय २३:००',
    'Language': 'भाषा',
    'English': 'अंग्रेजी',
    'Nepali': 'नेपाली',
    'Home': 'गृहपृष्ठ',
    'History': 'इतिहास',
    'Stats': 'तथ्याङ्क',
    'Profile': 'प्रोफाइल',
  };

  String translate(String text) =>
      language == 'Nepali' ? (_nepaliText[text] ?? text) : text;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    sound = prefs.getString(_soundKey) ?? sound;
    vibration = prefs.getBool(_vibrationKey) ?? vibration;
    snoozeLimit = prefs.getInt(_snoozeLimitKey) ?? snoozeLimit;
    snoozeDurationMinutes =
        prefs.getInt(_snoozeDurationKey) ?? snoozeDurationMinutes;
    difficulty = prefs.getString(_difficultyKey) ?? difficulty;
    darkMode = prefs.getBool(_darkModeKey) ?? darkMode;
    reminder = prefs.getString(_reminderKey) ?? reminder;
    language = prefs.getString(_languageKey) ?? language;
    AppTheme.darkModeEnabled = darkMode;
  }

  Future<void> setSound(String value) async {
    sound = value;
    await _saveString(_soundKey, value);
  }

  Future<void> setVibration(bool value) async {
    vibration = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_vibrationKey, value);
    notifyListeners();
  }

  Future<void> setSnoozeLimit(int value) async {
    snoozeLimit = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_snoozeLimitKey, value);
    notifyListeners();
  }

  Future<void> setSnoozeDuration(int value) async {
    snoozeDurationMinutes = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_snoozeDurationKey, value);
    notifyListeners();
  }

  Future<void> setDifficulty(String value) async {
    difficulty = value;
    await _saveString(_difficultyKey, value);
  }

  Future<void> setDarkMode(bool value) async {
    darkMode = value;
    AppTheme.darkModeEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkModeKey, value);
    notifyListeners();
  }

  Future<void> setReminder(String value) async {
    reminder = value;
    await _saveString(_reminderKey, value);
    try {
      await NativeAlarmService.setReminder(value);
    } catch (_) {
      // The saved choice is applied when native alarm data is next synchronized.
    }
  }

  Future<void> setLanguage(String value) async {
    language = value;
    await _saveString(_languageKey, value);
  }

  Future<void> _saveString(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
    notifyListeners();
  }
}
