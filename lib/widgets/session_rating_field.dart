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
  Widget build(BuildContext context) => DropdownButtonFormField<int>(
    initialValue: value,
    decoration: const InputDecoration(labelText: 'Your session rating'),
    hint: const Text('Choose 1–5'),
    items: [
      for (var n = 1; n <= 5; n++)
        DropdownMenuItem(value: n, child: Text('$n / 5')),
    ],
    validator: (v) => v == null ? 'Choose a rating to continue.' : null,
    onChanged: (v) {
      if (v != null) onChanged(v);
    },
  );
}
