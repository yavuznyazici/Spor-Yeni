import 'package:flutter/material.dart';
import '../providers/app_state.dart';

double? parseNumber(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

Future<void> showAddWeightDialog(BuildContext context, AppState app) async {
  final ctrl = TextEditingController(
      text: app.latestWeight == null ? '' : app.latestWeight!.kg.toStringAsFixed(1));
  final key = GlobalKey<FormState>();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Kilo kaydı ekle'),
      content: Form(
        key: key,
        child: TextFormField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Kilo (kg)'),
          validator: (v) {
            final n = parseNumber(v ?? '');
            if (n == null || n < 25 || n > 300) return '25 - 300 kg arası gir';
            return null;
          },
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
          onPressed: () {
            if (key.currentState!.validate()) Navigator.pop(ctx, true);
          },
          child: const Text('Kaydet'),
        ),
      ],
    ),
  );
  if (ok == true) {
    final n = parseNumber(ctrl.text);
    if (n != null) await app.addWeight(n);
  }
}

Future<void> showSwimDialog(BuildContext context, AppState app) async {
  final ctrl = TextEditingController(text: '30');
  final noteCtrl = TextEditingController();
  var replaces = false;
  final key = GlobalKey<FormState>();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        title: const Text('Yüzme kaydet'),
        content: Form(
          key: key,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Süre (dakika)'),
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  if (n == null || n < 1 || n > 300) return '1 - 300 dk arası gir';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: noteCtrl,
                decoration: const InputDecoration(labelText: 'Not (isteğe bağlı)'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Koşu yerine yaptım'),
                subtitle: const Text('Açıksa bugünkü koşu antrenmanı yapılmış sayılır, plan ilerlemesi değişmez.'),
                value: replaces,
                onChanged: (v) => setS(() => replaces = v),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
            onPressed: () {
              if (key.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    ),
  );
  if (ok == true) {
    final badges = await app.saveSwim(
      minutes: int.parse(ctrl.text.trim()),
      replacesRun: replaces,
      note: noteCtrl.text.trim(),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(badges.isEmpty ? 'Yüzme kaydedildi.' : 'Yüzme kaydedildi. Yeni rozet: ${badges.join(', ')}'),
      ));
    }
  }
}
