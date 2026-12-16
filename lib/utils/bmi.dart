double calcBmi(double kg, double cm) {
  final m = cm / 100.0;
  if (m <= 0) return 0;
  return kg / (m * m);
}

String bmiCategory(double bmi) {
  if (bmi <= 0) return '-';
  if (bmi < 18.5) return 'Zayıf';
  if (bmi < 25) return 'Normal';
  if (bmi < 30) return 'Fazla kilolu';
  return 'Obezite aralığı';
}
