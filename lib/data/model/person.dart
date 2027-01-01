const int yourself = 0;

/// @agent claude-opus-5-6
class Person {
  final int id;
  final String name;
  final bool isArchived;

  const Person({
    required this.id,
    required this.name,
    this.isArchived = false,
  });

  bool get isYourself => id == yourself;
}
