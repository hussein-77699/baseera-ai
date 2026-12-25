// دوال تنسيق صغيرة نقية (pure) يسهل اختبارها بوحدة اختبارات.

/// تنسيق نسبة الثقة: 0.923 -> "92%"
String formatConfidencePercent(double confidence) {
  final clamped = confidence.clamp(0.0, 1.0);
  return '${(clamped * 100).round()}%';
}

/// تنسيق التاريخ والوقت بشكل مقروء دون مكتبات خارجية.
/// مثال: 2026-12-24 20:30
String formatDateTime(DateTime dt) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${dt.year}-${two(dt.month)}-${two(dt.day)} '
      '${two(dt.hour)}:${two(dt.minute)}';
}

/// اسم اليوم المختصر بالعربية أو الإنجليزية لرسوم آخر ٧ أيام.
String shortDayName(DateTime dt, {required bool arabic}) {
  const ar = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
  const en = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  // weekday: 1 = الاثنين ... 7 = الأحد
  return arabic ? ar[dt.weekday - 1] : en[dt.weekday - 1];
}
