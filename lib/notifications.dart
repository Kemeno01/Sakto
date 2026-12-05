part of 'main.dart';

final _notifs = FlutterLocalNotificationsPlugin();
bool _notifsReady = false;

Future<void> initNotifications() async {
  if (kIsWeb) return;
  try {
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Manila'));
    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _notifs.initialize(settings: initSettings);
    _notifsReady = true;
  } catch (e) {
    debugPrint('Notifications init skipped: $e');
  }
}

Future<bool> requestBillReminderPermission() async {
  if (kIsWeb || !_notifsReady) return false;
  try {
    final android = _notifs.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? true;
    }
    final ios = _notifs.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return await ios.requestPermissions(alert: true, badge: true, sound: true) ?? false;
    }
  } catch (e) {
    debugPrint('Notification permission request failed: $e');
  }
  return true;
}

Future<void> syncBillReminders(List<RecurringBill> bills, {required bool enabled}) async {
  if (kIsWeb || !_notifsReady) return;
  try {
    await _notifs.cancelAll();
    if (!enabled || bills.isEmpty) return;
    final now = tz.TZDateTime.now(tz.local);
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'sakto_bills',
        'Monthly Bills',
        channelDescription: 'Reminders for upcoming monthly bills',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(),
    );
    for (final b in bills) {
      // Remind at 9:00 AM one day before due day (or on day 1 if due day is 1).
      final targetDay = b.dayOfMonth > 1 ? b.dayOfMonth - 1 : 1;
      final daysInCurMonth = DateTime(now.year, now.month + 1, 0).day;
      var scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        math.min(targetDay, daysInCurMonth),
        9,
        0,
      );
      if (!scheduled.isAfter(now)) {
        final nextMonth = DateTime(now.year, now.month + 1, 1);
        final daysInNext = DateTime(nextMonth.year, nextMonth.month + 1, 0).day;
        scheduled = tz.TZDateTime(
          tz.local,
          nextMonth.year,
          nextMonth.month,
          math.min(targetDay, daysInNext),
          9,
          0,
        );
      }
      final timing = b.dayOfMonth > 1 ? 'due tomorrow' : 'due today';
      await _notifs.zonedSchedule(
        id: 1000 + b.id,
        title: '${b.name} (${fmt(b.amt)})',
        body: 'Monthly bill $timing · #${b.bucket}',
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfMonthAndTime,
      );
    }
  } catch (e) {
    debugPrint('Bill reminders sync skipped: $e');
  }
}
