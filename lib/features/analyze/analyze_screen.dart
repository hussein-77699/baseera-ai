import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/utils/format.dart';
import '../../data/models/analysis_record.dart';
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

  Future<void> _pickAndAnalyze(ImageSource source) async {
    final settings = ref.read(settingsProvider);
    final s = settings.strings;

    XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: source,
        maxWidth: 1920,
        imageQuality: 92,
      );
    } catch (_) {
      // رفض إذن أو عدم توفر كاميرا: رسالة مفهومة بدل انهيار التطبيق.
      if (mounted) setState(() => _message = s.t('pickerError'));
      return;
    }
    if (picked == null) return; // المستخدم ألغى الاختيار

    setState(() {
      _busy = true;
      _imagePath = picked!.path;
      _result = null;
      _message = null;
    });

    try {
      final ml = ref.read(mlServiceProvider);
      final result = switch (widget.type) {
        AnalysisType.labels => await ml.labelImage(
            picked.path,
            confidenceThreshold: settings.confidenceThreshold,
          ),
        AnalysisType.text => await ml.recognizeText(picked.path),
        AnalysisType.barcode => await ml.scanBarcode(picked.path),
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

      // حفظ النتيجة الحقيقية في السجل مع نسخة من الصورة.
      await ref.read(historyProvider.notifier).addResult(
            result: result,
            sourceImagePath: picked.path,
          );

      if (!mounted) return;
      setState(() {
        _busy = false;
        _result = result;
      });

      if (settings.autoSpeak) {
        final summary =
            settings.languageCode == 'ar' ? result.summaryAr : result.summaryEn;
        await ref.read(ttsServiceProvider).speak(
              summary,
              languageCode: settings.languageCode,
              rate: settings.speechRate,
            );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _message = s.t('analysisError');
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
                  onPressed:
                      _busy ? null : () => _pickAndAnalyze(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_rounded),
                  label: Text(s.t('camera')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed:
                      _busy ? null : () => _pickAndAnalyze(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded),
                  label: Text(s.t('gallery')),
                ),
              ),
            ],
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
                    Expanded(child: Text(_message!)),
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
            _ResultBody(result: _result!, arabic: arabic),
            const SizedBox(height: 16),
            ResultActions(
              textToSpeak:
                  arabic ? _result!.summaryAr : _result!.summaryEn,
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
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: label.confidence.clamp(0.0, 1.0),
                            minHeight: 9,
                            backgroundColor:
                                Theme.of(context).colorScheme.surfaceContainerHighest,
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
