import 'package:decimal/decimal.dart';
import 'package:mockito/mockito.dart';
import 'package:mona/controllers/notification_planner.dart';
import 'package:mona/controllers/notification_scheduler.dart';
import 'package:mona/controllers/stock.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/planned_notification.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/services/preferences_service.dart';

/// @agent claude-opus-5-6
NotificationScheduler schedulerFor(
  NotificationPlanner planner,
  PreferencesService preferences, {
  ScheduleStateProvider? scheduleStateProvider,
  Draw? Function(MedicationSchedule schedule, Decimal dose)? drawOf,
  List<StockNotice> Function()? stockNotices,
}) =>
    NotificationScheduler(
      preferences,
      () => [
        PersonReminders(
          planner is Mock ? _OneByOne(planner) : planner,
          preferences,
          states: scheduleStateProvider,
          drawOf: drawOf,
        ),
      ],
      stockNotices: stockNotices,
    );

/// @agent claude-opus-5-6
class _OneByOne implements NotificationPlanner {
  final NotificationPlanner _planner;

  const _OneByOne(this._planner);

  @override
  List<PlannedNotification> planNotifications({required int maxScheduled}) =>
      _planner.planNotifications(maxScheduled: maxScheduled);

  @override
  List<List<PlannedNotification>> plansPerSchedule(
          {required int maxScheduled}) =>
      [
        for (final plan in planNotifications(maxScheduled: maxScheduled))
          [plan],
      ];
}
