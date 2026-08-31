import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/app_state.dart';
import '../services/schedule_logic.dart';
import '../widgets/event_card.dart';
import 'event_editor_screen.dart';

class TodayScreen extends StatelessWidget {
  final AppState state;
  const TodayScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final semesterWeek = ScheduleLogic.semesterWeekStatus(now, state.semester);
    final holiday = ScheduleLogic.holidayForDate(now, state.semester);
    final events = ScheduleLogic.eventsForDate(
      now,
      state.events,
      state.semester,
    );
    final next = events
        .where((e) => e.endMinutes > now.hour * 60 + now.minute)
        .firstOrNull;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        Text(
          DateFormat('EEEE, d MMMM', 'ro_RO').format(now),
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          semesterWeek != null
              ? 'Săptămâna ${semesterWeek.weekNumber} • ${semesterWeek.parityLabel}'
              : 'În afara semestrului',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 20),
        if (next != null) ...[
          Text('URMEAZĂ', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          EventCard(event: next, onTap: () => _edit(context, next)),
          const SizedBox(height: 12),
        ],
        Text(
          holiday != null
              ? 'Zi liberă • ${holiday.name}'
              : events.isEmpty
              ? 'Astăzi nu ai ore.'
              : 'Toate orele de azi',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        ...events.map(
          (e) => EventCard(event: e, onTap: () => _edit(context, e)),
        ),
      ],
    );
  }

  Future<void> _edit(BuildContext context, dynamic event) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EventEditorScreen(state: state, existing: event),
      ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
