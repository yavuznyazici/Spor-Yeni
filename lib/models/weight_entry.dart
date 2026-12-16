class WeightEntry {
  final int? id;
  final String date; // yyyy-MM-dd
  final double kg;

  const WeightEntry({this.id, required this.date, required this.kg});

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'date': date,
        'kg': kg,
      };

  factory WeightEntry.fromMap(Map<String, dynamic> m) => WeightEntry(
        id: (m['id'] as num?)?.toInt(),
        date: m['date'] as String,
        kg: (m['kg'] as num).toDouble(),
      );
}
