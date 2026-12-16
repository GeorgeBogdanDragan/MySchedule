import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/occurrence.dart';

class DeviceCalendar {
  final String id;
  final String name;
  final String account;
  final bool writable;
  const DeviceCalendar(this.id, this.name, this.account, this.writable);
}

/// Legătura cu calendarele de pe telefon (inclusiv Google Calendar, sincronizat
/// de Android). Citește evenimentele pentru ecranul Azi și widget și poate
/// scrie orarul într-un calendar ales.
class CalendarService {
  static const _channel = MethodChannel('ro.myschedule/calendar');
  static const _readIdsKey = 'myschedule.calendar.read';
  static const _exportIdKey = 'myschedule.calendar.export';

  Future<bool> hasPermission() async {
    try {
      return await _channel.invokeMethod<bool>('hasPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestPermission() async {
    try {
      return await _channel.invokeMethod<bool>('requestPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<List<DeviceCalendar>> calendars() async {
    final raw = await _channel.invokeListMethod<dynamic>('calendars') ?? [];
    return raw.map((c) {
      final m = Map<String, dynamic>.from(c as Map);
      return DeviceCalendar(
        '${m['id']}',
        m['name'] as String? ?? '',
        m['account'] as String? ?? '',
        m['writable'] as bool? ?? false,
      );
    }).toList();
  }

  Future<List<String>> readIds() async =>
      (await SharedPreferences.getInstance()).getStringList(_readIdsKey) ?? [];

  Future<void> setReadIds(List<String> ids) async =>
      (await SharedPreferences.getInstance()).setStringList(_readIdsKey, ids);

  Future<String?> exportId() async =>
      (await SharedPreferences.getInstance()).getString(_exportIdKey);

  Future<void> setExportId(String? id) async {
    final p = await SharedPreferences.getInstance();
    if (id == null) {
      await p.remove(_exportIdKey);
    } else {
      await p.setString(_exportIdKey, id);
    }
  }

  /// Evenimentele din calendarele alese, între [from] și [to].
  Future<List<Occurrence>> events(DateTime from, DateTime to) async {
    final ids = await readIds();
    if (ids.isEmpty || !await hasPermission()) return [];
    final raw = await _channel.invokeListMethod<dynamic>('events', {
      'start': from.millisecondsSinceEpoch,
      'end': to.millisecondsSinceEpoch,
      'ids': ids,
    }) ?? [];
    final out = <Occurrence>[];
    for (final r in raw) {
      final m = Map<String, dynamic>.from(r as Map);
      final desc = m['description'] as String? ?? '';
      // Nu dublăm orele pe care chiar MySchedule le-a scris în calendar.
      if (desc.contains('[MySchedule]')) continue;
      if (m['allDay'] == true) continue;
      out.add(
        Occurrence(
          key: 'cal:${m['id']}:${m['start']}',
          start: DateTime.fromMillisecondsSinceEpoch((m['start'] as num).toInt()),
          end: DateTime.fromMillisecondsSinceEpoch((m['end'] as num).toInt()),
          title: m['title'] as String? ?? '(fără titlu)',
          typeLabel: 'Calendar',
          group: m['calendarName'] as String? ?? '',
          room: m['location'] as String? ?? '',
          source: OccurrenceSource.calendar,
        ),
      );
    }
    return out;
  }

  /// Scrie aparițiile în calendarul ales (înlocuiește ce a scris înainte).
  Future<int> export(String calendarId, List<Occurrence> items) async {
    if (!await hasPermission()) return 0;
    final list = items
        .where((o) => !o.cancelled && o.source != OccurrenceSource.calendar)
        .map(
          (o) => {
            'title': o.source == OccurrenceSource.special
                ? '${o.typeLabel}: ${o.title}'
                : o.title,
            'start': o.start.millisecondsSinceEpoch,
            'end': o.end.millisecondsSinceEpoch,
            'location': o.room,
            'description':
                '${o.typeLabel}${o.group.isEmpty ? '' : ' · ${o.group}'}\n[MySchedule]',
          },
        )
        .toList();
    return await _channel.invokeMethod<int>('export', {
          'calendarId': calendarId,
          'events': list,
        }) ??
        0;
  }

  Future<void> clearExport(String calendarId) async {
    try {
      await _channel.invokeMethod('clear', {'calendarId': calendarId});
    } catch (_) {}
  }
}
