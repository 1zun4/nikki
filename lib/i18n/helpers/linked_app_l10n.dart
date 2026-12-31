import 'package:mona/data/providers/linked_app_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/linked_apps/health_connect.dart';
import 'package:mona/services/linked_apps/health_records.dart';
import 'package:mona/services/linked_apps/linked_app.dart';

/// @agent claude-opus-5-6
extension AppProblemL10n on AppProblem {
  String localizedText(LinkedApp app) => switch (this) {
        AppProblem.unreachable when app is HealthConnect =>
          t.healthConnectInterrupted,
        AppProblem.unreachable => t.appUnreachable(app: app.name),
        AppProblem.busy => t.appBusy(app: app.name),
        AppProblem.wrongPassword => t.appWrongPassword(app: app.name),
        AppProblem.needsBrowser => t.appNeedsBrowser,
        AppProblem.signedOut => t.appSignedOut(app: app.name),
        AppProblem.nonsense => t.appNonsense(app: app.name),
        AppProblem.failed => t.appFailed(app: app.name),
        AppProblem.notStored => t.appNotStored,
        AppProblem.notAllowed => t.appNotAllowed(app: app.name),
        AppProblem.needsRestart => t.appNeedsRestart(app: app.name),
      };
}

/// @agent claude-opus-5-6
extension AppLinkL10n on AppLink {
  String? get localizedProblem =>
      isUnreadable ? t.appUnreadable : problem?.localizedText(app);
}

/// @agent claude-opus-5-6
extension HealthValueL10n on HealthValue {
  String get localizedName => switch (this) {
        HealthValue.sleep => t.sleep,
        HealthValue.heartRate => t.heartRate,
        HealthValue.restingHeartRate => t.restingHeartRate,
        HealthValue.hrv => t.hrv,
        HealthValue.bloodPressure => t.bloodPressure,
        HealthValue.steps => t.steps,
        HealthValue.activeEnergy => t.activeEnergy,
        HealthValue.weight => t.bodyWeight,
        HealthValue.food => t.bodyFood,
        HealthValue.water => t.water,
      };

  String get localizedDescription => switch (this) {
        HealthValue.sleep => t.healthSleepDescription,
        HealthValue.heartRate ||
        HealthValue.restingHeartRate =>
          t.healthAverageDescription,
        HealthValue.hrv => t.healthHrvDescription,
        HealthValue.bloodPressure => t.healthBloodPressureDescription,
        HealthValue.steps => t.healthStepsDescription,
        HealthValue.activeEnergy => t.healthActiveEnergyDescription,
        HealthValue.weight => t.healthWeightDescription,
        HealthValue.food => t.healthFoodDescription,
        HealthValue.water => t.healthWaterDescription,
      };
}
