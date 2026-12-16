const List<String> trMonths = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'
];
const List<String> trWeekdays = [
  'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'
];
const List<String> trWeekdaysShort = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDateKey(String s) {
  final p = s.split('-');
  if (p.length != 3) throw FormatException('Geçersiz tarih: $s');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// a -> b arası gün farkı (b sonra ise pozitif).
int daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

DateTime startOfWeek(DateTime d) => addDays(dayOnly(d), -(d.weekday - 1));

String formatDate(DateTime d) => '${d.day} ${trMonths[d.month - 1]} ${d.year}';

String formatDateLong(DateTime d) =>
    '${d.day} ${trMonths[d.month - 1]} ${d.year}, ${trWeekdays[d.weekday - 1]}';

String mmss(int sec) {
  final s = sec < 0 ? 0 : sec;
  return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
}

String formatDuration(int sec) {
  if (sec <= 0) return '0 dk';
  final h = sec ~/ 3600;
  final m = (sec % 3600) ~/ 60;
  final s = sec % 60;
  if (h > 0) return m > 0 ? '$h sa $m dk' : '$h sa';
  if (m > 0) return s > 0 && m < 10 ? '$m dk $s sn' : '$m dk';
  return '$s sn';
}
