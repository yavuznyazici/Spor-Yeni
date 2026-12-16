enum SegmentType { warmup, run, walk, cooldown }

extension SegmentTypeX on SegmentType {
  String get label {
    switch (this) {
      case SegmentType.warmup:
        return 'Isınma';
      case SegmentType.run:
        return 'Koşu';
      case SegmentType.walk:
        return 'Yürüyüş';
      case SegmentType.cooldown:
        return 'Soğuma';
    }
  }
}

enum TimerMode { normal, alarm }

TimerMode timerModeFromName(String? n) => n == 'alarm' ? TimerMode.alarm : TimerMode.normal;

/// Takvim gün durumları.
enum DayKind { completed, partial, light, swim, missed, rest, planned }
