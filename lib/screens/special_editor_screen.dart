import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/special_event.dart';
import '../services/app_state.dart';
import '../services/schedule_logic.dart';

/// Examen, verificare, colocviu, restanță, consultații, ședință...
class SpecialEditorScreen extends StatefulWidget {
  final AppState state;
  final SpecialEvent? existing;
  final SpecialKind initialKind;
  const SpecialEditorScreen({
    super.key,
    required this.state,
    this.existing,
    this.initialKind = SpecialKind.exam,
  });

  @override
  State<SpecialEditorScreen> createState() => _SpecialEditorScreenState();
}

class _SpecialEditorScreenState extends State<SpecialEditorScreen> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController title;
  late final TextEditingController spec;
  late final TextEditingController year;
  late final TextEditingController room;
  late final TextEditingController notes;
  late DateTime date;
  late int start;
  late int end;
  late SpecialKind kind;
  late ExamRole role;
  late int notify;

  @override
  void initState() {
    super.initState();
    final s = widget.existing;
    title = TextEditingController(text: s?.title ?? '');
    spec = TextEditingController(text: s?.specialization ?? '');
    year = TextEditingController(text: s?.studyYear ?? '');
    room = TextEditingController(text: s?.room ?? '');
    notes = TextEditingController(text: s?.notes ?? '');
    final now = DateTime.now();
    date = s?.date ?? DateTime(now.year, now.month, now.day);
    start = s?.startMinutes ?? 9 * 60;
    end = s?.endMinutes ?? 11 * 60;
    kind = s?.kind ?? widget.initialKind;
    role = s?.role ?? (isEvaluationKindOf(kind) ? ExamRole.titular : ExamRole.none);
    notify = s?.notificationMinutes ?? widget.state.semester.defaultNotificationMinutes;
  }

  @override
  Widget build(BuildContext context) {
    final eval = isEvaluationKindOf(kind);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Activitate nouă' : 'Modifică activitatea'),
        actions: [
          if (widget.existing != null)
            IconButton(
              tooltip: 'Șterge',
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<SpecialKind>(
              initialValue: kind,
              decoration: const InputDecoration(labelText: 'Tip'),
              items: SpecialKind.values
                  .map((k) => DropdownMenuItem(value: k, child: Text(specialKindLabel(k))))
                  .toList(),
              onChanged: (v) => setState(() {
                kind = v!;
                if (!isEvaluationKindOf(kind)) role = ExamRole.none;
                if (isEvaluationKindOf(kind) && role == ExamRole.none) role = ExamRole.titular;
              }),
            ),
            if (eval) ...[
              const SizedBox(height: 16),
              SegmentedButton<ExamRole>(
                segments: const [
                  ButtonSegment(value: ExamRole.titular, label: Text('Titular')),
                  ButtonSegment(value: ExamRole.assistant, label: Text('Asistent')),
                ],
                selected: {role == ExamRole.none ? ExamRole.titular : role},
                onSelectionChanged: (s) => setState(() => role = s.first),
              ),
            ],
            const SizedBox(height: 16),
            TextFormField(
              controller: title,
              decoration: InputDecoration(labelText: eval ? 'Disciplina' : 'Titlu'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Câmp obligatoriu' : null,
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Data'),
              subtitle: Text(DateFormat('EEEE, d MMMM yyyy', 'ro_RO').format(date)),
              trailing: const Icon(Icons.calendar_today_outlined),
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: date,
                  firstDate: DateTime(date.year - 1),
                  lastDate: DateTime(date.year + 2),
                  locale: const Locale('ro', 'RO'),
                );
                if (d != null) setState(() => date = d);
              },
            ),
            Row(
              children: [
                Expanded(child: _time('Începe', start, (v) => setState(() => start = v))),
                const SizedBox(width: 12),
                Expanded(child: _time('Se termină', end, (v) => setState(() => end = v))),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: spec,
                    decoration: const InputDecoration(labelText: 'Specializarea'),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 110,
                  child: TextFormField(
                    controller: year,
                    decoration: const InputDecoration(labelText: 'Anul'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(controller: room, decoration: const InputDecoration(labelText: 'Sala')),
            const SizedBox(height: 16),
            TextFormField(
              controller: notes,
              decoration: const InputDecoration(labelText: 'Observații (comisie, grupă...)'),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              initialValue: notify == 5 ? 5 : (notify == 0 ? 0 : 10),
              decoration: const InputDecoration(labelText: 'Notificare'),
              items: const [
                DropdownMenuItem(value: 10, child: Text('10 minute înainte')),
                DropdownMenuItem(value: 5, child: Text('5 minute înainte')),
                DropdownMenuItem(value: 0, child: Text('Fără notificare')),
              ],
              onChanged: (v) => setState(() => notify = v ?? 10),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Salvează'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _time(String label, int minutes, ValueChanged<int> onChanged) => InkWell(
    onTap: () async {
      final t = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      );
      if (t != null) onChanged(t.hour * 60 + t.minute);
    },
    child: InputDecorator(
      decoration: InputDecoration(labelText: label),
      child: Text(ScheduleLogic.hhmm(minutes)),
    ),
  );

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;
    if (end <= start) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ora de final trebuie să fie după ora de început.')),
      );
      return;
    }
    await widget.state.saveSpecial(
      SpecialEvent(
        id: widget.existing?.id ?? '',
        date: date,
        startMinutes: start,
        endMinutes: end,
        title: title.text.trim(),
        kind: kind,
        role: isEvaluationKindOf(kind) ? role : ExamRole.none,
        specialization: spec.text.trim(),
        studyYear: year.text.trim(),
        room: room.text.trim(),
        notes: notes.text.trim(),
        notificationMinutes: notify,
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    await widget.state.deleteSpecial(widget.existing!.id);
    if (mounted) Navigator.of(context).pop();
  }
}
