import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/bmi.dart';
import '../utils/date_utils.dart';
import '../widgets/charts.dart';
import '../widgets/dialogs.dart';
import '../widgets/section_card.dart';
import 'profile_form_screen.dart';
import 'stats_screen.dart' show formatShort;

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final p = app.profile;
    if (p == null) return const Scaffold(body: SizedBox());
    final w = app.latestWeight;
    final bmi = app.latestBmi;
    final hist = app.weights.reversed.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            tooltip: 'Düzenle',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const ProfileFormScreen(isNew: false))),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SectionCard(
              title: 'Kişisel bilgiler',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _row('Yaş', '${p.age}'),
                _row('Boy', '${p.heightCm.toStringAsFixed(0)} cm'),
                _row('Kilo', w == null ? '-' : '${w.kg.toStringAsFixed(1)} kg'),
                _row('BMI', bmi == null ? '-' : '${bmi.toStringAsFixed(1)} (${bmiCategory(bmi)})'),
                _row('Günlük ortalama adım', '${p.dailySteps}'),
                _row('Spor deneyimi', kExperience[p.experience.clamp(0, 2).toInt()]),
                _row('Antrenman günleri', p.trainingDays.map((d) => trWeekdaysShort[d - 1]).join(', ')),
                if (p.goals.isNotEmpty || p.goalNote.isNotEmpty)
                  _row('Hedefler', [...p.goals, if (p.goalNote.isNotEmpty) p.goalNote].join(', ')),
              ]),
            ),
            SectionCard(
              title: 'Kilo geçmişi',
              trailing: FilledButton.tonal(
                style: FilledButton.styleFrom(minimumSize: const Size(90, 40)),
                onPressed: () => showAddWeightDialog(context, app),
                child: const Text('Kilo ekle'),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                LineChart(
                  values: app.weights.map((e) => e.kg).toList(),
                  labels: app.weights.map((e) => formatShort(e.date)).toList(),
                  color: AppColors.planned,
                ),
                const SizedBox(height: 8),
                const Text('Önceki kayıtlar silinmez; aynı gün tekrar girersen o günün değeri güncellenir.',
                    style: TextStyle(fontSize: 12)),
                const Divider(),
                ...hist.map((e) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text('${e.kg.toStringAsFixed(1)} kg'),
                      subtitle: Text('BMI ${calcBmi(e.kg, p.heightCm).toStringAsFixed(1)}'),
                      trailing: Text(formatDate(parseDateKey(e.date))),
                    )),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 4, child: Text(k, style: const TextStyle(fontWeight: FontWeight.w600))),
          Expanded(flex: 5, child: Text(v)),
        ]),
      );
}
