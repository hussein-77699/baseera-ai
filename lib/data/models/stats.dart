import 'analysis_record.dart';

/// إحصائيات محسوبة من سجل التحليلات الحقيقي (لا أرقام وهمية).
class HistoryStats {
  const HistoryStats({
    required this.total,
    required this.countByType,
    required this.last7Days,
    required this.favoritesCount,
    required this.averageTopConfidence,
  });

  final int total;

  /// عدد التحليلات لكل نوع.
  final Map<AnalysisType, int> countByType;

  /// عدد التحليلات في كل يوم من آخر ٧ أيام (الأقدم أولًا، اليوم أخيرًا).
  final List<({DateTime day, int count})> last7Days;

  final int favoritesCount;

  /// متوسط أعلى ثقة في تحليلات التعرف على الأشياء، أو null إن لا يوجد.
  final double? averageTopConfidence;
}

/// حساب الإحصائيات من قائمة السجلات. دالة نقية قابلة للاختبار.
HistoryStats computeStats(List<AnalysisRecord> records, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final countByType = <AnalysisType, int>{
    for (final t in AnalysisType.values) t: 0,
  };
  var favorites = 0;
  var confidenceSum = 0.0;
  var confidenceCount = 0;

  for (final r in records) {
    countByType[r.type] = (countByType[r.type] ?? 0) + 1;
    if (r.isFavorite) favorites++;
    final top = r.topConfidence;
    if (top != null) {
      confidenceSum += top;
      confidenceCount++;
    }
  }

  // آخر ٧ أيام شاملة اليوم الحالي، بمقارنة السنة/الشهر/اليوم فقط.
  final last7 = <({DateTime day, int count})>[];
  for (var i = 6; i >= 0; i--) {
    final day = DateTime(today.year, today.month, today.day - i);
    final count = records.where((r) {
      final d = r.createdAt;
      return d.year == day.year && d.month == day.month && d.day == day.day;
    }).length;
    last7.add((day: day, count: count));
  }

  return HistoryStats(
    total: records.length,
    countByType: countByType,
    last7Days: last7,
    favoritesCount: favorites,
    averageTopConfidence:
        confidenceCount == 0 ? null : confidenceSum / confidenceCount,
  );
}

/// تصفية السجل حسب النوع/المفضلة ونص البحث. دالة نقية قابلة للاختبار.
///
/// [typeFilter] = null يعني كل الأنواع.
/// البحث يطابق الملخصين العربي والإنجليزي والنص المستخرج وقيمة الباركود
/// وأسماء التصنيفات باللغتين.
List<AnalysisRecord> filterRecords(
  List<AnalysisRecord> records, {
  AnalysisType? typeFilter,
  bool favoritesOnly = false,
  String query = '',
}) {
  final q = query.trim().toLowerCase();
  return records.where((r) {
    if (typeFilter != null && r.type != typeFilter) return false;
    if (favoritesOnly && !r.isFavorite) return false;
    if (q.isEmpty) return true;
    final haystack = [
      r.summaryAr,
      r.summaryEn,
      r.recognizedText ?? '',
      r.barcodeValue ?? '',
      r.barcodeFormat ?? '',
      ...r.labels.map((l) => '${l.labelEn} ${l.labelAr}'),
    ].join(' ').toLowerCase();
    return haystack.contains(q);
  }).toList();
}
