import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/analysis_record.dart';

/// حفظ سجل التحليلات محليًا على الجهاز فقط.
///
/// - بيانات السجل (النوع، النتيجة، الثقة، التاريخ) تُحفظ JSON في
///   SharedPreferences.
/// - صورة كل تحليل تُنسخ إلى مجلد التطبيق الخاص حتى تبقى في السجل
///   حتى لو حُذفت الصورة الأصلية من المعرض.
/// لا يغادر أي شيء الجهاز: لا خادم ولا حساب ولا إنترنت.
class HistoryService {
  static const _recordsKey = 'baseera_history_records_v1';

  Future<List<AnalysisRecord>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_recordsKey) ?? [];
    final records = <AnalysisRecord>[];
    for (final item in raw) {
      try {
        records.add(
          AnalysisRecord.fromJson(
            Map<String, dynamic>.from(jsonDecode(item) as Map),
          ),
        );
      } catch (_) {
        // سجل تالف واحد لا يجب أن يعطّل بقية السجل.
      }
    }
    records.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return records;
  }

  Future<void> saveAll(List<AnalysisRecord> records) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _recordsKey,
      records.map((r) => jsonEncode(r.toJson())).toList(),
    );
  }

  /// نسخ صورة التحليل إلى مجلد التطبيق وإعادة المسار الجديد.
  Future<String> copyImageIntoApp(String sourcePath, String recordId) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/analysis_images');
    if (!await dir.exists()) await dir.create(recursive: true);
    final ext = sourcePath.contains('.')
        ? sourcePath.substring(sourcePath.lastIndexOf('.'))
        : '.jpg';
    final dest = '${dir.path}/$recordId$ext';
    await File(sourcePath).copy(dest);
    return dest;
  }

  /// حذف صورة سجل واحد من مجلد التطبيق (عند حذف السجل).
  Future<void> deleteImage(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }

  /// مسح كل الصور المنسوخة (عند مسح السجل كاملًا).
  Future<void> deleteAllImages() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/analysis_images');
    if (await dir.exists()) await dir.delete(recursive: true);
  }
}
