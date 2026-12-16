import 'enums.dart';

class Segment {
  final SegmentType type;
  final int seconds;
  final int rep; // 1..reps (ısınma/soğuma için 0)
  final int reps;

  const Segment(this.type, this.seconds, [this.rep = 0, this.reps = 0]);

  Map<String, dynamic> toMap() => {'t': type.index, 's': seconds, 'r': rep, 'n': reps};

  factory Segment.fromMap(Map<String, dynamic> m) => Segment(
        SegmentType.values[(m['t'] as num).toInt()],
        (m['s'] as num).toInt(),
        (m['r'] as num).toInt(),
        (m['n'] as num).toInt(),
      );
}

String _fmt(int sec) {
  if (sec < 60) return '$sec sn';
  if (sec % 60 == 0) return '${sec ~/ 60} dk';
  return '${sec ~/ 60} dk ${sec % 60} sn';
}

class WorkoutPlan {
  final int index;
  final String title;
  final String kind; // run | light
  final int warmSec;
  final int runSec;
  final int walkSec;
  final int reps;
  final int coolSec;

  const WorkoutPlan({
    required this.index,
    required this.title,
    required this.kind,
    required this.warmSec,
    required this.runSec,
    required this.walkSec,
    required this.reps,
    required this.coolSec,
  });

  List<Segment> get segments {
    final l = <Segment>[];
    if (warmSec > 0) l.add(Segment(SegmentType.warmup, warmSec));
    for (var r = 1; r <= reps; r++) {
      if (runSec > 0) l.add(Segment(SegmentType.run, runSec, r, reps));
      if (walkSec > 0) l.add(Segment(SegmentType.walk, walkSec, r, reps));
    }
    if (coolSec > 0) l.add(Segment(SegmentType.cooldown, coolSec));
    return l;
  }

  int get totalSec => segments.fold<int>(0, (a, s) => a + s.seconds);
  int get plannedRunSec => runSec * reps;

  String get summary {
    final parts = <String>[];
    if (warmSec > 0) parts.add('${_fmt(warmSec)} ısınma');
    if (runSec > 0 && walkSec > 0) {
      parts.add(reps > 1
          ? '$reps × (${_fmt(runSec)} koşu + ${_fmt(walkSec)} yürüyüş)'
          : '${_fmt(runSec)} koşu + ${_fmt(walkSec)} yürüyüş');
    } else if (runSec > 0) {
      parts.add(reps > 1 ? '$reps × ${_fmt(runSec)} koşu' : '${_fmt(runSec)} kesintisiz koşu');
    } else if (walkSec > 0) {
      parts.add('${_fmt(walkSec * reps)} rahat yürüyüş');
    }
    if (coolSec > 0) parts.add('${_fmt(coolSec)} soğuma');
    return parts.join(' · ');
  }

  Map<String, dynamic> toMap() => {
        'index': index,
        'title': title,
        'kind': kind,
        'warmSec': warmSec,
        'runSec': runSec,
        'walkSec': walkSec,
        'reps': reps,
        'coolSec': coolSec,
      };

  factory WorkoutPlan.fromMap(Map<String, dynamic> m) => WorkoutPlan(
        index: (m['index'] as num).toInt(),
        title: m['title'] as String,
        kind: m['kind'] as String,
        warmSec: (m['warmSec'] as num).toInt(),
        runSec: (m['runSec'] as num).toInt(),
        walkSec: (m['walkSec'] as num).toInt(),
        reps: (m['reps'] as num).toInt(),
        coolSec: (m['coolSec'] as num).toInt(),
      );

  WorkoutPlan copyWith({int? runSec, int? walkSec}) => WorkoutPlan(
        index: index,
        title: title,
        kind: kind,
        warmSec: warmSec,
        runSec: runSec ?? this.runSec,
        walkSec: walkSec ?? this.walkSec,
        reps: reps,
        coolSec: coolSec,
      );
}
