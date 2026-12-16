import 'package:flutter_test/flutter_test.dart';
import 'package:spor_hayat/models/enums.dart';
import 'package:spor_hayat/models/workout_plan.dart';
import 'package:spor_hayat/services/timer_engine.dart';

List<Segment> segs() => const [
      Segment(SegmentType.warmup, 10),
      Segment(SegmentType.run, 5, 1, 2),
      Segment(SegmentType.walk, 5, 1, 2),
      Segment(SegmentType.cooldown, 10),
    ];

void main() {
  const t0 = 1000000;

  test('normal mod: bölümler otomatik ilerler ve biter', () {
    final e = TimerEngine(segments: segs(), mode: TimerMode.normal, nowMs: t0);
    e.advance(t0 + 10000);
    expect(e.index, 1);
    expect(e.status, TimerStatus.running);
    e.advance(t0 + 15000);
    expect(e.index, 2);
    e.advance(t0 + 31000);
    expect(e.status, TimerStatus.finished);
    expect(e.completed, true);
    expect(e.actualRunMs, 5000);
    expect(e.actualWalkMs, 25000);
  });

  test('alarmlı mod: onay gelene kadar bekler, bekleme süresi düşülmez', () {
    final e = TimerEngine(segments: segs(), mode: TimerMode.alarm, nowMs: t0);
    e.advance(t0 + 10000);
    expect(e.status, TimerStatus.waiting);
    expect(e.index, 1);
    // 60 sn geçse de ilerlemez
    e.advance(t0 + 70000);
    expect(e.status, TimerStatus.waiting);
    expect(e.index, 1);
    expect(e.remainingMs(t0 + 70000), 5000);
    e.confirmNext(t0 + 70000);
    expect(e.status, TimerStatus.running);
    expect(e.remainingMs(t0 + 70000), 5000);
    expect(e.remainingMs(t0 + 72000), 3000);
  });

  test('duraklatma süreyi dondurur', () {
    final e = TimerEngine(segments: segs(), mode: TimerMode.normal, nowMs: t0);
    e.pause(t0 + 4000);
    expect(e.status, TimerStatus.paused);
    expect(e.remainingMs(t0 + 50000), 6000);
    e.resume(t0 + 50000);
    expect(e.remainingMs(t0 + 52000), 4000);
  });

  test('erken bitirme yarım kalan süreyi kaydeder', () {
    final e = TimerEngine(segments: segs(), mode: TimerMode.normal, nowMs: t0);
    e.finishEarly(t0 + 12000);
    expect(e.completed, false);
    expect(e.actualWalkMs, 10000);
    expect(e.actualRunMs, 2000);
  });

  test('uygulama kapalıyken geçen süre normal modda yeniden hesaplanır (serileştirme)', () {
    final e = TimerEngine(segments: segs(), mode: TimerMode.normal, nowMs: t0);
    final restored = TimerEngine.fromMap(e.toMap());
    restored.advance(t0 + 21000);
    expect(restored.index, 3);
  });

  test('sınır bildirimleri: normal modda hepsi, alarmlıda yalnızca ilki', () {
    final n = TimerEngine(segments: segs(), mode: TimerMode.normal, nowMs: t0);
    expect(n.boundaries().length, 4);
    expect(n.boundaries().first.atMs, t0 + 10000);
    final a = TimerEngine(segments: segs(), mode: TimerMode.alarm, nowMs: t0);
    expect(a.boundaries().length, 1);
  });
}
