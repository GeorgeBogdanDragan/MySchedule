import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/class_event.dart';
import '../models/special_event.dart';
import '../services/app_state.dart';
import '../services/schedule_logic.dart';

/// Mută o oră săptămânală (altă zi, alt interval, altă sală) doar o dată.
class ExceptionEditorScreen extends StatefulWidget {
  final AppState state;
  final ClassEvent event;
  final DateTime date;
  final ClassException? existing;
  const ExceptionEditorScreen({
    super.key,
    required this.state,
    required this.event,
    required this.date,
    this.existing,
  });

  @override
  State<ExceptionEditorScreen> createState() => _ExceptionEditorScreenState();
}

class _ExceptionEditorScreenState extends State<ExceptionEditorScreen> {
  late DateTime newDate;
  late int start;
  late int end;
  late final TextEditingController room;
  late final TextEditingController note;

  @override
  void initState() {
    super.initState();
    final x = widget.existing;
    newDate = x?.newDate ?? widget.date;
    start = x?.newStartMinutes ?? widget.event.startMinutes;
    end = x?.newEndMinutes ?? widget.event.endMinutes;
    room = TextEditingController(text: x?.newRoom ?? widget.event.room);
    note = TextEditingController(text: x?.note ?? '');
  }

  @override
  Widget build(BuildContext context) {
    final f = DateFormat('EEEE, d MMMM yyyy', 'ro_RO');
    return Scaffold(
      appBar: AppBar(title: const Text('Modifică doar o dată')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            widget.event.subject,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text('Ora din ${f.format(widget.date)}'),
          const SizedBox(height: 20),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Se ține în ziua'),
            subtitle: Text(f.format(newDate)),
            trailing: const Icon(Icons.calendar_today_outlined),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: newDate,
                firstDate: DateTime(newDate.year - 1),
                lastDate: DateTime(newDate.year + 2),
                locale: const Locale('ro', 'RO'),
              );
              if (d != null) setState(() => newDate = d);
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
          TextField(controller: room, decoration: const InputDecoration(labelText: 'Sala')),
          const SizedBox(height: 16),
          TextField(
            controller: note,
            decoration: const InputDecoration(labelText: 'Observație (ex. recuperare)'),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save_outlined),
            label: const Text('Salvează doar pentru această dată'),
          ),
        ],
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
    if (end <= start) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ora de final trebuie să fie după ora de început.')),
      );
      return;
    }
    await widget.state.saveException(
      ClassException(
        id: widget.existing?.id ?? widget.state.newId(),
        eventId: widget.event.id,
        date: widget.date,
        newDate: dayKey(newDate) == dayKey(widget.date) ? null : newDate,
        newStartMinutes: start,
        newEndMinutes: end,
        newRoom: room.text.trim(),
        note: note.text.trim(),
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }
}
