int _i(dynamic v, [int d = 0]) => v == null ? d : (v as num).toInt();

class WorkoutLog {
  final int? id;
  final String date; // yyyy-MM-dd
  final String type; // run | light | swim
  final String status; // completed | partial
  final int progressIndex;
  final String title;
  final int plannedSec;
  final int runSec;
  final int walkSec;
  final int totalSec;
  final int difficulty; // 0 yok, 1 kolay, 2 normal, 3 zor
  final bool pain;
  final int energyAfter; // 0 bilinmiyor, 1-5
  final int preFeeling;
  final int preEnergy;
  final bool prePain;
  final String note;
  final bool replacesRun;
  final String mode;
  final String adjustNote;
  final int createdAt;

  const WorkoutLog({
    this.id,
    required this.date,
    required this.type,
    required this.status,
    this.progressIndex = 0,
    this.title = '',
    this.plannedSec = 0,
    this.runSec = 0,
    this.walkSec = 0,
    this.totalSec = 0,
    this.difficulty = 0,
    this.pain = false,
    this.energyAfter = 0,
    this.preFeeling = 0,
    this.preEnergy = 0,
    this.prePain = false,
    this.note = '',
    this.replacesRun = false,
    this.mode = 'normal',
    this.adjustNote = '',
    required this.createdAt,
  });

  bool get completed => status == 'completed';
  bool get isSwim => type == 'swim';

  String get typeLabel {
    switch (type) {
      case 'swim':
        return 'Yüzme';
      case 'light':
        return 'Hafif yürüyüş';
      default:
        return 'Koşu-yürüyüş';
    }
  }

  String get difficultyLabel {
    switch (difficulty) {
      case 1:
        return 'Kolay';
      case 2:
        return 'Normal';
      case 3:
        return 'Zor';
      default:
        return '-';
    }
  }

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'date': date,
        'type': type,
        'status': status,
        'progress_index': progressIndex,
        'title': title,
        'planned_sec': plannedSec,
        'run_sec': runSec,
        'walk_sec': walkSec,
        'total_sec': totalSec,
        'difficulty': difficulty,
        'pain': pain ? 1 : 0,
        'energy_after': energyAfter,
        'pre_feeling': preFeeling,
        'pre_energy': preEnergy,
        'pre_pain': prePain ? 1 : 0,
        'note': note,
        'replaces_run': replacesRun ? 1 : 0,
        'mode': mode,
        'adjust_note': adjustNote,
        'created_at': createdAt,
      };

  factory WorkoutLog.fromMap(Map<String, dynamic> m) => WorkoutLog(
        id: (m['id'] as num?)?.toInt(),
        date: m['date'] as String,
        type: (m['type'] as String?) ?? 'run',
        status: (m['status'] as String?) ?? 'completed',
        progressIndex: _i(m['progress_index']),
        title: (m['title'] as String?) ?? '',
        plannedSec: _i(m['planned_sec']),
        runSec: _i(m['run_sec']),
        walkSec: _i(m['walk_sec']),
        totalSec: _i(m['total_sec']),
        difficulty: _i(m['difficulty']),
        pain: _i(m['pain']) == 1,
        energyAfter: _i(m['energy_after']),
        preFeeling: _i(m['pre_feeling']),
        preEnergy: _i(m['pre_energy']),
        prePain: _i(m['pre_pain']) == 1,
        note: (m['note'] as String?) ?? '',
        replacesRun: _i(m['replaces_run']) == 1,
        mode: (m['mode'] as String?) ?? 'normal',
        adjustNote: (m['adjust_note'] as String?) ?? '',
        createdAt: _i(m['created_at']),
      );
}
