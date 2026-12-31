import 'package:mona/data/providers/sync_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/sync/linked_app.dart';

/// @agent claude-opus-5-6
extension SyncProblemL10n on SyncProblem {
  String localizedText(LinkedApp app) => switch (this) {
        SyncProblem.unreachable => t.syncUnreachable(app: app.name),
        SyncProblem.busy => t.syncBusy(app: app.name),
        SyncProblem.wrongPassword => t.syncWrongPassword(app: app.name),
        SyncProblem.needsBrowser => t.syncNeedsBrowser,
        SyncProblem.signedOut => t.syncSignedOut(app: app.name),
        SyncProblem.nonsense => t.syncNonsense(app: app.name),
        SyncProblem.failed => t.syncFailed(app: app.name),
        SyncProblem.notStored => t.syncNotStored,
      };
}

/// @agent claude-opus-5-6
extension AppLinkL10n on AppLink {
  String? get localizedProblem =>
      isUnreadable ? t.syncUnreadable : problem?.localizedText(app);
}
