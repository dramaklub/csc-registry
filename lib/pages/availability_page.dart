import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

typedef Slot = (int, int);
const weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
String slotTime(BuildContext c, int m) =>
    TimeOfDay(hour: m ~/ 60, minute: m % 60).format(c);

class AvailabilityPage extends StatefulWidget {
  const AvailabilityPage(this.initial, {super.key, this.day = 1});
  final Map<int, List<Slot>> initial;
  final int day;
  @override
  State<AvailabilityPage> createState() => _AvailabilityState();
}

class _AvailabilityState extends State<AvailabilityPage> {
  late int day = widget.day;
  late final slots = {
    for (final e in widget.initial.entries) e.key: [...e.value],
  };
  Future<void> edit([Slot? old]) async {
    final result = await showModalBottomSheet<Slot>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) =>
          TimeSlotSheet(day: day, old: old, windows: slots[day] ?? []),
    );
    if (result == null || !mounted) return;
    setState(() {
      final rows = slots.putIfAbsent(day, () => []);
      rows.remove(old);
      rows.add(result);
      rows.sort((a, b) => a.$1.compareTo(b.$1));
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xfffaf9f6),
    appBar: AppBar(title: const Text('Weekly availability')),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FilledButton(
          onPressed: () => Navigator.pop(context, slots),
          child: const Text('Save availability'),
        ),
      ),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Weekly availability',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const Text('Philippine time · UTC+8'),
            const SizedBox(height: 16),
            for (final group in [
              [1, 2, 3, 4],
              [5, 6, 7],
            ])
              Row(
                children: [
                  for (final d in group)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, 62),
                            padding: const EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 2,
                            ),
                            backgroundColor: d == day
                                ? const Color(0xffe4d9f3)
                                : const Color(0xFFF0ECF4),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => setState(() => day = d),
                          child: Column(
                            children: [
                              Text(weekdays[d - 1].substring(0, 3)),
                              Text(
                                (slots[d] ?? []).isEmpty
                                    ? '—'
                                    : '${slots[d]!.length}',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 16),
            Text(
              weekdays[day - 1],
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            if ((slots[day] ?? []).isEmpty)
              const Card(
                elevation: 0,
                color: Color(0xFFF0ECF4),
                child: ListTile(
                  contentPadding: EdgeInsets.all(16),
                  title: Text('No hours yet'),
                  subtitle: Text('Add a time slot when you’re free to mentor.'),
                ),
              ),
            for (final w in slots[day] ?? <Slot>[])
              Card(
                child: ListTile(
                  title: Text(
                    '${slotTime(context, w.$1)} – ${slotTime(context, w.$2)}',
                  ),
                  onTap: () => edit(w),
                  trailing: IconButton(
                    tooltip: 'Remove time slot',
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => slots[day]!.remove(w)),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                backgroundColor: const Color(0xFFF0ECF4),
                foregroundColor: const Color(0xff5b3f91),
              ),
              onPressed: edit,
              icon: const Icon(Icons.add),
              label: const Text('Add time slot'),
            ),
          ],
        ),
      ),
    ),
  );
}

class TimeSlotSheet extends StatefulWidget {
  const TimeSlotSheet({
    super.key,
    required this.day,
    required this.old,
    required this.windows,
  });
  final int day;
  final Slot? old;
  final List<Slot> windows;
  @override
  State<TimeSlotSheet> createState() => _TimeSlotState();
}

class _TimeSlotState extends State<TimeSlotSheet> {
  late final start = widget.old?.$1 ?? (widget.windows.isEmpty ? 540 : 840);
  late final end = widget.old?.$2 ?? (widget.windows.isEmpty ? 660 : 960);
  late final pm = [start >= 720, end >= 720];
  late final fields = [
    for (final m in [start, end]) ...[
      TextEditingController(text: '${(m ~/ 60 + 11) % 12 + 1}'),
      TextEditingController(text: (m % 60).toString().padLeft(2, '0')),
    ],
  ];
  @override
  void dispose() {
    for (final c in fields) {
      c.dispose();
    }
    super.dispose();
  }

  int? value(int i) {
    final h = int.tryParse(fields[i * 2].text),
        m = int.tryParse(fields[i * 2 + 1].text);
    if (h == null || h < 1 || h > 12 || m == null || m > 59) return null;
    return (h % 12 + (pm[i] ? 12 : 0)) * 60 + m;
  }

  Widget number(int i) {
    final hour = i.isEven;
    void step(int delta) {
      final base = int.tryParse(fields[i].text) ?? 0;
      final n = hour ? (base - 1 + delta) % 12 + 1 : (base + delta) % 60;
      setState(() => fields[i].text = n.toString().padLeft(hour ? 1 : 2, '0'));
    }

    return Expanded(
      child: Column(
        children: [
          IconButton(
            tooltip: 'Increase ${hour ? "hour" : "minute"}',
            onPressed: () => step(1),
            icon: const Icon(Icons.expand_less),
          ),
          TextField(
            controller: fields[i],
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(2),
            ],
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              filled: true,
              border: OutlineInputBorder(borderSide: BorderSide.none),
            ),
          ),
          IconButton(
            tooltip: 'Decrease ${hour ? "hour" : "minute"}',
            onPressed: () => step(-1),
            icon: const Icon(Icons.expand_more),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = value(0), b = value(1);
    final error = a == null || b == null
        ? 'Enter a valid time.'
        : b <= a
        ? 'End must be after start.'
        : widget.windows.any((w) => w != widget.old && a < w.$2 && b > w.$1)
        ? 'Overlaps another time slot.'
        : null;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.old == null ? 'Add time slot' : 'Edit time slot',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text('${weekdays[widget.day - 1]} · Philippine time'),
            for (int i = 0; i < 2; i++) ...[
              const SizedBox(height: 12),
              Text(i == 0 ? 'Start' : 'End'),
              Row(
                children: [
                  number(i * 2),
                  const Text(' : '),
                  number(i * 2 + 1),
                  const SizedBox(width: 8),
                  Column(
                    children: [
                      for (final p in [false, true])
                        ChoiceChip(
                          label: Text(p ? 'PM' : 'AM'),
                          selected: pm[i] == p,
                          onSelected: (_) => setState(() => pm[i] = p),
                        ),
                    ],
                  ),
                ],
              ),
            ],
            if (error != null)
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            FilledButton(
              onPressed: error != null
                  ? null
                  : () => Navigator.pop(context, (a!, b!)),
              child: const Text('Save time slot'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}
