import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/class_event.dart';
import '../models/semester_settings.dart';
import '../models/special_event.dart';

/// Orarul complet, așa cum se păstrează în cloud.
class ScheduleSnapshot {
  final List<ClassEvent> events;
  final SemesterSettings semester;
  final List<SpecialEvent> specials;
  final List<ClassException> exceptions;
  final String updatedAt;

  const ScheduleSnapshot({
    required this.events,
    required this.semester,
    this.specials = const [],
    this.exceptions = const [],
    required this.updatedAt,
  });
}

/// Sincronizare cu Supabase. Orarul stă într-un singur rând, protejat de
/// cheia personală de sincronizare; cheia publică de mai jos nu dă acces
/// direct la tabel, ci doar la funcțiile ms_get / ms_put.
class SyncService {
  static const supabaseUrl = 'https://tcecucvltfjdxhujktoe.supabase.co';
  static const supabaseKey = 'sb_publishable_x5W6k3dpGs-pOVTniKk0cQ_D9ahCknI';

  static const _syncKey = 'myschedule.sync.key';
  static const _stampKey = 'myschedule.sync.stamp';
  static const _dirtyKey = 'myschedule.sync.dirty';
  static const _lastKey = 'myschedule.sync.last';

  Future<String?> getKey() async {
    final prefs = await SharedPreferences.getInstance();
    final k = prefs.getString(_syncKey);
    return (k == null || k.trim().isEmpty) ? null : k.trim();
  }

  Future<void> setKey(String? key) async {
    final prefs = await SharedPreferences.getInstance();
    if (key == null || key.trim().isEmpty) {
      await prefs.remove(_syncKey);
    } else {
      await prefs.setString(_syncKey, key.trim());
    }
    await prefs.remove(_stampKey);
  }

  Future<String?> getStamp() async =>
      (await SharedPreferences.getInstance()).getString(_stampKey);

  Future<void> setStamp(String stamp) async =>
      (await SharedPreferences.getInstance()).setString(_stampKey, stamp);

  Future<bool> isDirty() async =>
      (await SharedPreferences.getInstance()).getBool(_dirtyKey) ?? false;

  Future<void> setDirty(bool value) async =>
      (await SharedPreferences.getInstance()).setBool(_dirtyKey, value);

  Future<DateTime?> lastSync() async {
    final raw = (await SharedPreferences.getInstance()).getString(_lastKey);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  Future<void> markSynced() async => (await SharedPreferences.getInstance())
      .setString(_lastKey, DateTime.now().toIso8601String());

  Map<String, String> get _headers => const {
    'apikey': supabaseKey,
    'Authorization': 'Bearer $supabaseKey',
    'Content-Type': 'application/json',
  };

  /// Citește orarul din cloud. Întoarce null dacă nu există încă nimic salvat.
  Future<ScheduleSnapshot?> pull(String key) async {
    final r = await http
        .post(
          Uri.parse('$supabaseUrl/rest/v1/rpc/ms_get'),
          headers: _headers,
          body: jsonEncode({'k': key}),
        )
        .timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) {
      throw Exception('Serverul a răspuns ${r.statusCode}');
    }
    final body = jsonDecode(utf8.decode(r.bodyBytes));
    if (body == null) return null;
    final map = Map<String, dynamic>.from(body as Map);
    final data = map['data'];
    if (data == null) return null;
    final d = Map<String, dynamic>.from(data as Map);
    return ScheduleSnapshot(
      events: (d['events'] as List<dynamic>? ?? const [])
          .map((e) => ClassEvent.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      semester: d['semester'] == null
          ? SemesterSettings.defaults()
          : SemesterSettings.fromJson(
              Map<String, dynamic>.from(d['semester'] as Map),
            ),
      specials: (d['specials'] as List<dynamic>? ?? const [])
          .map((e) => SpecialEvent.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      exceptions: (d['exceptions'] as List<dynamic>? ?? const [])
          .map(
            (e) => ClassException.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      updatedAt: map['updated_at'] as String? ?? '',
    );
  }

  /// Trimite orarul în cloud și întoarce marca de timp a salvării.
  Future<String> push(
    String key,
    List<ClassEvent> events,
    SemesterSettings semester, {
    List<SpecialEvent> specials = const [],
    List<ClassException> exceptions = const [],
  }) async {
    final r = await http
        .post(
          Uri.parse('$supabaseUrl/rest/v1/rpc/ms_put'),
          headers: _headers,
          body: jsonEncode({
            'k': key,
            'd': {
              'version': 1,
              'events': events.map((e) => e.toJson()).toList(),
              'semester': semester.toJson(),
              'specials': specials.map((e) => e.toJson()).toList(),
              'exceptions': exceptions.map((e) => e.toJson()).toList(),
            },
          }),
        )
        .timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) {
      throw Exception('Serverul a răspuns ${r.statusCode}');
    }
    final body = jsonDecode(utf8.decode(r.bodyBytes));
    return body is String ? body : DateTime.now().toUtc().toIso8601String();
  }
}
