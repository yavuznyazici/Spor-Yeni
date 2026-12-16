import '../models/workout_log.dart';
import '../utils/date_utils.dart';

class Totals {
  int total = 0;
  int completed = 0;
  int runSec = 0;
  int walkSec = 0;
  int swimSec = 0;
  int get allSec => runSec + walkSec + swimSec;
}

class StatsService {
  static Totals totals(List<WorkoutLog> logs) {
    final t = Totals();
    for (final l in logs) {
      t.total++;
      if (l.completed) t.completed++;
      if (l.isSwim) {
        t.swimSec += l.totalSec;
      } else {
        t.runSec += l.runSec;
        t.walkSec += l.walkSec;
      }
    }
    return t;
  }

  /// En eskiden yeniye, hafta başına tamamlanan antrenman sayısı.
  static List<int> weeklyCounts(List<WorkoutLog> logs, DateTime today, int weeks) {
    final first = addDays(startOfWeek(today), -7 * (weeks - 1));
    final res = List<int>.filled(weeks, 0);
    for (final l in logs) {
      if (!l.completed) continue;
      final diff = daysBetween(first, parseDateKey(l.date));
      if (diff < 0) continue;
      final i = diff ~/ 7;
      if (i < weeks) res[i]++;
    }
    return res;
  }

  static List<String> weeklyLabels(DateTime today, int weeks) {
    final first = addDays(startOfWeek(today), -7 * (weeks - 1));
    return List.generate(weeks, (i) {
      final d = addDays(first, 7 * i);
      return '${d.day}.${d.month}';
    });
  }

  static List<int> monthlyCounts(List<WorkoutLog> logs, DateTime today, int months) {
    final res = List<int>.filled(months, 0);
    final cur = today.year * 12 + today.month;
    for (final l in logs) {
      if (!l.completed) continue;
      final d = parseDateKey(l.date);
      final back = cur - (d.year * 12 + d.month);
      if (back < 0 || back >= months) continue;
      res[months - 1 - back]++;
    }
    return res;
  }

  static List<String> monthlyLabels(DateTime today, int months) {
    return List.generate(months, (i) {
      final back = months - 1 - i;
      final idx = today.year * 12 + (today.month - 1) - back;
      final m = idx % 12;
      return trMonths[m].substring(0, 3);
    });
  }

  /// Son 28 günde planlanan antrenman günlerinden tamamlananların oranı (0..1).
  static double? consistency({
    required List<WorkoutLog> logs,
    required List<int> trainingDays,
    required DateTime start,
    required DateTime today,
  }) {
    final done = <String>{};
    for (final l in logs) {
      if (l.completed && (l.type == 'run' || (l.isSwim && l.replacesRun))) done.add(l.date);
    }
    var planned = 0;
    var ok = 0;
    for (var i = 0; i < 28; i++) {
      final d = addDays(today, -i);
      if (d.isBefore(dayOnly(start))) break;
      if (!trainingDays.contains(d.weekday)) continue;
      final isDone = done.contains(dateKey(d));
      if (i == 0 && !isDone) continue; // bugün henüz bitmemiş olabilir
      planned++;
      if (isDone) ok++;
    }
    if (planned == 0) return null;
    return ok / planned;
  }

  static List<WorkoutLog> difficultyLogs(List<WorkoutLog> logs, int n) {
    final l = logs.where((e) => e.completed && e.difficulty > 0 && !e.isSwim && e.type == 'run').toList();
    l.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return l.length <= n ? l : l.sublist(l.length - n);
  }
}
