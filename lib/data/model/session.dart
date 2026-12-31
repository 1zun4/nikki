/// @agent claude-opus-5-6
enum SessionKind { phone, browser }

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class Session {
  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  final String id;
  final String name;
  final SessionKind kind;
  final DateTime lastUsedAt;

  const Session({
    required this.id,
    required this.name,
    required this.kind,
    required this.lastUsedAt,
  });

  static bool isUuid(String value) => _uuid.hasMatch(value);

  static Session? tryFromJson(Object? json) {
    if (json
        case {
          'id': final String id,
          'name': final String name,
          'kind': final String kindName,
          'lastUsedAt': final String lastUsedAtText,
        }) {
      if (!isUuid(id)) return null;
      final kind = SessionKind.values.asNameMap()[kindName];
      final lastUsedAt = DateTime.tryParse(lastUsedAtText);
      if (kind == null || lastUsedAt == null) return null;
      return Session(id: id, name: name, kind: kind, lastUsedAt: lastUsedAt);
    }
    return null;
  }

  factory Session.fromJson(Map<String, dynamic> json) =>
      tryFromJson(json) ?? (throw const FormatException('invalid session'));
}
