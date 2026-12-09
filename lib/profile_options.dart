const courseOptions = <String>['BSIT', 'BSCS', 'BSEMC', 'BMMA', 'BLIS'];

const expertiseOptions = <String, String>{
  'Web development': 'Web Dev',
  'App Dev': 'App Dev',
  'Java Programming': 'Java Programming',
  'C# Programming': 'C# Programming',
  'C++ Programming': 'C++ Programming',
  'Python Programming': 'Python Programming',
  'Machine Learning': 'Machine Learning',
  'Intro to networking': 'Networking',
  'Troubleshooting': 'Troubleshooting',
  'Multimedia Arts': 'Multimedia Arts',
  'Blender': 'Blender',
  'Hardware': 'Hardware',
  'UI/UX': 'UI/UX',
  'Data Analyst': 'Data Analyst',
  'Quality Assurance': 'Quality Assurance',
};

String yearLabel(int year) => switch (year) {
  1 => '1st Year',
  2 => '2nd Year',
  3 => '3rd Year',
  4 => '4th Year',
  _ => '5th Year+',
};

const _surnameParticles = <String>{
  'de',
  'del',
  'dela',
  'san',
  'sta',
  'sta.',
  'santa',
  'santo',
  'la',
  'las',
  'los',
  'van',
  'von',
};

/// Splits a full name into `(firstName, lastName)`, respecting common
/// multi-word surnames like "Dela Cruz" or "De La Cruz".
(String, String) splitFullName(String full) {
  final parts = full
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return ('', '');
  if (parts.length == 1) return (parts.first, '');
  if (parts.length == 2) return (parts.first, parts.last);

  var splitIndex = parts.length - 1;
  while (splitIndex > 1 &&
      _surnameParticles.contains(parts[splitIndex - 1].toLowerCase())) {
    splitIndex--;
  }
  return (
    parts.sublist(0, splitIndex).join(' '),
    parts.sublist(splitIndex).join(' '),
  );
}

/// Extracts `(firstName, lastName)` cleanly from Google/Supabase user metadata,
/// falling back to splitting `full_name` / `name` when `given_name` and
/// `family_name` are not populated separately.
(String, String) splitGoogleName(
  Map<String, dynamic>? metadata, {
  String existingFirst = '',
  String existingLast = '',
}) {
  final savedFirst = existingFirst.trim();
  final savedLast = existingLast.trim();
  if (savedFirst.isNotEmpty && savedLast.isNotEmpty) {
    return (savedFirst, savedLast);
  }
  if (savedFirst.isNotEmpty && savedLast.isEmpty && savedFirst.contains(' ')) {
    return splitFullName(savedFirst);
  }
  if (metadata != null) {
    final given = (metadata['given_name'] as String? ?? '').trim();
    final family = (metadata['family_name'] as String? ?? '').trim();
    if (given.isNotEmpty && family.isNotEmpty) {
      return (given, family);
    }
    final combined = [
      metadata['full_name'],
      metadata['name'],
      given,
    ].whereType<String>().map((s) => s.trim()).firstWhere(
      (s) => s.isNotEmpty,
      orElse: () => '',
    );
    if (combined.isNotEmpty) {
      return splitFullName(combined);
    }
  }
  return (savedFirst, savedLast);
}

String? googlePhotoUrl(Map<String, dynamic>? metadata) {
  if (metadata == null) return null;
  for (final key in const ['avatar_url', 'picture']) {
    final value = (metadata[key] as String? ?? '').trim();
    if (value.startsWith('https://')) return value;
  }
  return null;
}

/// Normalizes a user-typed link by prepending `https://` when no scheme is
/// provided (e.g. `github.com/username` -> `https://github.com/username`).
String normalizeProfileLink(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  if (trimmed.contains('://')) return trimmed;
  return 'https://$trimmed';
}

String contactLinkLabel(Uri uri) {
  final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
  if (host == 'github.com') return 'GitHub';
  if (host == 'linkedin.com' || host.endsWith('.linkedin.com')) {
    return 'LinkedIn';
  }
  if (host == 'facebook.com' || host == 'fb.com' || host == 'm.facebook.com') {
    return 'Facebook';
  }
  if (host == 'instagram.com') return 'Instagram';
  if (host == 'x.com' || host == 'twitter.com') return 'X (Twitter)';
  if (host == 'discord.gg' || host == 'discord.com') return 'Discord';
  if (host == 'youtube.com' || host == 'youtu.be') return 'YouTube';
  if (host == 'behance.net') return 'Behance';
  if (host == 'dribbble.com') return 'Dribbble';
  return host;
}

String expertiseKey(String saved) {
  final label = saved.trim().toLowerCase();
  for (final entry in expertiseOptions.entries) {
    if (entry.value.toLowerCase() == label || entry.key.toLowerCase() == label) {
      return entry.key;
    }
  }
  return saved;
}
