import 'dart:math' as math;
import '../models/workout_plan.dart';

class PreCheck {
  final int feeling; // 1-5
  final int energy; // 1-5
  final bool pain;
  final bool ready;

  const PreCheck({this.feeling = 3, this.energy = 3, this.pain = false, this.ready = true});

  Map<String, dynamic> toMap() =>
      {'feeling': feeling, 'energy': energy, 'pain': pain, 'ready': ready};

  factory PreCheck.fromMap(Map<String, dynamic> m) => PreCheck(
        feeling: (m['feeling'] as num?)?.toInt() ?? 3,
        energy: (m['energy'] as num?)?.toInt() ?? 3,
        pain: m['pain'] == true,
        ready: m['ready'] != false,
      );
}

class AdjustedWorkout {
  final WorkoutPlan plan;
  final double factor;
  final bool blocked;
  final List<String> notes;
  const AdjustedWorkout(this.plan, this.factor, this.blocked, this.notes);
}

class ProgressDecision {
  final int newIndex;
  final int newConsecutiveEasy;
  final String message;
  const ProgressDecision(this.newIndex, this.newConsecutiveEasy, this.message);
}

/// Adaptif koşu-yürüyüş planı. Tamamen saf (UI/DB bağımsız) mantık.
class PlanEngine {
  static const int sessionsPerStage = 3;
  static const int programStages = 13;
  static const int programSessions = programStages * sessionsPerStage; // 39 antrenman ≈ 13 hafta / 90 gün
  static const int warmSec = 300;
  static const int coolSec = 300;
  static const int maxProgressPerWeek = 3;

  // [koşu sn, yürüyüş sn, tekrar]
  static const List<List<int>> _stages = [
    [60, 120, 6],
    [90, 120, 6],
    [120, 120, 6],
    [180, 120, 5],
    [240, 120, 5],
    [300, 120, 4],
    [420, 120, 3],
    [480, 120, 3],
    [600, 120, 3],
    [900, 120, 2],
    [1200, 0, 1],
    [1500, 0, 1],
    [1800, 0, 1],
  ];

  static WorkoutPlan buildWorkout(int index) {
    final idx = index < 0 ? 0 : index;
    final stage = idx ~/ sessionsPerStage;
    final k = idx % sessionsPerStage + 1;
    if (stage < _stages.length) {
      final s = _stages[stage];
      return WorkoutPlan(
        index: idx,
        title: 'Hafta ${stage + 1} · Antrenman $k',
        kind: 'run',
        warmSec: warmSec,
        runSec: s[0],
        walkSec: s[1],
        reps: s[2],
        coolSec: coolSec,
      );
    }
    // 90 gün sonrası: süresiz devam eden gelişim antrenmanları.
    final n = idx - programSessions;
    final tier = n ~/ 3;
    final cyc = n % 3;
    final steadyMin = math.min(60, 30 + 3 * tier);
    final title = 'Gelişim ${tier + 1} · Antrenman ${cyc + 1}';
    if (cyc == 1) {
      return WorkoutPlan(
        index: idx,
        title: title,
        kind: 'run',
        warmSec: warmSec,
        runSec: 240 + math.min(tier, 6) * 30,
        walkSec: 60,
        reps: 6,
        coolSec: coolSec,
      );
    }
    final min = cyc == 2 ? math.min(70, steadyMin + 5) : steadyMin;
    return WorkoutPlan(
      index: idx,
      title: title,
      kind: 'run',
      warmSec: warmSec,
      runSec: min * 60,
      walkSec: 0,
      reps: 1,
      coolSec: coolSec,
    );
  }

  static bool isBeyondProgram(int index) => index >= programSessions;

  static WorkoutPlan lightWalk() => const WorkoutPlan(
        index: -1,
        title: 'Hafif yürüyüş',
        kind: 'light',
        warmSec: 300,
        runSec: 0,
        walkSec: 600,
        reps: 1,
        coolSec: 300,
      );

  /// Ara verilen gün sayısına göre kaç adım geri dönüleceği.
  static int gapPenalty(int gapDays) {
    if (gapDays <= 3) return 0;
    if (gapDays <= 7) return 1;
    if (gapDays <= 14) return 2;
    if (gapDays <= 30) return 3;
    return 4;
  }

  static int _round5(double x) => (x / 5).round() * 5;

  static AdjustedWorkout adjust(WorkoutPlan base, PreCheck p, {int gapDays = 0}) {
    final notes = <String>[];
    if (p.pain || !p.ready) {
      notes.add(p.pain
          ? 'Ağrı veya rahatsızlık bildirdin. Bugün koşu önerilmiyor.'
          : 'Bugün hazır hissetmiyorsun. Zorlamamak en iyisi.');
      return AdjustedWorkout(base, 0, true, notes);
    }
    var f = 1.0;
    if (p.energy <= 2 || p.feeling <= 2) {
      f = 0.7;
      notes.add('Enerji veya ruh halin düşük: koşu bölümleri kısaltıldı.');
    } else if (p.energy == 3 && p.feeling <= 3) {
      f = 0.9;
      notes.add('Bugün biraz temkinli: koşu bölümleri hafifçe kısaltıldı.');
    }
    if (gapDays >= 4 && f > 0.9) {
      f = 0.9;
    }
    if (gapDays >= 4) {
      notes.add('$gapDays gün ara verdin: güvenli dönüş için yoğunluk düşürüldü.');
    }
    if (f >= 1.0 || base.runSec == 0) {
      return AdjustedWorkout(base, 1.0, false, notes);
    }
    final newRun = math.max(30, _round5(base.runSec * f));
    final delta = base.runSec - newRun;
    final newWalk = base.walkSec > 0 ? base.walkSec + _round5(delta / 2) : 0;
    return AdjustedWorkout(base.copyWith(runSec: newRun, walkSec: newWalk), f, false, notes);
  }

  /// Antrenman sonrası bir sonraki ilerleme noktasını belirler.
  /// difficulty: 0 geri bildirim yok, 1 kolay, 2 normal, 3 zor. energy: 0 bilinmiyor.
  static ProgressDecision afterWorkout({
    required int startIndex,
    required bool completed,
    required int difficulty,
    required bool pain,
    required int energy,
    required int consecutiveEasy,
    required int progressedThisWeek,
    bool lightWalk = false,
  }) {
    if (lightWalk) {
      return ProgressDecision(startIndex, 0, 'Hafif yürüyüş kaydedildi; plan ilerlemen korundu.');
    }
    if (!completed) {
      return ProgressDecision(
          startIndex, 0, 'Antrenman yarım kaldı: aynı antrenman tekrar önerilecek.');
    }
    if (pain) {
      if (difficulty == 3) {
        return ProgressDecision(math.max(0, startIndex - 1), 0,
            'Ağrı ve zorlanma bildirdin: sonraki antrenman hafifletildi. Ağrı sürerse dinlen.');
      }
      return ProgressDecision(
          startIndex, 0, 'Ağrı bildirdin: yoğunluk artırılmadı, aynı seviyede devam edilecek.');
    }
    if (difficulty == 3) {
      return ProgressDecision(
          math.max(0, startIndex - 1), 0, 'Zor geldi: sonraki antrenman hafifletildi.');
    }
    if (energy > 0 && energy <= 2) {
      return ProgressDecision(
          startIndex, 0, 'Enerjin düşük: bu sefer ilerleme yapılmadı, yoğunluk artırılmadı.');
    }
    if (difficulty == 0) {
      return ProgressDecision(startIndex, 0,
          'Geri bildirim verilmediği için ilerleme yapılmadı; aynı seviyede devam edilecek.');
    }
    if (progressedThisWeek >= maxProgressPerWeek) {
      return ProgressDecision(startIndex, difficulty == 1 ? consecutiveEasy + 1 : 0,
          'Bu hafta yeterince ilerledin: güvenli gelişim için aynı seviyede devam edilecek.');
    }
    if (difficulty == 1) {
      final step = consecutiveEasy >= 1 ? 2 : 1;
      return ProgressDecision(
          startIndex + step,
          consecutiveEasy + 1,
          step == 2
              ? 'Üst üste kolay geldi: plan hızlandırıldı.'
              : 'Kolay geldi: plan ilerlemeye devam ediyor.');
    }
    return ProgressDecision(startIndex + 1, 0, 'Normal zorlukta tamamlandı: plan sıradaki adıma geçti.');
  }
}
