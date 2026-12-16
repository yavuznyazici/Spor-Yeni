import 'dart:convert';
import '../models/app_settings.dart';
import '../models/user_profile.dart';
import '../models/weight_entry.dart';
import '../models/workout_log.dart';
import '../utils/date_utils.dart';

class ParsedBackup {
  final UserProfile? profile;
  final AppSettings settings;
  final int progressIndex;
  final int consecutiveEasy;
  final List<WeightEntry> weights;
  final List<WorkoutLog> logs;
  const ParsedBackup({
    required this.profile,
    required this.settings,
    required this.progressIndex,
    required this.consecutiveEasy,
    required this.weights,
    required this.logs,
  });
}

class BackupService {
  static const int backupVersion = 1;
  static const String appId = 'spor_hayat';

  static String encode({
    required UserProfile? profile,
    required AppSettings settings,
    required int progressIndex,
    required int consecutiveEasy,
    required List<WeightEntry> weights,
    required List<WorkoutLog> logs,
    DateTime? now,
  }) {
    final map = <String, dynamic>{
      'app': appId,
      'version': backupVersion,
      'exportedAt': (now ?? DateTime.now()).toIso8601String(),
      'profile': profile?.toMap(),
      'settings': settings.toMap(),
      'progress': {'index': progressIndex, 'consecutiveEasy': consecutiveEasy},
      'weights': weights.map((w) => {'date': w.date, 'kg': w.kg}).toList(),
      'logs': logs.map((l) {
        final m = l.toMap();
        m.remove('id');
        return m;
      }).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  /// Geçersiz dosyada FormatException fırlatır.
  static ParsedBackup parse(String source) {
    try {
      final decoded = jsonDecode(source);
      if (decoded is! Map) throw const FormatException('Yedek biçimi geçersiz.');
      final m = Map<String, dynamic>.from(decoded);
      if (m['app'] != appId) {
        throw const FormatException('Bu dosya bir Spor Hayat yedeği değil.');
      }
      final v = (m['version'] as num?)?.toInt() ?? 0;
      if (v < 1 || v > backupVersion) {
        throw FormatException('Desteklenmeyen yedek sürümü: $v');
      }
      UserProfile? profile;
      if (m['profile'] != null) {
        profile = UserProfile.fromMap(Map<String, dynamic>.from(m['profile'] as Map));
        parseDateKey(profile.createdAt);
      }
      final settings = m['settings'] == null
          ? const AppSettings()
          : AppSettings.fromMap(Map<String, dynamic>.from(m['settings'] as Map));
      final prog = m['progress'] == null
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(m['progress'] as Map);
      final weights = ((m['weights'] as List?) ?? const []).map((e) {
        final w = WeightEntry.fromMap(Map<String, dynamic>.from(e as Map));
        parseDateKey(w.date);
        return w;
      }).toList();
      final logs = ((m['logs'] as List?) ?? const []).map((e) {
        final l = WorkoutLog.fromMap(Map<String, dynamic>.from(e as Map));
        parseDateKey(l.date);
        return l;
      }).toList();
      final idx = (prog['index'] as num?)?.toInt() ?? 0;
      return ParsedBackup(
        profile: profile,
        settings: settings,
        progressIndex: idx < 0 ? 0 : idx,
        consecutiveEasy: (prog['consecutiveEasy'] as num?)?.toInt() ?? 0,
        weights: weights,
        logs: logs,
      );
    } on FormatException {
      rethrow;
    } catch (e) {
      throw const FormatException('Yedek dosyası okunamadı veya bozuk.');
    }
  }
}
