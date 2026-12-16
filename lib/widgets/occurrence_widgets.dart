import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/occurrence.dart';
import '../models/special_event.dart';
import '../screens/event_editor_screen.dart';
import '../screens/exception_editor_screen.dart';
import '../screens/special_editor_screen.dart';
import '../services/app_state.dart';
import '../services/schedule_logic.dart';

/// Mov MySchedule, puțin mai închis decât cel vechi, ca textul alb să aibă contrast.
const msPurple = Color(0xFF6A3DE8);
const msExam = Color(0xFFB4261A);
const msCalendar = Color(0xFF00796B);

String hm(DateTime d) => ScheduleLogic.hhmm(d.hour * 60 + d.minute);

Color accentFor(Occurrence o) => switch (o.source) {
  OccurrenceSource.special =>
    o.special != null && isEvaluationKindOf(o.special!.kind) ? msExam : msPurple,
  OccurrenceSource.calendar => msCalendar,
  OccurrenceSource.weekly => msPurple,
};

/// Cardul mare cu ora curentă sau următoarea.
class HeroCard extends StatelessWidget {
  final Occurrence o;
  final DateTime now;
  final VoidCallback? onTap;
  const HeroCard({super.key, required this.o, required this.now, this.onTap});

  @override
  Widget build(BuildContext context) {
    final running = !o.start.isAfter(now) && o.end.isAfter(now);
    final total = o.end.difference(o.start).inSeconds;
    final done = now.difference(o.start).inSeconds;
    final progress = running && total > 0 ? (done / total).clamp(0.0, 1.0) : 0.0;
    final left = o.end.difference(now).inMinutes;
    final today = ScheduleLogic.dateOnly(now);
    final day = ScheduleLogic.dateOnly(o.start);
    final when = running
        ? 'ACUM · MAI SUNT $left MIN'
        : day == today
        ? 'URMEAZĂ · AZI LA ${hm(o.start)}'
        : day == ScheduleLogic.nextDate(today)
        ? 'URMEAZĂ · MÂINE LA ${hm(o.start)}'
        : 'URMEAZĂ · ${DateFormat('EEEE d MMM', 'ro_RO').format(o.start).toUpperCase()}';
    final bg = accentFor(o);
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: DefaultTextStyle(
            style: const TextStyle(color: Colors.white),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  when,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  o.title,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  [o.typeLabel, if (o.group.isNotEmpty) o.group].join(' · '),
                  style: const TextStyle(fontSize: 14),
                ),
                if (o.moved)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'Mutată doar azi',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${hm(o.start)}–${hm(o.end)}',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (o.room.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          o.room,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                  ],
                ),
                if (running) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      color: Colors.white,
                      backgroundColor: Colors.white.withValues(alpha: 0.28),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Un rând din listă: ora, titlul, tipul, sala.
class OccurrenceTile extends StatelessWidget {
  final Occurrence o;
  final VoidCallback? onTap;
  final bool dimmed;
  const OccurrenceTile({super.key, required this.o, this.onTap, this.dimmed = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = accentFor(o);
    final strike = o.cancelled
        ? const TextStyle(decoration: TextDecoration.lineThrough)
        : const TextStyle();
    final sub = [
      o.typeLabel,
      if (o.group.isNotEmpty) o.group,
      if (o.room.isNotEmpty) o.room,
    ].join(' · ');
    return Opacity(
      opacity: dimmed || o.cancelled ? 0.55 : 1,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 58,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hm(o.start),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: accent,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          hm(o.end),
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          o.title,
                          style: strike.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          sub,
                          style: TextStyle(
                            fontSize: 13,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (o.cancelled || o.moved)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              o.cancelled ? 'Anulată' : 'Modificată doar în această zi',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: o.cancelled ? msExam : accent,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ce se poate face cu o apariție atinsă în listă.
Future<void> showOccurrenceActions(
  BuildContext context,
  AppState state,
  Occurrence o,
) async {
  if (o.source == OccurrenceSource.calendar) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Din calendarul „${o.group}”. Se modifică în Google Calendar.')),
    );
    return;
  }
  if (o.source == OccurrenceSource.special) {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SpecialEditorScreen(state: state, existing: o.special),
      ),
    );
    return;
  }
  final e = o.event!;
  final originalDay = o.exception?.date ?? ScheduleLogic.dateOnly(o.start);
  final dayText = DateFormat('d MMMM', 'ro_RO').format(originalDay);
  final choice = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text(e.subject, style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text('${o.typeLabel} · ${hm(o.start)}–${hm(o.end)} · $dayText'),
          ),
          ListTile(
            leading: const Icon(Icons.event_repeat),
            title: const Text('Modifică ora în toate săptămânile'),
            onTap: () => Navigator.pop(ctx, 'series'),
          ),
          ListTile(
            leading: const Icon(Icons.edit_calendar_outlined),
            title: Text('Mută sau schimbă sala doar pe $dayText'),
            onTap: () => Navigator.pop(ctx, 'move'),
          ),
          if (!o.cancelled)
            ListTile(
              leading: const Icon(Icons.event_busy_outlined),
              title: Text('Anulează doar pe $dayText'),
              onTap: () => Navigator.pop(ctx, 'cancel'),
            ),
          if (o.exception != null)
            ListTile(
              leading: const Icon(Icons.undo),
              title: const Text('Revino la orarul obișnuit'),
              onTap: () => Navigator.pop(ctx, 'restore'),
            ),
        ],
      ),
    ),
  );
  if (!context.mounted || choice == null) return;
  switch (choice) {
    case 'series':
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => EventEditorScreen(state: state, existing: e)),
      );
    case 'move':
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ExceptionEditorScreen(
            state: state,
            event: e,
            date: originalDay,
            existing: o.exception,
          ),
        ),
      );
    case 'cancel':
      await state.saveException(
        ClassException(id: state.newId(), eventId: e.id, date: originalDay, cancelled: true),
      );
    case 'restore':
      await state.removeException(e.id, originalDay);
  }
}
