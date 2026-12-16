import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/class_event.dart';
import '../models/semester_settings.dart';
import 'notification_service.dart';
import 'schedule_logic.dart';
import 'storage_service.dart';
import 'sync_service.dart';
import 'widget_service.dart';

class AppState extends ChangeNotifier {
  final StorageService storage;
  final NotificationService notifications;
  final _uuid = const Uuid();

  final SyncService sync = SyncService();

  AppState({required this.storage, required this.notifications});

  /// Starea sincronizării, afișată în Setări.
  String syncStatus = '';
  bool syncing = false;
  String? syncKey;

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
    syncKey = await sync.getKey();
    final last = await sync.lastSync();
    if (syncKey != null && last != null) {
      syncStatus = 'Ultima sincronizare: ${_fmt(last)}';
    }
    syncNow();
  }

  static String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')} '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  /// Aduce orarul din cloud sau trimite modificările făcute pe telefon.
  Future<void> syncNow() async {
    final key = await sync.getKey();
    syncKey = key;
    if (key == null || syncing) return;
    syncing = true;
    notifyListeners();
    try {
      if (await sync.isDirty()) {
        final stamp = await sync.push(key, events, semester);
        await sync.setStamp(stamp);
        await sync.setDirty(false);
      } else {
        final remote = await sync.pull(key);
        if (remote == null) {
          // Primul telefon legat la cheie: urcă orarul existent.
          if (events.isNotEmpty) {
            final stamp = await sync.push(key, events, semester);
            await sync.setStamp(stamp);
          }
        } else if (remote.updatedAt != await sync.getStamp()) {
          events = remote.events;
          semester = remote.semester;
          await storage.saveEvents(events);
          await storage.saveSemester(semester);
          await sync.setStamp(remote.updatedAt);
          await notifications.rescheduleAll(events, semester);
          await WidgetService.sync(events, semester);
        }
      }
      await sync.markSynced();
      syncStatus = 'Sincronizat: ${_fmt(DateTime.now())}';
    } catch (e) {
      syncStatus = 'Nu s-a putut sincroniza (internet?). Reîncerc mai târziu.';
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  /// Leagă telefonul de cheia personală și aduce orarul din cloud.
  Future<void> setSyncKey(String? key) async {
    await sync.setKey(key);
    await sync.setDirty(false);
    syncKey = await sync.getKey();
    syncStatus = syncKey == null ? 'Sincronizarea este oprită.' : '';
    notifyListeners();
    await syncNow();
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
    await _markChanged();
  }

  Future<void> _persistAndReschedule() async {
    await storage.saveEvents(events);
    await notifications.rescheduleAll(events, semester);
    await WidgetService.sync(events, semester);
    notifyListeners();
    await _markChanged();
  }

  Future<void> _markChanged() async {
    if (await sync.getKey() == null) return;
    await sync.setDirty(true);
    await syncNow();
  }
}
