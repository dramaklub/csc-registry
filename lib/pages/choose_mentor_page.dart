import 'mentor_preview.dart';

import 'package:flutter/material.dart';

import '../appointment_repository.dart';
import '../appointment_detail.dart';
import '../widgets/clinic_feedback.dart';
import '../widgets/clinic_loader.dart';
import 'request_sent_page.dart';

class ChooseMentorPage extends StatefulWidget {
  const ChooseMentorPage({
    super.key,
    required this.repository,
    required this.onMentorChanged,
    this.initialMentor,
    required this.topic,
    required this.displayTopic,
    required this.send,
    required this.scheduled,
  });
  final String? initialMentor;
  final ValueChanged<String?> onMentorChanged;
  final AppointmentRepository repository;
  final String topic, displayTopic;
  final DateTime? scheduled;
  final Future<String> Function(String?) send;
  @override
  State<ChooseMentorPage> createState() => _ChooseMentorPageState();
}

class _ChooseMentorPageState extends State<ChooseMentorPage> {
  late Future<List<EligibleMentor>> mentors = widget.repository
      .loadMentorDirectory();
  late String? selected = widget.initialMentor;
  void selectMentor(String? id) {
    setState(() => selected = id);
    widget.onMentorChanged(id);
  }

  bool busy = false;

  Future<void> submit(String target) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final id = await widget.send(selected);
      if (!mounted) return;
      final repository = widget.repository;
      await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => RequestSentPage(
            topic: widget.displayTopic,
            target: target,
            scheduled: widget.scheduled,
            cancel: () => repository.cancel(id),
          ),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() => busy = false);
        showClinicToast(
          context,
          'Unable to send your request. Check your connection and mentor selection.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: busy
        ? const ClinicTransition('Sending your request…')
        : Scaffold(
            appBar: AppBar(
              title: const Text('Choose a mentor'),
              centerTitle: true,
            ),
            body: SafeArea(
              child: FutureBuilder<List<EligibleMentor>>(
                future: mentors,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: ClinicLoader());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: TextButton(
                        onPressed: () => setState(
                          () =>
                              mentors = widget.repository.loadMentorDirectory(),
                        ),
                        child: const Text('Unable to load mentors · Retry'),
                      ),
                    );
                  }
                  final local = clinicClock(widget.scheduled ?? DateTime.now());
                  final available = [...?snapshot.data]
                    ..sort((a, b) {
                      final score = b
                          .matches(widget.topic, local)
                          .length
                          .compareTo(a.matches(widget.topic, local).length);
                      if (score != 0) return score;
                      final name = a.label.toLowerCase().compareTo(
                        b.label.toLowerCase(),
                      );
                      return name == 0 ? a.id.compareTo(b.id) : name;
                    });
                  final options = <({String? id, String label, String detail})>[
                    (
                      id: null,
                      label: 'Open to any mentor',
                      detail: 'Send to mentors who cover your topic.',
                    ),
                    for (final m in available)
                      (
                        id: m.id,
                        label: m.name.trim().isEmpty ? 'Mentor' : m.name,
                        detail: [
                          ...m.matches(widget.topic, local),
                          if (m.matches(widget.topic, local).isEmpty)
                            'View profile',
                        ].join(' · '),
                      ),
                  ];
                  return ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      const LinearProgressIndicator(value: 1),
                      const SizedBox(height: 24),
                      Text(
                        'Find your mentor',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const Text(
                        'Explore mentor profiles. Matches for your topic and time appear first.',
                      ),
                      const SizedBox(height: 20),
                      if (available.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: Text('No mentor profiles are available yet.'),
                        ),
                      for (final option in options)
                        Card(
                          color: option.id == selected
                              ? const Color(0xFFE3D5F3)
                              : const Color(0xFFF0EDF3),
                          child: ListTile(
                            selected: option.id == selected,
                            title: Text(option.label),
                            subtitle: Text(option.detail),
                            trailing: Icon(
                              option.id == selected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                            ),
                            onTap: () async {
                              if (option.id == null) {
                                selectMentor(null);
                                return;
                              }
                              final mentor = available.firstWhere(
                                (m) => m.id == option.id,
                              );
                              final chosen = await showModalBottomSheet<bool>(
                                context: context,
                                isScrollControlled: true,
                                useSafeArea: true,
                                showDragHandle: true,
                                builder: (_) => MentorPreview(mentor, local),
                              );
                              if (mounted && chosen == true) {
                                selectMentor(mentor.id);
                              }
                            },
                          ),
                        ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: !options.any((o) => o.id == selected)
                            ? null
                            : () => submit(
                                options
                                    .firstWhere((o) => o.id == selected)
                                    .label,
                              ),
                        child: const Text('Send request'),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
  );
}
