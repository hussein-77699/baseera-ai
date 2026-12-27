import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/utils/format.dart';
import '../../data/models/analysis_record.dart';
import '../../data/services/image_preprocessor.dart';
import '../../data/services/ml_service.dart';
import '../../providers/history_provider.dart';
import '../../providers/settings_provider.dart';
import '../../shared/widgets/common_widgets.dart';

/// شاشة تحليل صورة واحدة بنوع محدد (أشياء/نص/باركود).
///
/// التدفق: اختيار صورة من الكاميرا أو المعرض ← تحليل ML Kit على
/// الجهاز ← عرض النتيجة مع الثقة ← حفظ تلقائي في السجل ← نطق
/// تلقائي إن كان مفعّلًا في الإعدادات.
///
/// ملاحظة الأذونات: نستخدم كاميرا ومعرض النظام عبر image_picker،
/// لذا لا يحتاج التطبيق إذن كاميرا خاصًا؛ النظام نفسه يدير الوصول.
class AnalyzeScreen extends ConsumerStatefulWidget {
  const AnalyzeScreen({super.key, required this.type});

  final AnalysisType type;

  @override
  ConsumerState<AnalyzeScreen> createState() => _AnalyzeScreenState();
}

class _AnalyzeScreenState extends ConsumerState<AnalyzeScreen> {
  final _picker = ImagePicker();

  String? _imagePath;
  MlResult? _result;
  bool _busy = false;
  String? _message; // رسالة خطأ أو نتيجة فارغة
  String? _errorDetail; // نص الاستثناء الحقيقي عند الفشل، قابل للنسخ

  /// الصورة التجريبية المدمجة المناسبة لنوع التحليل الحالي.
  String get _sampleAsset => switch (widget.type) {
    AnalysisType.labels => 'assets/samples/sample_objects.png',
    AnalysisType.text => 'assets/samples/sample_text.png',
    AnalysisType.barcode => 'assets/samples/sample_qr.png',
  };

  Future<void> _pickAndAnalyze(ImageSource source) async {
    final s = ref.read(settingsProvider).strings;
    XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: source,
        maxWidth: 1920,
        imageQuality: 92,
      );
    } catch (e) {
      // رفض إذن أو عدم توفر كاميرا: رسالة مفهومة + الخطأ الحقيقي.
      if (mounted) {
        setState(() {
          _message = s.t('pickerError');
          _errorDetail = _shortError(e);
        });
      }
      return;
    }
    if (picked == null) return; // المستخدم ألغى الاختيار
    await _analyzePath(picked.path);
  }

  /// تجربة فورية بصورة مدمجة في التطبيق: تثبت أن النموذج يعمل دون
  /// إنترنت ودون كاميرا، وتعزل عطل الكاميرا عن عطل النموذج.
  Future<void> _trySample() async {
    final s = ref.read(settingsProvider).strings;
    try {
      final data = await rootBundle.load(_sampleAsset);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/baseera_sample_${widget.type.name}.png');
      await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
      await _analyzePath(file.path);
    } catch (e) {
      if (mounted) {
        setState(() {
          _message = s.t('analysisError');
          _errorDetail = _shortError(e);
        });
      }
    }
  }

  /// نص خطأ مختصر قابل للنسخ والإرسال بدل إخفائه.
  String _shortError(Object e) {
    final text = e.toString().trim();
    return text.length > 500 ? '${text.substring(0, 500)}…' : text;
  }

  Future<void> _analyzePath(String imagePath) async {
    final settings = ref.read(settingsProvider);
    final s = settings.strings;

    setState(() {
      _busy = true;
      _imagePath = imagePath;
      _result = null;
      _message = null;
      _errorDetail = null;
    });

    // نسمّي كل مرحلة حتى يظهر في نص الخطأ أين حدث الفشل بالضبط
    // (تجهيز الصورة / ML Kit / الحفظ) بدل رسالة عامة لا تُشخَّص.
    var stage = 'prepare-image';
    try {
      // تجهيز الصورة أولًا: تصحيح اتجاه EXIF وتصغير وإعادة ترميز
      // JPEG، حتى تتعامل نماذج ML Kit مع صور الكاميرا والمعرض
      // بثبات. إن فشل التجهيز نستخدم الأصل ويظهر خطأ ML Kit نفسه.
      var mlPath = imagePath;
      try {
        mlPath = await ImagePreprocessor.prepareForMlKit(imagePath);
      } catch (_) {
        mlPath = imagePath;
      }

      stage = 'mlkit-${widget.type.name}';
      final ml = ref.read(mlServiceProvider);
      final result = switch (widget.type) {
        AnalysisType.labels => await ml.labelImage(
          mlPath,
          confidenceThreshold: settings.confidenceThreshold,
        ),
        AnalysisType.text => await ml.recognizeText(mlPath),
        AnalysisType.barcode => await ml.scanBarcode(mlPath),
      };

      if (!mounted) return;

      if (result.isEmpty) {
        // نتيجة فارغة صادقة: لا نحفظها في السجل ولا ندّعي نجاحًا.
        setState(() {
          _busy = false;
          _message = switch (widget.type) {
            AnalysisType.labels => s.t('noLabelsFound'),
            AnalysisType.text => s.t('noTextFound'),
            AnalysisType.barcode => s.t('noBarcodeFound'),
          };
        });
        return;
      }

      // نعرض النتيجة أولًا: فشل الحفظ أو النطق لاحقًا يجب ألا يحجب
      // نتيجة تحليل ناجحة ولا يحوّلها إلى رسالة خطأ عامة.
      setState(() {
        _busy = false;
        _result = result;
      });

      try {
        await ref
            .read(historyProvider.notifier)
            .addResult(result: result, sourceImagePath: imagePath);
      } catch (e) {
        if (mounted) {
          setState(() {
            _message = s.t('saveFailedNote');
            _errorDetail = '[save-history] ${_shortError(e)}';
          });
        }
      }

      if (settings.autoSpeak) {
        try {
          final summary = settings.languageCode == 'ar'
              ? result.summaryAr
              : result.summaryEn;
          await ref
              .read(ttsServiceProvider)
              .speak(
                summary,
                languageCode: settings.languageCode,
                rate: settings.speechRate,
              );
        } catch (_) {
          // فشل النطق لا يلغي النتيجة المعروضة.
        }
      }
    } catch (e) {
      // لا نبتلع الخطأ: رسالة عربية مفهومة + نص الاستثناء الحقيقي
      // قابلًا للنسخ حتى يستطيع المستخدم إرساله للتشخيص.
      if (mounted) {
        setState(() {
          _busy = false;
          _message = s.t('analysisError');
          _errorDetail = '[$stage] ${_shortError(e)}';
        });
      }
    }
  }

  @override
  void dispose() {
    // إيقاف النطق عند مغادرة الشاشة.
    ref.read(ttsServiceProvider).stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final s = settings.strings;
    final arabic = settings.languageCode == 'ar';
    final title = switch (widget.type) {
      AnalysisType.labels => s.t('toolLabels'),
      AnalysisType.text => s.t('toolText'),
      AnalysisType.barcode => s.t('toolBarcode'),
    };

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          if (widget.type == AnalysisType.text) ...[
            Card(
              color: Theme.of(context).colorScheme.tertiaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline_rounded),
                    const SizedBox(width: 10),
                    Expanded(child: Text(s.t('ocrArabicNote'))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // منطقة الصورة
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: _imagePath == null
                  ? Container(
                      color: colorForType(widget.type).withValues(alpha: 0.10),
                      child: Icon(
                        iconForType(widget.type),
                        size: 96,
                        color: colorForType(widget.type),
                      ),
                    )
                  : Image.file(File(_imagePath!), fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 18),

          Text(
            s.t('chooseSource'),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _pickAndAnalyze(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_rounded),
                  label: Text(s.t('camera')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _busy
                      ? null
                      : () => _pickAndAnalyze(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded),
                  label: Text(s.t('gallery')),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _trySample,
            icon: const Icon(Icons.science_rounded),
            label: Text(s.t('trySample')),
          ),
          const SizedBox(height: 6),
          Text(
            s.t('trySampleDesc'),
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 13,
            ),
          ),

          if (_busy) ...[
            const SizedBox(height: 28),
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 12),
            Center(child: Text(s.t('analyzing'))),
          ],

          if (_message != null) ...[
            const SizedBox(height: 22),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.search_off_rounded),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_message!),
                          if (_errorDetail != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              s.t('errorDetails'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            SelectableText(
                              _errorDetail!,
                              style: const TextStyle(fontSize: 13),
                            ),
                            const SizedBox(height: 6),
                            TextButton.icon(
                              onPressed: () => Clipboard.setData(
                                ClipboardData(text: _errorDetail!),
                              ),
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              label: Text(s.t('copyError')),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          if (_result != null) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    s.t('result'),
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Chip(
                  avatar: const Icon(Icons.check_circle_rounded, size: 17),
                  label: Text(s.t('savedToHistory')),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_result!.usedFallbackThreshold) ...[
              Card(
                color: Theme.of(context).colorScheme.tertiaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline_rounded, size: 20),
                      const SizedBox(width: 8),
                      Expanded(child: Text(s.t('lowConfidenceNote'))),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            _ResultBody(result: _result!, arabic: arabic),
            const SizedBox(height: 16),
            ResultActions(
              textToSpeak: arabic ? _result!.summaryAr : _result!.summaryEn,
            ),
          ],
        ],
      ),
    );
  }
}

/// جسم النتيجة حسب النوع: تصنيفات مع أشرطة ثقة، أو نص، أو محتوى رمز.
class _ResultBody extends StatelessWidget {
  const _ResultBody({required this.result, required this.arabic});

  final MlResult result;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: switch (result.type) {
          AnalysisType.labels => Column(
            children: [
              for (final label in result.labels)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              arabic
                                  ? '${label.labelAr} (${label.labelEn})'
                                  : label.labelEn,
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            formatConfidencePercent(label.confidence),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: label.confidence.clamp(0.0, 1.0),
                          minHeight: 9,
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.surfaceContainerHighest,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          AnalysisType.text => SelectableText(
            result.recognizedText ?? '',
            style: const TextStyle(fontSize: 17, height: 1.5),
          ),
          AnalysisType.barcode => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Chip(label: Text(result.barcodeFormat ?? '')),
              const SizedBox(height: 10),
              SelectableText(
                result.barcodeValue ?? '',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  height: 1.45,
                ),
              ),
            ],
          ),
        },
      ),
    );
  }
}
