import 'package:flutter/material.dart';

class AppSettings {
  final bool dailyReminder;
  final int reminderHour;
  final int reminderMinute;
  final bool weeklySummary;
  final String defaultMode; // normal | alarm
  final bool keepScreenOn;
  final String themeMode; // system | light | dark
  final bool swimSuggestion;
  final int swimDay; // DateTime.weekday

  const AppSettings({
    this.dailyReminder = true,
    this.reminderHour = 19,
    this.reminderMinute = 0,
    this.weeklySummary = true,
    this.defaultMode = 'normal',
    this.keepScreenOn = true,
    this.themeMode = 'system',
    this.swimSuggestion = true,
    this.swimDay = 6,
  });

  ThemeMode get themeModeValue {
    switch (themeMode) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  AppSettings copyWith({
    bool? dailyReminder,
    int? reminderHour,
    int? reminderMinute,
    bool? weeklySummary,
    String? defaultMode,
    bool? keepScreenOn,
    String? themeMode,
    bool? swimSuggestion,
    int? swimDay,
  }) =>
      AppSettings(
        dailyReminder: dailyReminder ?? this.dailyReminder,
        reminderHour: reminderHour ?? this.reminderHour,
        reminderMinute: reminderMinute ?? this.reminderMinute,
        weeklySummary: weeklySummary ?? this.weeklySummary,
        defaultMode: defaultMode ?? this.defaultMode,
        keepScreenOn: keepScreenOn ?? this.keepScreenOn,
        themeMode: themeMode ?? this.themeMode,
        swimSuggestion: swimSuggestion ?? this.swimSuggestion,
        swimDay: swimDay ?? this.swimDay,
      );

  Map<String, dynamic> toMap() => {
        'dailyReminder': dailyReminder,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
        'weeklySummary': weeklySummary,
        'defaultMode': defaultMode,
        'keepScreenOn': keepScreenOn,
        'themeMode': themeMode,
        'swimSuggestion': swimSuggestion,
        'swimDay': swimDay,
      };

  factory AppSettings.fromMap(Map<String, dynamic> m) {
    const d = AppSettings();
    return AppSettings(
      dailyReminder: m['dailyReminder'] as bool? ?? d.dailyReminder,
      reminderHour: (m['reminderHour'] as num?)?.toInt() ?? d.reminderHour,
      reminderMinute: (m['reminderMinute'] as num?)?.toInt() ?? d.reminderMinute,
      weeklySummary: m['weeklySummary'] as bool? ?? d.weeklySummary,
      defaultMode: m['defaultMode'] as String? ?? d.defaultMode,
      keepScreenOn: m['keepScreenOn'] as bool? ?? d.keepScreenOn,
      themeMode: m['themeMode'] as String? ?? d.themeMode,
      swimSuggestion: m['swimSuggestion'] as bool? ?? d.swimSuggestion,
      swimDay: (m['swimDay'] as num?)?.toInt() ?? d.swimDay,
    );
  }
}
