import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../providers/timer_controller.dart';
import '../utils/date_utils.dart';
import '../widgets/section_card.dart';

class PostWorkoutScreen extends StatefulWidget {
  final TimerResult result;
  const PostWorkoutScreen({super.key, required this.result});

  @override
  State<PostWorkoutScreen> createState() => _PostWorkoutScreenState();
}

class _PostWorkoutScreenState extends State<PostWorkoutScreen> {
  int? _difficulty; // 0..2 -> kolay, normal, zor
  bool _pain = false;
  int _energy = 3;
  late bool _completed;
  final _note = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _completed = widget.result.completed;
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save({bool quick = false}) async {
    if (_saving) return;
    setState(() => _saving = true);
    final app = context.read<AppState>();
    final r = widget.result;
    final res = await app.saveWorkout(
      result: r,
      completed: quick ? r.completed : _completed,
      difficulty: quick ? 0 : (_difficulty == null ? 0 : _difficulty! + 1),
      pain: quick ? false : _pain,
      energy: quick ? 0 : _energy,
      note: quick ? 'Değerlendirme yapılmadan çıkıldı.' : _note.text.trim(),
    );
    if (!mounted) return;
    if (!quick) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Antrenman kaydedildi'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(res.decision.message),
              if (res.newBadges.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Yeni rozet: ${res.newBadges.join(', ')}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ],
          ),
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tamam'),
            ),
          ],
        ),
      );
    }
    if (!mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(title: const Text('Antrenman değerlendirmesi'), automaticallyImplyLeading: false),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SectionCard(
                title: r.plan.title,
                child: Text(
                  'Koşu: ${formatDuration(r.runSec)} · Yürüyüş: ${formatDuration(r.walkSec)} · Toplam: ${formatDuration(r.totalSec)}',
                ),
              ),
              SectionCard(
                title: 'Antrenman nasıl geçti?',
                child: ChoiceRow(
                  labels: const ['Kolay', 'Normal', 'Zor'],
                  selected: _difficulty,
                  onChanged: (i) => setState(() => _difficulty = i),
                ),
              ),
              SectionCard(
                title: 'Enerji seviyen nasıl?',
                child: ChoiceRow(
                  labels: const ['Çok düşük', 'Düşük', 'Orta', 'Yüksek', 'Çok yüksek'],
                  selected: _energy - 1,
                  onChanged: (i) => setState(() => _energy = i + 1),
                ),
              ),
              SectionCard(
                child: Column(children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Ağrı oluştu'),
                    value: _pain,
                    onChanged: (v) => setState(() => _pain = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Antrenmanı tamamladım'),
                    value: _completed,
                    onChanged: (v) => setState(() => _completed = v),
                  ),
                ]),
              ),
              TextField(
                controller: _note,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Not eklemek ister misin? (isteğe bağlı)'),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _saving || _difficulty == null ? null : () => _save(),
                child: const Text('Kaydet'),
              ),
              if (_difficulty == null)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('Kaydetmek için zorluk seviyesini seç.', textAlign: TextAlign.center),
                ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _saving ? null : () => _save(quick: true),
                child: const Text('Değerlendirmeden çık ve kaydet'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
