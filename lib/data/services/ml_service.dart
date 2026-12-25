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
  });

  final AnalysisType type;
  final String summaryAr;
  final String summaryEn;
  final List<LabelResult> labels;
  final String? recognizedText;
  final String? barcodeValue;
  final String? barcodeFormat;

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
/// التطبيق دون إنترنت من أول تشغيل فعلًا.
class MlService {
  /// التعرف على الأشياء في الصورة مع نسب الثقة.
  ///
  /// [confidenceThreshold] حد أدنى يخفي التصنيفات الضعيفة، ويتحكم به
  /// المستخدم من الإعدادات. النتائج مرتبة من الأعلى ثقة.
  Future<MlResult> labelImage(
    String imagePath, {
    required double confidenceThreshold,
  }) async {
    final labeler = ImageLabeler(
      options: ImageLabelerOptions(confidenceThreshold: confidenceThreshold),
    );
    try {
      final input = InputImage.fromFilePath(imagePath);
      final labels = await labeler.processImage(input);
      final results = labels
          .map(
            (l) => LabelResult(
              labelEn: l.label,
              labelAr: translateLabelToArabic(l.label),
              confidence: l.confidence,
            ),
          )
          .toList()
        ..sort((a, b) => b.confidence.compareTo(a.confidence));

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
      );
    } finally {
      // تحرير موارد النموذج الأصلي بعد كل استخدام.
      await labeler.close();
    }
  }

  /// قراءة النصوص من الصورة (OCR).
  ///
  /// حد صريح: ML Kit يدعم الخط اللاتيني والصيني والياباني والكوري
  /// والديفاناغاري، لكنه لا يدعم الخط العربي حتى الآن. لذلك نستخدم
  /// النموذج اللاتيني ونذكر هذا الحد للمستخدم بدل ادعاء دعم العربية.
  Future<MlResult> recognizeText(String imagePath) async {
    final recognizer =
        TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final input = InputImage.fromFilePath(imagePath);
      final recognized = await recognizer.processImage(input);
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
  }

  /// قراءة الباركود ورموز QR من الصورة.
  Future<MlResult> scanBarcode(String imagePath) async {
    final scanner = BarcodeScanner(formats: const [BarcodeFormat.all]);
    try {
      final input = InputImage.fromFilePath(imagePath);
      final barcodes = await scanner.processImage(input);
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
