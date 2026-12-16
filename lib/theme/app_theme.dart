import 'package:flutter/material.dart';
import '../models/enums.dart';

class AppTheme {
  static const Color seed = Color(0xFF2E9E5B);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: b);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          shape: shape,
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: shape,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

class AppColors {
  static const completed = Color(0xFF2E9E5B);
  static const partial = Color(0xFFF59E0B);
  static const light = Color(0xFF14B8A6);
  static const swim = Color(0xFF2196F3);
  static const missed = Color(0xFFE5484D);
  static const rest = Color(0xFF9CA3AF);
  static const planned = Color(0xFF6366F1);

  static Color forKind(DayKind k) {
    switch (k) {
      case DayKind.completed:
        return completed;
      case DayKind.partial:
        return partial;
      case DayKind.light:
        return light;
      case DayKind.swim:
        return swim;
      case DayKind.missed:
        return missed;
      case DayKind.rest:
        return rest;
      case DayKind.planned:
        return planned;
    }
  }

  static String labelForKind(DayKind k) {
    switch (k) {
      case DayKind.completed:
        return 'Tamamlandı';
      case DayKind.partial:
        return 'Yarım kaldı';
      case DayKind.light:
        return 'Hafif yürüyüş';
      case DayKind.swim:
        return 'Yüzme';
      case DayKind.missed:
        return 'Kaçırıldı';
      case DayKind.rest:
        return 'Dinlenme';
      case DayKind.planned:
        return 'Planlı';
    }
  }

  static Color forSegment(SegmentType t) {
    switch (t) {
      case SegmentType.run:
        return const Color(0xFF2E9E5B);
      case SegmentType.walk:
        return const Color(0xFF1E88E5);
      case SegmentType.warmup:
      case SegmentType.cooldown:
        return const Color(0xFFF9A825);
    }
  }
}
