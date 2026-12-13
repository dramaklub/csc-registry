import 'package:flutter/material.dart';
import '../widgets/clinic_backdrop.dart';
import '../widgets/clinic_theme.dart';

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
    final c = ClinicColors.of(context);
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
              color: active ? c.surfaceSelected : c.surfaceSoft,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: active
                      ? c.accent
                      : (c.isDark
                            ? c.surfaceElevated
                            : const Color(0xffe4dbed)),
                  foregroundColor: active
                      ? c.onAccent
                      : (c.isDark ? c.inkMuted : const Color(0xff594478)),
                  child: Icon(icon),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 14,
                          color: c.isDark
                              ? c.inkMuted
                              : const Color(0xff514958),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  active ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: active
                      ? c.accent
                      : (c.isDark ? c.inkMuted : const Color(0xff827888)),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: ClinicColors.of(context).canvas,
    body: ClinicBackdrop(
      footerDots: false,
      child: SafeArea(
        child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(20),
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: ClinicBrandMark(size: 40),
              ),
              const SizedBox(height: 20),
              Text(
                'Choose your role',
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  fontFamily: 'Nunito',
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose how you’ll use The Registry. Your role becomes permanent when you finish setup.',
              ),
              const SizedBox(height: 24),
              choice(
                'mentee',
                'Mentee',
                'Get help with a topic from a mentor.',
                Icons.school_rounded,
              ),
              const SizedBox(height: 12),
              choice(
                'mentor',
                'Mentor',
                'Guide students in your areas of expertise.',
                Icons.people_rounded,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: selected == null ? null : next,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
                child: const Text('Continue to profile'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: widget.onSignOut,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Sign out'),
              ),
            ],
          ),
        ),
      ),
    ),
    ),
  );
}
