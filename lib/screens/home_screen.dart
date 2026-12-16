import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/enums.dart';
import '../providers/app_state.dart';
import '../providers/timer_controller.dart';
import '../theme/app_theme.dart';
import '../utils/bmi.dart';
import '../utils/date_utils.dart';
import '../widgets/dialogs.dart';
import '../widgets/section_card.dart';
import 'pre_workout_screen.dart';
import 'timer_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final timerActive = context.select<TimerController, bool>((t) => t.active);
    final today = app.today;
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();

    if (app.infoMessage != null) {
      final msg = app.infoMessage!;
      app.clearInfo();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
        }
      });
    }

    final swimToday = app.settings.swimSuggestion && now.weekday == app.settings.swimDay;
    final w = app.latestWeight;
    final bmi = app.latestBmi;
    final firstW = app.weights.isEmpty ? null : app.weights.first;

    return Scaffold(
      appBar: AppBar(title: const Text('Spor Hayat')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(formatDateLong(now), style: Theme.of(context).textTheme.titleMedium?.copyWith(color: cs.onSurfaceVariant)),
            const SizedBox(height: 12),
            if (timerActive)
              SectionCard(
                color: cs.primaryContainer,
                title: 'Devam eden antrenman',
                child: FilledButton(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TimerScreen())),
                  child: const Text('Zamanlayıcıya dön'),
                ),
              ),
            SectionCard(
              title: 'Günün antrenmanı',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (today.doneToday)
                  Row(children: [
                    const Icon(Icons.check_circle, color: AppColors.completed),
                    const SizedBox(width: 8),
                    const Expanded(child: Text('Bugünkü antrenmanı tamamladın. Harika iş!')),
                  ])
                else ...[
                  Text(today.plan.title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(today.plan.summary),
                  const SizedBox(height: 4),
                  Text('Toplam: ${formatDuration(today.plan.totalSec)}', style: Theme.of(context).textTheme.bodySmall),
                  if (today.returnNote != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(today.returnNote!, style: TextStyle(color: cs.primary, fontWeight: FontWeight.w600)),
                    ),
                  if (!today.isTrainingDay)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text('Bugün planlı dinlenme günün. İstersen yine de antrenman yapabilirsin.'),
                    ),
                ],
                const SizedBox(height: 14),
                if (!timerActive && !today.doneToday)
                  FilledButton.icon(
                    icon: const Icon(Icons.play_arrow),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PreWorkoutScreen(
                          plan: today.plan,
                          startIndex: today.effectiveIndex,
                          gapDays: today.gapDays,
                        ),
                      ),
                    ),
                    label: const Text('Antrenmana başla'),
                  ),
              ]),
            ),
            if (swimToday)
              SectionCard(
                color: AppColors.swim.withOpacity(0.12),
                title: 'Yüzme günü (isteğe bağlı)',
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Bugün yüzme yapmak istersen kaydedebilirsin. Koşu yerine veya ek aktivite olarak sayılır.'),
                  const SizedBox(height: 10),
                  OutlinedButton(onPressed: () => showSwimDialog(context, app), child: const Text('Yüzme kaydet')),
                ]),
              )
            else
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: TextButton.icon(
                  onPressed: () => showSwimDialog(context, app),
                  icon: const Icon(Icons.pool),
                  label: const Text('Yüzme kaydet'),
                ),
              ),
            SectionCard(
              title: 'Haftalık ilerleme',
              trailing: Text('${app.weekDoneCount()}/${app.profile?.trainingDays.length ?? 0}'),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(7, (i) {
                  final d = addDays(startOfWeek(now), i);
                  final k = app.dayKind(d);
                  final c = AppColors.forKind(k);
                  final isToday = dateKey(d) == dateKey(now);
                  return Column(children: [
                    Text(trWeekdaysShort[i], style: Theme.of(context).textTheme.labelSmall),
                    const SizedBox(height: 4),
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: (k == DayKind.planned || k == DayKind.rest) ? Colors.transparent : c,
                        border: Border.all(color: c, width: isToday ? 3 : 1.5),
                      ),
                      child: (k == DayKind.completed || k == DayKind.swim || k == DayKind.light)
                          ? const Icon(Icons.check, size: 18, color: Colors.white)
                          : (k == DayKind.missed
                              ? const Icon(Icons.close, size: 18, color: Colors.white)
                              : null),
                    ),
                  ]);
                }),
              ),
            ),
            SectionCard(
              title: 'Son antrenman',
              child: Builder(builder: (context) {
                final l = app.lastWorkout;
                if (l == null) return const Text('Henüz antrenman kaydı yok. İlk antrenmanını başlat!');
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${l.typeLabel} · ${formatDate(parseDateKey(l.date))}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text('${l.completed ? 'Tamamlandı' : 'Yarım kaldı'} · ${formatDuration(l.totalSec)}'
                      '${l.difficulty > 0 ? ' · ${l.difficultyLabel}' : ''}'),
                ]);
              }),
            ),
            SectionCard(
              title: 'Kilo bilgisi',
              trailing: TextButton(onPressed: () => showAddWeightDialog(context, app), child: const Text('Kilo ekle')),
              child: w == null
                  ? const Text('Kilo kaydı yok.')
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${w.kg.toStringAsFixed(1)} kg', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                      if (bmi != null) Text('BMI ${bmi.toStringAsFixed(1)} · ${bmiCategory(bmi)}'),
                      if (firstW != null && firstW.date != w.date)
                        Text('İlk kayıttan bu yana ${(w.kg - firstW.kg) >= 0 ? '+' : ''}${(w.kg - firstW.kg).toStringAsFixed(1)} kg'),
                    ]),
            ),
            SectionCard(
              title: 'Genel gelişim özeti',
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.9,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                children: [
                  StatTile(label: 'Tamamlanan', value: '${app.logs.where((l) => l.completed).length}', icon: Icons.emoji_events_outlined),
                  StatTile(label: 'Seri (gün)', value: '${app.streak}', icon: Icons.local_fire_department_outlined),
                  StatTile(
                    label: 'Plan seviyesi',
                    value: app.programCompleted ? 'Gelişim' : '${(app.progressIndex ~/ 3) + 1}/13',
                    icon: Icons.trending_up,
                  ),
                  StatTile(
                    label: 'Rozet',
                    value: '${app.badges.where((b) => b.unlocked).length}/${app.badges.length}',
                    icon: Icons.military_tech_outlined,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
