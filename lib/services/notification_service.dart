import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../models/class_event.dart';
import '../models/semester_settings.dart';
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
    SemesterSettings semester,
  ) async {
    await _plugin.cancelAll();
    final now = DateTime.now();
    final start = ScheduleLogic.dateOnly(semester.startDate);
    final end = ScheduleLogic.dateOnly(semester.endDate);

    for (final event in events.where(
      (e) => e.notificationEnabled && e.notificationMinutes > 0,
    )) {
      var d = start;
      while (!d.isAfter(end)) {
        if (ScheduleLogic.occursOn(event, d, semester)) {
          final classStart = ScheduleLogic.eventDateTime(d, event.startMinutes);
          final minutes = normalizeNotificationMinutes(
            event.notificationMinutes,
          );
          if (minutes == 0) continue;
          final notifyAt = classStart.subtract(Duration(minutes: minutes));
          if (notifyAt.isAfter(now)) {
            await _scheduleOne(event, notifyAt, d, minutes);
          }
        }
        d = ScheduleLogic.nextDate(d);
      }
    }
  }

  Future<void> _scheduleOne(
    ClassEvent event,
    DateTime notifyAt,
    DateTime classDate,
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

    await _plugin.zonedSchedule(
      id: _stableId('${event.id}-${classDate.toIso8601String()}'),
      title: 'În $minutes minute: ${event.subject}',
      body:
          '${ScheduleLogic.hhmm(event.startMinutes)} • ${event.room} • ${event.specialization} ${event.studyYear}',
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
      payload: event.id,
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
