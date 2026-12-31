import 'package:mona/data/providers/linked_app_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/linked_apps/linked_app.dart';

/// @agent claude-opus-5-6
extension AppProblemL10n on AppProblem {
  String localizedText(LinkedApp app) => switch (this) {
        AppProblem.unreachable => t.appUnreachable(app: app.name),
        AppProblem.busy => t.appBusy(app: app.name),
        AppProblem.wrongPassword => t.appWrongPassword(app: app.name),
        AppProblem.needsBrowser => t.appNeedsBrowser,
        AppProblem.signedOut => t.appSignedOut(app: app.name),
        AppProblem.nonsense => t.appNonsense(app: app.name),
        AppProblem.failed => t.appFailed(app: app.name),
        AppProblem.notStored => t.appNotStored,
      };
}

/// @agent claude-opus-5-6
extension AppLinkL10n on AppLink {
  String? get localizedProblem =>
      isUnreadable ? t.appUnreadable : problem?.localizedText(app);
}
