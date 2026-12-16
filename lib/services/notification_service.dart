import 'dart:typed_data';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Bildirimler: günlük hatırlatma, haftalık özet ve zamanlayıcı sınır uyarıları.
/// Zamanlayıcı uyarıları Android AlarmManager ile önceden planlanır; böylece
/// ekran kilitliyken veya uygulama arka plandayken de ses/titreşim verilir.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const int dailyId = 1;
  static const int weeklyId = 2;
  static const int timerIdBase = 2000;
  static const int timerIdEnd = 4000;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(_pickLocation());
    const init = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(init);
    final a = _android;
    if (a != null) {
      await a.createNotificationChannel(AndroidNotificationChannel(
        'timer_alerts',
        'Antrenman uyarıları',
        description: 'Koşu/yürüyüş geçişlerinde sesli ve titreşimli uyarı',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 500, 250, 500]),
      ));
      await a.createNotificationChannel(const AndroidNotificationChannel(
        'daily_reminder',
        'Günlük hatırlatma',
        description: 'Günlük antrenman hatırlatması',
        importance: Importance.high,
      ));
      await a.createNotificationChannel(const AndroidNotificationChannel(
        'weekly_summary',
        'Haftalık özet',
        description: 'Haftalık tamamlanma özeti',
        importance: Importance.defaultImportance,
      ));
    }
    _ready = true;
  }

  /// Cihazın saat dilimine en yakın konumu seçer (Türkiye için Europe/Istanbul).
  tz.Location _pickLocation() {
    final offset = DateTime.now().timeZoneOffset;
    final istanbul = tz.getLocation('Europe/Istanbul');
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (Duration(milliseconds: istanbul.timeZone(nowMs).offset) == offset) return istanbul;
    for (final loc in tz.timeZoneDatabase.locations.values) {
      if (Duration(milliseconds: loc.timeZone(nowMs).offset) == offset) return loc;
    }
    return tz.UTC;
  }

  Future<bool> requestPermissions() async {
    await init();
    final a = _android;
    if (a == null) return false;
    final granted = await a.requestNotificationsPermission();
    try {
      final exact = await a.canScheduleExactNotifications() ?? false;
      if (!exact) await a.requestExactAlarmsPermission();
    } catch (_) {}
    return granted ?? await areEnabled();
  }

  Future<bool> areEnabled() async {
    await init();
    final a = _android;
    if (a == null) return false;
    return await a.areNotificationsEnabled() ?? false;
  }

  Future<AndroidScheduleMode> _mode() async {
    try {
      final exact = await _android?.canScheduleExactNotifications() ?? false;
      return exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
    } catch (_) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
  }

  Future<void> scheduleTimerAlert({
    required int id,
    required String title,
    required String body,
    required int atMs,
  }) async {
    await init();
    if (atMs <= DateTime.now().millisecondsSinceEpoch) return;
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'timer_alerts',
        'Antrenman uyarıları',
        channelDescription: 'Koşu/yürüyüş geçişlerinde sesli ve titreşimli uyarı',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 500, 250, 500]),
        category: AndroidNotificationCategory.alarm,
        visibility: NotificationVisibility.public,
        autoCancel: true,
      ),
    );
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.fromMillisecondsSinceEpoch(tz.local, atMs),
      details,
      androidScheduleMode: await _mode(),
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> cancelTimerAlerts() async {
    await init();
    final pending = await _plugin.pendingNotificationRequests();
    for (final p in pending) {
      if (p.id >= timerIdBase && p.id < timerIdEnd) await _plugin.cancel(p.id);
    }
  }

  tz.TZDateTime _next(int hour, int minute, {int? weekday}) {
    final now = tz.TZDateTime.now(tz.local);
    var d = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (weekday != null) {
      while (d.weekday != weekday) {
        d = d.add(const Duration(days: 1));
      }
    }
    if (d.isBefore(now)) d = d.add(Duration(days: weekday != null ? 7 : 1));
    return d;
  }

  Future<void> setDailyReminder({required bool enabled, required int hour, required int minute}) async {
    await init();
    await _plugin.cancel(dailyId);
    if (!enabled) return;
    await _plugin.zonedSchedule(
      dailyId,
      'Spor Hayat',
      'Antrenman zamanı! Bugünkü planına göz at.',
      _next(hour, minute),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reminder',
          'Günlük hatırlatma',
          channelDescription: 'Günlük antrenman hatırlatması',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: await _mode(),
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Pazar 20:00. İçerik, uygulama en son açıldığındaki verilere göre hazırlanır.
  Future<void> setWeeklySummary({required bool enabled, required String body}) async {
    await init();
    await _plugin.cancel(weeklyId);
    if (!enabled) return;
    await _plugin.zonedSchedule(
      weeklyId,
      'Haftalık özet',
      body,
      _next(20, 0, weekday: DateTime.sunday),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'weekly_summary',
          'Haftalık özet',
          channelDescription: 'Haftalık tamamlanma özeti',
        ),
      ),
      androidScheduleMode: await _mode(),
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }
}
