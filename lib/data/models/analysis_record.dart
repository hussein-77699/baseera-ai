/// أنواع التحليل الثلاثة التي يدعمها التطبيق.
enum AnalysisType {
  labels, // التعرف على الأشياء
  text, // قراءة النصوص OCR
  barcode, // الباركود وQR
}

/// تصنيف واحد من نموذج التعرف على الأشياء مع نسبة ثقته.
class LabelResult {
  const LabelResult({
    required this.labelEn,
    required this.labelAr,
    required this.confidence,
  });

  /// اسم التصنيف كما يعيده ML Kit بالإنجليزية، مثال: "Dog".
  final String labelEn;

  /// الترجمة العربية من قاموس التطبيق، أو نفس الاسم الإنجليزي إن لم توجد.
  final String labelAr;

  /// نسبة الثقة بين 0 و1.
  final double confidence;

  Map<String, dynamic> toJson() => {
        'labelEn': labelEn,
        'labelAr': labelAr,
        'confidence': confidence,
      };

  factory LabelResult.fromJson(Map<String, dynamic> json) => LabelResult(
        labelEn: json['labelEn'] as String,
        labelAr: json['labelAr'] as String,
        confidence: (json['confidence'] as num).toDouble(),
      );
}

/// سجل تحليل واحد محفوظ في التاريخ المحلي للتطبيق.
class AnalysisRecord {
  const AnalysisRecord({
    required this.id,
    required this.type,
    required this.createdAt,
    required this.imagePath,
    required this.summaryAr,
    required this.summaryEn,
    this.labels = const [],
    this.recognizedText,
    this.barcodeValue,
    this.barcodeFormat,
    this.isFavorite = false,
  });

  final String id;
  final AnalysisType type;
  final DateTime createdAt;

  /// مسار الصورة المنسوخة داخل مجلد التطبيق (تبقى حتى لو حُذفت الأصلية).
  final String imagePath;

  /// ملخص النتيجة الجاهز للعرض والنطق بالعربية.
  final String summaryAr;

  /// ملخص النتيجة الجاهز للعرض والنطق بالإنجليزية.
  final String summaryEn;

  /// التصنيفات عند نوع [AnalysisType.labels].
  final List<LabelResult> labels;

  /// النص المستخرج عند نوع [AnalysisType.text].
  final String? recognizedText;

  /// محتوى الباركود عند نوع [AnalysisType.barcode].
  final String? barcodeValue;

  /// صيغة الباركود مثل QR Code أو EAN-13.
  final String? barcodeFormat;

  final bool isFavorite;

  /// أعلى نسبة ثقة في التصنيفات، أو null لغير نوع التصنيفات.
  double? get topConfidence => labels.isEmpty
      ? null
      : labels.map((l) => l.confidence).reduce((a, b) => a > b ? a : b);

  AnalysisRecord copyWith({bool? isFavorite}) {
    return AnalysisRecord(
      id: id,
      type: type,
      createdAt: createdAt,
      imagePath: imagePath,
      summaryAr: summaryAr,
      summaryEn: summaryEn,
      labels: labels,
      recognizedText: recognizedText,
      barcodeValue: barcodeValue,
      barcodeFormat: barcodeFormat,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'createdAt': createdAt.toIso8601String(),
        'imagePath': imagePath,
        'summaryAr': summaryAr,
        'summaryEn': summaryEn,
        'labels': labels.map((l) => l.toJson()).toList(),
        'recognizedText': recognizedText,
        'barcodeValue': barcodeValue,
        'barcodeFormat': barcodeFormat,
        'isFavorite': isFavorite,
      };

  factory AnalysisRecord.fromJson(Map<String, dynamic> json) {
    return AnalysisRecord(
      id: json['id'] as String,
      type: AnalysisType.values.byName(json['type'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      imagePath: json['imagePath'] as String,
      summaryAr: json['summaryAr'] as String,
      summaryEn: json['summaryEn'] as String,
      labels: ((json['labels'] as List?) ?? [])
          .map((e) => LabelResult.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      recognizedText: json['recognizedText'] as String?,
      barcodeValue: json['barcodeValue'] as String?,
      barcodeFormat: json['barcodeFormat'] as String?,
      isFavorite: json['isFavorite'] as bool? ?? false,
    );
  }
}
