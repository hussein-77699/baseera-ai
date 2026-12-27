import 'package:baseera_ai/core/l10n/strings.dart';
import 'package:baseera_ai/core/utils/format.dart';
import 'package:baseera_ai/data/models/analysis_record.dart';
import 'package:baseera_ai/data/models/label_translation.dart';
import 'dart:typed_data';

import 'package:baseera_ai/data/models/stats.dart';
import 'package:baseera_ai/data/services/image_preprocessor.dart';
import 'package:baseera_ai/data/services/ml_service.dart';
import 'package:image/image.dart' as img;
import 'package:flutter_test/flutter_test.dart';

AnalysisRecord record({
  required String id,
  required AnalysisType type,
  DateTime? at,
  bool favorite = false,
  List<LabelResult> labels = const [],
  String summaryAr = 'ملخص',
  String summaryEn = 'summary',
  String? recognizedText,
  String? barcodeValue,
}) {
  return AnalysisRecord(
    id: id,
    type: type,
    createdAt: at ?? DateTime(2026, 12, 24, 20),
    imagePath: '/tmp/$id.jpg',
    summaryAr: summaryAr,
    summaryEn: summaryEn,
    labels: labels,
    recognizedText: recognizedText,
    barcodeValue: barcodeValue,
    isFavorite: favorite,
  );
}

void main() {
  group('ترجمة تصنيفات ML Kit', () {
    test('تترجم التصنيفات المعروفة للعربية', () {
      expect(translateLabelToArabic('Dog'), 'كلب');
      expect(translateLabelToArabic('Car'), 'سيارة');
      expect(translateLabelToArabic('Mobile phone'), 'هاتف محمول');
    });

    test('تعيد الاسم الإنجليزي كما هو عند غياب الترجمة', () {
      expect(translateLabelToArabic('SomeUnknownLabel'), 'SomeUnknownLabel');
      expect(hasArabicTranslation('SomeUnknownLabel'), isFalse);
      expect(hasArabicTranslation('Cat'), isTrue);
    });

    test('القاموس يغطي عددًا كبيرًا من التصنيفات الشائعة', () {
      expect(labelTranslationsAr.length, greaterThan(120));
    });
  });

  group('تنسيق الثقة والتاريخ', () {
    test('نسبة الثقة تُقرّب وتُحصر بين 0 و100', () {
      expect(formatConfidencePercent(0.923), '92%');
      expect(formatConfidencePercent(0.5), '50%');
      expect(formatConfidencePercent(1.4), '100%');
      expect(formatConfidencePercent(-0.2), '0%');
    });

    test('تنسيق التاريخ ثابت ومقروء', () {
      expect(formatDateTime(DateTime(2026, 12, 24, 20, 5)), '2026-12-24 20:05');
    });
  });

  group('تصفية السجل والبحث', () {
    final records = [
      record(
        id: '1',
        type: AnalysisType.labels,
        summaryAr: 'أرى في الصورة: كلب',
        summaryEn: 'I see: Dog',
        labels: const [
          LabelResult(labelEn: 'Dog', labelAr: 'كلب', confidence: 0.9),
        ],
      ),
      record(
        id: '2',
        type: AnalysisType.text,
        recognizedText: 'Hello Flutter',
        favorite: true,
      ),
      record(
        id: '3',
        type: AnalysisType.barcode,
        barcodeValue: 'https://example.com',
      ),
    ];

    test('التصفية حسب النوع', () {
      final result = filterRecords(records, typeFilter: AnalysisType.text);
      expect(result.map((r) => r.id), ['2']);
    });

    test('التصفية حسب المفضلة', () {
      final result = filterRecords(records, favoritesOnly: true);
      expect(result.map((r) => r.id), ['2']);
    });

    test('البحث بالعربية والإنجليزية ومحتوى الباركود', () {
      expect(filterRecords(records, query: 'كلب').single.id, '1');
      expect(filterRecords(records, query: 'flutter').single.id, '2');
      expect(filterRecords(records, query: 'example').single.id, '3');
      expect(filterRecords(records, query: 'لا يوجد'), isEmpty);
    });
  });

  group('الإحصائيات من السجل الحقيقي', () {
    test('العدد حسب النوع والمفضلة ومتوسط الثقة', () {
      final now = DateTime(2026, 12, 24, 21);
      final records = [
        record(
          id: '1',
          type: AnalysisType.labels,
          at: now,
          favorite: true,
          labels: const [
            LabelResult(labelEn: 'Dog', labelAr: 'كلب', confidence: 0.8),
            LabelResult(labelEn: 'Pet', labelAr: 'حيوان أليف', confidence: 0.6),
          ],
        ),
        record(
          id: '2',
          type: AnalysisType.labels,
          at: now.subtract(const Duration(days: 1)),
          labels: const [
            LabelResult(labelEn: 'Car', labelAr: 'سيارة', confidence: 1.0),
          ],
        ),
        record(id: '3', type: AnalysisType.barcode, at: now),
        record(
          id: '4',
          type: AnalysisType.text,
          at: now.subtract(const Duration(days: 30)),
        ),
      ];

      final stats = computeStats(records, now: now);
      expect(stats.total, 4);
      expect(stats.countByType[AnalysisType.labels], 2);
      expect(stats.countByType[AnalysisType.barcode], 1);
      expect(stats.countByType[AnalysisType.text], 1);
      expect(stats.favoritesCount, 1);
      // متوسط أعلى ثقة: (0.8 + 1.0) / 2
      expect(stats.averageTopConfidence, closeTo(0.9, 0.0001));
      // آخر ٧ أيام: اليوم فيه تحليلان، أمس واحد، والقديم خارج النافذة
      expect(stats.last7Days.length, 7);
      expect(stats.last7Days.last.count, 2);
      expect(stats.last7Days[5].count, 1);
      expect(stats.last7Days.fold<int>(0, (sum, d) => sum + d.count), 3);
    });

    test('سجل فارغ يعطي أصفارًا ومتوسطًا فارغًا', () {
      final stats = computeStats(const [], now: DateTime(2026, 12, 24));
      expect(stats.total, 0);
      expect(stats.averageTopConfidence, isNull);
      expect(stats.last7Days.every((d) => d.count == 0), isTrue);
    });
  });

  group('حفظ السجل واسترجاعه JSON', () {
    test('رحلة ذهاب وعودة كاملة للسجل', () {
      final original = record(
        id: '42',
        type: AnalysisType.labels,
        favorite: true,
        labels: const [
          LabelResult(labelEn: 'Cat', labelAr: 'قطة', confidence: 0.77),
        ],
      );
      final restored = AnalysisRecord.fromJson(original.toJson());
      expect(restored.id, '42');
      expect(restored.type, AnalysisType.labels);
      expect(restored.isFavorite, isTrue);
      expect(restored.labels.single.labelAr, 'قطة');
      expect(restored.topConfidence, 0.77);
    });
  });

  group('نصوص الواجهة', () {
    test('العربية افتراضية والإنجليزية متاحة', () {
      expect(const AppStrings('ar').t('home'), 'الرئيسية');
      expect(const AppStrings('en').t('home'), 'Home');
    });
  });

  group('تجهيز الصورة قبل ML Kit (إصلاح 1.0.1)', () {
    test('targetSize يصغّر الضلع الأطول مع الحفاظ على النسبة', () {
      expect(targetSize(4000, 3000), (1600, 1200));
      expect(targetSize(3000, 4000), (1200, 1600));
      expect(targetSize(1024, 768), isNull);
      expect(targetSize(1600, 900), isNull);
    });

    test('processImageBytes يعيد ترميز صورة صالحة JPEG', () {
      final source = img.Image(width: 64, height: 48);
      img.fill(source, color: img.ColorRgb8(200, 40, 40));
      final png = img.encodePng(source);
      final out = processImageBytes(Uint8List.fromList(png));
      expect(out, isNotNull);
      // توقيع JPEG يبدأ بـ FF D8
      expect(out![0], 0xFF);
      expect(out[1], 0xD8);
      final decoded = img.decodeImage(out);
      expect(decoded!.width, 64);
      expect(decoded.height, 48);
    });

    test('processImageBytes يصغّر الصور الضخمة إلى الحد الأقصى', () {
      final source = img.Image(width: 2400, height: 1200);
      img.fill(source, color: img.ColorRgb8(30, 120, 200));
      final out = processImageBytes(Uint8List.fromList(img.encodePng(source)));
      final decoded = img.decodeImage(out!);
      expect(decoded!.width, 1600);
      expect(decoded.height, 800);
    });

    test('processImageBytes يعيد null لبيانات ليست صورة', () {
      expect(processImageBytes(Uint8List.fromList([1, 2, 3, 4])), isNull);
    });

    test('حد الثقة الاحتياطي أدنى من الافتراضي الجديد', () {
      expect(MlService.fallbackThreshold, lessThan(0.3));
      expect(MlService.fallbackThreshold, greaterThan(0));
    });

    test('نصوص الصور الجاهزة والخطأ موجودة بالعربية والإنجليزية', () {
      for (final key in [
        'trySample',
        'trySampleDesc',
        'errorDetails',
        'copyError',
        'lowConfidenceNote',
      ]) {
        expect(const AppStrings('ar').t(key), isNot(key));
        expect(const AppStrings('en').t(key), isNot(key));
      }
    });
  });
}
