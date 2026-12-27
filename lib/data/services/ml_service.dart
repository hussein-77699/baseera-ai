import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../models/analysis_record.dart';
import '../models/label_translation.dart';

/// نتيجة تحليل صورة واحدة قبل حفظها في السجل.
class MlResult {
  const MlResult({
    required this.type,
    required this.summaryAr,
    required this.summaryEn,
    this.labels = const [],
    this.recognizedText,
    this.barcodeValue,
    this.barcodeFormat,
    this.usedFallbackThreshold = false,
  });

  final AnalysisType type;
  final String summaryAr;
  final String summaryEn;
  final List<LabelResult> labels;
  final String? recognizedText;
  final String? barcodeValue;
  final String? barcodeFormat;

  /// true إن لم نجد تصنيفات عند حد الثقة المطلوب فأعدنا المحاولة
  /// بحد أدنى وعرضنا ما وجدنا مع نسب ثقته كما هي.
  final bool usedFallbackThreshold;

  /// هل وجد النموذج شيئًا فعلًا؟ النتائج الفارغة لا تُحفظ في السجل.
  bool get isEmpty => switch (type) {
    AnalysisType.labels => labels.isEmpty,
    AnalysisType.text => (recognizedText ?? '').trim().isEmpty,
    AnalysisType.barcode => (barcodeValue ?? '').isEmpty,
  };
}

/// خدمة الذكاء الاصطناعي: كل المعالجة على الجهاز بنماذج ML Kit
/// المضمّنة داخل APK، دون إنترنت ودون أي مفتاح API.
///
/// ملاحظة مهمة للعرض: حزم com.google.mlkit المستخدمة هنا هي النسخة
/// "المضمّنة" (bundled) التي تحمل النموذج داخل التطبيق نفسه، وليست
/// نسخة Play Services التي تنزّل النموذج عند أول استخدام. لذلك يعمل
/// التطبيق دون إنترنت من أول تشغيل فعلًا، ولا حاجة لوسم
/// com.google.mlkit.vision.DEPENDENCIES في المانيفست (ذلك الوسم
/// يخص نسخ Play Services غير المضمّنة فقط).
class MlService {
  /// حد الثقة الاحتياطي عند نتيجة فارغة: نعيد المحاولة به حتى لا
  /// تختفي تصنيفات حقيقية ضعيفة الثقة خلف حد مرتفع.
  static const double fallbackThreshold = 0.15;

  /// تشغيل عملية ML Kit مع إعادة محاولة واحدة عند خطأ عابر
  /// (تهيئة النموذج أول مرة على بعض الأجهزة قد تفشل ثم تنجح).
  /// الخطأ الثاني يصعد كما هو ليظهر للمستخدم بنصه الحقيقي.
  Future<T> _withRetry<T>(Future<T> Function() run) async {
    try {
      return await run();
    } catch (_) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      return run();
    }
  }

  /// التعرف على الأشياء في الصورة مع نسب الثقة.
  ///
  /// [confidenceThreshold] حد أدنى يخفي التصنيفات الضعيفة، ويتحكم به
  /// المستخدم من الإعدادات. إن كانت النتيجة فارغة عنده، نعيد
  /// المحاولة تلقائيًا عند [fallbackThreshold] ونعلّم النتيجة بذلك.
  /// النتائج مرتبة من الأعلى ثقة.
  Future<MlResult> labelImage(
    String imagePath, {
    required double confidenceThreshold,
  }) async {
    var results = await _labelAt(imagePath, confidenceThreshold);
    var usedFallback = false;
    if (results.isEmpty && confidenceThreshold > fallbackThreshold) {
      results = await _labelAt(imagePath, fallbackThreshold);
      usedFallback = results.isNotEmpty;
    }

    final top = results.take(3).toList();
    final summaryAr = top.isEmpty
        ? ''
        : 'أرى في الصورة: ${top.map((l) => l.labelAr).join('، ')}';
    final summaryEn = top.isEmpty
        ? ''
        : 'I see in the image: ${top.map((l) => l.labelEn).join(', ')}';

    return MlResult(
      type: AnalysisType.labels,
      summaryAr: summaryAr,
      summaryEn: summaryEn,
      labels: results,
      usedFallbackThreshold: usedFallback,
    );
  }

  Future<List<LabelResult>> _labelAt(String imagePath, double threshold) {
    return _withRetry(() async {
      final labeler = ImageLabeler(
        options: ImageLabelerOptions(confidenceThreshold: threshold),
      );
      try {
        final labels = await labeler.processImage(
          InputImage.fromFilePath(imagePath),
        );
        return labels
            .map(
              (l) => LabelResult(
                labelEn: l.label,
                labelAr: translateLabelToArabic(l.label),
                confidence: l.confidence,
              ),
            )
            .toList()
          ..sort((a, b) => b.confidence.compareTo(a.confidence));
      } finally {
        await labeler.close();
      }
    });
  }

  /// قراءة النصوص من الصورة (OCR).
  ///
  /// حد صريح: ML Kit يدعم الخط اللاتيني والصيني والياباني والكوري
  /// والديفاناغاري، لكنه لا يدعم الخط العربي حتى الآن. لذلك نستخدم
  /// النموذج اللاتيني ونذكر هذا الحد للمستخدم بدل ادعاء دعم العربية.
  Future<MlResult> recognizeText(String imagePath) {
    return _withRetry(() async {
      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      try {
        final recognized = await recognizer.processImage(
          InputImage.fromFilePath(imagePath),
        );
        final text = recognized.text.trim();
        return MlResult(
          type: AnalysisType.text,
          summaryAr: text.isEmpty ? '' : 'النص المقروء: $text',
          summaryEn: text.isEmpty ? '' : 'Recognized text: $text',
          recognizedText: text,
        );
      } finally {
        await recognizer.close();
      }
    });
  }

  /// قراءة الباركود ورموز QR من الصورة.
  Future<MlResult> scanBarcode(String imagePath) {
    return _withRetry(() async {
      final scanner = BarcodeScanner(formats: const [BarcodeFormat.all]);
      try {
        final barcodes = await scanner.processImage(
          InputImage.fromFilePath(imagePath),
        );
        if (barcodes.isEmpty) {
          return const MlResult(
            type: AnalysisType.barcode,
            summaryAr: '',
            summaryEn: '',
          );
        }
        // نأخذ أول رمز مقروء؛ أغلب الصور تحتوي رمزًا واحدًا.
        final barcode = barcodes.first;
        final value = barcode.displayValue ?? barcode.rawValue ?? '';
        final format = _formatName(barcode.format);
        return MlResult(
          type: AnalysisType.barcode,
          summaryAr: 'محتوى الرمز ($format): $value',
          summaryEn: 'Code content ($format): $value',
          barcodeValue: value,
          barcodeFormat: format,
        );
      } finally {
        await scanner.close();
      }
    });
  }

  /// اسم مقروء لصيغة الباركود.
  String _formatName(BarcodeFormat format) => switch (format) {
    BarcodeFormat.qrCode => 'QR Code',
    BarcodeFormat.ean13 => 'EAN-13',
    BarcodeFormat.ean8 => 'EAN-8',
    BarcodeFormat.upca => 'UPC-A',
    BarcodeFormat.upce => 'UPC-E',
    BarcodeFormat.code128 => 'Code 128',
    BarcodeFormat.code39 => 'Code 39',
    BarcodeFormat.code93 => 'Code 93',
    BarcodeFormat.codabar => 'Codabar',
    BarcodeFormat.itf => 'ITF',
    BarcodeFormat.dataMatrix => 'Data Matrix',
    BarcodeFormat.pdf417 => 'PDF417',
    BarcodeFormat.aztec => 'Aztec',
    BarcodeFormat.all => 'Barcode',
    BarcodeFormat.unknown => 'Unknown',
  };
}
