import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/class_event.dart';
import '../models/semester_settings.dart';

class StorageService {
  static const _eventsKey = 'myschedule.events.v1';
  static const _semesterKey = 'myschedule.semester.v1';

  Future<List<ClassEvent>> loadEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_eventsKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => ClassEvent.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> saveEvents(List<ClassEvent> events) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _eventsKey,
      jsonEncode(events.map((e) => e.toJson()).toList()),
    );
  }

  Future<SemesterSettings> loadSemester() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_semesterKey);
    if (raw == null || raw.isEmpty) return SemesterSettings.defaults();
    return SemesterSettings.fromJson(
      Map<String, dynamic>.from(jsonDecode(raw) as Map),
    );
  }

  Future<void> saveSemester(SemesterSettings semester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_semesterKey, jsonEncode(semester.toJson()));
  }
}
