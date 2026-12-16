import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/user_profile.dart';
import '../providers/app_state.dart';
import '../services/notification_service.dart';
import '../utils/date_utils.dart';
import '../widgets/dialogs.dart';

const List<String> kGoals = [
  'Kondisyon artırmak',
  'Kilo vermek',
  'Düzenli spor alışkanlığı',
  '5 km koşabilmek',
  'Stres azaltmak',
  'Sağlıklı yaşam',
];
const List<String> kExperience = [
  'Yeni başlıyorum',
  'Daha önce koştum, ara verdim',
  'Düzenli spor yapıyorum',
];

class ProfileFormScreen extends StatefulWidget {
  final bool isNew;
  const ProfileFormScreen({super.key, required this.isNew});

  @override
  State<ProfileFormScreen> createState() => _ProfileFormScreenState();
}

class _ProfileFormScreenState extends State<ProfileFormScreen> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _age;
  late final TextEditingController _height;
  late final TextEditingController _weight;
  late final TextEditingController _steps;
  late final TextEditingController _goalNote;
  int _experience = 0;
  final Set<String> _goals = {};
  final Set<int> _days = {1, 3, 5};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final app = context.read<AppState>();
    final p = app.profile;
    _age = TextEditingController(text: p?.age.toString() ?? '');
    _height = TextEditingController(text: p == null ? '' : p.heightCm.toStringAsFixed(0));
    _weight = TextEditingController(
        text: app.latestWeight == null ? '' : app.latestWeight!.kg.toStringAsFixed(1));
    _steps = TextEditingController(text: p?.dailySteps.toString() ?? '');
    _goalNote = TextEditingController(text: p?.goalNote ?? '');
    if (p != null) {
      _experience = p.experience;
      _goals.addAll(p.goals);
      _days
        ..clear()
        ..addAll(p.trainingDays);
    }
  }

  @override
  void dispose() {
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    _steps.dispose();
    _goalNote.dispose();
    super.dispose();
  }

  String? _range(String? v, double lo, double hi, String unit) {
    final n = parseNumber(v ?? '');
    if (n == null) return 'Geçerli bir sayı gir';
    if (n < lo || n > hi) return '${lo.toInt()} - ${hi.toInt()} $unit arası olmalı';
    return null;
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    if (_days.length < 2) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Haftada en az 2 antrenman günü seç.')));
      return;
    }
    setState(() => _saving = true);
    final app = context.read<AppState>();
    final old = app.profile;
    final p = UserProfile(
      age: int.parse(_age.text.trim()),
      heightCm: parseNumber(_height.text)!,
      dailySteps: int.parse(_steps.text.trim()),
      experience: _experience,
      goals: _goals.toList(),
      goalNote: _goalNote.text.trim(),
      trainingDays: (_days.toList()..sort()),
      createdAt: old?.createdAt ?? dateKey(DateTime.now()),
    );
    await app.saveProfile(p, parseNumber(_weight.text)!, isNew: widget.isNew);
    if (widget.isNew) {
      try {
        await NotificationService.instance.requestPermissions();
      } catch (_) {}
    }
    if (!mounted) return;
    if (!widget.isNew) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.isNew ? 'Hoş geldin' : 'Profili düzenle')),
      body: SafeArea(
        child: Form(
          key: _key,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (widget.isNew) ...[
                Text('Spor Hayat', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, color: cs.primary)),
                const SizedBox(height: 6),
                const Text('Sana uygun bir koşu-yürüyüş programı hazırlamak için birkaç bilgiye ihtiyacım var. Tüm verilerin yalnızca bu telefonda saklanır.'),
                const SizedBox(height: 18),
              ],
              Row(children: [
                Expanded(
                  child: TextFormField(
                    controller: _age,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Yaş'),
                    validator: (v) => _range(v, 10, 100, 'yaş'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _height,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Boy (cm)'),
                    validator: (v) => _range(v, 100, 250, 'cm'),
                  ),
                ),
              ]),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                  child: TextFormField(
                    controller: _weight,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Kilo (kg)'),
                    validator: (v) => _range(v, 25, 300, 'kg'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _steps,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Günlük adım'),
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      if (n == null || n < 0 || n > 60000) return '0 - 60000 arası';
                      return null;
                    },
                  ),
                ),
              ]),
              const SizedBox(height: 20),
              Text('Spor deneyimin', style: Theme.of(context).textTheme.titleMedium),
              for (var i = 0; i < kExperience.length; i++)
                RadioListTile<int>(
                  contentPadding: EdgeInsets.zero,
                  title: Text(kExperience[i]),
                  value: i,
                  groupValue: _experience,
                  onChanged: (v) => setState(() => _experience = v ?? 0),
                ),
              const SizedBox(height: 8),
              Text('Hedeflerin', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kGoals
                    .map((g) => FilterChip(
                          label: Text(g),
                          selected: _goals.contains(g),
                          onSelected: (s) => setState(() => s ? _goals.add(g) : _goals.remove(g)),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _goalNote,
                decoration: const InputDecoration(labelText: 'Başka bir hedef (isteğe bağlı)'),
              ),
              const SizedBox(height: 20),
              Text('Haftalık antrenman günlerin', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text('En az 2 gün seç. Başlangıç için haftada 3 gün önerilir.', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(7, (i) {
                  final wd = i + 1;
                  return FilterChip(
                    label: Text(trWeekdaysShort[i]),
                    selected: _days.contains(wd),
                    onSelected: (s) => setState(() => s ? _days.add(wd) : _days.remove(wd)),
                  );
                }),
              ),
              const SizedBox(height: 28),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(widget.isNew ? 'Başla' : 'Kaydet'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
