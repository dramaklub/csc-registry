import '../widgets/profile_type.dart';
import 'availability_page.dart';

import '../appointment_detail.dart';

import 'package:flutter/material.dart';
import '../widgets/clinic_backdrop.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../clinic_client.dart';
import '../profile_options.dart';
import '../widgets/clinic_feedback.dart';
import '../widgets/clinic_loader.dart';
import '../widgets/clinic_terms.dart';
import '../widgets/clinic_theme.dart';
import '../widgets/request_sheet.dart';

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
  final linkControllers = <TextEditingController>[];
  String? photoUrl;
  String first = '', last = '', course = '', bio = '';
  String contactEmail = '', contactNumber = '';
  int? year;
  bool busy = false;
  late bool expertiseOpen = widget.setup;
  bool get mentor => widget.role == 'mentor';
  late Future<List<String>> data = load();

  @override
  void dispose() {
    for (final c in linkControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _setLinkControllers(List<String> values) {
    for (final c in linkControllers) {
      c.dispose();
    }
    linkControllers
      ..clear()
      ..addAll(
        values.isEmpty
            ? [TextEditingController()]
            : values.take(4).map((v) => TextEditingController(text: v)),
      );
  }

  Future<List<String>> load() async {
    final user = db.auth.currentUser!;
    const fullSelect =
        'first_name,last_name,course,year_level,bio,specialties,social_url,social_links,contact_email,contact_number,photo_url';
    const legacySelect =
        'first_name,last_name,course,year_level,bio,specialties,social_url,photo_url';
    Map<String, dynamic> profile;
    try {
      profile = Map<String, dynamic>.from(
        await db.from('users').select(fullSelect).eq('id', user.id).single(),
      );
    } on PostgrestException catch (error) {
      if (error.code != '42703') rethrow;
      profile = Map<String, dynamic>.from(
        await db.from('users').select(legacySelect).eq('id', user.id).single(),
      );
    }

    final savedFirst = (profile['first_name'] as String? ?? '').trim();
    final savedLast = (profile['last_name'] as String? ?? '').trim();
    if (widget.setup || (savedFirst.isEmpty && savedLast.isEmpty)) {
      final (f, l) = splitGoogleName(
        user.userMetadata,
        existingFirst: savedFirst,
        existingLast: savedLast,
      );
      first = f;
      last = l;
    } else {
      first = savedFirst;
      last = savedLast;
    }

    photoUrl = (profile['photo_url'] as String?)?.trim();
    if (photoUrl == null || photoUrl!.isEmpty) {
      photoUrl = googlePhotoUrl(user.userMetadata);
    }

    final existingLinks = <String>[];
    if (profile['social_links'] is List) {
      for (final item in profile['social_links'] as List) {
        if (item is String && item.trim().isNotEmpty) {
          existingLinks.add(item.trim());
        }
      }
    }
    final legacySingle = (profile['social_url'] as String? ?? '').trim();
    if (legacySingle.isNotEmpty && !existingLinks.contains(legacySingle)) {
      existingLinks.add(legacySingle);
    }
    _setLinkControllers(existingLinks);

    contactEmail = (profile['contact_email'] as String? ?? '').trim();
    if (widget.setup && contactEmail.isEmpty) {
      contactEmail = (user.email ?? '').trim();
    }
    contactNumber = (profile['contact_number'] as String? ?? '').trim();
    course = (profile['course'] as String? ?? '').trim();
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
      final normalizedLinks = <String>[];
      for (final controller in linkControllers) {
        final link = normalizeProfileLink(controller.text);
        if (link.isNotEmpty && !normalizedLinks.contains(link)) {
          normalizedLinks.add(link);
        }
      }
      final details = <String, dynamic>{
        'social_url': normalizedLinks.firstOrNull ?? '',
        'social_links': normalizedLinks,
        'contact_email': contactEmail.trim(),
        'contact_number': contactNumber.trim(),
        if (photoUrl != null && photoUrl!.isNotEmpty) 'photo_url': photoUrl,
        'first_name': first.trim(),
        'last_name': last.trim(),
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
  bool hasReadTerms = false;
  bool agreedToTerms = false;
  Future<void> editAvailability([int day = 1]) async {
    final finishingMentorSetup =
        widget.setup && mentor && !availabilityReviewed;
    final result = await Navigator.push<Map<int, List<Slot>>>(
      context,
      MaterialPageRoute(
        builder: (_) => AvailabilityPage(
          hours,
          day: day,
          setup: finishingMentorSetup,
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        hours
          ..clear()
          ..addAll(result);
        availabilityReviewed = true;
        if (finishingMentorSetup) {
          hasReadTerms = true;
          agreedToTerms = true;
        }
      });
      if (finishingMentorSetup) {
        await save();
      }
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
      Text(label, style: ProfileType.labelOf(context)),
      const SizedBox(height: 8),
      field,
    ],
  );
  Widget section(String title, List<Widget> fields) => Container(
    margin: const EdgeInsets.only(bottom: 24),
    padding: const EdgeInsets.only(bottom: 20),
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(color: ClinicColors.of(context).divider),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: ProfileType.sectionOf(context)),
        for (final field in fields) ...[const SizedBox(height: 12), field],
      ],
    ),
  );
  InputDecoration decoration(String label) {
    final c = ClinicColors.of(context);
    return InputDecoration(
      semanticCounterText: label,
      alignLabelWithHint: true,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      contentPadding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      filled: true,
      fillColor: c.surfaceSoft,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c.divider),
      ),
    );
  }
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
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: 12),
              child: ClinicBrandMark(size: 32),
            ),
          ],
          toolbarHeight: 48,
        ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed:
                busy ||
                    (widget.setup &&
                        (!mentor || availabilityReviewed) &&
                        !agreedToTerms)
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
                  ? 'Proceed to The Registry'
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
                            _ClinicSelectField<String>(
                              title: 'Select your course',
                              placeholder: 'Choose course',
                              value: course.isEmpty ? null : course,
                              options: [
                                for (final option in courseOptions)
                                  (option, option),
                                if (course.isNotEmpty &&
                                    !courseOptions.contains(course))
                                  (course, course),
                              ],
                              onChanged: (v) =>
                                  setState(() => course = v ?? ''),
                            ),
                          ),
                          labeledField(
                            'Year level',
                            _ClinicSelectField<int>(
                              title: 'Select your year level',
                              placeholder: 'Choose year level',
                              value: year?.clamp(1, 5),
                              options: [
                                for (int i = 1; i <= 5; i++) (i, yearLabel(i)),
                              ],
                              onChanged: (v) => setState(() => year = v),
                            ),
                          ),
                        ]),
                        section('Contact & links', [
                          labeledField(
                            'Contact email (optional)',
                            TextFormField(
                              initialValue: contactEmail,
                              keyboardType: TextInputType.emailAddress,
                              decoration: decoration(
                                'Contact email',
                              ).copyWith(hintText: 'name@example.com'),
                              validator: (v) {
                                final value = (v ?? '').trim();
                                if (value.isEmpty) return null;
                                return RegExp(
                                      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                    ).hasMatch(value)
                                    ? null
                                    : 'Enter a valid email address.';
                              },
                              onChanged: (v) => contactEmail = v,
                            ),
                          ),
                          labeledField(
                            'Contact number (optional)',
                            TextFormField(
                              initialValue: contactNumber,
                              keyboardType: TextInputType.phone,
                              decoration: decoration(
                                'Contact number',
                              ).copyWith(hintText: 'e.g. 09XX XXX XXXX'),
                              onChanged: (v) => contactNumber = v,
                            ),
                          ),
                          labeledField(
                            'Social or GitHub links (optional)',
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (
                                  var i = 0;
                                  i < linkControllers.length;
                                  i++
                                ) ...[
                                  if (i > 0) const SizedBox(height: 10),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: TextFormField(
                                          controller: linkControllers[i],
                                          keyboardType: TextInputType.url,
                                          decoration:
                                              decoration(
                                                'Social or GitHub link',
                                              ).copyWith(
                                                hintText: i == 0
                                                    ? 'https://github.com/username'
                                                    : 'https://linkedin.com/in/username',
                                              ),
                                          validator: (v) {
                                            final normalized =
                                                normalizeProfileLink(v ?? '');
                                            if (normalized.isEmpty) return null;
                                            final uri = publicProfileLink(
                                              normalized,
                                            );
                                            if (uri == null ||
                                                !uri.host.contains('.')) {
                                              return 'Enter a valid link (e.g. https://github.com/username).';
                                            }
                                            return null;
                                          },
                                        ),
                                      ),
                                      if (linkControllers.length > 1)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            left: 4,
                                            top: 4,
                                          ),
                                          child: IconButton(
                                            tooltip: 'Remove link',
                                            onPressed: () => setState(() {
                                              final removed = linkControllers
                                                  .removeAt(i);
                                              removed.dispose();
                                            }),
                                            icon: Icon(
                                              Icons.close_rounded,
                                              size: 20,
                                              color: ClinicColors.of(
                                                context,
                                              ).inkMuted,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                                if (linkControllers.length < 4)
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: TextButton.icon(
                                        onPressed: () => setState(() {
                                          linkControllers.add(
                                            TextEditingController(),
                                          );
                                        }),
                                        icon: const Icon(
                                          Icons.add_rounded,
                                          size: 18,
                                        ),
                                        label: const Text('Add another link'),
                                      ),
                                    ),
                                  ),
                              ],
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
                            title: Text(
                              'Expertise',
                              style: ProfileType.sectionOf(context),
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
                              title: Text(
                                'Weekly availability',
                                style: ProfileType.sectionOf(context),
                              ),
                              subtitle: Text(
                                '${hours.values.fold<int>(0, (n, w) => n + w.length)} time slots · Philippine time',
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: editAvailability,
                            ),
                        ],
                        if (widget.setup && !mentor) ...[
                          const SizedBox(height: 12),
                          ClinicTermsConsent(
                            hasRead: hasReadTerms,
                            agreed: agreedToTerms,
                            onOpenedTerms: () =>
                                setState(() => hasReadTerms = true),
                            onChanged: (v) => setState(() => agreedToTerms = v),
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

class _ClinicSelectField<T> extends StatelessWidget {
  const _ClinicSelectField({
    required this.title,
    required this.placeholder,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String title;
  final String placeholder;
  final T? value;
  final List<(T, String)> options;
  final ValueChanged<T?> onChanged;

  Future<void> _pick(BuildContext context) async {
    final chosen = await showRequestSheet<T>(
      context,
      (sheet) {
        final c = ClinicColors.of(sheet);
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final option in options)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Material(
                            color: option.$1 == value
                                ? (c.isDark ? c.surfaceSelected : c.surfaceCard)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 2,
                              ),
                              title: Text(
                                option.$2,
                                style: TextStyle(
                                  fontWeight: option.$1 == value
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: option.$1 == value
                                      ? (c.isDark
                                            ? c.accent
                                            : const Color(0xFF513878))
                                      : c.ink,
                                ),
                              ),
                              trailing: option.$1 == value
                                  ? Icon(
                                      Icons.check_rounded,
                                      color: c.accent,
                                      size: 20,
                                    )
                                  : null,
                              onTap: () => Navigator.pop(sheet, option.$1),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (chosen != null) onChanged(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final c = ClinicColors.of(context);
    final selectedLabel = options
        .where((o) => o.$1 == value)
        .map((o) => o.$2)
        .firstOrNull;
    return Material(
      color: c.surfaceSoft,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _pick(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  selectedLabel ?? placeholder,
                  style: TextStyle(
                    fontSize: 16,
                    color: selectedLabel == null
                        ? (c.isDark ? c.inkMuted : const Color(0xFF7B7384))
                        : c.ink,
                  ),
                ),
              ),
              Icon(Icons.keyboard_arrow_down_rounded, color: c.accent),
            ],
          ),
        ),
      ),
    );
  }
}
