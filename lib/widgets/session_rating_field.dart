import 'package:flutter/material.dart';

class SessionRatingField extends StatelessWidget {
  const SessionRatingField({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final int? value;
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
                'Your rating *',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Text(
              field.value == null ? 'Select a rating' : '${field.value} of 5',
              style: const TextStyle(
                color: Color(0xff5b3f91),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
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
                      backgroundColor: n <= (field.value ?? 0)
                          ? const Color(0xffe4d9f3)
                          : const Color(0xfff0ecf4),
                      foregroundColor: const Color(0xff5b3f91),
                    ),
                    isSelected: n == field.value,
                    tooltip: '$n of 5',
                    onPressed: () {
                      field.didChange(n);
                      onChanged(n);
                    },
                    icon: Icon(
                      n <= (field.value ?? 0) ? Icons.star : Icons.star_border,
                    ),
                  ),
                ),
              ),
          ],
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
