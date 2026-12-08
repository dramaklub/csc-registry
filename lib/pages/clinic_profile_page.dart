import '../widgets/profile_type.dart';
import 'availability_page.dart';

import 'package:flutter_svg/flutter_svg.dart';

import '../appointment_detail.dart';

import 'package:flutter/material.dart';
import '../widgets/clinic_backdrop.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../clinic_client.dart';
import '../profile_options.dart';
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
  final form = GlobalKey<FormState>();
  final selected = <String>{};
  final hours = <int, List<(int, int)>>{};
  String? photoUrl;
  String socialUrl = '', originalLink = '';
  String first = '', last = '', course = '', bio = '';
  int? year;
  bool busy = false;
  late bool expertiseOpen = widget.setup;
  bool get mentor => widget.role == 'mentor';
  late Future<List<String>> data = load();
  Future<List<String>> load() async {
    final user = db.auth.currentUser!;
    final profile = await db
        .from('users')
        .select(
          'first_name,last_name,course,year_level,bio,specialties,social_url,photo_url',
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
    photoUrl = profile['photo_url'];
    socialUrl = profile['social_url'] ?? '';
    originalLink = socialUrl;
    course = profile['course'] ?? '';
    year = profile['year_level'];
    bio = profile['bio'] ?? '';
    if (!mentor) return [];
    selected
      ..clear()
      ..addAll(
        (profile['specialties'] as List).cast<String>().map(expertiseKey),
      );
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
    final day = widget.addDay;
    if (day != null && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) editAvailability(day);
      });
    }
    return {...expertiseOptions.keys, ...selected}.toList();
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
                  'photo_url': photoUrl,
                  'id': db.auth.currentUser!.id,
                  'mentor_weekly_hours': details['hours'],
                  'first_name': first.trim(),
                  'last_name': last.trim(),
                }),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => busy = false);
        showClinicToast(
          context,
          error is PostgrestException && error.message == 'Unknown specialty'
              ? 'A selected expertise is missing from the clinic’s topic list. Your edits are still here.'
              : 'Could not save your profile. Your edits are here to retry.',
        );
      }
    }
  }

  bool availabilityReviewed = false;
  Future<void> editAvailability([int day = 1]) async {
    final result = await Navigator.push<Map<int, List<Slot>>>(
      context,
      MaterialPageRoute(builder: (_) => AvailabilityPage(hours, day: day)),
    );
    if (result != null && mounted) {
      setState(() {
        hours
          ..clear()
          ..addAll(result);
        availabilityReviewed = true;
      });
    }
  }

  Widget fieldPair(Widget firstField, Widget secondField) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 300 ||
          MediaQuery.textScalerOf(context).scale(16) > 21) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [firstField, const SizedBox(height: 12), secondField],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: firstField),
          const SizedBox(width: 12),
          Expanded(child: secondField),
        ],
      );
    },
  );

  Widget labeledField(String label, Widget field) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: ProfileType.label),
      const SizedBox(height: 8),
      field,
    ],
  );
  Widget section(String title, List<Widget> fields) => Container(
    margin: const EdgeInsets.only(bottom: 24),
    padding: const EdgeInsets.only(bottom: 20),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Color(0xffe6e1ea))),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: ProfileType.section),
        for (final field in fields) ...[const SizedBox(height: 12), field],
      ],
    ),
  );
  InputDecoration decoration(String label) => InputDecoration(
    semanticCounterText: label,
    alignLabelWithHint: true,
    floatingLabelBehavior: FloatingLabelBehavior.always,
    contentPadding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
    filled: true,
    fillColor: const Color(0xfff0edf3),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xffdfd7e7)),
    ),
  );
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: ClinicBackdrop(
      footerDots: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: SvgPicture.asset(
                'assets/mentee_home/brand.svg',
                width: 32,
                height: 32,
              ),
            ),
          ],
          toolbarHeight: 48,
        ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: busy
                ? null
                : () {
                    if (form.currentState?.validate() != true) return;
                    if (widget.setup && mentor && !availabilityReviewed) {
                      editAvailability();
                    } else {
                      save();
                    }
                  },
            child: Text(
              busy
                  ? 'Saving…'
                  : widget.setup && mentor && !availabilityReviewed
                  ? 'Continue to availability'
                  : widget.setup
                  ? 'Save profile'
                  : 'Save changes',
            ),
          ),
        ),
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
                          widget.setup ? 'Set up your profile' : 'Edit profile',
                          style: ProfileType.title,
                        ),
                        const Divider(height: 36),
                        section('Personal info', [
                          fieldPair(
                            labeledField(
                              'First name',
                              TextFormField(
                                initialValue: first,
                                decoration: decoration('First name'),
                                validator: (v) => (v ?? '').trim().isEmpty
                                    ? 'Enter your first name'
                                    : null,
                                onChanged: (v) => first = v,
                              ),
                            ),
                            labeledField(
                              'Last name',
                              TextFormField(
                                initialValue: last,
                                decoration: decoration('Last name'),
                                onChanged: (v) => last = v,
                              ),
                            ),
                          ),
                          labeledField(
                            'Short bio (optional)',
                            TextFormField(
                              initialValue: bio,
                              maxLines: 2,
                              decoration: decoration('Short bio (optional)'),
                              onChanged: (v) => bio = v,
                            ),
                          ),
                        ]),
                        section('Studies', [
                          labeledField(
                            'Course or program',
                            TextFormField(
                              initialValue: course,
                              decoration: decoration('Course or program'),
                              onChanged: (v) => course = v,
                            ),
                          ),
                          labeledField(
                            'Year level',
                            DropdownButtonFormField<int>(
                              initialValue: year?.clamp(1, 5),
                              decoration: decoration('Year level'),
                              items: [
                                for (int i = 1; i <= 5; i++)
                                  DropdownMenuItem(
                                    value: i,
                                    child: Text(yearLabel(i)),
                                  ),
                              ],
                              onChanged: (v) => year = v,
                            ),
                          ),
                        ]),
                        section('Links', [
                          labeledField(
                            'GitHub link',
                            TextFormField(
                              initialValue: socialUrl,
                              keyboardType: TextInputType.url,
                              decoration: decoration('GitHub Link'),
                              validator: (v) =>
                                  (v ?? '').trim().isEmpty ||
                                      v!.trim() == originalLink ||
                                      (publicProfileLink(v)?.host
                                                  .toLowerCase() ==
                                              'github.com' &&
                                          publicProfileLink(v)!.pathSegments
                                              .any((s) => s.isNotEmpty))
                                  ? null
                                  : 'Enter a GitHub link, such as https://github.com/username.',
                              onChanged: (v) => socialUrl = v,
                            ),
                          ),
                        ]),
                        if (mentor) ...[
                          ExpansionTile(
                            key: const PageStorageKey('profile-expertise'),
                            initiallyExpanded: widget.setup,
                            onExpansionChanged: (open) =>
                                setState(() => expertiseOpen = open),
                            tilePadding: EdgeInsets.zero,
                            expandedAlignment: Alignment.centerLeft,
                            childrenPadding: const EdgeInsets.only(bottom: 16),
                            title: const Text(
                              'Expertise',
                              style: ProfileType.section,
                            ),
                            subtitle: expertiseOpen
                                ? null
                                : Text(
                                    selected.isEmpty
                                        ? 'No specialties selected'
                                        : selected
                                              .map(
                                                (key) =>
                                                    expertiseOptions[key] ??
                                                    key,
                                              )
                                              .join(' · '),
                                  ),
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  for (final t in s.data!.where(
                                    (t) => t != 'Other',
                                  ))
                                    FilterChip(
                                      label: Text(expertiseOptions[t] ?? t),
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
                            ],
                          ),
                          if (!widget.setup || availabilityReviewed)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text(
                                'Weekly availability',
                                style: ProfileType.section,
                              ),
                              subtitle: Text(
                                '${hours.values.fold<int>(0, (n, w) => n + w.length)} time slots · Philippine time',
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: editAvailability,
                            ),
                        ],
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
    ),
  );
}
