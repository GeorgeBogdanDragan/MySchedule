import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/app_state.dart';
import '../services/schedule_logic.dart';
import '../widgets/occurrence_widgets.dart';

class WeekScreen extends StatefulWidget {
  final AppState state;
  const WeekScreen({super.key, required this.state});

  @override
  State<WeekScreen> createState() => _WeekScreenState();
}

class _WeekScreenState extends State<WeekScreen> {
  late DateTime anchor;
  @override
  void initState() {
    super.initState();
    anchor = DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final monday = ScheduleLogic.mondayOf(anchor);
    final semesterWeek = ScheduleLogic.semesterWeekStatus(
      anchor,
      widget.state.semester,
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: [
              IconButton(
                onPressed: () => setState(
                  () => anchor = anchor.subtract(const Duration(days: 7)),
                ),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      semesterWeek == null
                          ? 'În afara semestrului'
                          : 'Săptămâna ${semesterWeek.weekNumber} • ${semesterWeek.parityLabel}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${DateFormat('d MMM', 'ro_RO').format(monday)} – ${DateFormat('d MMM', 'ro_RO').format(monday.add(const Duration(days: 4)))}',
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => setState(
                  () => anchor = anchor.add(const Duration(days: 7)),
                ),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              for (var i = 0; i < 7; i++)
                ..._day(context, monday.add(Duration(days: i)), i),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _day(BuildContext context, DateTime date, int i) {
    final list = widget.state.occurrencesFor(date);
    final holiday = ScheduleLogic.holidayForDate(date, widget.state.semester);
    if (i >= 5 && list.isEmpty) return [];
    final isToday = ScheduleLogic.dateOnly(DateTime.now()) == date;
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 6),
        child: Text(
          DateFormat('EEEE, d MMMM', 'ro_RO').format(date),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: isToday ? msPurple : null,
          ),
        ),
      ),
      if (list.isEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(holiday == null ? 'Liber' : 'Zi liberă · ${holiday.name}'),
        ),
      ...list.map(
        (o) => OccurrenceTile(
          o: o,
          onTap: () async {
            await showOccurrenceActions(context, widget.state, o);
            if (mounted) setState(() {});
          },
        ),
      ),
    ];
  }
}
