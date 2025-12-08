import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notif =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tz.initializeTimeZones();

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
    );

    await _notif.initialize(settings);
  }

  static Future<void> scheduleDaily({
    required int hour,
    required int minute,
  }) async {
    await _notif.zonedSchedule(
      0, // ID Notifikasi
      "Saatnya membaca!", // Judul
      "Kamu belum membaca buku hari ini.", // Isi
      _nextInstance(hour, minute), // Waktu
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reminder',
          'Daily Reminder',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      // --- BARIS INI YANG WAJIB DITAMBAHKAN ---
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      // ----------------------------------------
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time, // Ulangi setiap hari
    );
  }

  static tz.TZDateTime _nextInstance(int h, int m) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime schedule = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      h,
      m,
    );

    // Jika waktu sudah lewat hari ini, jadwalkan untuk besok
    if (schedule.isBefore(now)) {
      schedule = schedule.add(const Duration(days: 1));
    }
    return schedule;
  }

  static Future<void> cancel() async {
    await _notif.cancel(0);
  }
}
