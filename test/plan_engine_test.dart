import 'package:flutter_test/flutter_test.dart';
import 'package:spor_hayat/models/enums.dart';
import 'package:spor_hayat/services/plan_engine.dart';

void main() {
  group('Program yapısı', () {
    test('ilk antrenman 5dk ısınma, 6x(1dk koşu+2dk yürüyüş), 5dk soğuma', () {
      final w = PlanEngine.buildWorkout(0);
      expect(w.runSec, 60);
      expect(w.walkSec, 120);
      expect(w.reps, 6);
      final segs = w.segments;
      expect(segs.length, 14);
      expect(segs.first.type, SegmentType.warmup);
      expect(segs.last.type, SegmentType.cooldown);
      expect(w.totalSec, 300 + 6 * 180 + 300);
    });

    test('13 hafta = 39 antrenman, sonrasında antrenmanlar üretilmeye devam eder', () {
      expect(PlanEngine.programSessions, 39);
      final last = PlanEngine.buildWorkout(38);
      expect(last.runSec, 1800);
      final beyond = PlanEngine.buildWorkout(39);
      expect(PlanEngine.isBeyondProgram(39), true);
      expect(beyond.runSec, greaterThan(0));
      for (var i = 0; i < 500; i++) {
        final w = PlanEngine.buildWorkout(i);
        expect(w.totalSec, greaterThan(0));
        expect(w.segments.isNotEmpty, true);
      }
    });

    test('en uzun kesintisiz koşu süresi hafta hafta artar', () {
      var prev = 0;
      for (var stage = 0; stage < 13; stage++) {
        final w = PlanEngine.buildWorkout(stage * 3);
        expect(w.runSec, greaterThan(prev));
        prev = w.runSec;
      }
    });
  });

  group('Hazırlık değerlendirmesi', () {
    final base = PlanEngine.buildWorkout(0);

    test('ağrı varsa antrenman engellenir', () {
      final a = PlanEngine.adjust(base, const PreCheck(pain: true));
      expect(a.blocked, true);
    });

    test('hazır değilse engellenir', () {
      expect(PlanEngine.adjust(base, const PreCheck(ready: false)).blocked, true);
    });

    test('düşük enerji koşuyu kısaltır', () {
      final a = PlanEngine.adjust(base, const PreCheck(energy: 2));
      expect(a.blocked, false);
      expect(a.plan.runSec, lessThan(base.runSec));
      expect(a.plan.walkSec, greaterThanOrEqualTo(base.walkSec));
    });

    test('normal durumda plan değişmez', () {
      final a = PlanEngine.adjust(base, const PreCheck(feeling: 4, energy: 4));
      expect(a.plan.runSec, base.runSec);
    });

    test('uzun aradan sonra yoğunluk düşer', () {
      final w = PlanEngine.buildWorkout(9);
      final a = PlanEngine.adjust(w, const PreCheck(feeling: 5, energy: 5), gapDays: 6);
      expect(a.plan.runSec, lessThan(w.runSec));
    });
  });

  group('Adaptif ilerleme', () {
    ProgressDecision d({
      int start = 5,
      bool completed = true,
      int difficulty = 2,
      bool pain = false,
      int energy = 3,
      int easy = 0,
      int week = 0,
    }) =>
        PlanEngine.afterWorkout(
          startIndex: start,
          completed: completed,
          difficulty: difficulty,
          pain: pain,
          energy: energy,
          consecutiveEasy: easy,
          progressedThisWeek: week,
        );

    test('normal -> bir adım ilerler', () => expect(d().newIndex, 6));
    test('kolay -> ilerler, üst üste kolay -> iki adım', () {
      expect(d(difficulty: 1).newIndex, 6);
      expect(d(difficulty: 1, easy: 1).newIndex, 7);
    });
    test('zor -> hafifletilir', () => expect(d(difficulty: 3).newIndex, 4));
    test('zor ve başlangıçta -> 0 altına inmez', () => expect(d(start: 0, difficulty: 3).newIndex, 0));
    test('ağrı -> yoğunluk artmaz', () => expect(d(pain: true, difficulty: 1).newIndex, 5));
    test('düşük enerji -> ilerleme olmaz', () => expect(d(energy: 1).newIndex, 5));
    test('yarım kalan antrenman tekrarlanır', () => expect(d(completed: false).newIndex, 5));
    test('haftalık ilerleme sınırı', () => expect(d(week: 3).newIndex, 5));
    test('geri bildirim yoksa ilerleme olmaz', () => expect(d(difficulty: 0).newIndex, 5));
  });

  group('Ara verme', () {
    test('ceza değerleri', () {
      expect(PlanEngine.gapPenalty(0), 0);
      expect(PlanEngine.gapPenalty(3), 0);
      expect(PlanEngine.gapPenalty(4), 1);
      expect(PlanEngine.gapPenalty(7), 1);
      expect(PlanEngine.gapPenalty(10), 2);
      expect(PlanEngine.gapPenalty(20), 3);
      expect(PlanEngine.gapPenalty(60), 4);
    });
  });
}
