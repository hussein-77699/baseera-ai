import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/analysis_record.dart';
import '../data/services/history_service.dart';
import '../data/services/ml_service.dart';
import '../data/services/tts_service.dart';

/// مزوّدات الخدمات (حقن تبعيات بسيط عبر Riverpod).
final mlServiceProvider = Provider<MlService>((ref) => MlService());
final ttsServiceProvider = Provider<TtsService>((ref) => TtsService());
final historyServiceProvider =
    Provider<HistoryService>((ref) => HistoryService());

/// حالة السجل: قائمة التحليلات من الأحدث إلى الأقدم.
class HistoryNotifier extends Notifier<List<AnalysisRecord>> {
  HistoryService get _service => ref.read(historyServiceProvider);

  @override
  List<AnalysisRecord> build() {
    _load();
    return const [];
  }

  Future<void> _load() async {
    state = await _service.load();
  }

  /// إضافة نتيجة تحليل جديدة: ننسخ الصورة لمجلد التطبيق أولًا ثم
  /// نحفظ السجل ونحدّث الواجهة فورًا.
  Future<AnalysisRecord> addResult({
    required MlResult result,
    required String sourceImagePath,
  }) async {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final copiedPath = await _service.copyImageIntoApp(sourceImagePath, id);
    final record = AnalysisRecord(
      id: id,
      type: result.type,
      createdAt: DateTime.now(),
      imagePath: copiedPath,
      summaryAr: result.summaryAr,
      summaryEn: result.summaryEn,
      labels: result.labels,
      recognizedText: result.recognizedText,
      barcodeValue: result.barcodeValue,
      barcodeFormat: result.barcodeFormat,
    );
    state = [record, ...state];
    await _service.saveAll(state);
    return record;
  }

  Future<void> toggleFavorite(String id) async {
    state = [
      for (final r in state)
        if (r.id == id) r.copyWith(isFavorite: !r.isFavorite) else r,
    ];
    await _service.saveAll(state);
  }

  Future<void> delete(String id) async {
    final record = state.where((r) => r.id == id).firstOrNull;
    state = state.where((r) => r.id != id).toList();
    await _service.saveAll(state);
    if (record != null) await _service.deleteImage(record.imagePath);
  }

  Future<void> clearAll() async {
    state = const [];
    await _service.saveAll(state);
    await _service.deleteAllImages();
  }
}

final historyProvider =
    NotifierProvider<HistoryNotifier, List<AnalysisRecord>>(
  HistoryNotifier.new,
);
