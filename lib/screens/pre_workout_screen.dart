import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/enums.dart';
import '../models/workout_plan.dart';
import '../providers/app_state.dart';
import '../providers/timer_controller.dart';
import '../services/notification_service.dart';
import '../services/plan_engine.dart';
import '../utils/date_utils.dart';
import '../widgets/section_card.dart';
import 'timer_screen.dart';

class PreWorkoutScreen extends StatefulWidget {
  final WorkoutPlan plan;
  final int startIndex;
  final int gapDays;
  const PreWorkoutScreen({super.key, required this.plan, required this.startIndex, required this.gapDays});

  @override
  State<PreWorkoutScreen> createState() => _PreWorkoutScreenState();
}

class _PreWorkoutScreenState extends State<PreWorkoutScreen> {
  int _feeling = 3;
  int _energy = 3;
  bool _pain = false;
  bool _ready = true;
  late TimerMode _mode;
  bool _lightChosen = false;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    _mode = timerModeFromName(context.read<AppState>().settings.defaultMode);
  }

  static const feelingLabels = ['Çok kötü', 'Kötü', 'Orta', 'İyi', 'Çok iyi'];
  static const energyLabels = ['Çok düşük', 'Düşük', 'Orta', 'Yüksek', 'Çok yüksek'];

  Future<void> _start(WorkoutPlan plan, PreCheck pre, String note) async {
    if (_starting) return;
    setState(() => _starting = true);
    final timer = context.read<TimerController>();
    final messenger = ScaffoldMessenger.of(context);
    final granted = await NotificationService.instance.requestPermissions();
    if (!granted) {
      messenger.showSnackBar(const SnackBar(
        duration: Duration(seconds: 5),
        content: Text('Bildirim izni yok: ekran kilitliyken sesli uyarı çalışmaz. Uygulama açıkken uyarı verilir.'),
      ));
    }
    await timer.start(
      plan: plan,
      mode: _mode,
      pre: pre,
      adjustNote: note,
      startIndex: widget.startIndex,
    );
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const TimerScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final pre = PreCheck(feeling: _feeling, energy: _energy, pain: _pain, ready: _ready);
    final adj = PlanEngine.adjust(widget.plan, pre, gapDays: widget.gapDays);
    final cs = Theme.of(context).colorScheme;
    final light = PlanEngine.lightWalk();
    final showPlan = _lightChosen ? light : adj.plan;

    return Scaffold(
      appBar: AppBar(title: const Text('Hazırlık değerlendirmesi')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SectionCard(
              title: 'Bugün kendini nasıl hissediyorsun?',
              child: ChoiceRow(labels: feelingLabels, selected: _feeling - 1, onChanged: (i) => setState(() { _feeling = i + 1; _lightChosen = false; })),
            ),
            SectionCard(
              title: 'Enerji seviyen nasıl?',
              child: ChoiceRow(labels: energyLabels, selected: _energy - 1, onChanged: (i) => setState(() { _energy = i + 1; _lightChosen = false; })),
            ),
            SectionCard(
              child: Column(children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Kas ağrısı veya fiziksel rahatsızlık var'),
                  value: _pain,
                  onChanged: (v) => setState(() { _pain = v; _lightChosen = false; }),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Bugün antrenman yapmaya hazırım'),
                  value: _ready,
                  onChanged: (v) => setState(() { _ready = v; _lightChosen = false; }),
                ),
              ]),
            ),
            if (adj.blocked && !_lightChosen) ...[
              SectionCard(
                color: cs.errorContainer.withOpacity(0.5),
                title: 'Bugün zorlamayalım',
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ...adj.notes.map((n) => Text(n)),
                  const SizedBox(height: 8),
                  const Text('İstersen 20 dakikalık rahat bir yürüyüş yapabilir veya bugün tamamen dinlenebilirsin. Ağrı sürerse bir sağlık uzmanına danış.'),
                ]),
              ),
              OutlinedButton(
                onPressed: () => setState(() => _lightChosen = true),
                child: const Text('Hafif yürüyüş yap (20 dk)'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Bugün dinleneceğim')),
            ] else ...[
              SectionCard(
                title: showPlan.title,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(showPlan.summary),
                  const SizedBox(height: 6),
                  Text('Toplam: ${formatDuration(showPlan.totalSec)}', style: Theme.of(context).textTheme.bodySmall),
                  if (!_lightChosen)
                    ...adj.notes.map((n) => Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(n, style: TextStyle(color: cs.primary)),
                        )),
                  if (_lightChosen)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text('Hafif yürüyüş plan ilerlemeni etkilemez.'),
                    ),
                ]),
              ),
              SectionCard(
                title: 'Zamanlayıcı modu',
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SegmentedButton<TimerMode>(
                    segments: const [
                      ButtonSegment(value: TimerMode.normal, label: Text('Normal')),
                      ButtonSegment(value: TimerMode.alarm, label: Text('Alarmlı')),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (s) => setState(() => _mode = s.first),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _mode == TimerMode.normal
                        ? 'Süre dolunca sesli uyarı verilir ve sonraki bölüm otomatik başlar.'
                        : 'Her bölüm sonunda ses + titreşim verilir; sen DEVAM ET\'e basana kadar zamanlayıcı bekler. Bekleme süresi sonraki bölümden düşülmez.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ]),
              ),
              FilledButton(
                onPressed: _starting
                    ? null
                    : () => _start(showPlan, pre, adj.notes.join(' ')),
                child: const Text('Antrenmanı başlat'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
