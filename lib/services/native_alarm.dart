import 'package:flutter/services.dart';

/// Android'in alarm sistemiyle (AlarmManager + ön plan servisi) konuşan köprü.
class NativeAlarm {
  static const MethodChannel _ch = MethodChannel('com.sporhayat/alarm');
  static const int idBase = 100;
  static const int testId = 199;

  /// [ring] true ise alarm, [stop] çağrılana kadar (en fazla 15 dk) çalar.
  static Future<void> schedule({
    required int id,
    required int atMs,
    required String title,
    required String body,
    required bool ring,
  }) async {
    await _ch.invokeMethod<void>('schedule', {
      'id': id,
      'atMs': atMs,
      'title': title,
      'body': body,
      'ring': ring,
    });
  }

  static Future<void> cancelAll() async {
    await _ch.invokeMethod<void>('cancelAll');
  }

  static Future<void> stop() async {
    await _ch.invokeMethod<void>('stop');
  }
}
