import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../database/app_database.dart';
import '../models/app_settings.dart';
import '../models/enums.dart';
import '../models/user_profile.dart';
import '../models/weight_entry.dart';
import '../models/workout_log.dart';
import '../models/workout_plan.dart';
import '../services/backup_service.dart';
import '../services/notification_service.dart';
import '../services/plan_engine.dart';
import '../services/stats_service.dart';
import '../services/timer_engine.dart';
import '../utils/date_utils.dart';
import 'timer_controller.dart';

class TodayInfo {
  final WorkoutPlan plan;
  final int effectiveIndex;
  final int gapDays;
  final int penalty;
  final bool isTrainingDay;
  final bool doneToday;
  const TodayInfo({
    required this.plan,
    required this.effectiveIndex,
    required this.gapDays,
    required this.penalty,
    required this.isTrainingDay,
    required this.doneToday,
  });

  String? get returnNote => penalty > 0 && gapDays >= 4
      ? '$gapDays gündür koşmadın. Güvenli dönüş için plan $penalty adım geri alındı.'
      : null;
}

class BadgeInfo {
  final String id;
  final String title;
  final String description;
  final bool unlocked;
  const BadgeInfo(this.id, this.title, this.description, this.unlocked);
}

class SaveResult {
  final ProgressDecision decision;
  final List<String> newBadges;
  const SaveResult(this.decision, this.newBadges);
}

class AppState extends ChangeNotifier {
  AppState(this._db, this.timer);

  final AppDatabase _db;
  final TimerController timer;

  bool loading = true;
  String? initError;
  UserProfile? profile;
  List<WeightEntry> weights = [];
  List<WorkoutLog> logs = [];
  AppSettings settings = const AppSettings();
  int progressIndex = 0;
  int consecutiveEasy = 0;
  String? infoMessage; // açılışta gösterilecek tek seferlik bilgi

  Future<void> init() async {
    try {
      try {
        await NotificationService.instance.init();
      } catch (_) {}
      timer.attach();
      await _loadAll();
      loading = false;
      notifyListeners();
      await timer.restore();
      timer.keepScreenOn = settings.keepScreenOn;
      await _resolveStaleTimer();
      await refreshNotifications();
    } catch (e) {
      initError = 'Veri tabanı açılamadı: $e';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> _loadAll() async {
    final p = await _db.getJson('profile');
    profile = p == null ? null : UserProfile.fromMap(p);
    final s = await _db.getJson('settings');
    settings = s == null ? const AppSettings() : AppSettings.fromMap(s);
    final pr = await _db.getJson('progress');
    progressIndex = (pr?['index'] as num?)?.toInt() ?? 0;
    consecutiveEasy = (pr?['consecutiveEasy'] as num?)?.toInt() ?? 0;
    weights = await _db.loadWeights();
    logs = await _db.loadLogs();
  }

  /// Uygulama kapanmadan bitmemiş antrenman varsa yarım/otomatik kaydeder.
  Future<void> _resolveStaleTimer() async {
    final e = timer.engine;
    if (e == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final stale = now - e.lastTouchMs > 3 * 3600 * 1000;
    if (e.status == TimerStatus.finished || stale) {
      if (e.status != TimerStatus.finished) e.finishEarly(now);
      final r = timer.buildResult();
      await saveWorkout(
        result: r,
        completed: r.completed,
        difficulty: 0,
        pain: false,
        energy: 0,
        note: 'Uygulama kapandığı için otomatik kaydedildi.',
      );
      infoMessage = r.completed
          ? 'Kaydedilmemiş antrenmanın otomatik olarak kaydedildi.'
          : 'Yarım kalan antrenmanın "yarım kaldı" olarak kaydedildi.';
      notifyListeners();
    }
  }

  // ---------------- Profil & kilo ----------------

  WeightEntry? get latestWeight => weights.isEmpty ? null : weights.last;
  double? get latestBmi {
    final w = latestWeight;
    final p = profile;
    if (w == null || p == null) return null;
    return w.kg / math.pow(p.heightCm / 100.0, 2);
  }

  Future<void> saveProfile(UserProfile p, double weightKg, {required bool isNew}) async {
    profile = p;
    await _db.setJson('profile', p.toMap());
    if (isNew) {
      const starts = [0, 3, 6];
      progressIndex = starts[p.experience.clamp(0, 2).toInt()];
      consecutiveEasy = 0;
      await _saveProgress();
    }
    final last = latestWeight;
    if (last == null || (last.kg - weightKg).abs() > 0.001) {
      await _db.upsertWeight(dateKey(DateTime.now()), weightKg);
      weights = await _db.loadWeights();
    }
    await refreshNotifications();
    notifyListeners();
  }

  Future<void> addWeight(double kg) async {
    await _db.upsertWeight(dateKey(DateTime.now()), kg);
    weights = await _db.loadWeights();
    notifyListeners();
  }

  Future<void> _saveProgress() => _db
      .setJson('progress', {'index': progressIndex, 'consecutiveEasy': consecutiveEasy});

  // ---------------- Ayarlar ----------------

  Future<void> updateSettings(AppSettings s) async {
    settings = s;
    timer.keepScreenOn = s.keepScreenOn;
    await _db.setJson('settings', s.toMap());
    notifyListeners();
    await refreshNotifications();
  }

  Future<void> refreshNotifications() async {
    try {
      final svc = NotificationService.instance;
      await svc.setDailyReminder(
        enabled: settings.dailyReminder && profile != null,
        hour: settings.reminderHour,
        minute: settings.reminderMinute,
      );
      await svc.setWeeklySummary(
        enabled: settings.weeklySummary && profile != null,
        body: weeklySummaryText(),
      );
    } catch (_) {}
  }

  String weeklySummaryText() {
    final done = weekDoneCount();
    final planned = profile?.trainingDays.length ?? 0;
    return 'Bu hafta $done/$planned antrenman tamamladın. Seri: $streak gün. Aferin!';
  }

  // ---------------- Plan ----------------

  DateTime get _today => dayOnly(DateTime.now());

  bool _isRunActivity(WorkoutLog l) => l.type == 'run' || (l.isSwim && l.replacesRun);

  DateTime? lastRunActivityDate() {
    DateTime? best;
    for (final l in logs) {
      if (!_isRunActivity(l)) continue;
      final d = parseDateKey(l.date);
      if (best == null || d.isAfter(best)) best = d;
    }
    return best;
  }

  TodayInfo get today {
    final d = _today;
    final last = lastRunActivityDate();
    final gap = last == null ? 0 : math.max(0, daysBetween(last, d));
    final penalty = PlanEngine.gapPenalty(gap);
    final eff = math.max(0, progressIndex - penalty);
    final plan = PlanEngine.buildWorkout(eff);
    final isTrain = profile?.trainingDays.contains(d.weekday) ?? false;
    final k = dateKey(d);
    final done = logs.any((l) => l.date == k && l.completed && _isRunActivity(l));
    return TodayInfo(
      plan: plan,
      effectiveIndex: eff,
      gapDays: gap,
      penalty: penalty,
      isTrainingDay: isTrain,
      doneToday: done,
    );
  }

  bool get programCompleted => progressIndex >= PlanEngine.programSessions;

  // ---------------- Kayıtlar ----------------

  Future<SaveResult> saveWorkout({
    required TimerResult result,
    required bool completed,
    required int difficulty,
    required bool pain,
    required int energy,
    required String note,
  }) async {
    final isLight = result.plan.kind == 'light';
    final beforeBadges = badges.where((b) => b.unlocked).map((b) => b.id).toSet();
    final todayD = _today;
    final weekCount = logs.where((l) {
      if (l.type != 'run' || !l.completed) return false;
      final diff = daysBetween(parseDateKey(l.date), todayD);
      return diff >= 0 && diff <= 6;
    }).length;

    final start = isLight ? progressIndex : result.startIndex;
    final decision = PlanEngine.afterWorkout(
      startIndex: start,
      completed: completed,
      difficulty: difficulty,
      pain: pain,
      energy: energy,
      consecutiveEasy: consecutiveEasy,
      progressedThisWeek: weekCount,
      lightWalk: isLight,
    );

    final log = WorkoutLog(
      date: result.dateKey,
      type: result.plan.kind,
      status: completed ? 'completed' : 'partial',
      progressIndex: result.startIndex,
      title: result.plan.title,
      plannedSec: result.plan.totalSec,
      runSec: result.runSec,
      walkSec: result.walkSec,
      totalSec: result.totalSec,
      difficulty: difficulty,
      pain: pain,
      energyAfter: energy,
      preFeeling: result.pre.feeling,
      preEnergy: result.pre.energy,
      prePain: result.pre.pain,
      note: note,
      mode: result.mode.name,
      adjustNote: result.adjustNote,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    await _db.insertLog(log);
    progressIndex = decision.newIndex;
    consecutiveEasy = decision.newConsecutiveEasy;
    await _saveProgress();
    logs = await _db.loadLogs();
    await timer.clear();
    await refreshNotifications();
    final newBadges =
        badges.where((b) => b.unlocked && !beforeBadges.contains(b.id)).map((b) => b.title).toList();
    notifyListeners();
    return SaveResult(decision, newBadges);
  }

  Future<List<String>> saveSwim({
    required int minutes,
    required bool replacesRun,
    required String note,
  }) async {
    final before = badges.where((b) => b.unlocked).map((b) => b.id).toSet();
    final log = WorkoutLog(
      date: dateKey(DateTime.now()),
      type: 'swim',
      status: 'completed',
      title: 'Yüzme',
      totalSec: minutes * 60,
      plannedSec: minutes * 60,
      note: note,
      replacesRun: replacesRun,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    await _db.insertLog(log);
    logs = await _db.loadLogs();
    await refreshNotifications();
    final nb = badges.where((b) => b.unlocked && !before.contains(b.id)).map((b) => b.title).toList();
    notifyListeners();
    return nb;
  }

  List<WorkoutLog> logsOn(DateTime d) {
    final k = dateKey(d);
    return logs.where((l) => l.date == k).toList();
  }

  DateTime get startDate {
    final p = profile;
    var s = p == null ? _today : parseDateKey(p.createdAt);
    for (final l in logs) {
      final d = parseDateKey(l.date);
      if (d.isBefore(s)) s = d;
    }
    return s;
  }

  DayKind dayKind(DateTime date) {
    final d = dayOnly(date);
    final dl = logsOn(d);
    if (dl.any((l) => l.type == 'run' && l.completed)) return DayKind.completed;
    if (dl.any((l) => l.type == 'run' && !l.completed)) return DayKind.partial;
    if (dl.any((l) => l.type == 'light')) return DayKind.light;
    if (dl.any((l) => l.isSwim)) return DayKind.swim;
    final isTrain = profile?.trainingDays.contains(d.weekday) ?? false;
    final t = _today;
    if (d.isBefore(t)) {
      return (isTrain && !d.isBefore(startDate)) ? DayKind.missed : DayKind.rest;
    }
    return isTrain ? DayKind.planned : DayKind.rest;
  }

  int weekDoneCount() {
    final ws = startOfWeek(_today);
    final days = <String>{};
    for (final l in logs) {
      if (l.completed && _isRunActivity(l)) {
        final d = parseDateKey(l.date);
        if (!d.isBefore(ws) && d.isBefore(addDays(ws, 7))) days.add(l.date);
      }
    }
    return days.length;
  }

  WorkoutLog? get lastWorkout {
    if (logs.isEmpty) return null;
    final l = [...logs]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return l.first;
  }

  int get streak {
    final p = profile;
    if (p == null) return 0;
    final done = <String>{};
    for (final l in logs) {
      if (l.completed && _isRunActivity(l)) done.add(l.date);
    }
    var d = _today;
    if (!done.contains(dateKey(d))) d = addDays(d, -1);
    final start = startDate;
    var count = 0;
    for (var i = 0; i < 800; i++) {
      if (d.isBefore(start)) break;
      if (done.contains(dateKey(d))) {
        count++;
      } else if (p.trainingDays.contains(d.weekday)) {
        break;
      }
      d = addDays(d, -1);
    }
    return count;
  }

  double? get consistency {
    final p = profile;
    if (p == null) return null;
    return StatsService.consistency(
      logs: logs,
      trainingDays: p.trainingDays,
      start: startDate,
      today: _today,
    );
  }

  List<BadgeInfo> get badges {
    final completed = logs.where((l) => l.completed).length;
    final s = streak;
    final list = <BadgeInfo>[];
    for (final n in [1, 5, 10, 25, 50, 100]) {
      list.add(BadgeInfo('count_$n', n == 1 ? 'İlk adım' : '$n antrenman',
          '$n antrenman tamamla', completed >= n));
    }
    for (final n in [3, 7, 14]) {
      list.add(BadgeInfo('streak_$n', '$n günlük seri', '$n antrenman günü üst üste tamamla', s >= n));
    }
    list.add(BadgeInfo('steady30', '30 dk kesintisiz', '30 dakika kesintisiz koş',
        logs.any((l) => l.type == 'run' && l.completed && l.runSec >= 1800 && l.walkSec <= 700)));
    list.add(BadgeInfo('program', '90 gün programı', 'Başlangıç programını tamamla', programCompleted));
    return list;
  }

  // ---------------- Yedekleme ----------------

  String buildBackupJson() => BackupService.encode(
        profile: profile,
        settings: settings,
        progressIndex: progressIndex,
        consecutiveEasy: consecutiveEasy,
        weights: weights,
        logs: logs,
      );

  Future<void> restoreBackup(ParsedBackup b) async {
    await timer.clear();
    final kv = <String, Map<String, dynamic>>{
      'settings': b.settings.toMap(),
      'progress': {'index': b.progressIndex, 'consecutiveEasy': b.consecutiveEasy},
    };
    if (b.profile != null) kv['profile'] = b.profile!.toMap();
    await _db.replaceAll(kv: kv, weights: b.weights, logs: b.logs);
    await _loadAll();
    timer.keepScreenOn = settings.keepScreenOn;
    await refreshNotifications();
    notifyListeners();
  }

  void clearInfo() {
    infoMessage = null;
  }
}
