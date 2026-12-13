import '../widgets/profile_type.dart';

import 'package:flutter/material.dart';
import '../widgets/clinic_backdrop.dart';
import '../widgets/clinic_terms.dart';
import '../widgets/clinic_theme.dart';
import '../widgets/request_sheet.dart';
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
  const AvailabilityPage(
    this.initial, {
    super.key,
    this.day = 1,
    this.setup = false,
  });
  final Map<int, List<Slot>> initial;
  final int day;
  final bool setup;
  @override
  State<AvailabilityPage> createState() => _AvailabilityState();
}

class _AvailabilityState extends State<AvailabilityPage> {
  late int? expandedDay = widget.day;
  bool hasReadTerms = false;
  bool agreedToTerms = false;
  late final slots = {
    for (final e in widget.initial.entries) e.key: [...e.value],
  };
  Future<void> edit(int day, [Slot? old]) async {
    final result = await showRequestSheet<Slot>(
      context,
      (_) => TimeSlotSheet(day: day, old: old, windows: slots[day] ?? []),
      enableDrag: true,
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
  Widget build(BuildContext context) => ClinicBackdrop(
    footerDots: false,
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        toolbarHeight: 48,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: ClinicBrandMark(size: 28),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: widget.setup && !agreedToTerms
                ? null
                : () => Navigator.pop(context, slots),
            child: Text(
              widget.setup
                  ? 'Confirm and proceed to The Registry'
                  : 'Confirm availability',
            ),
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text('Weekly availability', style: ProfileType.title),
              const SizedBox(height: 10),
              const Text('Philippine time · UTC+8'),
              const SizedBox(height: 16),
              for (int day = 1; day <= 7; day++) dayRow(day),
              if (widget.setup) ...[
                const SizedBox(height: 16),
                ClinicTermsConsent(
                  hasRead: hasReadTerms,
                  agreed: agreedToTerms,
                  onOpenedTerms: () => setState(() => hasReadTerms = true),
                  onChanged: (v) => setState(() => agreedToTerms = v),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
  Widget dayRow(int day) {
    final c = ClinicColors.of(context);
    final expanded = expandedDay == day;
    final windows = slots[day] ?? const <Slot>[];
    final count = windows.length;
    return Material(
      color: expanded ? c.surfaceCard : Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            expanded: expanded,
            child: ListTile(
              title: Text(
                weekdays[day - 1],
                style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    count == 0
                        ? '—'
                        : '$count ${count == 1 ? 'slot' : 'slots'}',
                    style: ProfileType.labelOf(context),
                  ),
                  const SizedBox(width: 6),
                  Icon(expanded ? Icons.expand_less : Icons.expand_more),
                ],
              ),
              onTap: () => setState(() => expandedDay = expanded ? null : day),
            ),
          ),
          if (expanded) ...[
            for (final window in windows)
              ListTile(
                contentPadding: const EdgeInsets.only(left: 24, right: 8),
                title: Text(
                  '${slotTime(context, window.$1)} – ${slotTime(context, window.$2)}',
                ),
                onTap: () => edit(day, window),
                trailing: IconButton(
                  tooltip: 'Remove time slot',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => setState(() => slots[day]!.remove(window)),
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: TextButton.icon(
                  onPressed: () => edit(day),
                  icon: const Icon(Icons.add),
                  label: const Text('Add time slot'),
                ),
              ),
            ),
          ] else
            const Divider(height: 1, indent: 16, endIndent: 16),
        ],
      ),
    );
  }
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
            decoration: const InputDecoration(border: InputBorder.none),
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
              style: ProfileType.sectionOf(context),
            ),
            Text(
              '${weekdays[widget.day - 1]} · Philippine time',
              style: TextStyle(color: ClinicColors.of(context).inkMuted),
            ),
            for (int i = 0; i < 2; i++) ...[
              const SizedBox(height: 12),
              Text(
                i == 0 ? 'Start' : 'End',
                style: ProfileType.sectionOf(context),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: ClinicColors.of(context).surfaceSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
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
              ),
            ],
            const SizedBox(height: 16),
            if (error != null)
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            FilledButton(
              onPressed: error != null
                  ? null
                  : () => Navigator.pop(context, (a!, b!)),
              child: Text(
                widget.old == null ? 'Add time slot' : 'Save time slot',
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}
