import 'package:shared_preferences/shared_preferences.dart';

class AlarmSettings {
  static const _snoozeLimitKey = 'default_snooze_limit';
  static const _snoozeDurationKey = 'default_snooze_duration_minutes';

  static Future<int> loadSnoozeLimit() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_snoozeLimitKey) ?? 3;
  }

  static Future<int> loadSnoozeDurationMinutes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_snoozeDurationKey) ?? 5;
  }

  static Future<void> saveSnoozeLimit(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_snoozeLimitKey, value);
  }

  static Future<void> saveSnoozeDurationMinutes(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_snoozeDurationKey, value);
  }
}
