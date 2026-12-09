import '../widgets/request_type.dart';
import '../widgets/request_reveal.dart';

import 'package:flutter/material.dart';
import '../widgets/clinic_backdrop.dart';
import '../widgets/request_sheet.dart';

import '../appointment_repository.dart';
import '../widgets/clinic_feedback.dart';
import '../widgets/clinic_loader.dart';
import 'choose_mentor_page.dart';

class RequestDraft {
  String? topic, mentorId;
  String custom = '', course = '', professor = '';
  DateTime? scheduled;
  bool star = false;
}

class RequestTopicPage extends StatefulWidget {
  const RequestTopicPage(this.repository, this.draft, {super.key});
  final RequestDraft draft;
  final AppointmentRepository repository;
  @override
  State<RequestTopicPage> createState() => _RequestTopicPageState();
}

class _RequestTopicPageState extends State<RequestTopicPage> {
  late Future<List<String>> topics = widget.repository.loadTopics();
  RequestDraft get draft => widget.draft;
  Future<void> chooseTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: draft.scheduled != null && draft.scheduled!.isAfter(now)
          ? draft.scheduled
          : now,
      firstDate: DateUtils.dateOnly(now),
      lastDate: DateTime(now.year + 2),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(draft.scheduled ?? now),
    );
    if (time == null || !mounted) return;
    final value = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (!value.isAfter(DateTime.now())) {
      showClinicToast(context, 'Choose a future time.');
      return;
    }
    setState(() => draft.scheduled = value);
  }

  Future<void> next(String selected) async {
    if (selected == 'Other' && draft.custom.trim().isEmpty) {
      showClinicToast(context, 'Describe the topic you need help with.');
      return;
    }
    if (draft.scheduled?.isBefore(DateTime.now()) == true) {
      showClinicToast(context, 'Choose a future time.');
      return;
    }
    final sent = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => ChooseMentorPage(
          repository: widget.repository,
          initialMentor: draft.mentorId,
          onMentorChanged: (id) => draft.mentorId = id,
          topic: selected,
          displayTopic: selected == 'Other' ? draft.custom.trim() : selected,
          scheduled: draft.scheduled,
          send: (mentor) => widget.repository.create(
            topic: selected,
            customTopic: selected == 'Other' ? draft.custom.trim() : null,
            targetMentorId: mentor,
            scheduledAt: draft.scheduled,
            courseCode: draft.course.trim(),
            professorName: draft.professor.trim(),
            isStar: draft.star,
          ),
        ),
      ),
    );
    if (sent != null && mounted) Navigator.pop(context, sent);
  }

  static const field = Color(0xFFF0EDF3);
  static const selectedFill = Color(0xFFDFD2F2);
  static const purple = Color(0xFF5B3F91);

  Widget labeled(String label, Widget child) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: RequestType.label),
      const SizedBox(height: 6),
      child,
    ],
  );

  InputDecoration decoration([String? hint]) => InputDecoration(
    hintText: hint,
    hintStyle: RequestType.control.copyWith(
      fontWeight: FontWeight.w400,
      color: const Color(0xff67606e),
    ),
    filled: true,
    fillColor: field,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    border: OutlineInputBorder(
      borderSide: BorderSide.none,
      borderRadius: BorderRadius.circular(14),
    ),
    focusedBorder: OutlineInputBorder(
      borderSide: BorderSide.none,
      borderRadius: BorderRadius.circular(14),
    ),
  );

  Widget timeOption(String label, bool active, VoidCallback tap) => Expanded(
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: active ? purple : Colors.transparent,
        foregroundColor: active ? Colors.white : const Color(0xFF242326),
        minimumSize: const Size(0, 48),
      ),
      onPressed: tap,
      child: Semantics(
        selected: active,
        child: Text(label, style: RequestType.control),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => ClinicBackdrop(
    footerDots: false,
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        toolbarHeight: 48,
      ),
      body: SafeArea(
        child: FutureBuilder<List<String>>(
        future: topics,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: ClinicLoader());
          }
          final names = snapshot.data ?? [];
          if (names.isEmpty) {
            return Center(
              child: TextButton(
                onPressed: () =>
                    setState(() => topics = widget.repository.loadTopics()),
                child: const Text('Topics unavailable · Retry'),
              ),
            );
          }
          final selected = draft.topic ?? names.first;
          final courseField = labeled(
            'Course code (optional)',
            TextFormField(
              style: RequestType.control,
              initialValue: draft.course,
              key: const ValueKey('course'),
              decoration: decoration('e.g. IT 101'),
              onChanged: (v) => draft.course = v,
            ),
          );
          final professorField = labeled(
            'Professor (optional)',
            TextFormField(
              style: RequestType.control,
              initialValue: draft.professor,
              key: const ValueKey('professor'),
              decoration: decoration('Professor’s name'),
              onChanged: (v) => draft.professor = v,
            ),
          );
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    sliver: SliverList.list(
                      children: [
                        LinearProgressIndicator(
                          value: .5,
                          minHeight: 5,
                          color: purple,
                          backgroundColor: field,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Select a topic',
                          style: RequestType.heading,
                        ),

                        const SizedBox(height: 26),
                        labeled(
                          'Topic',
                          ListTile(
                            tileColor: field,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            title: RequestReveal(
                              key: ValueKey(selected),
                              child: Text(
                                selected,
                                style: RequestType.control.copyWith(
                                  color: purple,
                                ),
                              ),
                            ),
                            trailing: const Icon(Icons.expand_more_rounded),
                            onTap: () async {
                              final choice = await showRequestSheet<String>(
                                context,
                                (sheet) => SafeArea(
                                  top: false,
                                  child: ListView(
                                    shrinkWrap: true,
                                    padding: const EdgeInsets.fromLTRB(
                                      20,
                                      0,
                                      20,
                                      24,
                                    ),
                                    children: [
                                      Text(
                                        'Select a topic',
                                        style: RequestType.heading.copyWith(
                                          fontSize: 24,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      for (final name in names)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 6,
                                          ),
                                          child: Material(
                                            color: name == selected
                                                ? selectedFill
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                            clipBehavior: Clip.antiAlias,
                                            child: ListTile(
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                    vertical: 2,
                                                  ),
                                              title: Text(
                                                name,
                                                style: RequestType.control
                                                    .copyWith(
                                                      color: name == selected
                                                          ? purple
                                                          : null,
                                                    ),
                                              ),
                                              trailing: name == selected
                                                  ? const Icon(
                                                      Icons.check_rounded,
                                                      color: purple,
                                                      size: 20,
                                                    )
                                                  : null,
                                              onTap: () =>
                                                  Navigator.pop(sheet, name),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                enableDrag: true,
                              );
                              if (mounted && choice != null) {
                                setState(() => draft.topic = choice);
                              }
                            },
                          ),
                        ),
                        if (selected == 'Other') ...[
                          const SizedBox(height: 12),
                          labeled(
                            'Describe your topic',
                            TextFormField(
                              style: RequestType.control,
                              initialValue: draft.custom,
                              decoration: decoration('e.g. Git branching'),
                              onChanged: (v) => draft.custom = v,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        labeled(
                          'When',
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: field,
                              borderRadius: BorderRadius.circular(28),
                            ),
                            child: Row(
                              children: [
                                timeOption(
                                  'ASAP',
                                  draft.scheduled == null,
                                  () => setState(() => draft.scheduled = null),
                                ),
                                timeOption(
                                  'Schedule',
                                  draft.scheduled != null,
                                  chooseTime,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (draft.scheduled != null) ...[
                          const SizedBox(height: 12),
                          labeled(
                            'Date and time',
                            TextButton(
                              style: TextButton.styleFrom(
                                textStyle: RequestType.control,
                                backgroundColor: field,
                                alignment: Alignment.centerLeft,
                              ),
                              onPressed: chooseTime,
                              child: Text(
                                '${MaterialLocalizations.of(context).formatMediumDate(draft.scheduled!)} · ${TimeOfDay.fromDateTime(draft.scheduled!).format(context)}',
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: courseField),
                            const SizedBox(width: 10),
                            Expanded(child: professorField),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Material(
                          color: draft.star
                              ? selectedFill
                              : const Color(0xFFEEE7F5),
                          borderRadius: BorderRadius.circular(16),
                          child: CheckboxListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            controlAffinity: ListTileControlAffinity.leading,
                            title: const Text(
                              'STAR session',
                              style: RequestType.control,
                            ),
                            value: draft.star,
                            onChanged: (v) =>
                                setState(() => draft.star = v ?? false),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
                        child: SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: FilledButton(
                            onPressed: () => next(selected),
                            child: const Text(
                              'Choose mentor',
                              style: RequestType.action,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
    ),
  );
}
