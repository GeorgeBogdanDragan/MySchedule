import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/class_event.dart';
import '../models/semester_settings.dart';
import 'notification_service.dart';
import 'schedule_logic.dart';
import 'storage_service.dart';
import 'widget_service.dart';

class AppState extends ChangeNotifier {
  final StorageService storage;
  final NotificationService notifications;
  final _uuid = const Uuid();

  AppState({required this.storage, required this.notifications});

  bool loading = true;
  List<ClassEvent> events = [];
  SemesterSettings semester = SemesterSettings.defaults();

  Future<void> load() async {
    semester = await storage.loadSemester();
    events = await storage.loadEvents();
    loading = false;
    notifyListeners();
    await notifications.rescheduleAll(events, semester);
    await WidgetService.sync(events, semester);
  }

  Future<String?> saveEvent(ClassEvent event, {String? editingId}) async {
    final normalized = event.copyWith(
      notificationMinutes: normalizeNotificationMinutes(
        event.notificationMinutes,
      ),
    );
    if (ScheduleLogic.conflicts(normalized, events, ignoreId: editingId)) {
      return 'Conflict: există deja o activitate care se suprapune în aceeași zi și paritate.';
    }
    if (editingId == null) {
      events = [...events, normalized.copyWith(id: _uuid.v4())];
    } else {
      events = events
          .map(
            (e) => e.id == editingId ? normalized.copyWith(id: editingId) : e,
          )
          .toList();
    }
    await _persistAndReschedule();
    return null;
  }

  Future<void> deleteEvent(String id) async {
    events = events.where((e) => e.id != id).toList();
    await _persistAndReschedule();
  }

  Future<void> updateSemester(SemesterSettings value) async {
    semester = value.copyWith(
      defaultNotificationMinutes: normalizeNotificationMinutes(
        value.defaultNotificationMinutes,
      ),
    );
    await storage.saveSemester(semester);
    await notifications.rescheduleAll(events, semester);
    await WidgetService.sync(events, semester);
    notifyListeners();
  }

  Future<void> _persistAndReschedule() async {
    await storage.saveEvents(events);
    await notifications.rescheduleAll(events, semester);
    await WidgetService.sync(events, semester);
    notifyListeners();
  }
}
