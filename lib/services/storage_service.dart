import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/class_event.dart';
import '../models/semester_settings.dart';
import '../models/special_event.dart';

class StorageService {
  static const _eventsKey = 'myschedule.events.v1';
  static const _semesterKey = 'myschedule.semester.v1';
  static const _specialsKey = 'myschedule.specials.v1';
  static const _exceptionsKey = 'myschedule.exceptions.v1';

  Future<List<SpecialEvent>> loadSpecials() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_specialsKey);
    if (raw == null || raw.isEmpty) return [];
    return (jsonDecode(raw) as List<dynamic>)
        .map((e) => SpecialEvent.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> saveSpecials(List<SpecialEvent> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _specialsKey,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<ClassException>> loadExceptions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_exceptionsKey);
    if (raw == null || raw.isEmpty) return [];
    return (jsonDecode(raw) as List<dynamic>)
        .map(
          (e) => ClassException.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  Future<void> saveExceptions(List<ClassException> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _exceptionsKey,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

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
