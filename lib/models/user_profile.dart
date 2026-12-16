class UserProfile {
  final int age;
  final double heightCm;
  final int dailySteps;
  final int experience; // 0 yeni başlayan, 1 daha önce koştu, 2 düzenli spor
  final List<String> goals;
  final String goalNote;
  final List<int> trainingDays; // DateTime.weekday: 1=Pzt ... 7=Paz
  final String createdAt; // yyyy-MM-dd

  const UserProfile({
    required this.age,
    required this.heightCm,
    required this.dailySteps,
    required this.experience,
    required this.goals,
    required this.goalNote,
    required this.trainingDays,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'age': age,
        'heightCm': heightCm,
        'dailySteps': dailySteps,
        'experience': experience,
        'goals': goals,
        'goalNote': goalNote,
        'trainingDays': trainingDays,
        'createdAt': createdAt,
      };

  factory UserProfile.fromMap(Map<String, dynamic> m) => UserProfile(
        age: (m['age'] as num).toInt(),
        heightCm: (m['heightCm'] as num).toDouble(),
        dailySteps: (m['dailySteps'] as num?)?.toInt() ?? 0,
        experience: (m['experience'] as num?)?.toInt() ?? 0,
        goals: List<String>.from((m['goals'] as List?) ?? const []),
        goalNote: (m['goalNote'] as String?) ?? '',
        trainingDays: ((m['trainingDays'] as List?) ?? const [1, 3, 5])
            .map((e) => (e as num).toInt())
            .toList(),
        createdAt: m['createdAt'] as String,
      );

  UserProfile copyWith({
    int? age,
    double? heightCm,
    int? dailySteps,
    int? experience,
    List<String>? goals,
    String? goalNote,
    List<int>? trainingDays,
  }) =>
      UserProfile(
        age: age ?? this.age,
        heightCm: heightCm ?? this.heightCm,
        dailySteps: dailySteps ?? this.dailySteps,
        experience: experience ?? this.experience,
        goals: goals ?? this.goals,
        goalNote: goalNote ?? this.goalNote,
        trainingDays: trainingDays ?? this.trainingDays,
        createdAt: createdAt,
      );
}
