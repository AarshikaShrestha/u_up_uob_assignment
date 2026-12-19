import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../models/alarm_model.dart';
import '../models/history_model.dart';
import '../models/badge_model.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  // For a physical Android phone, use this computer's Wi-Fi IPv4 address.
  // Override with --dart-define=API_BASE_URL=http://<computer-ip>:5000/api.
  String get baseUrl {
    const configuredUrl = String.fromEnvironment('API_BASE_URL');
    final configuredHost = Uri.tryParse(configuredUrl)?.host;
    final isAndroidLoopback =
        defaultTargetPlatform == TargetPlatform.android &&
        (configuredHost == 'localhost' ||
            configuredHost == '127.0.0.1' ||
            configuredHost == '::1');
    if (configuredUrl.isNotEmpty && !isAndroidLoopback) return configuredUrl;

    if (kIsWeb) return 'https://fja3c2kbhd.apps.bot-hosting.cloud/api';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'https://fja3c2kbhd.apps.bot-hosting.cloud/api';
    }
    return 'https://fja3c2kbhd.apps.bot-hosting.cloud/api';
  }

  String? _token;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
  }

  Future<void> setToken(String? token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    if (token != null) {
      await prefs.setString('auth_token', token);
    } else {
      await prefs.remove('auth_token');
    }
  }

  String? get token => _token;

  Map<String, String> get _headers {
    final headers = {'Content-Type': 'application/json'};
    if (_token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  // --- AUTH ---

  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data['success'] == true) {
        await setToken(data['token']);
        return {'success': true, 'user': UserModel.fromJson(data['user'])};
      }
      return {'success': false, 'message': data['message'] ?? 'Login failed'};
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> register(
    String name,
    String email,
    String password,
  ) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'name': name,
              'email': email,
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(res.body);
      if (res.statusCode == 201 && data['success'] == true) {
        await setToken(data['token']);
        return {'success': true, 'user': UserModel.fromJson(data['user'])};
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Registration failed',
      };
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<UserModel?> getMe() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/auth/me'), headers: _headers)
          .timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return UserModel.fromJson(data['user']);
      }
    } catch (_) {}
    return null;
  }

  // --- ALARMS ---

  Future<List<AlarmModel>?> getAlarms() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/alarms'), headers: _headers)
          .timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = (data['alarms'] as List)
            .map((a) => AlarmModel.fromJson(a))
            .toList();
        return list;
      }
    } catch (_) {}

    return null;
  }

  Future<AlarmModel?> createAlarm(AlarmModel alarm) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/alarms'),
            headers: _headers,
            body: jsonEncode(alarm.toJson()),
          )
          .timeout(const Duration(seconds: 3));
      if (res.statusCode == 201) {
        final data = jsonDecode(res.body);
        return AlarmModel.fromJson(data['alarm']);
      }
    } catch (_) {}
    return alarm.copyWith(id: DateTime.now().millisecondsSinceEpoch);
  }

  Future<AlarmModel?> updateAlarm(AlarmModel alarm) async {
    try {
      final res = await http
          .put(
            Uri.parse('$baseUrl/alarms/${alarm.id}'),
            headers: _headers,
            body: jsonEncode(alarm.toJson()),
          )
          .timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return AlarmModel.fromJson(data['alarm']);
      }
    } catch (_) {}
    return alarm;
  }

  Future<bool> toggleAlarm(int id) async {
    try {
      final res = await http
          .patch(Uri.parse('$baseUrl/alarms/$id/toggle'), headers: _headers)
          .timeout(const Duration(seconds: 3));
      return res.statusCode == 200;
    } catch (_) {
      return true;
    }
  }

  Future<bool> deleteAlarm(int id) async {
    try {
      final res = await http
          .delete(Uri.parse('$baseUrl/alarms/$id'), headers: _headers)
          .timeout(const Duration(seconds: 3));
      return res.statusCode == 200;
    } catch (_) {
      return true;
    }
  }

  // --- STATS & COMPLETION ---

  Future<Map<String, dynamic>> completeAlarm({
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
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/stats/complete'),
            headers: _headers,
            body: jsonEncode({
              'alarm_id': alarmId,
              'alarm_time': alarmTime,
              'alarm_label': alarmLabel,
              'challenge_type': challengeType,
              'difficulty': difficulty,
              'time_taken_seconds': timeTakenSeconds,
              'accuracy_percent': accuracyPercent,
              'snooze_count': snoozeCount,
              'status': status,
              'client_date': DateTime.now().toIso8601String().substring(0, 10),
            }),
          )
          .timeout(const Duration(seconds: 4));

      if (res.statusCode == 201) {
        final data = jsonDecode(res.body);
        return {
          'success': true,
          'xp_earned': data['xp_earned'],
          'user': UserModel.fromJson(data['user']),
          'new_badges': (data['new_badges'] as List)
              .map((b) => BadgeModel.fromJson(b))
              .toList(),
        };
      }
    } catch (_) {}

    return {
      'success': true,
      'xp_earned':
          40 + (difficulty == 'Hard' ? 15 : 0) + (snoozeCount == 0 ? 15 : 0),
      'user': null,
      'new_badges': <BadgeModel>[],
    };
  }

  Future<List<HistoryModel>?> getHistory() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/stats/history'), headers: _headers)
          .timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return (data['history'] as List)
            .map((h) => HistoryModel.fromJson(h))
            .toList();
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> getStats() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/stats/stats'), headers: _headers)
          .timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        return jsonDecode(res.body)['stats'];
      }
    } catch (_) {}

    return null;
  }
}
