import 'dart:math' as math;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:nutrilens/features/ramadan/domain/ramadan_schedule.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Schedules the daily "log a meal" reminder.
///
/// Always a one-shot [zonedSchedule], never an OS-level repeating trigger:
/// a repeating alarm has no clean way to skip a single day, so instead the
/// caller recomputes and reschedules on every relevant event —
/// [rescheduleDailyReminder] cancels whatever is pending and, unless the
/// user already logged a meal today, arms exactly one future notification
/// for the next upcoming 19:00. Call it after every meal save
/// (`mealLoggedToday: true` — skip today, arm tomorrow) and once per app
/// launch (`mealLoggedToday`: computed from local data — covers the case
/// where a previous day's reminder already fired and nothing re-armed it).
class NotificationService {
  static const _reminderId = 1001;
  static const _reminderHour = 19;
  static const _channelId = 'daily_meal_reminder';
  static const _channelName = 'Öğün Hatırlatma';

  static const _waterChannelId = 'water_reminder';
  static const _waterChannelName = 'Su Hatırlatma';
  static const _waterBaseId = 2000;

  /// Upper bound shared with Ramadan slots (normal days arm at most 8).
  static const _waterMaxCount = 14;

  static const _ramadanChannelId = 'ramadan_reminder';
  static const _ramadanChannelName = 'Ramazan Hatırlatma';

  /// Sahur ids: 3000-3006 (7 slots), Iftar ids: 3010-3016 (7 slots).
  static const _ramadanSahurIdRange = 7;
  static const _ramadanIftarIdRange = 7;

  static const _fastingTargetId = 4000;
  static const _fastingChannelId = 'fasting_reminder';
  static const _fastingChannelName = 'Oruç Hatırlatma';

  static const _weightBaseId = 5000;
  static const _weightMaxCount = 4;
  static const _weightChannelId = 'weight_reminder';
  static const _weightChannelName = 'Kilo Hatırlatma';

  static const _weeklySummaryId = 6000;
  static const _reengageId = 6001;
  static const _counterfeitAlertId = 6002;
  static const _retentionChannelId = 'retention_reminder';
  static const _retentionChannelName = 'Haftalık Özet ve Bilgilendirme';

  static const _breathingBaseId = 7000;
  static const _breathingMaxCount = 7;
  static const _breathingChannelId = 'breathing_reminder';
  static const _breathingChannelName = 'Nefes Hatırlatma';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _tzReady = false;

  NotificationService(this._plugin);

  /// Which reminder a notification id belongs to, for the open event. The
  /// id ranges are the ones each scheduler above uses, so no payload is
  /// needed and notifications armed by older builds are counted too.
  static String typeForId(int? id) {
    if (id == null) return 'other';
    if (id == _reminderId) return 'meal';
    if (id >= _waterBaseId && id < _waterBaseId + _waterMaxCount) {
      return 'water';
    }
    if (id >= 3000 && id < 3010 + _ramadanIftarIdRange) return 'ramadan';
    if (id == _fastingTargetId) return 'fasting';
    if (id >= _weightBaseId && id < _weightBaseId + _weightMaxCount) {
      return 'weight';
    }
    if (id >= _breathingBaseId && id < _breathingBaseId + _breathingMaxCount) {
      return 'breathing';
    }
    if (id == _weeklySummaryId) return 'weekly_summary';
    if (id == _reengageId) return 'reengage';
    if (id == _counterfeitAlertId) return 'counterfeit';
    return 'other';
  }

  /// [onOpened] gets the [typeForId] of a tapped notification, both while
  /// the app is running and when the tap is what launched it.
  Future<void> init({void Function(String type)? onOpened}) async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      ),
      onDidReceiveNotificationResponse: onOpened == null
          ? null
          : (response) => onOpened(typeForId(response.id)),
    );
    if (onOpened == null) return;
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch != null && launch.didNotificationLaunchApp) {
      onOpened(typeForId(launch.notificationResponse?.id));
    }
  }

  /// idempotent — safe to call from every code path that needs a correct
  /// [tz.local] without each one tracking init order itself.
  Future<void> _ensureTimezone() async {
    if (_tzReady) return;
    tz_data.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Unrecognised platform identifier — falls back to UTC. Only DST
      // transitions drift by an hour then; the day the reminder lands on
      // is still correct, which is the part that matters here.
      tz.setLocalLocation(tz.UTC);
    }
    _tzReady = true;
  }

  /// Requests OS notification permission and reports whether it is granted.
  /// Both platforms show their system dialog at most once per install
  /// regardless of call count — callers still gate this behind their own
  /// one-shot flag (see `NotificationPromptStore`) so the ask happens at a
  /// deliberate moment rather than on every app launch.
  ///
  /// Concurrent calls share the request already in flight: the plugin throws
  /// `permissionRequestInProgress` on a second ask while the first dialog is
  /// open (NUTRILENS-14). Once it settles — success or error — the next call
  /// asks the OS again.
  Future<bool> requestPermission() {
    return _permissionRequest ??= _requestPermissionOnce().whenComplete(() {
      _permissionRequest = null;
    });
  }

  Future<bool>? _permissionRequest;

  Future<bool> _requestPermissionOnce() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await ios?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        ) ??
        false;
  }

  /// Reports whether the OS currently permits local notifications, without
  /// showing the system permission dialog (unlike [requestPermission]) —
  /// safe to call from a build method to decide whether to show a
  /// "notifications are off" nudge.
  Future<bool> notificationsPermitted() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.areNotificationsEnabled() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return (await ios?.checkPermissions())?.isEnabled ?? false;
  }

  /// Cancels any pending reminder and, unless [mealLoggedToday], arms a
  /// fresh one-shot for the next 19:00 that hasn't passed yet (today's if
  /// it's still ahead, otherwise tomorrow's).
  Future<void> rescheduleDailyReminder({
    required bool mealLoggedToday,
    required String title,
    required String body,
  }) async {
    await _plugin.cancel(id: _reminderId);
    if (mealLoggedToday) return;

    await _ensureTimezone();
    final now = tz.TZDateTime.now(tz.local);
    var target = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      _reminderHour,
    );
    if (!target.isAfter(now)) {
      target = target.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      id: _reminderId,
      title: title,
      body: body,
      scheduledDate: target,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  /// Replaces every pending water reminder with [times] (wall-clock, local).
  /// Ids are sequential from 2000 so a shorter list never leaves stale
  /// reminders behind — all 14 ids are cancelled first.
  ///
  /// `times` is trusted to be computed against a "now" that may be a few
  /// seconds stale by the time this runs (goal resolution, a DB read, and
  /// 14 cancels all await first) — flutter_local_notifications throws
  /// `ArgumentError` for a `scheduledDate` that has already passed, so each
  /// slot is re-checked against the current clock right before scheduling
  /// and skipped rather than aborting the whole batch.
  Future<void> rescheduleWaterReminders({
    required List<DateTime> times,
    required String title,
    required String body,
  }) async {
    await cancelWaterReminders();
    if (times.isEmpty) return;

    await _ensureTimezone();
    final count = math.min(times.length, _waterMaxCount);
    var armed = 0;
    for (var i = 0; i < count; i++) {
      final t = times[i];
      final scheduled = tz.TZDateTime(
        tz.local,
        t.year,
        t.month,
        t.day,
        t.hour,
        t.minute,
      );
      if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) continue;
      await _plugin.zonedSchedule(
        id: _waterBaseId + armed,
        title: title,
        body: body,
        scheduledDate: scheduled,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _waterChannelId,
            _waterChannelName,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
      armed++;
    }
  }

  /// Replaces every pending weigh-in reminder with [times] (wall-clock,
  /// local), same contract as [rescheduleWaterReminders].
  Future<void> rescheduleWeightReminders({
    required List<DateTime> times,
    required String title,
    required String body,
  }) async {
    await cancelWeightReminders();
    if (times.isEmpty) return;

    await _ensureTimezone();
    final count = math.min(times.length, _weightMaxCount);
    for (var i = 0; i < count; i++) {
      final t = times[i];
      final scheduled = tz.TZDateTime(
        tz.local,
        t.year,
        t.month,
        t.day,
        t.hour,
        t.minute,
      );
      if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) continue;
      await _plugin.zonedSchedule(
        id: _weightBaseId + i,
        title: title,
        body: body,
        scheduledDate: scheduled,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _weightChannelId,
            _weightChannelName,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
    }
  }

  /// Replaces every pending breathing reminder with [times] (wall-clock,
  /// local), same contract as [rescheduleWaterReminders].
  Future<void> rescheduleBreathingReminders({
    required List<DateTime> times,
    required String title,
    required String body,
  }) async {
    await cancelBreathingReminders();
    if (times.isEmpty) return;

    await _ensureTimezone();
    final count = math.min(times.length, _breathingMaxCount);
    for (var i = 0; i < count; i++) {
      final t = times[i];
      final scheduled = tz.TZDateTime(
        tz.local,
        t.year,
        t.month,
        t.day,
        t.hour,
        t.minute,
      );
      if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) continue;
      await _plugin.zonedSchedule(
        id: _breathingBaseId + i,
        title: title,
        body: body,
        scheduledDate: scheduled,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _breathingChannelId,
            _breathingChannelName,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
    }
  }

  Future<void> cancelBreathingReminders() async {
    for (var i = 0; i < _breathingMaxCount; i++) {
      await _plugin.cancel(id: _breathingBaseId + i);
    }
  }

  Future<void> cancelWeightReminders() async {
    for (var i = 0; i < _weightMaxCount; i++) {
      await _plugin.cancel(id: _weightBaseId + i);
    }
  }

  Future<void> cancelWaterReminders() async {
    for (var i = 0; i < _waterMaxCount; i++) {
      await _plugin.cancel(id: _waterBaseId + i);
    }
  }

  /// Replaces every pending Ramadan notification (sahur/iftar) with [items].
  /// All 14 ids (3000-3006 for sahur, 3010-3016 for iftar) are cancelled first.
  ///
  /// Past notifications are skipped (same guard as water reminders). Uses the
  /// appropriate title/body based on notification kind — [sahurBody] is
  /// called with that item's [RamadanNotification.imsakAt] so the text
  /// always states the real imsak instant (see D2).
  ///
  /// Scheduled exact (D1) when the OS currently allows it, else inexact —
  /// re-checked on every call rather than cached, since the user can flip
  /// the "Alarms & reminders" permission from Settings at any time (D3).
  /// Water and meal reminders are unaffected; they always stay inexact.
  Future<void> rescheduleRamadanNotifications({
    required List<RamadanNotification> items,
    required String sahurTitle,
    required String Function(DateTime imsak) sahurBody,
    required String iftarTitle,
    required String iftarBody,
  }) async {
    await cancelRamadanNotifications();
    if (items.isEmpty) return;

    await _ensureTimezone();
    final scheduleMode = await canScheduleExact()
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    for (final notification in items) {
      final scheduled = tz.TZDateTime(
        tz.local,
        notification.at.year,
        notification.at.month,
        notification.at.day,
        notification.at.hour,
        notification.at.minute,
      );
      if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) continue;

      final (title, body) = notification.kind == RamadanNotificationKind.sahur
          ? (sahurTitle, sahurBody(notification.imsakAt!))
          : (iftarTitle, iftarBody);

      await _plugin.zonedSchedule(
        id: notification.id,
        title: title,
        body: body,
        scheduledDate: scheduled,
        androidScheduleMode: scheduleMode,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _ramadanChannelId,
            _ramadanChannelName,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
    }
  }

  Future<void> cancelRamadanNotifications() async {
    // Sahur: 3000-3006
    for (var i = 0; i < _ramadanSahurIdRange; i++) {
      await _plugin.cancel(id: 3000 + i);
    }
    // Iftar: 3010-3016
    for (var i = 0; i < _ramadanIftarIdRange; i++) {
      await _plugin.cancel(id: 3010 + i);
    }
  }

  /// Schedules the single "fast target reached" notification (id 4000).
  /// Cancels any existing one first, then skips arming a new one if [at] is
  /// already in the past. Exact vs inexact mirrors
  /// [rescheduleRamadanNotifications] — exact when the OS currently allows
  /// it, else inexact, re-checked on every call.
  ///
  /// [title]/[body] are supplied by the caller and must be precomputed —
  /// the body must state the fast's target length (e.g. "16 saatlik
  /// orucunu tamamladin"), never a countdown ("X dakika kaldi"): an inexact
  /// delivery can arrive late, and a countdown would then read as false by
  /// the time the user sees it, while a fixed length stays true regardless
  /// of delivery delay.
  Future<void> scheduleFastingTarget({
    required DateTime at,
    required String title,
    required String body,
  }) async {
    await cancelFastingTarget();

    await _ensureTimezone();
    final scheduled = tz.TZDateTime(
      tz.local,
      at.year,
      at.month,
      at.day,
      at.hour,
      at.minute,
      at.second, // never fire early: target minute, not just start minute
    );
    if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) return;

    final scheduleMode = await canScheduleExact()
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    await _plugin.zonedSchedule(
      id: _fastingTargetId,
      title: title,
      body: body,
      scheduledDate: scheduled,
      androidScheduleMode: scheduleMode,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _fastingChannelId,
          _fastingChannelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  Future<void> cancelFastingTarget() async {
    await _plugin.cancel(id: _fastingTargetId);
  }

  Future<void> cancelWeeklySummary() => _plugin.cancel(id: _weeklySummaryId);

  /// Pazar akşamı tek seferlik haftalık özet bildirimi (id 6000).
  Future<void> scheduleWeeklySummary({
    required DateTime at,
    required String title,
    required String body,
  }) async {
    await _plugin.cancel(id: _weeklySummaryId);
    await _ensureTimezone();
    final scheduled = tz.TZDateTime(
      tz.local,
      at.year,
      at.month,
      at.day,
      at.hour,
      at.minute,
    );
    if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) return;

    await _plugin.zonedSchedule(
      id: _weeklySummaryId,
      title: title,
      body: body,
      scheduledDate: scheduled,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _retentionChannelId,
          _retentionChannelName,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  /// 7 gün sessizlik sonrası tek seferlik geri çağırma (id 6001).
  Future<void> scheduleDormantReengage({
    required DateTime at,
    required String title,
    required String body,
  }) async {
    await _plugin.cancel(id: _reengageId);
    await _ensureTimezone();
    final scheduled = tz.TZDateTime(
      tz.local,
      at.year,
      at.month,
      at.day,
      at.hour,
      at.minute,
    );
    if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) return;

    await _plugin.zonedSchedule(
      id: _reengageId,
      title: title,
      body: body,
      scheduledDate: scheduled,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _retentionChannelId,
          _retentionChannelName,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  /// Geçmişte taranan bir ürün yeni Tarım Bakanlığı listesiyle eşleşince
  /// tek seferlik yerel bilgilendirme gösterir (id 6002).
  Future<void> showCounterfeitAlert({
    required String title,
    required String body,
  }) async {
    await _plugin.show(
      id: _counterfeitAlertId,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _retentionChannelId,
          _retentionChannelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  Future<void> cancelRetentionNotifications() async {
    await _plugin.cancel(id: _weeklySummaryId);
    await _plugin.cancel(id: _reengageId);
    await _plugin.cancel(id: _counterfeitAlertId);
  }

  /// Whether the OS currently permits exact alarms (Android 12+'s "Alarms &
  /// reminders" toggle). Always false on iOS, where the concept doesn't
  /// exist — [rescheduleRamadanNotifications] falls back to inexact there,
  /// same as before this permission existed.
  Future<bool> canScheduleExact() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return false;
    return await android.canScheduleExactNotifications() ?? false;
  }

  /// Shows the OS's "Alarms & reminders" settings screen so the user can
  /// grant exact-alarm scheduling. A thin wrapper so callers (e.g.
  /// `RamadanController`) never touch the plugin directly. No-op on iOS.
  Future<void> requestExactAlarms() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.requestExactAlarmsPermission();
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(FlutterLocalNotificationsPlugin());
});
