import '../widgets/request_reveal.dart';

import 'package:flutter/material.dart';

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
    final sent = await Navigator.push<bool>(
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
    if (sent == true && mounted) Navigator.pop(context, true);
  }

  static const paper = Color(0xFFFAF9F6);
  static const field = Color(0xFFF0EDF3);
  static const selectedFill = Color(0xFFDFD2F2);
  static const purple = Color(0xFF5B3F91);

  Widget labeled(String label, Widget child) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      child,
    ],
  );

  InputDecoration decoration([String? hint]) => InputDecoration(
    hintText: hint,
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
        backgroundColor: active ? selectedFill : field,
        foregroundColor: active ? purple : const Color(0xFF242326),
        minimumSize: const Size(0, 48),
      ),
      onPressed: tap,
      child: Semantics(selected: active, child: Text(label)),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: paper,
    appBar: AppBar(
      backgroundColor: paper,
      centerTitle: true,
      title: const Text(
        'Mentorship Request',
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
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
              initialValue: draft.course,
              key: const ValueKey('course'),
              decoration: decoration('e.g. IT 101'),
              onChanged: (v) => draft.course = v,
            ),
          );
          final professorField = labeled(
            'Professor (optional)',
            TextFormField(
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
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -1,
                          ),
                        ),
                        const Text(
                          'Describe your topic, then set a time.',
                          style: TextStyle(
                            color: Color(0xFF68646E),
                            fontSize: 16,
                          ),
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
                              child: Text(selected),
                            ),
                            trailing: const Icon(Icons.expand_more_rounded),
                            onTap: () async {
                              final choice = await showModalBottomSheet<String>(
                                context: context,
                                useSafeArea: true,
                                showDragHandle: true,
                                builder: (sheet) => ListView(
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
                                      style: Theme.of(sheet)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                    const SizedBox(height: 12),
                                    for (final name in names)
                                      ListTile(
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                        ),
                                        selected: name == selected,
                                        selectedTileColor: selectedFill,
                                        title: Text(name),
                                        trailing: name == selected
                                            ? const Icon(Icons.check_rounded)
                                            : null,
                                        onTap: () => Navigator.pop(sheet, name),
                                      ),
                                  ],
                                ),
                              );
                              if (mounted && choice != null)
                                setState(() => draft.topic = choice);
                            },
                          ),
                        ),
                        if (selected == 'Other') ...[
                          const SizedBox(height: 12),
                          labeled(
                            'Describe your topic',
                            TextFormField(
                              initialValue: draft.custom,
                              decoration: decoration('e.g. Git branching'),
                              onChanged: (v) => draft.custom = v,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        labeled(
                          'When',
                          Row(
                            children: [
                              timeOption(
                                'ASAP',
                                draft.scheduled == null,
                                () => setState(() => draft.scheduled = null),
                              ),
                              const SizedBox(width: 10),
                              timeOption(
                                'Schedule',
                                draft.scheduled != null,
                                chooseTime,
                              ),
                            ],
                          ),
                        ),
                        if (draft.scheduled != null) ...[
                          const SizedBox(height: 12),
                          labeled(
                            'Date and time',
                            TextButton(
                              style: TextButton.styleFrom(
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
                            title: const Text('STAR session'),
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
                            child: const Text('Choose mentor'),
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
  );
}
