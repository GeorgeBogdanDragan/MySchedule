import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/class_event.dart';
import '../models/special_event.dart';
import '../widgets/occurrence_widgets.dart';
import 'special_editor_screen.dart';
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
    final today = ScheduleLogic.dateOnly(DateTime.now());
    final specials = state.specials.where((s) => !s.date.isBefore(today)).toList();
    final pastSpecials = state.specials.where((s) => s.date.isBefore(today)).length;
    if (sorted.isEmpty && state.specials.isEmpty) {
      return const Center(child: Text('Nu ai introdus încă nicio oră.'));
    }
    final head = Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: [
        if (specials.isNotEmpty) ...[
          Text('Examene, verificări și alte activități', style: head),
          const SizedBox(height: 4),
          ...specials.map(
            (sp) => ListTile(
              contentPadding: const EdgeInsets.symmetric(vertical: 4),
              leading: Icon(
                isEvaluationKindOf(sp.kind) ? Icons.assignment_turned_in_outlined : Icons.event_note_outlined,
                color: isEvaluationKindOf(sp.kind) ? msExam : msPurple,
              ),
              title: Text(sp.title, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                '${DateFormat('EEE d MMM', 'ro_RO').format(sp.date)} · ${ScheduleLogic.hhmm(sp.startMinutes)}–${ScheduleLogic.hhmm(sp.endMinutes)}'
                '${sp.room.isEmpty ? '' : ' · ${sp.room}'}\n'
                '${specialKindLabel(sp.kind)}${sp.role == ExamRole.none ? '' : ' · ${examRoleLabel(sp.role)}'}'
                '${sp.specialization.isEmpty ? '' : ' · ${sp.specialization} ${sp.studyYear}'}',
              ),
              isThreeLine: true,
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => SpecialEditorScreen(state: state, existing: sp)),
              ),
            ),
          ),
          if (pastSpecials > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('Plus $pastSpecials activități trecute.'),
            ),
          const Divider(height: 28),
        ],
        Text('Orarul săptămânal', style: head),
        const SizedBox(height: 4),
        if (sorted.isEmpty) const Text('Nu ai introdus încă nicio oră săptămânală.'),
        ...sorted.map(
          (e) => ListTile(
            contentPadding: const EdgeInsets.symmetric(vertical: 6),
            title: Text(e.subject, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(
              '${_day(e.weekday)} ${ScheduleLogic.hhmm(e.startMinutes)}–${ScheduleLogic.hhmm(e.endMinutes)} • ${e.room}\n${e.specialization} • ${e.studyYear} • ${_pattern(e.weekPattern)}',
            ),
            isThreeLine: true,
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => EventEditorScreen(state: state, existing: e)),
            ),
          ),
        ),
      ],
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
