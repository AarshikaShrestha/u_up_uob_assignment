import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/alarm_model.dart';

class NativeAlarmService {
  static const _channel = MethodChannel('com.uup.u_up_mobile/alarms');
  static Future<void> Function(String alarmJson)? _alarmFiredHandler;

  static void setAlarmFiredHandler(
    Future<void> Function(String alarmJson)? handler,
  ) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    _alarmFiredHandler = handler;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'alarmFired' && call.arguments is String) {
        await _alarmFiredHandler?.call(call.arguments as String);
      }
    });
  }

  static Future<void> synchronize(List<AlarmModel> alarms) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await _channel.invokeMethod<void>('scheduleAlarms', {
      'alarms': alarms
          .where((alarm) => alarm.id != null)
          .map((alarm) => alarm.toJson())
          .toList(),
    });
  }

  static Future<bool> requestNotificationPermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return true;
    return await _channel.invokeMethod<bool>('requestNotificationPermission') ??
        false;
  }

  static Future<bool> requestExactAlarmPermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return true;
    return await _channel.invokeMethod<bool>('requestExactAlarmPermission') ??
        false;
  }

  static Future<bool> requestFullScreenIntentPermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return true;
    return await _channel.invokeMethod<bool>(
          'requestFullScreenIntentPermission',
        ) ??
        false;
  }

  static Future<void> setReminder(String reminder) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await _channel.invokeMethod<void>('setReminder', {'reminder': reminder});
  }

  static Future<Map<String, String>?> chooseRingtone({
    String? existingUri,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    final selected = await _channel.invokeMapMethod<String, dynamic>(
      'chooseRingtone',
      existingUri == null ? null : {'uri': existingUri},
    );
    if (selected == null) return null;
    return {
      'name': selected['name'] as String? ?? 'Custom ringtone',
      'uri': selected['uri'] as String,
    };
  }

  static Future<void> scheduleSnooze(
    AlarmModel alarm,
    int minutes,
    int snoozeCount,
  ) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await _channel.invokeMethod<void>('scheduleSnooze', {
      'alarm': alarm.toJson(),
      'minutes': minutes,
      'snooze_count': snoozeCount,
    });
  }

  static Future<String?> takePendingAlarm() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    return _channel.invokeMethod<String>('takePendingAlarm');
  }

  static Future<void> stopRinging() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await _channel.invokeMethod<void>('stopRinging');
  }
}
