import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'model/loan.dart';

class LoanReminders {
  static const demo = bool.fromEnvironment('DEMO');

  final plugin = FlutterLocalNotificationsPlugin();

  final timers = <int, Timer>{};

  final void Function(String) message;

  bool ready = false;

  LoanReminders(this.message);

  int idFor(Loan loan) {
    var id = 0;

    for (final n in loan.loanId.codeUnits) {
      id = (id * 31 + n) & 0x7fffffff;
    }

    return id;
  }

  DateTime reminderTime(Loan loan) {
    if (demo) {
      return loan.borrowedDateTime.add(const Duration(seconds: 30));
    }

    return loan.dueDateTime.subtract(const Duration(hours: 1));
  }

  Future<void> initialise() async {
    if (ready) return;

    ready =
        await plugin.initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings('@mipmap/ic_launcher'),

            iOS: DarwinInitializationSettings(
              requestAlertPermission: false,
              requestBadgePermission: false,
              requestSoundPermission: false,
            ),
          ),
        ) ==
        true;
  }

  Future<void> schedule(Loan loan, String name) async {
    final id = idFor(loan);

    const title = 'Equipment reminder';

    final body = demo
        ? 'Demo reminder: please return $name.'
        : '$name is due back in one hour.';

    if (kIsWeb) {
      bool allowed = false;

      try {
        await initialise();

        final web = plugin
            .resolvePlatformSpecificImplementation<
              WebFlutterLocalNotificationsPlugin
            >();

        allowed =
            ready &&
            web != null &&
            (web.permissionStatus == WebNotificationPermission.granted ||
                await web.requestNotificationsPermission() == true);
      } catch (e) {
        debugPrint('Browser permission: $e');
      }

      timers.remove(id)?.cancel();

      timers[id] = Timer(
        reminderTime(loan).difference(DateTime.now()),
        () async {
          timers.remove(id);

          if (allowed) {
            try {
              await plugin.show(id: id, title: title, body: body);

              return;
            } catch (e) {
              debugPrint('Browser notification: $e');
            }
          }

          message(body);
        },
      );

      message(
        allowed
            ? 'Reminder set. Keep this tab open.'
            : 'In-app reminder only. Keep this tab open.',
      );

      return;
    }

    await initialise();

    if (!ready) {
      throw StateError('Notifications unavailable');
    }

    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    final ios = plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();

    var mode = AndroidScheduleMode.exactAllowWhileIdle;

    if (android != null) {
      if (await android.requestNotificationsPermission() != true) {
        message('Loan saved. Notifications are disabled.');

        return;
      }

      if (await android.canScheduleExactNotifications() != true &&
          await android.requestExactAlarmsPermission() != true) {
        mode = AndroidScheduleMode.inexactAllowWhileIdle;
      }
    } else if (ios != null) {
      if (await ios.requestPermissions(alert: true, sound: true) != true) {
        message('Loan saved. Notifications are disabled.');

        return;
      }
    } else {
      message('Loan saved. Use Android or iOS for reminders.');

      return;
    }

    var time = reminderTime(loan);

    if (demo && !time.isAfter(DateTime.now())) {
      time = DateTime.now().add(const Duration(seconds: 30));
    }

    if (!time.isAfter(DateTime.now())) return;

    await plugin.zonedSchedule(
      id: id,

      title: title,

      body: body,

      scheduledDate: tz.TZDateTime.from(time, tz.UTC),

      androidScheduleMode: mode,

      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'loan_reminders',
          'Loan reminders',
          importance: Importance.high,
          priority: Priority.high,
        ),

        iOS: DarwinNotificationDetails(),
      ),
    );

    message(
      mode == AndroidScheduleMode.inexactAllowWhileIdle
          ? 'Reminder set. Android may deliver it late.'
          : 'Loan reminder scheduled.',
    );
  }

  Future<void> cancel(Loan loan) async {
    final id = idFor(loan);

    timers.remove(id)?.cancel();

    if (kIsWeb && !ready) return;

    await initialise();

    if (ready) {
      await plugin.cancel(id: id);
    }
  }

  void dispose() {
    for (final timer in timers.values) {
      timer.cancel();
    }

    timers.clear();
  }
}
