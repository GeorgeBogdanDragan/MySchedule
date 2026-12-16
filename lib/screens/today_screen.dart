import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/occurrence.dart';
import '../services/app_state.dart';
import '../services/schedule_logic.dart';
import '../widgets/occurrence_widgets.dart';

class TodayScreen extends StatefulWidget {
  final AppState state;
  const TodayScreen({super.key, required this.state});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  bool showPast = false;

  /// Prima apariție de după [after], în următoarele 30 de zile.
  Occurrence? _nextAfter(DateTime after) {
    var d = ScheduleLogic.nextDate(ScheduleLogic.dateOnly(after));
    for (var i = 0; i < 30; i++) {
      final list = widget.state.occurrencesFor(d).where((o) => !o.cancelled).toList();
      if (list.isNotEmpty) return list.first;
      d = ScheduleLogic.nextDate(d);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = DateTime.now();
    final week = ScheduleLogic.semesterWeekStatus(now, state.semester);
    final holiday = ScheduleLogic.holidayForDate(now, state.semester);
    final all = state.occurrencesFor(now);
    final active = all.where((o) => !o.cancelled).toList();
    final past = all.where((o) => !o.end.isAfter(now) && !o.cancelled).toList();
    final current = active.where((o) => !o.start.isAfter(now) && o.end.isAfter(now)).toList();
    final upcoming = active.where((o) => o.start.isAfter(now)).toList();
    final cancelled = all.where((o) => o.cancelled).toList();
    final hero = current.isNotEmpty ? current.first : (upcoming.isNotEmpty ? upcoming.first : null);
    final rest = [...current.skip(hero != null && current.isNotEmpty ? 1 : 0), ...upcoming]
        .where((o) => o != hero)
        .toList();
    final tomorrowFirst = hero == null ? _nextAfter(now) : null;

    String? emptyText;
    if (hero == null) {
      if (holiday != null) {
        emptyText = 'Zi liberă · ${holiday.name}';
      } else if (week == null && active.isEmpty) {
        emptyText = 'În afara semestrului.';
      } else if (active.isEmpty) {
        emptyText = 'Nicio oră azi.';
      } else {
        emptyText = 'Gata pe azi.';
      }
    }

    void open(Occurrence o) => showOccurrenceActions(context, state, o);

    return RefreshIndicator(
      onRefresh: () async {
        await state.syncNow();
        await state.refreshCalendar();
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  DateFormat('EEEE, d MMMM', 'ro_RO').format(now),
                  style: theme.textTheme.titleMedium?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
              if (state.syncKey != null) _SyncChip(state: state),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            week != null
                ? 'Săptămâna ${week.weekNumber} · ${week.parityLabel}'
                : (holiday != null ? 'Vacanță' : 'În afara semestrului'),
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: msPurple,
            ),
          ),
          if (holiday != null && hero != null) ...[
            const SizedBox(height: 8),
            _Banner(text: 'Zi liberă · ${holiday.name}'),
          ],
          const SizedBox(height: 16),
          if (hero != null)
            HeroCard(o: hero, now: now, onTap: () => open(hero))
          else ...[
            _Banner(text: emptyText ?? ''),
            if (tomorrowFirst != null) ...[
              const SizedBox(height: 12),
              HeroCard(o: tomorrowFirst, now: now, onTap: () => open(tomorrowFirst)),
            ],
          ],
          if (rest.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('MAI DEPARTE AZI', style: _label(scheme)),
            const SizedBox(height: 8),
            ...rest.map((o) => OccurrenceTile(o: o, onTap: () => open(o))),
          ],
          if (cancelled.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...cancelled.map((o) => OccurrenceTile(o: o, onTap: () => open(o))),
          ],
          if (past.isNotEmpty) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => setState(() => showPast = !showPast),
              icon: Icon(showPast ? Icons.expand_less : Icons.expand_more),
              label: Text(
                past.length == 1 ? '1 activitate terminată azi' : '${past.length} activități terminate azi',
              ),
            ),
            if (showPast) ...past.map((o) => OccurrenceTile(o: o, dimmed: true, onTap: () => open(o))),
          ],
          ..._upcomingEvaluations(context, now),
        ],
      ),
    );
  }

  /// Examenele și verificările din următoarele 14 zile, ca să nu te prindă nepregătit.
  List<Widget> _upcomingEvaluations(BuildContext context, DateTime now) {
    final today = ScheduleLogic.dateOnly(now);
    final soon = widget.state.specials
        .where((s) =>
            Occurrence.isEvaluationKind(s.kind) &&
            s.date.isAfter(today) &&
            s.date.isBefore(today.add(const Duration(days: 15))))
        .toList();
    if (soon.isEmpty) return [];
    final scheme = Theme.of(context).colorScheme;
    return [
      const SizedBox(height: 20),
      Text('EXAMENE ȘI VERIFICĂRI ÎN CURÂND', style: _label(scheme)),
      const SizedBox(height: 8),
      ...soon.map((s) {
        final o = widget.state.occurrencesFor(s.date, withCalendar: false).firstWhere(
              (x) => x.special?.id == s.id,
            );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 4),
              child: Text(
                DateFormat('EEEE, d MMMM', 'ro_RO').format(s.date),
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant, fontWeight: FontWeight.w700),
              ),
            ),
            OccurrenceTile(o: o, onTap: () => showOccurrenceActions(context, widget.state, o)),
          ],
        );
      }),
    ];
  }

  TextStyle _label(ColorScheme s) => TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.6,
    color: s.onSurfaceVariant,
  );
}

class _Banner extends StatelessWidget {
  final String text;
  const _Banner({required this.text});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: msPurple.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
  );
}

class _SyncChip extends StatelessWidget {
  final AppState state;
  const _SyncChip({required this.state});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    String text;
    if (state.syncing) {
      text = 'Se sincronizează…';
    } else if (!state.syncOk) {
      text = 'Offline';
    } else {
      final m = state.lastSync == null ? 0 : DateTime.now().difference(state.lastSync!).inMinutes;
      text = m < 1 ? 'Sincronizat acum' : (m < 60 ? 'Sincronizat acum $m min' : 'Sincronizat acum ${m ~/ 60} h');
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          state.syncOk ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
          size: 16,
          color: scheme.onSurfaceVariant,
        ),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
