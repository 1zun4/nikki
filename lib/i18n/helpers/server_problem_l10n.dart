import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/server.dart';

/// @agent claude-opus-5-6
extension ServerProblemL10n on ServerProblem {
  String localizedText(Uri address) {
    final server = address.authority;
    return switch (this) {
      ServerProblem.signUpClosed => t.signUpClosed(server: server),
      ServerProblem.invitationNeeded => t.invitationNeeded,
      ServerProblem.unknownAccount => t.unknownAccount(server: server),
      ServerProblem.tooManyRequests => t.tooManyRequests,
      ServerProblem.tooManySessions => t.tooManySessions,
      ServerProblem.notNikki => t.serverIsNotNikki(server: server),
      ServerProblem.unreachable => t.serverUnreachable(server: server),
      ServerProblem.accountExists ||
      ServerProblem.unknownSession ||
      ServerProblem.unauthorized ||
      ServerProblem.failed =>
        t.serverFailed(server: server),
    };
  }
}
