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
    validator: (v) => v == null ? 'Choose a rating to continue.' : null,
    builder: (field) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your rating', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Row(
          children: [
            for (int n = 1; n <= 5; n++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: IconButton.filledTonal(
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
        Text(
          field.errorText ?? 'Only you can see your rating.',
          style: TextStyle(
            color: field.hasError ? Theme.of(context).colorScheme.error : null,
          ),
        ),
      ],
    ),
  );
}
