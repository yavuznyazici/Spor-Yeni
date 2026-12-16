import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/enums.dart';
import '../providers/timer_controller.dart';
import '../services/timer_engine.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import 'post_workout_screen.dart';

class TimerScreen extends StatefulWidget {
  const TimerScreen({super.key});

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  late final TimerController _timer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _timer = context.read<TimerController>();
    _timer.addListener(_check);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    _timer.removeListener(_check);
    super.dispose();
  }

  void _check() {
    final e = _timer.engine;
    if (e != null && e.status == TimerStatus.finished && !_navigated && mounted) {
      _navigated = true;
      final result = _timer.buildResult();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => PostWorkoutScreen(result: result)),
      );
    }
  }

  Future<void> _confirmFinish() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Antrenmanı bitir?'),
        content: const Text('Tüm bölümler bitmediyse antrenman "yarım kaldı" olarak kaydedilir.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Devam et')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Bitir'),
          ),
        ],
      ),
    );
    if (ok == true) await _timer.finishEarly();
  }

  Future<void> _onBack() async {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ekrandan çık'),
        content: const Text(
            'Zamanlayıcı çalışmaya devam eder; ana sayfadan geri dönebilirsin. Ekran kilitliyken uyarılar bildirimle gelir.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, 'stay'), child: const Text('Ekranda kal')),
          TextButton(onPressed: () => Navigator.pop(ctx, 'leave'), child: const Text('Arka plana al')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
            onPressed: () => Navigator.pop(ctx, 'finish'),
            child: const Text('Bitir'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == 'leave') {
      Navigator.pop(context);
    } else if (choice == 'finish') {
      await _confirmFinish();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _onBack();
      },
      child: Consumer<TimerController>(builder: (context, t, _) {
        final e = t.engine;
        if (e == null) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final now = DateTime.now().millisecondsSinceEpoch;
        final seg = e.segments[e.index];
        final waiting = e.status == TimerStatus.waiting;
        final paused = e.status == TimerStatus.paused;
        final doneSeg = waiting && e.index > 0 ? e.segments[e.index - 1] : null;
        final color = AppColors.forSegment(seg.type);
        final remainingSec = (e.remainingMs(now) / 1000).ceil();
        final next = e.index + 1 < e.segments.length ? e.segments[e.index + 1] : null;
        final totalLeft = ((e.totalMs() - e.elapsedTotalMs(now)) / 1000).ceil();

        String title;
        if (waiting) {
          title = 'Sıradaki: ${seg.type.label}';
        } else {
          title = seg.type.label.toUpperCase();
        }

        return Scaffold(
          backgroundColor: color.withOpacity(0.14),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: Text(t.meta?.plan.title ?? 'Antrenman'),
            leading: IconButton(icon: const Icon(Icons.keyboard_arrow_down), onPressed: _onBack),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  if (doneSeg != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade700,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text('${doneSeg.type.label} tamamlandı',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    )
                  else if (paused)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(color: Colors.grey.shade700, borderRadius: BorderRadius.circular(20)),
                      child: const Text('DURAKLATILDI',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    )
                  else
                    const SizedBox(height: 34),
                  const SizedBox(height: 12),
                  FittedBox(
                    child: Text(title,
                        style: TextStyle(fontSize: 44, fontWeight: FontWeight.w900, color: color)),
                  ),
                  if (seg.reps > 0)
                    Text('Tekrar ${seg.rep}/${seg.reps}',
                        style: Theme.of(context).textTheme.titleLarge),
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        child: Text(mmss(remainingSec),
                            style: const TextStyle(
                                fontSize: 120,
                                fontWeight: FontWeight.w800,
                                fontFeatures: [FontFeature.tabularFigures()])),
                      ),
                    ),
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: e.progress(now),
                      minHeight: 12,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Toplam %${(e.progress(now) * 100).round()}'),
                      Text('Kalan ${mmss(totalLeft)}'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      waiting
                          ? 'Hazır olunca DEVAM ET\'e bas. Bekleme süren sonraki bölümden düşülmez.'
                          : next == null
                              ? 'Sonraki: Antrenman biter'
                              : 'Sonraki: ${next.type.label} · ${formatDuration(next.seconds)}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (waiting)
                    SizedBox(
                      height: 88,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(88),
                          backgroundColor: color,
                          textStyle: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
                        ),
                        onPressed: t.confirmNext,
                        child: const Text('OK / DEVAM ET'),
                      ),
                    )
                  else
                    SizedBox(
                      height: 72,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(72),
                          backgroundColor: paused ? color : Colors.grey.shade800,
                        ),
                        onPressed: paused ? t.resume : t.pause,
                        icon: Icon(paused ? Icons.play_arrow : Icons.pause, size: 30),
                        label: Text(paused ? 'Devam et' : 'Duraklat'),
                      ),
                    ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _confirmFinish,
                    icon: const Icon(Icons.stop),
                    label: const Text('Antrenmanı bitir'),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}
