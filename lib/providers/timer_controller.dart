import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../database/app_database.dart';
import '../models/enums.dart';
import '../models/workout_plan.dart';
import '../services/native_alarm.dart';
import '../services/notification_service.dart';
import '../services/plan_engine.dart';
import '../services/timer_engine.dart';
import '../utils/date_utils.dart';

class TimerMeta {
  final WorkoutPlan plan;
  final int startIndex;
  final PreCheck pre;
  final String adjustNote;
  final int startedAtMs;
  final String dateKey;
  final bool notifOk;

  const TimerMeta({
    required this.plan,
    required this.startIndex,
    required this.pre,
    required this.adjustNote,
    required this.startedAtMs,
    required this.dateKey,
    required this.notifOk,
  });

  Map<String, dynamic> toMap() => {
        'plan': plan.toMap(),
        'startIndex': startIndex,
        'pre': pre.toMap(),
        'adjustNote': adjustNote,
        'startedAtMs': startedAtMs,
        'dateKey': dateKey,
        'notifOk': notifOk,
      };

  factory TimerMeta.fromMap(Map<String, dynamic> m) => TimerMeta(
        plan: WorkoutPlan.fromMap(Map<String, dynamic>.from(m['plan'] as Map)),
        startIndex: (m['startIndex'] as num).toInt(),
        pre: PreCheck.fromMap(Map<String, dynamic>.from(m['pre'] as Map)),
        adjustNote: (m['adjustNote'] as String?) ?? '',
        startedAtMs: (m['startedAtMs'] as num).toInt(),
        dateKey: m['dateKey'] as String,
        notifOk: m['notifOk'] == true,
      );
}

class TimerResult {
  final WorkoutPlan plan;
  final int startIndex;
  final PreCheck pre;
  final String adjustNote;
  final String dateKey;
  final TimerMode mode;
  final bool completed;
  final int runSec;
  final int walkSec;
  final int totalSec;

  const TimerResult({
    required this.plan,
    required this.startIndex,
    required this.pre,
    required this.adjustNote,
    required this.dateKey,
    required this.mode,
    required this.completed,
    required this.runSec,
    required this.walkSec,
    required this.totalSec,
  });
}

/// Zamanlayıcıyı yöneten global denetleyici. Durum zaman damgalarına dayandığı için
/// uygulama arka plana alınsa, kapansa veya telefon yeniden başlasa da doğru hesaplanır.
/// Geçiş uyarıları Android alarm sistemiyle (NativeAlarm) önceden kurulur; ekran kapalıyken
/// ve cepteyken de çalar. Alarmlı modda OK/DEVAM ET'e basılana kadar alarm susmaz.
class TimerController extends ChangeNotifier with WidgetsBindingObserver {
  TimerController(this._db);

  final AppDatabase _db;
  static const String _kvKey = 'active_timer';

  TimerEngine? engine;
  TimerMeta? meta;
  Timer? _ticker;
  bool keepScreenOn = true;
  bool _nativeOk = true;
  String _lastKey = '';

  bool get active => engine != null;

  int get _now => DateTime.now().millisecondsSinceEpoch;

  void attach() {
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && engine != null) {
      _tick(force: true);
    }
  }

  Future<void> restore() async {
    final m = await _db.getJson(_kvKey);
    if (m == null) return;
    try {
      engine = TimerEngine.fromMap(Map<String, dynamic>.from(m['engine'] as Map));
      meta = TimerMeta.fromMap(Map<String, dynamic>.from(m['meta'] as Map));
      engine!.advance(_now);
      await _persist();
      await _scheduleAlerts();
      _startTicker();
      notifyListeners();
    } catch (_) {
      engine = null;
      meta = null;
      await _db.deleteKey(_kvKey);
    }
  }

  Future<void> start({
    required WorkoutPlan plan,
    required TimerMode mode,
    required PreCheck pre,
    required String adjustNote,
    required int startIndex,
  }) async {
    final now = _now;
    bool notifOk = false;
    try {
      notifOk = await NotificationService.instance.areEnabled();
    } catch (_) {}
    engine = TimerEngine(segments: plan.segments, mode: mode, nowMs: now);
    meta = TimerMeta(
      plan: plan,
      startIndex: startIndex,
      pre: pre,
      adjustNote: adjustNote,
      startedAtMs: now,
      dateKey: dateKey(DateTime.now()),
      notifOk: notifOk,
    );
    _lastKey = '';
    await _persist();
    await _scheduleAlerts();
    _applyWakelock();
    _startTicker();
    notifyListeners();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
    _applyWakelock();
  }

  void _applyWakelock() {
    try {
      if (keepScreenOn && engine != null && engine!.status != TimerStatus.finished) {
        WakelockPlus.enable();
      } else {
        WakelockPlus.disable();
      }
    } catch (_) {}
  }

  void _tick({bool force = false}) {
    final e = engine;
    if (e == null) return;
    final done = e.advance(_now);
    if (done.isNotEmpty) {
      _inAppAlert();
      _persist();
      _applyWakelock();
    }
    final key = '${e.status.index}-${e.index}-${e.remainingMs(_now) ~/ 1000}';
    if (force || done.isNotEmpty || key != _lastKey) {
      _lastKey = key;
      notifyListeners();
    }
  }

  /// Yalnızca alarm kurulumu başarısız olduysa: uygulama açıkken sistem sesi + titreşim yedeği.
  void _inAppAlert() {
    if (_nativeOk) return;
    try {
      SystemSound.play(SystemSoundType.alert);
      HapticFeedback.vibrate();
    } catch (_) {}
  }

  Future<void> _persist() async {
    final e = engine;
    final m = meta;
    if (e == null || m == null) return;
    await _db.setJson(_kvKey, {'engine': e.toMap(), 'meta': m.toMap()});
  }

  String _alertTitle(int endedIndex) {
    final e = engine!;
    if (endedIndex >= e.segments.length - 1) return 'Antrenman tamamlandı!';
    switch (e.segments[endedIndex + 1].type) {
      case SegmentType.run:
        return 'KOŞU ZAMANI!';
      case SegmentType.walk:
        return 'YÜRÜYÜŞE GEÇ';
      case SegmentType.cooldown:
        return 'SOĞUMA YÜRÜYÜŞÜ';
      case SegmentType.warmup:
        return 'ISINMA';
    }
  }

  String _alertBody(int endedIndex) {
    final e = engine!;
    if (endedIndex >= e.segments.length - 1) {
      return 'Harika iş! Değerlendirme için uygulamayı aç.';
    }
    final next = e.segments[endedIndex + 1];
    final dur = formatDuration(next.seconds);
    if (e.mode == TimerMode.alarm) {
      return 'Sıradaki: ${next.type.label} ($dur). Devam etmek için OK / DEVAM ET\'e bas.';
    }
    return '${next.type.label} · $dur';
  }

  /// Normal modda kalan tüm geçişleri, alarmlı modda yalnızca mevcut bölümün sonunu kurar.
  /// Alarmlı modda alarm, uygulamada OK/DEVAM ET'e basılana kadar çalar.
  Future<void> _scheduleAlerts() async {
    try {
      await NativeAlarm.cancelAll();
      final e = engine;
      if (e == null || e.status != TimerStatus.running) return;
      for (final b in e.boundaries()) {
        final isLast = b.endedIndex >= e.segments.length - 1;
        await NativeAlarm.schedule(
          id: NativeAlarm.idBase + b.endedIndex,
          atMs: b.atMs,
          title: _alertTitle(b.endedIndex),
          body: _alertBody(b.endedIndex),
          ring: e.mode == TimerMode.alarm && !isLast,
        );
      }
      _nativeOk = true;
    } catch (_) {
      _nativeOk = false;
    }
  }

  Future<void> _stopAlarms() async {
    try {
      await NativeAlarm.cancelAll();
      await NativeAlarm.stop();
    } catch (_) {}
  }

  Future<void> pause() async {
    final e = engine;
    if (e == null) return;
    e.pause(_now);
    await _stopAlarms();
    await _persist();
    _tick(force: true);
  }

  Future<void> resume() async {
    final e = engine;
    if (e == null) return;
    e.resume(_now);
    await _persist();
    await _scheduleAlerts();
    _tick(force: true);
  }

  /// OK / DEVAM ET: çalan alarmı susturur, sonraki bölümü başlatır ve sıradaki alarmı kurar.
  Future<void> confirmNext() async {
    final e = engine;
    if (e == null) return;
    try {
      await NativeAlarm.stop();
    } catch (_) {}
    e.confirmNext(_now);
    await _persist();
    await _scheduleAlerts();
    _tick(force: true);
  }

  Future<void> finishEarly() async {
    final e = engine;
    if (e == null) return;
    e.finishEarly(_now);
    await _stopAlarms();
    await _persist();
    _applyWakelock();
    _tick(force: true);
  }

  TimerResult buildResult() {
    final e = engine!;
    final m = meta!;
    return TimerResult(
      plan: m.plan,
      startIndex: m.startIndex,
      pre: m.pre,
      adjustNote: m.adjustNote,
      dateKey: m.dateKey,
      mode: e.mode,
      completed: e.completed,
      runSec: (e.actualRunMs / 1000).round(),
      walkSec: (e.actualWalkMs / 1000).round(),
      totalSec: ((e.actualRunMs + e.actualWalkMs) / 1000).round(),
    );
  }

  Future<void> clear() async {
    _ticker?.cancel();
    _ticker = null;
    engine = null;
    meta = null;
    try {
      WakelockPlus.disable();
    } catch (_) {}
    await _stopAlarms();
    await _db.deleteKey(_kvKey);
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
