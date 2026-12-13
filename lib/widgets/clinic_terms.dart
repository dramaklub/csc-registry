import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'clinic_theme.dart';

const clinicTermsSections = <(String, String)>[
  (
    '1. PURPOSE & ELIGIBILITY',
    'THE REGISTRY IS THE OFFICIAL MENTORSHIP APPOINTMENT APP OF THE CCE SKILLS CLINIC FOR AUTHORIZED STUDENTS, MENTEES, AND MENTORS OF THE COLLEGE OF COMPUTING EDUCATION.',
  ),
  (
    '2. PROFILE & ROLE',
    'YOU AGREE TO PROVIDE ACCURATE NAME, COURSE, YEAR LEVEL, AND OPTIONAL CONTACT DETAILS. THE ROLE CHOSEN DURING REGISTRATION IS PERMANENT.',
  ),
  (
    '3. SESSION CONDUCT',
    'PARTICIPANTS MUST MAINTAIN RESPECTFUL AND ACADEMICALLY HONEST CONDUCT ACROSS ALL SESSIONS.',
  ),
  (
    '4. DATA & PRIVACY',
    'PROFILE DETAILS, OPTIONAL CONTACT LINKS, SESSION NOTES, AND RATINGS ARE USED SOLELY FOR CLINIC COORDINATION AND SESSION LOGGING.',
  ),
];

Future<void> showClinicTermsDialog(BuildContext context) => showDialog<void>(
  context: context,
  builder: (dialog) {
    final c = ClinicColors.of(dialog);
    return AlertDialog(
      backgroundColor: c.canvas,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        'TERMS AND CONDITIONS',
        style: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: c.ink,
          letterSpacing: 0.4,
        ),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final section in clinicTermsSections) ...[
                Text(
                  section.$1,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: c.accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  section.$2,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    fontWeight: FontWeight.w500,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Text(
                'BY CHECKING THE BOX AND PROCEEDING, YOU AGREE TO THESE TERMS.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                  color: c.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('CLOSE'),
          ),
        ),
      ],
    );
  },
);

/// Read-first Terms & Conditions consent row for new-user registration.
/// Before the terms have been opened, tapping anywhere on the row opens the
/// modal immediately. Closing the modal unlocks the checkbox for ticking.
class ClinicTermsConsent extends StatefulWidget {
  const ClinicTermsConsent({
    super.key,
    required this.hasRead,
    required this.agreed,
    required this.onOpenedTerms,
    required this.onChanged,
  });

  final bool hasRead;
  final bool agreed;
  final VoidCallback onOpenedTerms;
  final ValueChanged<bool> onChanged;

  @override
  State<ClinicTermsConsent> createState() => _ClinicTermsConsentState();
}

class _ClinicTermsConsentState extends State<ClinicTermsConsent> {
  late final TapGestureRecognizer _termsLink = TapGestureRecognizer()
    ..onTap = _openTerms;

  @override
  void dispose() {
    _termsLink.dispose();
    super.dispose();
  }

  Future<void> _openTerms() async {
    await showClinicTermsDialog(context);
    if (mounted) widget.onOpenedTerms();
  }

  void _handleRowTap() {
    if (!widget.hasRead) {
      _openTerms();
      return;
    }
    widget.onChanged(!widget.agreed);
  }

  @override
  Widget build(BuildContext context) {
    final c = ClinicColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: widget.agreed ? c.surfaceSelected : c.surfaceSoft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: widget.agreed
                ? c.accent.withValues(alpha: 0.45)
                : c.divider,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _handleRowTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Checkbox(
                  value: widget.agreed,
                  activeColor: c.accent,
                  checkColor: c.onAccent,
                  side: BorderSide(
                    color: widget.hasRead ? c.accent : c.outline,
                    width: 1.6,
                  ),
                  onChanged: (_) => _handleRowTap(),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: c.ink,
                      ),
                      children: [
                        const TextSpan(
                          text: 'I have read and agreed to the ',
                        ),
                        TextSpan(
                          text: 'Terms and Conditions',
                          recognizer: _termsLink,
                          style: TextStyle(
                            color: c.accent,
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.underline,
                            decorationColor: c.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
