/// @agent claude-opus-5-6
enum SessionKind { phone, browser }

/// @agent claude-opus-5-6
class Session {
  final String id;
  final String name;
  final SessionKind kind;
  final DateTime lastUsedAt;

  Session.fromJson(Map<String, dynamic> json)
      : id = json['id'] as String,
        name = json['name'] as String,
        kind = SessionKind.values.byName(json['kind'] as String),
        lastUsedAt = DateTime.parse(json['lastUsedAt'] as String);
}
