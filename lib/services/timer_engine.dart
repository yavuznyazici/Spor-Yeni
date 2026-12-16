import '../models/enums.dart';
import '../models/workout_plan.dart';

enum TimerStatus { running, paused, waiting, finished }

class BoundaryEvent {
  final int endedIndex;
  final int atMs;
  const BoundaryEvent(this.endedIndex, this.atMs);
}

/// Zaman damgası tabanlı, saf zamanlayıcı durum makinesi.
/// Normal mod: bölümler otomatik ilerler. Alarmlı mod: bölüm bitince `waiting`
/// durumunda kullanıcı onayı beklenir; bekleme süresi sonraki bölümden düşülmez.
class TimerEngine {
  final List<Segment> segments;
  final TimerMode mode;
  TimerStatus status = TimerStatus.running;
  int index = 0;
  int segStartMs;
  int pausedAtMs = 0;
  int waitingSinceMs = 0;
  int actualRunMs = 0;
  int actualWalkMs = 0;
  bool allDone = false;
  int lastTouchMs;

  TimerEngine({required this.segments, required this.mode, required int nowMs})
      : segStartMs = nowMs,
        lastTouchMs = nowMs;

  int _dur(int i) => segments[i].seconds * 1000;

  void _account(SegmentType t, int ms) {
    if (t == SegmentType.run) {
      actualRunMs += ms;
    } else {
      actualWalkMs += ms;
    }
  }

  /// Tamamlanan bölümlerin indekslerini döndürür.
  List<int> advance(int nowMs) {
    final done = <int>[];
    while (status == TimerStatus.running) {
      final end = segStartMs + _dur(index);
      if (nowMs < end) break;
      _account(segments[index].type, _dur(index));
      done.add(index);
      if (index >= segments.length - 1) {
        status = TimerStatus.finished;
        allDone = true;
        break;
      }
      index++;
      if (mode == TimerMode.normal) {
        segStartMs = end;
      } else {
        status = TimerStatus.waiting;
        waitingSinceMs = end;
      }
    }
    lastTouchMs = nowMs;
    return done;
  }

  void confirmNext(int nowMs) {
    if (status == TimerStatus.waiting) {
      status = TimerStatus.running;
      segStartMs = nowMs;
    }
    lastTouchMs = nowMs;
  }

  void pause(int nowMs) {
    advance(nowMs);
    if (status == TimerStatus.running) {
      status = TimerStatus.paused;
      pausedAtMs = nowMs;
    }
  }

  void resume(int nowMs) {
    if (status == TimerStatus.paused) {
      segStartMs += nowMs - pausedAtMs;
      status = TimerStatus.running;
    }
    lastTouchMs = nowMs;
  }

  void finishEarly(int nowMs) {
    advance(nowMs);
    if (status == TimerStatus.running) {
      final el = nowMs - segStartMs;
      _account(segments[index].type, el.clamp(0, _dur(index)).toInt());
    } else if (status == TimerStatus.paused) {
      final el = pausedAtMs - segStartMs;
      _account(segments[index].type, el.clamp(0, _dur(index)).toInt());
    }
    status = TimerStatus.finished;
    lastTouchMs = nowMs;
  }

  bool get completed => allDone;

  int totalMs() => segments.fold<int>(0, (a, s) => a + s.seconds * 1000);

  int remainingMs(int nowMs) {
    switch (status) {
      case TimerStatus.running:
        return (segStartMs + _dur(index) - nowMs).clamp(0, _dur(index)).toInt();
      case TimerStatus.paused:
        return (segStartMs + _dur(index) - pausedAtMs).clamp(0, _dur(index)).toInt();
      case TimerStatus.waiting:
        return _dur(index);
      case TimerStatus.finished:
        return 0;
    }
  }

  int elapsedTotalMs(int nowMs) {
    if (status == TimerStatus.finished) {
      return allDone ? totalMs() : actualRunMs + actualWalkMs;
    }
    var before = 0;
    for (var i = 0; i < index; i++) {
      before += _dur(i);
    }
    if (status == TimerStatus.waiting) return before;
    final cur = status == TimerStatus.paused ? pausedAtMs - segStartMs : nowMs - segStartMs;
    return before + cur.clamp(0, _dur(index)).toInt();
  }

  double progress(int nowMs) {
    final t = totalMs();
    if (t == 0) return 0;
    return (elapsedTotalMs(nowMs) / t).clamp(0.0, 1.0).toDouble();
  }

  /// Bildirim planlaması için bir sonraki sınır(lar).
  /// Normal modda kalan tüm sınırlar, alarmlı modda yalnızca mevcut bölümün sonu.
  List<BoundaryEvent> boundaries() {
    if (status != TimerStatus.running) return const [];
    final list = <BoundaryEvent>[];
    var t = segStartMs;
    for (var i = index; i < segments.length; i++) {
      t += _dur(i);
      list.add(BoundaryEvent(i, t));
      if (mode == TimerMode.alarm) break;
    }
    return list;
  }

  Map<String, dynamic> toMap() => {
        'segments': segments.map((s) => s.toMap()).toList(),
        'mode': mode.name,
        'status': status.index,
        'index': index,
        'segStartMs': segStartMs,
        'pausedAtMs': pausedAtMs,
        'waitingSinceMs': waitingSinceMs,
        'actualRunMs': actualRunMs,
        'actualWalkMs': actualWalkMs,
        'allDone': allDone,
        'lastTouchMs': lastTouchMs,
      };

  factory TimerEngine.fromMap(Map<String, dynamic> m) {
    final segs = (m['segments'] as List)
        .map((e) => Segment.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final e = TimerEngine(
      segments: segs,
      mode: timerModeFromName(m['mode'] as String?),
      nowMs: (m['segStartMs'] as num).toInt(),
    );
    e.status = TimerStatus.values[(m['status'] as num).toInt()];
    e.index = (m['index'] as num).toInt();
    e.segStartMs = (m['segStartMs'] as num).toInt();
    e.pausedAtMs = (m['pausedAtMs'] as num).toInt();
    e.waitingSinceMs = (m['waitingSinceMs'] as num).toInt();
    e.actualRunMs = (m['actualRunMs'] as num).toInt();
    e.actualWalkMs = (m['actualWalkMs'] as num).toInt();
    e.allDone = m['allDone'] == true;
    e.lastTouchMs = (m['lastTouchMs'] as num).toInt();
    return e;
  }
}
