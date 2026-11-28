import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'settings.dart';

/// Випадкові сповіщення у вибраних вікнах дня.
///
/// Кожне сповіщення планується як окремий момент часу (без повторів),
/// тому часовий пояс не важливий: використовуємо UTC як абсолютну мітку.
/// Розклад перераховується при кожному запуску застосунку, при зміні
/// налаштувань і після збереження запису.
class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// true, якщо застосунок відкрито дотиком по сповіщенню.
  static bool launchedFromNotification = false;

  static const int _daysAhead = 7;

  static Future<void> init({
    required void Function() onOpenCheckin,
  }) async {
    if (kIsWeb) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.UTC);

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
      const InitializationSettings(android: android),
      onDidReceiveNotificationResponse: (_) => onOpenCheckin(),
    );

    final details = await _plugin.getNotificationAppLaunchDetails();
    launchedFromNotification = details?.didNotificationLaunchApp ?? false;
  }

  /// Запитує дозвіл на сповіщення (Android 13+). Повертає true, якщо дозволено.
  static Future<bool> requestPermission() async {
    if (kIsWeb) return true;
    final impl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await impl?.requestNotificationsPermission();
    return granted ?? false;
  }

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'checkin',
      'Нагадування про емоції',
      channelDescription: 'Випадкові нагадування назвати те, що відчуваєш',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
  );

  static Future<void> showTest() async {
    if (kIsWeb) return;
    await _plugin.show(
      9999,
      'Що зараз у тобі?',
      'Назви те, що відчувається. Це займе хвилину.',
      _details,
    );
  }

  static Future<void> cancelAll() async {
    if (!kIsWeb) await _plugin.cancelAll();
  }

  /// Скасовує старі сповіщення й планує нові на найближчі дні.
  static Future<void> reschedule(AppSettings s) async {
    if (kIsWeb) return;
    await _plugin.cancelAll();
    if (!s.notificationsOn) return;

    final rnd = math.Random();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final earliest = now.add(const Duration(minutes: 2));

    for (var d = 0; d < _daysAhead; d++) {
      final day = today.add(Duration(days: d));
      for (var i = 0; i < s.windows.length; i++) {
        final w = s.windows[i];
        if (!w.enabled || w.endMin <= w.startMin) continue;
        final offset = w.startMin + rnd.nextInt(w.endMin - w.startMin);
        final when = day.add(Duration(minutes: offset));
        if (when.isBefore(earliest)) continue;
        await _plugin.zonedSchedule(
          d * 10 + i,
          'Що зараз у тобі?',
          'Назви те, що відчувається. Це займе хвилину.',
          tz.TZDateTime.from(when, tz.UTC),
          _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    }
  }
}
