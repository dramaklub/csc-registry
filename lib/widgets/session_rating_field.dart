import 'package:flutter/material.dart';

import 'clinic_theme.dart';

class SessionRatingField extends StatelessWidget {
  const SessionRatingField({
    super.key,
    required this.value,
    required this.label,
    required this.onChanged,
  });
  final int? value;
  final String label;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => FormField<int>(
    initialValue: value,
    autovalidateMode: AutovalidateMode.onUserInteraction,
    validator: (v) => v == null ? 'Choose a rating to continue.' : null,
    builder: (field) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Text(
              field.value == null ? 'Select a rating' : '${field.value} of 5',
              style: TextStyle(
                color: ClinicColors.of(context).accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SessionRatingStars(
          value: field.value,
          onChanged: (n) {
            field.didChange(n);
            onChanged(n);
          },
        ),
        const SizedBox(height: 6),
        if (field.hasError)
          Text(
            field.errorText!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        Text(
          'Only you can see your rating.',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}

class SessionRatingStars extends StatelessWidget {
  const SessionRatingStars({super.key, required this.value, this.onChanged});
  final int? value;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = ClinicColors.of(context);
    final selectedBg = c.isDark ? c.surfaceSelected : const Color(0xffe4d9f3);
    final idleBg = c.isDark ? c.surfaceElevated : const Color(0xFFF0ECF4);
    final stars = Row(
      children: [
        for (int n = 1; n <= 5; n++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: IconButton.filledTonal(
                style: IconButton.styleFrom(
                  minimumSize: const Size(48, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  backgroundColor: n <= (value ?? 0) ? selectedBg : idleBg,
                  foregroundColor: c.accent,
                  disabledForegroundColor: c.accent,
                  disabledBackgroundColor: n <= (value ?? 0)
                      ? selectedBg
                      : idleBg,
                ),
                isSelected: n == value,
                tooltip: '$n of 5',
                onPressed: onChanged == null
                    ? null
                    : () {
                        onChanged!(n);
                      },
                icon: Icon(n <= (value ?? 0) ? Icons.star : Icons.star_border),
              ),
            ),
          ),
      ],
    );
    if (onChanged != null) return stars;
    return Semantics(
      label: '$value of 5',
      child: ExcludeSemantics(child: IgnorePointer(child: stars)),
    );
  }
}
