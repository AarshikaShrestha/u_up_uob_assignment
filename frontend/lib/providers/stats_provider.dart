import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/history_model.dart';
import '../models/badge_model.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';

class StatsProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  int _currentStreak = 0;
  int _bestStreak = 0;
  int _alarmsCompleted = 0;
  int _challengesSolved = 0;
  int _accuracyRate = 0;
  int _xp = 0;
  int _level = 1;
  List<Map<String, dynamic>> _weeklyActivity = [];
  List<HistoryModel> _history = [];
  List<BadgeModel> _badges = [];
  bool _isLoading = false;
  bool _cacheRestored = false;
  bool _hasCachedData = false;
  bool _didAttemptNetworkLoad = false;
  Future<void>? _loadFuture;

  static const _cacheKey = 'cached_stats_and_history_v1';

  int get currentStreak => _currentStreak;
  int get bestStreak => _bestStreak;
  int get alarmsCompleted => _alarmsCompleted;
  int get challengesSolved => _challengesSolved;
  int get accuracyRate => _accuracyRate;
  int get xp => _xp;
  int get level => _level;
  List<Map<String, dynamic>> get weeklyActivity => _weeklyActivity;
  List<HistoryModel> get history => _history;
  List<BadgeModel> get badges => _badges;
  bool get isLoading => _isLoading;

  Future<void> loadStats({bool forceRefresh = false}) async {
    final inFlight = _loadFuture;
    if (inFlight != null) return inFlight;

    final load = _loadStats(forceRefresh: forceRefresh);
    _loadFuture = load;
    try {
      await load;
    } finally {
      _loadFuture = null;
    }
  }

  Future<void> _loadStats({required bool forceRefresh}) async {
    if (!_cacheRestored) {
      _cacheRestored = true;
      final restored = await _restoreCache();
      if (restored) notifyListeners();
    }

    if (_didAttemptNetworkLoad && !forceRefresh) return;
    _didAttemptNetworkLoad = true;
    _isLoading = !_hasCachedData;
    notifyListeners();

    try {
      final statsRequest = _api.getStats();
      final historyRequest = _api.getHistory();
      final data = await statsRequest;
      final history = await historyRequest;

      if (data != null) _applyStats(data);
      if (history != null) _history = history;
      if (data != null || history != null) {
        _hasCachedData = true;
        await _persistCache();
      }
    } catch (_) {
      // Keep cached values visible when the API is unavailable.
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> _restoreCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null) return false;
      final cached = jsonDecode(raw) as Map<String, dynamic>;
      final stats = cached['stats'] as Map<String, dynamic>?;
      if (stats != null) _applyStats(stats);
      _history = (cached['history'] as List<dynamic>? ?? [])
          .map((item) => HistoryModel.fromJson(item as Map<String, dynamic>))
          .toList();
      _badges = (cached['badges'] as List<dynamic>? ?? [])
          .map((item) => BadgeModel.fromJson(item as Map<String, dynamic>))
          .toList();
      _hasCachedData = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  void _applyStats(Map<String, dynamic> data) {
    _currentStreak = _asInt(data['current_streak'], _currentStreak);
    _bestStreak = _asInt(data['best_streak'], _bestStreak);
    _alarmsCompleted = _asInt(data['alarms_completed'], _alarmsCompleted);
    _challengesSolved = _asInt(data['challenges_solved'], _challengesSolved);
    _accuracyRate = _asInt(data['accuracy_rate'], _accuracyRate);
    _xp = _asInt(data['xp'], _xp);
    _level = _asInt(data['level'], _level);
    final activity = data['weekly_activity'];
    if (activity is List) {
      _weeklyActivity = activity
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    final badges = data['badges'];
    if (badges is List) {
      _badges = badges
          .whereType<Map>()
          .map((item) => BadgeModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    }
  }

  int _asInt(dynamic value, int fallback) => value is num
      ? value.toInt()
      : int.tryParse(value?.toString() ?? '') ?? fallback;

  Future<void> _persistCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _cacheKey,
        jsonEncode({
          'stats': {
            'current_streak': _currentStreak,
            'best_streak': _bestStreak,
            'alarms_completed': _alarmsCompleted,
            'challenges_solved': _challengesSolved,
            'accuracy_rate': _accuracyRate,
            'xp': _xp,
            'level': _level,
            'weekly_activity': _weeklyActivity,
          },
          'history': _history.map((item) => item.toJson()).toList(),
          'badges': _badges.map((item) => item.toJson()).toList(),
        }),
      );
    } catch (_) {
      // The in-memory cache still works if local persistence fails.
    }
  }

  Future<Map<String, dynamic>> completeChallenge({
    int? alarmId,
    required String alarmTime,
    required String alarmLabel,
    required String challengeType,
    required String difficulty,
    required int timeTakenSeconds,
    required int accuracyPercent,
    required int snoozeCount,
    required String status,
  }) async {
    final result = await _api.completeAlarm(
      alarmId: alarmId,
      alarmTime: alarmTime,
      alarmLabel: alarmLabel,
      challengeType: challengeType,
      difficulty: difficulty,
      timeTakenSeconds: timeTakenSeconds,
      accuracyPercent: accuracyPercent,
      snoozeCount: snoozeCount,
      status: status,
    );

    final user = result['user'] as UserModel?;
    if (user != null) {
      _currentStreak = user.streak;
      _bestStreak = user.bestStreak;
      _xp = user.xp;
      _level = user.level;
    } else {
      // Offline fallback: only increment streak if this is the first completion today
      final todayStr = DateTime.now().toIso8601String().substring(0, 10);
      final alreadyCompletedToday = _history.any(
        (h) => h.completedAt.startsWith(todayStr),
      );
      if (!alreadyCompletedToday) {
        _currentStreak += 1;
        if (_currentStreak > _bestStreak) {
          _bestStreak = _currentStreak;
        }
      }
      _xp += (result['xp_earned'] as int? ?? 40);
      _level = (_xp ~/ 100) + 1;
    }
    _alarmsCompleted += 1;
    _challengesSolved += 1;

    unawaited(_persistCache());
    notifyListeners();
    unawaited(loadStats(forceRefresh: true));

    return result;
  }
}
