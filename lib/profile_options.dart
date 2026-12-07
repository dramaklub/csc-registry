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

String yearLabel(int year) => year >= 5 ? 'Year 5+' : 'Year $year';

String expertiseKey(String saved) {
  final label = saved.trim().toLowerCase();
  for (final entry in expertiseOptions.entries) {
    if (entry.value.toLowerCase() == label || entry.key.toLowerCase() == label) {
      return entry.key;
    }
  }
  return saved;
}
