import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/class_event.dart';
import '../models/occurrence.dart';
import '../models/semester_settings.dart';
import '../models/special_event.dart';
import 'calendar_service.dart';
import 'notification_service.dart';
import 'schedule_logic.dart';
import 'storage_service.dart';
import 'sync_service.dart';
import 'widget_service.dart';

class AppState extends ChangeNotifier {
  final StorageService storage;
  final NotificationService notifications;
  final SyncService sync = SyncService();
  final CalendarService calendar = CalendarService();
  final _uuid = const Uuid();

  AppState({required this.storage, required this.notifications});

  bool loading = true;
  List<ClassEvent> events = [];
  List<SpecialEvent> specials = [];
  List<ClassException> exceptions = [];
  SemesterSettings semester = SemesterSettings.defaults();

  /// Evenimente din calendarul telefonului (următoarele 14 zile).
  List<Occurrence> calendarEvents = [];

  /// Starea sincronizării, afișată în Setări și pe ecranul Azi.
  String syncStatus = '';
  bool syncing = false;
  bool syncOk = false;
  DateTime? lastSync;
  String? syncKey;

  String newId() => _uuid.v4();

  List<Occurrence> occurrencesFor(DateTime day, {bool withCalendar = true}) =>
      ScheduleLogic.occurrencesForDate(
        day,
        events,
        semester,
        specials: specials,
        exceptions: exceptions,
        calendar: withCalendar ? calendarEvents : const [],
      );

  Future<void> load() async {
    semester = await storage.loadSemester();
    events = await storage.loadEvents();
    specials = await storage.loadSpecials();
    exceptions = await storage.loadExceptions();
    loading = false;
    notifyListeners();
    await _refreshCalendar(notify: false);
    await _reschedule();
    syncKey = await sync.getKey();
    lastSync = await sync.lastSync();
    if (syncKey != null && lastSync != null) {
      syncOk = true;
      syncStatus = 'Ultima sincronizare: ${_fmt(lastSync!)}';
    }
    syncNow();
  }

  static String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')} '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  Future<void> _reschedule() async {
    await notifications.rescheduleAll(
      events,
      semester,
      specials: specials,
      exceptions: exceptions,
    );
    await WidgetService.sync(
      events,
      semester,
      specials: specials,
      exceptions: exceptions,
      calendar: calendarEvents,
    );
  }

  /// Citește din nou calendarul telefonului (la pornire și la revenirea în aplicație).
  Future<void> refreshCalendar() async {
    await _refreshCalendar();
    await WidgetService.sync(
      events,
      semester,
      specials: specials,
      exceptions: exceptions,
      calendar: calendarEvents,
    );
  }

  Future<void> _refreshCalendar({bool notify = true}) async {
    try {
      final now = DateTime.now();
      final from = DateTime(now.year, now.month, now.day);
      calendarEvents = await calendar.events(
        from,
        from.add(const Duration(days: 15)),
      );
    } catch (_) {
      calendarEvents = [];
    }
    if (notify) notifyListeners();
  }

  /// Scrie orarul în calendarul ales, dacă exportul e pornit.
  Future<int> exportToCalendar() async {
    final id = await calendar.exportId();
    if (id == null) return 0;
    final now = DateTime.now();
    var d = DateTime(now.year, now.month, now.day);
    final end = ScheduleLogic.horizon(semester, specials);
    final all = <Occurrence>[];
    while (!d.isAfter(end) && all.length < 600) {
      all.addAll(occurrencesFor(d, withCalendar: false));
      d = ScheduleLogic.nextDate(d);
    }
    try {
      return await calendar.export(id, all);
    } catch (_) {
      return 0;
    }
  }

  /// Aduce orarul din cloud sau trimite modificările făcute pe telefon.
  Future<void> syncNow() async {
    final key = await sync.getKey();
    syncKey = key;
    if (key == null || syncing) return;
    syncing = true;
    notifyListeners();
    var changed = false;
    try {
      if (await sync.isDirty()) {
        final stamp = await _push(key);
        await sync.setStamp(stamp);
        await sync.setDirty(false);
      } else {
        final remote = await sync.pull(key);
        if (remote == null) {
          if (events.isNotEmpty || specials.isNotEmpty) {
            await sync.setStamp(await _push(key));
          }
        } else if (remote.updatedAt != await sync.getStamp()) {
          events = remote.events;
          semester = remote.semester;
          specials = remote.specials;
          exceptions = remote.exceptions;
          await storage.saveEvents(events);
          await storage.saveSemester(semester);
          await storage.saveSpecials(specials);
          await storage.saveExceptions(exceptions);
          await sync.setStamp(remote.updatedAt);
          await _reschedule();
          changed = true;
        }
      }
      await sync.markSynced();
      lastSync = DateTime.now();
      syncOk = true;
      syncStatus = 'Sincronizat: ${_fmt(lastSync!)}';
    } catch (e) {
      syncOk = false;
      syncStatus = 'Fără internet: folosesc orarul salvat pe telefon.';
    } finally {
      syncing = false;
      notifyListeners();
    }
    if (changed) await exportToCalendar();
  }

  Future<String> _push(String key) => sync.push(
    key,
    events,
    semester,
    specials: specials,
    exceptions: exceptions,
  );

  /// Leagă telefonul de cheia personală și aduce orarul din cloud.
  Future<void> setSyncKey(String? key) async {
    await sync.setKey(key);
    await sync.setDirty(false);
    syncKey = await sync.getKey();
    syncStatus = syncKey == null ? 'Sincronizarea este oprită.' : '';
    notifyListeners();
    await syncNow();
  }

  // ---------- ore săptămânale ----------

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
      events = [...events, normalized.copyWith(id: newId())];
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
    exceptions = exceptions.where((x) => x.eventId != id).toList();
    await _persistAndReschedule();
  }

  // ---------- excepții (anulată / mutată într-o singură zi) ----------

  Future<void> saveException(ClassException ex) async {
    exceptions = [
      ...exceptions.where(
        (x) => !(x.eventId == ex.eventId && dayKey(x.date) == dayKey(ex.date)),
      ),
      ex,
    ];
    await _persistAndReschedule();
  }

  Future<void> removeException(String eventId, DateTime date) async {
    exceptions = exceptions
        .where((x) => !(x.eventId == eventId && dayKey(x.date) == dayKey(date)))
        .toList();
    await _persistAndReschedule();
  }

  // ---------- examene, verificări și alte activități ----------

  Future<void> saveSpecial(SpecialEvent s) async {
    final withId = s.id.isEmpty ? s.copyWith(id: newId()) : s;
    specials = [...specials.where((x) => x.id != withId.id), withId]
      ..sort((a, b) {
        final c = a.date.compareTo(b.date);
        return c != 0 ? c : a.startMinutes.compareTo(b.startMinutes);
      });
    await _persistAndReschedule();
  }

  Future<void> deleteSpecial(String id) async {
    specials = specials.where((x) => x.id != id).toList();
    await _persistAndReschedule();
  }

  Future<void> updateSemester(SemesterSettings value) async {
    semester = value.copyWith(
      defaultNotificationMinutes: normalizeNotificationMinutes(
        value.defaultNotificationMinutes,
      ),
    );
    await storage.saveSemester(semester);
    await _reschedule();
    notifyListeners();
    await _markChanged();
  }

  Future<void> _persistAndReschedule() async {
    await storage.saveEvents(events);
    await storage.saveSpecials(specials);
    await storage.saveExceptions(exceptions);
    await _reschedule();
    notifyListeners();
    await _markChanged();
  }

  Future<void> _markChanged() async {
    exportToCalendar();
    if (await sync.getKey() == null) return;
    await sync.setDirty(true);
    await syncNow();
  }
}
