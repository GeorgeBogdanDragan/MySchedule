import 'package:flutter/material.dart';
import '../models/class_event.dart';
import '../services/app_state.dart';
import '../services/schedule_logic.dart';
import 'event_editor_screen.dart';

class AllEventsScreen extends StatelessWidget {
  final AppState state;
  const AllEventsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final sorted = [...state.events]
      ..sort(
        (a, b) => a.weekday != b.weekday
            ? a.weekday.compareTo(b.weekday)
            : a.startMinutes.compareTo(b.startMinutes),
      );
    if (sorted.isEmpty) {
      return const Center(child: Text('Nu ai introdus încă nicio oră.'));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      itemCount: sorted.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final e = sorted[i];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 6),
          title: Text(
            e.subject,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            '${_day(e.weekday)} ${ScheduleLogic.hhmm(e.startMinutes)}–${ScheduleLogic.hhmm(e.endMinutes)} • ${e.room}\n${e.specialization} • ${e.studyYear} • ${_pattern(e.weekPattern)}',
          ),
          isThreeLine: true,
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => EventEditorScreen(state: state, existing: e),
            ),
          ),
        );
      },
    );
  }

  String _day(int d) => const [
    'Luni',
    'Marți',
    'Miercuri',
    'Joi',
    'Vineri',
    'Sâmbătă',
    'Duminică',
  ][d - 1];
  String _pattern(WeekPattern p) => switch (p) {
    WeekPattern.every => 'toate',
    WeekPattern.odd => 'impară',
    WeekPattern.even => 'pară',
  };
}
