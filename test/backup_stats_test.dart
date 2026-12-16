import 'package:flutter_test/flutter_test.dart';
import 'package:spor_hayat/models/app_settings.dart';
import 'package:spor_hayat/models/user_profile.dart';
import 'package:spor_hayat/models/weight_entry.dart';
import 'package:spor_hayat/models/workout_log.dart';
import 'package:spor_hayat/services/backup_service.dart';
import 'package:spor_hayat/services/stats_service.dart';
import 'package:spor_hayat/utils/bmi.dart';

void main() {
  test('BMI hesaplanır', () {
    expect(calcBmi(70, 175), closeTo(22.86, 0.01));
    expect(bmiCategory(22.9), 'Normal');
    expect(bmiCategory(17), 'Zayıf');
    expect(bmiCategory(27), 'Fazla kilolu');
  });

  test('yedek: oluştur -> geri oku, veriler korunur', () {
    const profile = UserProfile(
      age: 30,
      heightCm: 175,
      dailySteps: 5000,
      experience: 0,
      goals: ['Kondisyon artırmak'],
      goalNote: 'Ş ğ ı İ ö ü ç',
      trainingDays: [1, 3, 5],
      createdAt: '2026-01-05',
    );
    final json = BackupService.encode(
      profile: profile,
      settings: const AppSettings(reminderHour: 18),
      progressIndex: 7,
      consecutiveEasy: 1,
      weights: const [
        WeightEntry(date: '2026-01-05', kg: 80),
        WeightEntry(date: '2026-02-05', kg: 78.5),
      ],
      logs: const [
        WorkoutLog(date: '2026-01-06', type: 'run', status: 'completed', runSec: 360, walkSec: 1320, totalSec: 1680, difficulty: 2, createdAt: 1, note: 'Güzeldi'),
      ],
    );
    final p = BackupService.parse(json);
    expect(p.profile!.age, 30);
    expect(p.profile!.goalNote, 'Ş ğ ı İ ö ü ç');
    expect(p.settings.reminderHour, 18);
    expect(p.progressIndex, 7);
    expect(p.weights.length, 2);
    expect(p.weights.last.kg, 78.5);
    expect(p.logs.single.note, 'Güzeldi');
    expect(p.logs.single.runSec, 360);
  });

  test('geçersiz yedek reddedilir', () {
    expect(() => BackupService.parse('bozuk'), throwsFormatException);
    expect(() => BackupService.parse('{"app":"baska"}'), throwsFormatException);
    expect(() => BackupService.parse('[1,2]'), throwsFormatException);
  });

  test('istatistik toplamları ve haftalık sayılar', () {
    final logs = [
      const WorkoutLog(date: '2026-03-10', type: 'run', status: 'completed', runSec: 100, walkSec: 200, totalSec: 300, createdAt: 1),
      const WorkoutLog(date: '2026-03-11', type: 'run', status: 'partial', runSec: 10, walkSec: 20, totalSec: 30, createdAt: 2),
      const WorkoutLog(date: '2026-03-11', type: 'swim', status: 'completed', totalSec: 1800, createdAt: 3),
    ];
    final t = StatsService.totals(logs);
    expect(t.total, 3);
    expect(t.completed, 2);
    expect(t.runSec, 110);
    expect(t.walkSec, 220);
    expect(t.swimSec, 1800);
    final w = StatsService.weeklyCounts(logs, DateTime(2026, 3, 12), 4);
    expect(w.length, 4);
    expect(w.last, 2);
  });
}
