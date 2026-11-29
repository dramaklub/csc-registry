import '../appointment_detail.dart';

import 'package:flutter/material.dart';

import '../clinic_client.dart';
import '../appointment_repository.dart';
import '../widgets/clinic_feedback.dart';
import '../widgets/clinic_loader.dart';

class ClinicProfilePage extends StatefulWidget {
  const ClinicProfilePage(
    this.role, {
    super.key,
    this.setup = false,
    this.addDay,
  });
  final String role;
  final bool setup;
  final int? addDay;
  @override
  State<ClinicProfilePage> createState() => _ClinicProfilePageState();
}

class _ClinicProfilePageState extends State<ClinicProfilePage> {
  static const days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  final form = GlobalKey<FormState>();
  final selected = <String>{};
  final hours = <int, List<(int, int)>>{};
  String socialUrl = '';
  String first = '', last = '', course = '', bio = '';
  int? year;
  bool busy = false;
  bool get mentor => widget.role == 'mentor';
  late Future<List<String>> data = load();
  Future<List<String>> load() async {
    final user = db.auth.currentUser!;
    final profile = await db
        .from('users')
        .select(
          'first_name,last_name,course,year_level,bio,specialties,social_url',
        )
        .eq('id', user.id)
        .single();
    first = profile['first_name'];
    last = profile['last_name'];
    if (first.isEmpty && last.isEmpty) {
      first =
          user.userMetadata?['given_name'] as String? ??
          user.userMetadata?['full_name'] as String? ??
          '';
      last = user.userMetadata?['family_name'] as String? ?? '';
    }
    socialUrl = profile['social_url'] ?? '';
    course = profile['course'] ?? '';
    year = profile['year_level'];
    bio = profile['bio'] ?? '';
    if (!mentor) return [];
    selected
      ..clear()
      ..addAll((profile['specialties'] as List).cast<String>());
    final rows = await db
        .from('mentor_weekly_hours')
        .select()
        .eq('mentor_id', user.id)
        .order('start_minute');
    hours.clear();
    for (final row in rows) {
      (hours[row['weekday'] as int] ??= []).add((
        row['start_minute'] as int,
        row['end_minute'] as int,
      ));
    }
    final topics = await AppointmentRepository(db).loadTopics();
    final day = widget.addDay;
    if (day != null && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) pickWindow(day);
      });
    }
    return topics;
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      final details = <String, dynamic>{
        'social_url': socialUrl.trim(),
        'first_name': first,
        'last_name': last,
        'course': course,
        'year_level': year,
        'bio': bio,
        'specialties': selected.toList(),
        'hours': [
          for (final e in hours.entries)
            for (final window in e.value)
              {
                'weekday': e.key,
                'start_minute': window.$1,
                'end_minute': window.$2,
              },
        ],
      };
      await db.rpc(
        'save_clinic_profile',
        params: {'chosen_role': widget.role, 'details': details},
      );
      if (mounted) {
        showClinicToast(context, 'Profile saved.', kind: ToastKind.success);
        Navigator.pop(
          context,
          widget.setup
              ? true
              : EligibleMentor.fromJson({
                  ...details,
                  'id': db.auth.currentUser!.id,
                  'mentor_weekly_hours': details['hours'],
                  'first_name': first.trim(),
                  'last_name': last.trim(),
                }),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => busy = false);
        showClinicToast(
          context,
          'Could not save your profile. Your edits are here to retry.',
        );
      }
    }
  }

  TimeOfDay time(int minutes) =>
      TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  Future<void> pickWindow(int day, [(int, int)? previous]) async {
    final start = await showTimePicker(
      context: context,
      helpText: 'Start time',
      initialTime: time(previous?.$1 ?? 540),
    );
    if (start == null || !mounted) return;
    final from = start.hour * 60 + start.minute;
    final end = await showTimePicker(
      context: context,
      helpText: 'End time',
      initialTime: time(previous?.$2 ?? (from + 60).clamp(0, 1439)),
    );
    if (end == null || !mounted) return;
    final until = end.hour * 60 + end.minute;
    if (until <= from) {
      showClinicToast(context, 'Choose an end time after the start.');
      return;
    }
    final windows = hours[day] ?? [];
    if (windows.any((w) => w != previous && from < w.$2 && until > w.$1)) {
      showClinicToast(
        context,
        'This time overlaps another window on the same day.',
      );
      return;
    }
    setState(() {
      windows.remove(previous);
      windows.add((from, until));
      windows.sort((a, b) => a.$1.compareTo(b.$1));
      hours[day] = windows;
    });
  }

  Widget section(String title, List<Widget> fields) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        for (final field in fields) ...[const SizedBox(height: 12), field],
      ],
    ),
  );
  InputDecoration decoration(String label) => InputDecoration(
    labelText: label,
    filled: true,
    fillColor: const Color(0xFFF3EFF6),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
  );
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      appBar: AppBar(
        title: Text(widget.setup ? 'Set up your profile' : 'Edit profile'),
      ),
      body: SafeArea(
        child: FutureBuilder<List<String>>(
          future: data,
          builder: (context, s) {
            if (s.hasError) {
              return Center(
                child: TextButton(
                  onPressed: () => setState(() => data = load()),
                  child: const Text('Could not load profile · Retry'),
                ),
              );
            }
            if (!s.hasData) return const Center(child: ClinicLoader());
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Form(
                  key: form,
                  child: AbsorbPointer(
                    absorbing: busy,
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Text(
                          mentor ? 'Mentor profile' : 'Mentee profile',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 18),
                        section('About you', [
                          TextFormField(
                            initialValue: first,
                            decoration: decoration('First name'),
                            validator: (v) => (v ?? '').trim().isEmpty
                                ? 'Enter your first name'
                                : null,
                            onChanged: (v) => first = v,
                          ),
                          TextFormField(
                            initialValue: last,
                            decoration: decoration('Last name'),
                            onChanged: (v) => last = v,
                          ),
                          TextFormField(
                            initialValue: bio,
                            maxLines: 2,
                            decoration: decoration('Short bio (optional)'),
                            onChanged: (v) => bio = v,
                          ),
                        ]),
                        section('Contact', [
                          TextFormField(
                            initialValue: socialUrl,
                            keyboardType: TextInputType.url,
                            decoration: decoration(
                              'Public social profile URL (optional)',
                            ),
                            validator: (v) =>
                                (v ?? '').trim().isEmpty ||
                                    publicProfileLink(v!) != null
                                ? null
                                : 'Enter a full https:// profile link.',
                            onChanged: (v) => socialUrl = v,
                          ),
                        ]),
                        section('Studies', [
                          TextFormField(
                            initialValue: course,
                            decoration: decoration('Course or program'),
                            onChanged: (v) => course = v,
                          ),
                          DropdownButtonFormField<int>(
                            initialValue: year,
                            decoration: decoration('Year level'),
                            items: [
                              for (int i = 1; i <= 8; i++)
                                DropdownMenuItem(
                                  value: i,
                                  child: Text('Year $i'),
                                ),
                            ],
                            onChanged: (v) => year = v,
                          ),
                        ]),
                        if (mentor) ...[
                          section('Specialty topics', [
                            const Text(
                              'Choose the topics mentees can request you for. All mentors can receive Other requests.',
                            ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                for (final t in s.data!.where(
                                  (t) => t != 'Other',
                                ))
                                  FilterChip(
                                    label: Text(t),
                                    selected: selected.contains(t),
                                    side: BorderSide.none,
                                    onSelected: (v) => setState(() {
                                      if (v) {
                                        selected.add(t);
                                      } else {
                                        selected.remove(t);
                                      }
                                    }),
                                  ),
                              ],
                            ),
                          ]),
                          section('Weekly availability', [
                            const Text(
                              'Add the times you can mentor each week.',
                            ),
                            for (int d = 1; d <= 7; d++)
                              Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          days[d - 1],
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Add time on ${days[d - 1]}',
                                        icon: const Icon(Icons.add),
                                        onPressed: () => pickWindow(d),
                                      ),
                                    ],
                                  ),
                                  for (final w in hours[d] ?? <(int, int)>[])
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextButton(
                                            onPressed: () => pickWindow(d, w),
                                            child: Text(
                                              [
                                                time(w.$1).format(context),
                                                time(w.$2).format(context),
                                              ].join(' – '),
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Remove time window',
                                          icon: const Icon(Icons.close),
                                          onPressed: () => setState(
                                            () => hours[d]!.remove(w),
                                          ),
                                        ),
                                      ],
                                    ),
                                  if (d < 7) const Divider(height: 1),
                                ],
                              ),
                          ]),
                        ],
                        FilledButton(
                          onPressed: busy ? null : save,
                          child: Text(
                            busy
                                ? 'Saving…'
                                : widget.setup
                                ? 'Finish setup'
                                : 'Save changes',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}
