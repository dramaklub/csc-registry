import 'package:flutter/material.dart';

import 'clinic_profile_page.dart';

class RoleSetup extends StatefulWidget {
  const RoleSetup({
    super.key,
    required this.onSignOut,
    required this.onComplete,
  });
  final Future<void> Function() onSignOut;
  final VoidCallback onComplete;
  @override
  State<RoleSetup> createState() => _RoleSetupState();
}

class _RoleSetupState extends State<RoleSetup> {
  String? selected;
  Future<void> next() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ClinicProfilePage(selected!, setup: true),
      ),
    );
    if (saved == true && mounted) widget.onComplete();
  }

  Widget choice(String role, String label, String description, IconData icon) {
    final active = selected == role;
    return Semantics(
      selected: active,
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => setState(() => selected = role),
          child: AnimatedContainer(
            duration: Duration(
              milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 180,
            ),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: active ? const Color(0xFFDFD2F2) : const Color(0xFFF0EDF3),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: const Color(0xFF594091)),
                    const Spacer(),
                    if (active)
                      const Icon(Icons.check_circle, color: Color(0xFF594091)),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(description),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFFAF9F6),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Choose your role',
                style: Theme.of(context).textTheme.headlineLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your role becomes permanent when you finish profile setup.',
              ),
              const SizedBox(height: 24),
              LayoutBuilder(
                builder: (context, b) {
                  final mentee = choice(
                    'mentee',
                    'Mentee',
                    'Request help and work through topics with a mentor.',
                    Icons.school_outlined,
                  );
                  final mentor = choice(
                    'mentor',
                    'Mentor',
                    'Share your specialties and guide students in sessions.',
                    Icons.people_outline,
                  );
                  return b.maxWidth < 290 ||
                          MediaQuery.textScalerOf(context).scale(16) > 24
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            mentee,
                            const SizedBox(height: 12),
                            mentor,
                          ],
                        )
                      : IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: mentee),
                              const SizedBox(width: 12),
                              Expanded(child: mentor),
                            ],
                          ),
                        );
                },
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: selected == null ? null : next,
                child: const Text('Continue'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: widget.onSignOut,
                child: const Text('Sign out'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
