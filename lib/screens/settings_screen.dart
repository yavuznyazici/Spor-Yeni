import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/app_state.dart';
import '../services/backup_service.dart';
import '../services/native_alarm.dart';
import '../services/notification_service.dart';
import '../utils/date_utils.dart';
import '../widgets/section_card.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _pickTime(BuildContext context, AppState app) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: app.settings.reminderHour, minute: app.settings.reminderMinute),
    );
    if (t != null) {
      await app.updateSettings(app.settings.copyWith(reminderHour: t.hour, reminderMinute: t.minute));
    }
  }

  Future<void> _export(BuildContext context, AppState app) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/spor_hayat_yedek_${dateKey(DateTime.now())}.json');
      await f.writeAsString(app.buildBackupJson());
      await Share.shareXFiles([XFile(f.path)], subject: 'Spor Hayat yedeği');
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Yedek oluşturulamadı: $e')));
    }
  }

  Future<void> _restore(BuildContext context, AppState app) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final res = await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
      if (res == null || res.files.isEmpty) return;
      final file = res.files.single;
      if (!(file.name.toLowerCase().endsWith('.json'))) {
        messenger.showSnackBar(const SnackBar(content: Text('Lütfen .json uzantılı bir yedek dosyası seç.')));
        return;
      }
      final bytes = file.bytes ?? await File(file.path!).readAsBytes();
      final parsed = BackupService.parse(utf8.decode(bytes));
      if (!context.mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Yedek geri yüklensin mi?'),
          content: Text(
              'Bu işlem cihazdaki mevcut tüm verilerin (profil, kilo geçmişi, antrenmanlar, ayarlar) üzerine yazar.\n\n'
              'Yedekte ${parsed.logs.length} antrenman ve ${parsed.weights.length} kilo kaydı var.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Üzerine yaz'),
            ),
          ],
        ),
      );
      if (ok != true) return;
      await app.restoreBackup(parsed);
      messenger.showSnackBar(const SnackBar(content: Text('Yedek geri yüklendi.')));
    } on FormatException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Geri yükleme başarısız: $e')));
    }
  }

  Future<void> _testAlarm(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await NotificationService.instance.requestPermissions();
      await NativeAlarm.schedule(
        id: NativeAlarm.testId,
        atMs: DateTime.now().millisecondsSinceEpoch + 10000,
        title: 'ALARM TESTİ',
        body: 'Susturmak için uygulamayı aç ve Sustur\'a bas.',
        ring: true,
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Alarm kurulamadı: $e')));
      return;
    }
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Alarm testi'),
        content: const Text(
            '10 saniye sonra alarm çalacak ve OK\'e basana kadar susmayacak.\n\n'
            'Gerçek test için: ekranı kapat, telefonu cebine koy ve bekle. '
            'Alarm çalınca uygulamayı aç ve Sustur\'a bas.'),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(140, 48)),
            onPressed: () async {
              try {
                await NativeAlarm.cancelAll();
                await NativeAlarm.stop();
              } catch (_) {}
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Sustur'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.settings;
    final time = TimeOfDay(hour: s.reminderHour, minute: s.reminderMinute).format(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SectionCard(
              title: 'Bildirimler',
              child: Column(children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Günlük antrenman hatırlatması'),
                  value: s.dailyReminder,
                  onChanged: (v) async {
                    if (v) await NotificationService.instance.requestPermissions();
                    await app.updateSettings(s.copyWith(dailyReminder: v));
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  enabled: s.dailyReminder,
                  title: const Text('Hatırlatma saati'),
                  subtitle: Text(time),
                  trailing: const Icon(Icons.schedule),
                  onTap: s.dailyReminder ? () => _pickTime(context, app) : null,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Haftalık özet bildirimi (Pazar 20:00)'),
                  value: s.weeklySummary,
                  onChanged: (v) async {
                    if (v) await NotificationService.instance.requestPermissions();
                    await app.updateSettings(s.copyWith(weeklySummary: v));
                  },
                ),
              ]),
            ),
            SectionCard(
              title: 'Antrenman',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Varsayılan zamanlayıcı modu'),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'normal', label: Text('Normal')),
                    ButtonSegment(value: 'alarm', label: Text('Alarmlı')),
                  ],
                  selected: {s.defaultMode},
                  onSelectionChanged: (v) => app.updateSettings(s.copyWith(defaultMode: v.first)),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => _testAlarm(context),
                  icon: const Icon(Icons.alarm),
                  label: const Text('Alarmı test et'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Antrenman sırasında ekranı açık tut'),
                  value: s.keepScreenOn,
                  onChanged: (v) => app.updateSettings(s.copyWith(keepScreenOn: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Yüzme günü önerisi'),
                  value: s.swimSuggestion,
                  onChanged: (v) => app.updateSettings(s.copyWith(swimSuggestion: v)),
                ),
                if (s.swimSuggestion)
                  DropdownButtonFormField<int>(
                    value: s.swimDay,
                    decoration: const InputDecoration(labelText: 'Yüzme günü'),
                    items: List.generate(
                        7, (i) => DropdownMenuItem(value: i + 1, child: Text(trWeekdays[i]))),
                    onChanged: (v) {
                      if (v != null) app.updateSettings(s.copyWith(swimDay: v));
                    },
                  ),
              ]),
            ),
            SectionCard(
              title: 'Görünüm',
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'system', label: Text('Sistem')),
                  ButtonSegment(value: 'light', label: Text('Açık')),
                  ButtonSegment(value: 'dark', label: Text('Koyu')),
                ],
                selected: {s.themeMode},
                onSelectionChanged: (v) => app.updateSettings(s.copyWith(themeMode: v.first)),
              ),
            ),
            SectionCard(
              title: 'Yedekleme',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Tüm verilerin yalnızca bu cihazda saklanır. JSON yedeği alıp güvenli bir yere (Drive, e-posta, dosyalar) kaydedebilirsin.'),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => _export(context, app),
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Yedek oluştur'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => _restore(context, app),
                  icon: const Icon(Icons.download),
                  label: const Text('Yedekten geri yükle'),
                ),
              ]),
            ),
            SectionCard(
              title: 'Zamanlayıcı hakkında',
              child: const Text(
                'Geçiş uyarıları Android alarm sistemine önceden kurulur ve alarm sesiyle + titreşimle çalar; '
                'ekran kapalıyken ve telefon cepteyken de çalışır. Alarmlı modda alarm, uygulamada OK / DEVAM ET\'e basana kadar susmaz '
                '(en fazla 15 dk). Normal modda kısa bir alarm çalar ve sonraki bölüm otomatik başlar. '
                'Alarm sesi, telefonun alarm sesidir ve çok kısıksa yükseltilir. '
                'En iyi sonuç için antrenman boyunca zamanlayıcı ekranını açık bırakıp ekranı kilitle; alarm çalınca ekran kilit üstünde OK düğmesiyle açılır. '
                'Bazı telefonlarda "Spor Hayat" için pil kısıtlamasını kapatman gerekebilir. Önce "Alarmı test et" ile dene.',
              ),
            ),
            const SizedBox(height: 4),
            const Center(child: Text('Spor Hayat 1.0.0')),
          ],
        ),
      ),
    );
  }
}
