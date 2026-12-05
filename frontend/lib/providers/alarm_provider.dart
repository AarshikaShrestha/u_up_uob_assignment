import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/alarm_model.dart';
import '../services/api_service.dart';
import '../services/audio_service.dart';
import '../services/native_alarm_service.dart';

class AlarmProvider extends ChangeNotifier {
  final ApiService _api = ApiService();
  final AudioService _audio = AudioService();

  List<AlarmModel> _alarms = [];
  bool _isLoading = false;
  AlarmModel? _activeRingingAlarm;
  int _currentSnoozeCount = 0;
  DateTime? _snoozeUntil;
  Timer? _tickerTimer;
  bool _cacheRestored = false;
  bool _didAttemptNetworkLoad = false;
  Future<void>? _loadFuture;

  List<AlarmModel> get alarms => _alarms;
  bool get isLoading => _isLoading;
  AlarmModel? get activeRingingAlarm => _activeRingingAlarm;
  bool get isRinging => _activeRingingAlarm != null;
  int get currentSnoozeCount => _currentSnoozeCount;

  AlarmProvider() {
    NativeAlarmService.setAlarmFiredHandler(_handleNativeAlarm);
    _startTicker();
  }

  @override
  void dispose() {
    _tickerTimer?.cancel();
    NativeAlarmService.setAlarmFiredHandler(null);
    super.dispose();
  }

  void _startTicker() {
    _tickerTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _checkAlarmTime();
    });
  }

  void _checkAlarmTime() {
    // Android's AlarmManager receiver is the single source of scheduled alarm
    // events on this platform. Running the Dart minute timer too can start a
    // second ringtone at the same time.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) return;
    if (_activeRingingAlarm != null) return; // already ringing

    final now = DateTime.now();

    // Check if currently snoozed and snooze time elapsed
    if (_snoozeUntil != null) {
      if (now.isAfter(_snoozeUntil!)) {
        _snoozeUntil = null;
        if (_cachedRingingAlarm != null) {
          triggerAlarm(_cachedRingingAlarm!, isResumingSnooze: true);
        }
      }
      return;
    }

    final currentDay = DateFormat('E').format(now); // "Mon", "Tue", etc.
    final currentTimeStr = DateFormat('hh:mm a').format(now); // "07:00 AM"

    for (final alarm in _alarms) {
      if (!alarm.isEnabled) continue;

      // Check day repeat
      bool dayMatches = false;
      if (alarm.repeatDays.contains('Daily') ||
          alarm.repeatDays.contains('All')) {
        dayMatches = true;
      } else if (alarm.repeatDays.contains(currentDay)) {
        dayMatches = true;
      }

      if (dayMatches &&
          _normalizeTime(alarm.time) == _normalizeTime(currentTimeStr)) {
        // Prevent re-triggering in same minute
        if (_lastTriggeredAlarmId != alarm.id ||
            _lastTriggerMinute != now.minute) {
          _lastTriggeredAlarmId = alarm.id;
          _lastTriggerMinute = now.minute;
          triggerAlarm(alarm);
          break;
        }
      }
    }
  }

  int? _lastTriggeredAlarmId;
  int? _lastTriggerMinute;
  AlarmModel? _cachedRingingAlarm;

  String _normalizeTime(String t) {
    return t.trim().replaceAll(' ', '').toUpperCase();
  }

  // Next upcoming active alarm for header card
  AlarmModel? get nextAlarm {
    final enabled = _alarms.where((a) => a.isEnabled).toList();
    if (enabled.isEmpty) return null;
    return enabled.first;
  }

  String get nextAlarmCountdown {
    final next = nextAlarm;
    if (next == null) return 'No active alarms';
    return '${next.repeatDays} • Active';
  }

  Future<void> loadAlarms({bool forceRefresh = false}) async {
    final inFlight = _loadFuture;
    if (inFlight != null) return inFlight;

    final load = _loadAlarms(forceRefresh: forceRefresh);
    _loadFuture = load;
    try {
      await load;
    } finally {
      _loadFuture = null;
    }
  }

  Future<void> _loadAlarms({required bool forceRefresh}) async {
    try {
      if (!_cacheRestored) {
        _cacheRestored = true;
        final restored = await _restoreCachedAlarms();
        if (restored) notifyListeners();
      }

      // A full-screen alarm can cold-start the app. Handle its saved copy
      // before any network request so ringing also works offline.
      final pendingAlarmJson = await NativeAlarmService.takePendingAlarm();
      if (pendingAlarmJson != null && _activeRingingAlarm == null) {
        await _handleNativeAlarm(pendingAlarmJson);
      }

      if (_didAttemptNetworkLoad && !forceRefresh) return;
      _didAttemptNetworkLoad = true;
      _isLoading = _alarms.isEmpty;
      notifyListeners();

      final remoteAlarms = await _api.getAlarms();
      if (remoteAlarms == null) return;

      final merged = <int, AlarmModel>{
        for (final alarm in remoteAlarms)
          if (alarm.id != null) alarm.id!: alarm,
        for (final alarm in _alarms)
          if (alarm.id != null) alarm.id!: alarm,
      };
      _alarms = merged.values.toList()
        ..sort((a, b) => (a.id ?? 0).compareTo(b.id ?? 0));
      await _persistAlarms();
      await _synchronizeNativeAlarms();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> _restoreCachedAlarms() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedJson = prefs.getString('cached_alarms');
      if (cachedJson == null) return false;
      _alarms = (jsonDecode(cachedJson) as List)
          .map((item) => AlarmModel.fromJson(item as Map<String, dynamic>))
          .toList();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _handleNativeAlarm(String alarmJson) async {
    // AlarmReceiver stores a copy for cold starts and also sends a live event
    // when the app is already running. Consume that copy here so reopening the
    // dashboard after challenge completion cannot replay the same alarm.
    await NativeAlarmService.takePendingAlarm();
    final alarmData = jsonDecode(alarmJson) as Map<String, dynamic>;
    final alarm = AlarmModel.fromJson(alarmData);
    if (_activeRingingAlarm?.id == alarm.id) return;
    final matchingAlarms = _alarms.where((item) => item.id == alarm.id);
    _currentSnoozeCount = alarmData['snooze_count'] is int
        ? alarmData['snooze_count'] as int
        : _currentSnoozeCount;
    triggerAlarm(
      matchingAlarms.isEmpty ? alarm : matchingAlarms.first,
      isResumingSnooze: _currentSnoozeCount > 0,
      fromNativeAlarm: true,
    );
  }

  Future<void> addAlarm(AlarmModel alarm) async {
    final created = await _api.createAlarm(alarm);
    if (created != null) {
      _alarms.add(alarm.copyWith(id: created.id));
      await _persistAlarms();
      await _synchronizeNativeAlarms();
      notifyListeners();
    }
  }

  Future<void> updateAlarm(AlarmModel alarm) async {
    final updated = await _api.updateAlarm(alarm);
    if (updated != null) {
      final idx = _alarms.indexWhere((a) => a.id == updated.id);
      if (idx != -1) {
        _alarms[idx] = alarm.copyWith(id: updated.id);
        await _persistAlarms();
        notifyListeners();
        await _synchronizeNativeAlarms();
      }
    }
  }

  Future<void> toggleAlarm(int id) async {
    final idx = _alarms.indexWhere((a) => a.id == id);
    if (idx != -1) {
      final current = _alarms[idx];
      final newStatus = !current.isEnabled;
      _alarms[idx] = current.copyWith(isEnabled: newStatus);
      await _persistAlarms();
      notifyListeners();
      await _synchronizeNativeAlarms();
      await _api.toggleAlarm(id);
    }
  }

  Future<void> deleteAlarm(int id) async {
    _alarms.removeWhere((a) => a.id == id);
    await _persistAlarms();
    notifyListeners();
    await _synchronizeNativeAlarms();
    await _api.deleteAlarm(id);
  }

  Future<void> _persistAlarms() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'cached_alarms',
      jsonEncode(_alarms.map((alarm) => alarm.toJson()).toList()),
    );
  }

  Future<void> _synchronizeNativeAlarms() async {
    try {
      await NativeAlarmService.synchronize(_alarms);
    } catch (_) {
      // Keep local alarm edits usable when Android permissions are unavailable.
      // Scheduling is retried when alarms are loaded after permission is granted.
    }
  }

  void triggerAlarm(
    AlarmModel alarm, {
    bool isResumingSnooze = false,
    bool fromNativeAlarm = false,
  }) {
    _activeRingingAlarm = alarm;
    _cachedRingingAlarm = alarm;
    if (!isResumingSnooze) {
      _currentSnoozeCount = 0;
    }
    if (fromNativeAlarm) {
      unawaited(_audio.stopAlarmRingtone());
    } else {
      _audio.startAlarmRingtone(
        sound: alarm.sound,
        soundUri: alarm.soundUri,
        volume: alarm.volume,
      );
    }
    notifyListeners();
  }

  bool canSnooze() {
    if (_activeRingingAlarm == null) return false;
    return _currentSnoozeCount < _activeRingingAlarm!.snoozeLimit;
  }

  int get snoozesRemaining {
    if (_activeRingingAlarm == null) return 0;
    return (_activeRingingAlarm!.snoozeLimit - _currentSnoozeCount).clamp(
      0,
      99,
    );
  }

  Future<void> snoozeActiveAlarm() async {
    if (!canSnooze()) return;

    final alarm = _activeRingingAlarm!;
    final durationMins = alarm.snoozeDurationMinutes;
    final nextSnoozeCount = _currentSnoozeCount + 1;
    await NativeAlarmService.scheduleSnooze(
      alarm,
      durationMins,
      nextSnoozeCount,
    );
    await NativeAlarmService.stopRinging();
    _currentSnoozeCount = nextSnoozeCount;
    _snoozeUntil = DateTime.now().add(Duration(minutes: durationMins));
    _activeRingingAlarm = null;
    _audio.stopAlarmRingtone();
    notifyListeners();
  }

  void dismissActiveAlarm() {
    _activeRingingAlarm = null;
    _cachedRingingAlarm = null;
    _snoozeUntil = null;
    _currentSnoozeCount = 0;
    unawaited(NativeAlarmService.stopRinging());
    _audio.stopAlarmRingtone();
    notifyListeners();
  }
}
