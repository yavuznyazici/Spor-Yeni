import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../services/stats_service.dart';
import '../theme/app_theme.dart';
import '../utils/bmi.dart';
import '../utils/date_utils.dart';
import '../widgets/charts.dart';
import '../widgets/section_card.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final today = dayOnly(DateTime.now());
    final t = StatsService.totals(app.logs);
    final weekly = StatsService.weeklyCounts(app.logs, today, 8);
    final weeklyL = StatsService.weeklyLabels(today, 8);
    final monthly = StatsService.monthlyCounts(app.logs, today, 6);
    final monthlyL = StatsService.monthlyLabels(today, 6);
    final h = app.profile?.heightCm ?? 0;
    final wl = app.weights;
    final wVals = wl.map((e) => e.kg).toList();
    final wLabels = wl.map((e) => formatShort(e.date)).toList();
    final bVals = wl.map((e) => calcBmi(e.kg, h)).toList();
    final diff = StatsService.difficultyLogs(app.logs, 20);
    final cons = app.consistency;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('İstatistikler')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.6,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              children: [
                StatTile(label: 'Toplam antrenman', value: '${t.total}', icon: Icons.fitness_center),
                StatTile(label: 'Tamamlanan', value: '${t.completed}', icon: Icons.check_circle_outline),
                StatTile(label: 'Toplam koşu süresi', value: formatDuration(t.runSec), icon: Icons.directions_run),
                StatTile(label: 'Toplam yürüyüş süresi', value: formatDuration(t.walkSec), icon: Icons.directions_walk),
                StatTile(
                  label: 'Toplam spor süresi',
                  value: formatDuration(t.allSec),
                  sub: t.swimSec > 0 ? 'Yüzme dahil: ${formatDuration(t.swimSec)}' : null,
                  icon: Icons.timer_outlined,
                ),
                const StatTile(
                  label: 'Mesafe',
                  value: 'Ölçülmüyor',
                  sub: 'GPS kullanılmaz',
                  icon: Icons.straighten,
                ),
                StatTile(
                  label: 'Devamlılık (28 gün)',
                  value: cons == null ? '-' : '%${(cons * 100).round()}',
                  icon: Icons.event_available,
                ),
                StatTile(label: 'Seri (gün)', value: '${app.streak}', icon: Icons.local_fire_department_outlined),
              ],
            ),
            const SizedBox(height: 14),
            SectionCard(
              title: 'Haftalık antrenman sayısı',
              child: BarChart(values: weekly, labels: weeklyL, color: cs.primary),
            ),
            SectionCard(
              title: 'Aylık antrenman sayısı',
              child: BarChart(values: monthly, labels: monthlyL, color: AppColors.light),
            ),
            SectionCard(
              title: 'Kilo değişimi (kg)',
              child: LineChart(values: wVals, labels: wLabels, color: AppColors.planned),
            ),
            SectionCard(
              title: 'BMI değişimi',
              child: LineChart(values: bVals, labels: wLabels, color: AppColors.partial),
            ),
            SectionCard(
              title: 'Zorluk seviyesi değişimi',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                LineChart(
                  values: diff.map((e) => e.difficulty.toDouble()).toList(),
                  labels: diff.map((e) => formatShort(e.date)).toList(),
                  color: AppColors.missed,
                  minY: 1,
                  maxY: 3,
                  decimals: 0,
                  gridCount: 2,
                ),
                const SizedBox(height: 6),
                Text('1 = Kolay · 2 = Normal · 3 = Zor (son 20 tamamlanan koşu)',
                    style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
            SectionCard(
              title: 'Rozetler',
              child: Column(
                children: app.badges
                    .map((b) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          leading: Icon(b.unlocked ? Icons.military_tech : Icons.lock_outline,
                              color: b.unlocked ? AppColors.partial : cs.outline),
                          title: Text(b.title),
                          subtitle: Text(b.description),
                        ))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String formatShort(String key) {
  final d = parseDateKey(key);
  return '${d.day}.${d.month}';
}
