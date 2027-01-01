// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'dart:convert';
import 'dart:math';
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/distribution.dart';
import 'package:mona/services/reminder_notes.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

typedef NotificationPayload = ({
  int? scheduleId,
  int? stockId,
  DateTime scheduledTime,
  Date? scheduledDate,
  TimeOfDay? slotTime,
  List<RemindedDose> together,
  int? notificationId,
});

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class NotificationService {
  @visibleForTesting
  static FlutterLocalNotificationsPlugin Function()? createPlugin =
      () => FlutterLocalNotificationsPlugin();

  @visibleForTesting
  static bool Function()? isPlatformSupported = () => isMobile;

  late final FlutterLocalNotificationsPlugin _notificationsPlugin;

  NotificationService({FlutterLocalNotificationsPlugin? plugin}) {
    _notificationsPlugin =
        plugin ?? (createPlugin?.call() ?? FlutterLocalNotificationsPlugin());
  }

  bool _initialized = false;

  bool get isInitialized => _initialized;

  AndroidFlutterLocalNotificationsPlugin? get _androidImplementation =>
      _notificationsPlugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  IOSFlutterLocalNotificationsPlugin? get _iosImplementation =>
      _notificationsPlugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();

  Future<void> initialize(
      {void Function(NotificationPayload tap)? onTap}) async {
    if (_initialized) return;

    tzdata.initializeTimeZones();
    final TimezoneInfo currentTimeZone =
        await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(currentTimeZone.identifier));

    const androidSettings =
        AndroidInitializationSettings('ic_launcher_monochrome');

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _notificationsPlugin.initialize(
      settings: InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload =
            _decodePayload(response.payload, notificationId: response.id);
        if (payload != null) onTap?.call(payload);
      },
      onDidReceiveBackgroundNotificationResponse:
          onBackgroundNotificationResponse,
    );

    _initialized = true;
  }

  Future<NotificationPayload?> getAppLaunchTap() async {
    final details =
        await _notificationsPlugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;

    final response = details.notificationResponse;
    if (response == null) return null;

    return _decodePayload(response.payload, notificationId: response.id);
  }

  static const _scheduleIdKey = 'scheduleId';
  static const _stockIdKey = 'stockId';
  static const _scheduledTimeKey = 'scheduledTime';
  static const _utcOffsetKey = 'utcOffset';
  static const _scheduledDateKey = 'scheduledDate';
  static const _slotTimeKey = 'slotTime';
  static const _togetherKey = 'together';
  static const _showJustTakenKey = 'showJustTaken';
  static const _justTakenLabelKey = 'justTakenLabel';
  static const _skipLabelKey = 'skipLabel';
  static const _isAnnouncementKey = 'isAnnouncement';
  static const _scheduleModeKey = 'scheduleMode';
  static const _isRepeatingKey = 'isRepeating'; // TODO: remove

  String encodePayload({
    required int? scheduleId,
    int? stockId,
    required DateTime scheduledTime,
    Date? scheduledDate,
    TimeOfDay? slotTime,
    List<RemindedDose> together = const [],
    bool showJustTakenAction = false,
    String? justTakenLabel,
    String? skipLabel,
    bool isAnnouncement = false,
    AndroidScheduleMode? androidScheduleMode,
  }) =>
      jsonEncode({
        if (scheduleId != null) _scheduleIdKey: scheduleId,
        if (stockId != null) _stockIdKey: stockId,
        _scheduledTimeKey: scheduledTime.toIso8601String(),
        _utcOffsetKey: scheduledTime.timeZoneOffset.inMinutes,
        if (scheduledDate != null)
          _scheduledDateKey: formatSlotDate(scheduledDate),
        if (slotTime != null) _slotTimeKey: formatSlotTime(slotTime),
        if (together.isNotEmpty)
          _togetherKey: [for (final dose in together) encodeDose(dose)],
        if (showJustTakenAction) _showJustTakenKey: true,
        if (showJustTakenAction && justTakenLabel != null)
          _justTakenLabelKey: justTakenLabel,
        if (skipLabel != null) _skipLabelKey: skipLabel,
        if (isAnnouncement) _isAnnouncementKey: true,
        if (androidScheduleMode != null)
          _scheduleModeKey: androidScheduleMode.name,
      });

  NotificationPayload? _decodePayload(String? raw, {int? notificationId}) {
    if (raw == null || raw.isEmpty) return null;

    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      return null;
    }
    if (decoded is! Map) return null;
    final stockId = decoded[_stockIdKey];
    final scheduleId = decoded[_scheduleIdKey];
    final scheduledTime =
        (decoded[_scheduledTimeKey] as String?)?.toDateTimeOrNull;
    if (scheduledTime == null) return null;
    if (stockId is! int &&
        (scheduleId is! int || decoded[_isAnnouncementKey] == true)) {
      return null;
    }

    return (
      scheduleId: scheduleId is int ? scheduleId : null,
      stockId: stockId is int ? stockId : null,
      scheduledTime: scheduledTime,
      scheduledDate: parseSlotDate(decoded[_scheduledDateKey] as String?),
      slotTime: parseSlotTime(decoded[_slotTimeKey] as String?),
      together: scheduleId is int && decoded.containsKey(_togetherKey)
          ? decodeDoses(decoded).skip(1).toList()
          : const <RemindedDose>[],
      notificationId: notificationId,
    );
  }

  Future<void> cancel(int id) => _notificationsPlugin.cancel(id: id);

  Future<List<PendingNotificationRequest>> pendingNotifications() =>
      _notificationsPlugin.pendingNotificationRequests();

  Future<void> cancelAllPendingNotifications() =>
      _notificationsPlugin.cancelAllPendingNotifications();

  NotificationDetails _notificationDetails({
    bool showJustTakenAction = false,
    String? justTakenLabel,
    String? skipLabel,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'medication_intakes',
        'Medication Intakes',
        channelDescription: 'Notifications for medication intakes',
        importance: Importance.max,
        priority: Priority.max,
        actions: [
          if (showJustTakenAction)
            AndroidNotificationAction(
              justTakenActionId,
              justTakenLabel ?? 'Just taken',
              cancelNotification: true,
              showsUserInterface: false,
            ),
          if (skipLabel != null)
            AndroidNotificationAction(
              skipActionId,
              skipLabel,
              cancelNotification: true,
              showsUserInterface: false,
            ),
        ],
      ),
      iOS: const DarwinNotificationDetails(
        interruptionLevel: InterruptionLevel.timeSensitive,
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  Future<void> requestNotificationPermission() async {
    if (isAndroid) {
      await _androidImplementation?.requestNotificationsPermission();
      await _androidImplementation?.requestExactAlarmsPermission();
    } else if (isIOS) {
      await _iosImplementation?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
    }
  }

  Future<bool> hasPermission() async {
    if (isAndroid) {
      final granted = await _androidImplementation?.areNotificationsEnabled();
      return granted ?? false;
    }

    if (isIOS) {
      final granted = await _iosImplementation?.checkPermissions();
      return granted?.isEnabled ?? false;
    }

    return true;
  }

  Future<bool> canScheduleExactAlarms() async {
    if (!isAndroid) return true;
    final canSchedule =
        await _androidImplementation?.canScheduleExactNotifications();
    return canSchedule ?? false;
  }

  Future<AndroidScheduleMode> scheduleMode() async {
    final useExact = await canScheduleExactAlarms();
    return useExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<void> showNotification({
    int? id,
    String? title,
    String? body,
    String? payload,
    bool showJustTakenAction = false,
    String? justTakenLabel,
    String? skipLabel,
  }) async {
    id ??= Random().nextInt(1 << 31);

    final supported = isPlatformSupported?.call() ?? isMobile;
    if (!supported) {
      debugPrint('Notification id $id: $title - $body');
      return;
    }

    await _notificationsPlugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _notificationDetails(
        showJustTakenAction: showJustTakenAction,
        justTakenLabel: justTakenLabel,
        skipLabel: skipLabel,
      ),
      payload: payload,
    );
  }

  Future<void> scheduleNotification({
    required int id,
    required int? scheduleId,
    int? stockId,
    required String title,
    required String body,
    required DateTime scheduledTime,
    Date? scheduledDate,
    TimeOfDay? slotTime,
    List<RemindedDose> together = const [],
    bool showJustTakenAction = false,
    String? justTakenLabel,
    String? skipLabel,
    bool isAnnouncement = false,
    AndroidScheduleMode? androidScheduleMode,
  }) async {
    final payload = encodePayload(
      scheduleId: scheduleId,
      stockId: stockId,
      scheduledTime: scheduledTime,
      scheduledDate: scheduledDate,
      slotTime: slotTime,
      together: together,
      showJustTakenAction: showJustTakenAction,
      justTakenLabel: justTakenLabel,
      skipLabel: skipLabel,
      isAnnouncement: isAnnouncement,
      androidScheduleMode: androidScheduleMode,
    );
    await _notificationsPlugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(scheduledTime, tz.local),
      notificationDetails: _notificationDetails(
        showJustTakenAction: showJustTakenAction,
        justTakenLabel: justTakenLabel,
        skipLabel: skipLabel,
      ),
      androidScheduleMode: androidScheduleMode ?? await scheduleMode(),
      payload: payload,
    );
  }

  Future<void> cancelAllNotifications() async {
    await _notificationsPlugin.cancelAll();
  }

  Future<void> cancelPendingNotifications() async {
    final pendingNotifications =
        await _notificationsPlugin.pendingNotificationRequests();

    for (final notification in pendingNotifications) {
      await _notificationsPlugin.cancel(id: notification.id);
    }
  }

  Future<List<PendingNotificationRequest>> get _pastPendingNotifications async {
    final pendingNotifications =
        await _notificationsPlugin.pendingNotificationRequests();

    return pendingNotifications.where((notification) {
      final Object? payload;
      try {
        payload = jsonDecode(notification.payload ?? '{}');
      } catch (_) {
        return false;
      }
      if (payload is! Map) return false;
      if (payload[_isRepeatingKey] == true) return false; // TODO: remove
      final scheduledTime =
          (payload[_scheduledTimeKey] as String?)?.toDateTimeOrNull;
      if (scheduledTime == null) return false;
      return !scheduledTime.isAfter(clock.now());
    }).toList();
  }

  Future<void> triggerPastPendingNotifications() async {
    final pastPendingNotifications = await _pastPendingNotifications;
    for (final notification in pastPendingNotifications) {
      var showJustTaken = false;
      String? justTakenLabel;
      String? skipLabel;
      try {
        final decoded = jsonDecode(notification.payload ?? '{}');
        if (decoded is Map) {
          showJustTaken = decoded[_showJustTakenKey] == true;
          final rawLabel = decoded[_justTakenLabelKey];
          if (rawLabel is String) justTakenLabel = rawLabel;
          final rawSkipLabel = decoded[_skipLabelKey];
          if (rawSkipLabel is String) skipLabel = rawSkipLabel;
        }
      } catch (_) {}
      await showNotification(
        title: notification.title,
        body: notification.body,
        payload: notification.payload,
        showJustTakenAction: showJustTaken,
        justTakenLabel: justTakenLabel,
        skipLabel: skipLabel,
      );
    }
  }
}
