import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/enums.dart';
import '../models/workout_log.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../widgets/section_card.dart';

class DayDetailScreen extends StatelessWidget {
  final DateTime date;
  const DayDetailScreen({super.key, required this.date});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final kind = app.dayKind(date);
    final logs = app.logsOn(date);
    final t = dayOnly(DateTime.now());
    final isToday = dateKey(date) == dateKey(t);

    return Scaffold(
      appBar: AppBar(title: Text(formatDate(date))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(children: [
              CircleAvatar(radius: 8, backgroundColor: AppColors.forKind(kind)),
              const SizedBox(width: 8),
              Text('${trWeekdays[date.weekday - 1]} · ${AppColors.labelForKind(kind)}',
                  style: Theme.of(context).textTheme.titleMedium),
            ]),
            const SizedBox(height: 14),
            if (logs.isEmpty) _empty(context, app, kind, isToday),
            for (final l in logs) _LogCard(log: l),
          ],
        ),
      ),
    );
  }

  Widget _empty(BuildContext context, AppState app, DayKind kind, bool isToday) {
    String text;
    switch (kind) {
      case DayKind.missed:
        text = 'Bu gün planlı antrenman yapılmadı. Program otomatik olarak ilerlemedi; aynı antrenman sıradaki gün önerilir.';
        break;
      case DayKind.planned:
        if (isToday) {
          final p = app.today.plan;
          text = 'Bugünkü planlı antrenman: ${p.title}\n${p.summary}';
        } else {
          text = 'Planlı antrenman günü. Antrenmanın içeriği, o güne kadarki performansına göre belirlenir.';
        }
        break;
      default:
        text = 'Bu gün dinlenme günü. Dinlenmek gelişimin parçasıdır.';
    }
    return SectionCard(child: Text(text));
  }
}

class _LogCard extends StatelessWidget {
  final WorkoutLog log;
  const _LogCard({required this.log});

  @override
  Widget build(BuildContext context) {
    final l = log;
    final rows = <String>[
      'Durum: ${l.completed ? 'Tamamlandı' : 'Yarım kaldı'}',
      if (l.isSwim) 'Süre: ${formatDuration(l.totalSec)}${l.replacesRun ? ' (koşu yerine)' : ''}',
      if (!l.isSwim) 'Koşu: ${formatDuration(l.runSec)} · Yürüyüş: ${formatDuration(l.walkSec)}',
      if (!l.isSwim) 'Toplam: ${formatDuration(l.totalSec)} (planlanan ${formatDuration(l.plannedSec)})',
      if (!l.isSwim) 'Mod: ${l.mode == 'alarm' ? 'Alarmlı' : 'Normal'}',
      if (l.difficulty > 0) 'Zorluk: ${l.difficultyLabel}',
      if (l.energyAfter > 0) 'Antrenman sonrası enerji: ${l.energyAfter}/5',
      if (l.pain) 'Ağrı bildirildi',
      if (l.preFeeling > 0) 'Öncesi: his ${l.preFeeling}/5 · enerji ${l.preEnergy}/5${l.prePain ? ' · ağrı var' : ''}',
      if (l.adjustNote.isNotEmpty) 'Uyarlama: ${l.adjustNote}',
      if (l.note.isNotEmpty) 'Not: ${l.note}',
    ];
    return SectionCard(
      title: '${l.typeLabel}${l.title.isNotEmpty && !l.isSwim ? ' · ${l.title}' : ''}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: rows.map((r) => Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(r))).toList(),
      ),
    );
  }
}
