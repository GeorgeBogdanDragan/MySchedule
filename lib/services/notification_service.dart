import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../models/class_event.dart';
import '../models/semester_settings.dart';
import '../models/occurrence.dart';
import '../models/special_event.dart';
import 'schedule_logic.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Future<void> initialize({bool requestPermission = true}) async {
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Europe/Bucharest'));
    }

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await _plugin.initialize(settings: settings);

    if (!requestPermission) return;
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  Future<void> rescheduleAll(
    List<ClassEvent> events,
    SemesterSettings semester, {
    List<SpecialEvent> specials = const [],
    List<ClassException> exceptions = const [],
  }) async {
    await _plugin.cancelAll();
    final now = DateTime.now();
    var d = ScheduleLogic.dateOnly(now);
    final start = ScheduleLogic.dateOnly(semester.startDate);
    if (d.isBefore(start)) d = start;
    final end = ScheduleLogic.horizon(semester, specials);
    var count = 0;
    // Android permite cel mult ~500 alarme programate; păstrăm o marjă.
    while (!d.isAfter(end) && count < 400) {
      for (final o in ScheduleLogic.occurrencesForDate(
        d,
        events,
        semester,
        specials: specials,
        exceptions: exceptions,
      )) {
        if (o.cancelled || o.source == OccurrenceSource.calendar) continue;
        final minutes = normalizeNotificationMinutes(o.notificationMinutes);
        if (minutes == 0) continue;
        final notifyAt = o.start.subtract(Duration(minutes: minutes));
        if (!notifyAt.isAfter(now)) continue;
        await _scheduleOne(o, notifyAt, minutes);
        count++;
      }
      d = ScheduleLogic.nextDate(d);
    }
  }

  Future<void> _scheduleOne(
    Occurrence o,
    DateTime notifyAt,
    int minutes,
  ) async {
    final scheduled = tz.TZDateTime(
      tz.local,
      notifyAt.year,
      notifyAt.month,
      notifyAt.day,
      notifyAt.hour,
      notifyAt.minute,
    );
    final prefix = o.source == OccurrenceSource.special ? '${o.typeLabel}: ' : '';
    await _plugin.zonedSchedule(
      id: _stableId(o.key),
      title: 'În $minutes minute: $prefix${o.title}',
      body: [
        ScheduleLogic.hhmm(o.start.hour * 60 + o.start.minute),
        if (o.room.isNotEmpty) o.room,
        if (o.group.isNotEmpty) o.group,
        if (o.moved) 'mutată',
      ].join(' • '),
      scheduledDate: scheduled,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'myschedule_classes',
          'Ore',
          channelDescription: 'Alerte înainte de ore',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: o.key,
    );
  }

  int _stableId(String input) {
    var hash = 0x811c9dc5;
    for (final unit in input.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }
}
