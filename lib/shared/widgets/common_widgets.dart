import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/format.dart';
import '../../data/models/analysis_record.dart';
import '../../providers/history_provider.dart';
import '../../providers/settings_provider.dart';

/// أيقونة ولون كل نوع تحليل، موحّدة في كل الشاشات.
IconData iconForType(AnalysisType type) => switch (type) {
      AnalysisType.labels => Icons.visibility_rounded,
      AnalysisType.text => Icons.text_fields_rounded,
      AnalysisType.barcode => Icons.qr_code_scanner_rounded,
    };

Color colorForType(AnalysisType type) => switch (type) {
      AnalysisType.labels => const Color(0xFF0B7285),
      AnalysisType.text => const Color(0xFF5F3DC4),
      AnalysisType.barcode => const Color(0xFFE8590C),
    };

String nameForType(AnalysisType type, bool arabic) => switch (type) {
      AnalysisType.labels =>
        arabic ? 'التعرف على الأشياء' : 'Object recognition',
      AnalysisType.text => arabic ? 'قراءة النصوص' : 'Read text (OCR)',
      AnalysisType.barcode =>
        arabic ? 'الباركود وQR' : 'Barcode & QR',
    };

/// حالة فارغة موحّدة بأيقونة ونص مفهوم.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 72, color: scheme.outline),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

/// بطاقة سجل تحليل واحد: صورة مصغرة + ملخص + تاريخ + مفضلة.
class RecordTile extends ConsumerWidget {
  const RecordTile({super.key, required this.record, required this.onTap});

  final AnalysisRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final arabic = settings.languageCode == 'ar';
    final scheme = Theme.of(context).colorScheme;
    final summary = arabic ? record.summaryAr : record.summaryEn;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.file(
            File(record.imagePath),
            width: 56,
            height: 56,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              width: 56,
              height: 56,
              color: colorForType(record.type).withValues(alpha: 0.15),
              child: Icon(
                iconForType(record.type),
                color: colorForType(record.type),
              ),
            ),
          ),
        ),
        title: Text(
          summary,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${nameForType(record.type, arabic)} • ${formatDateTime(record.createdAt)}'
            '${record.topConfidence != null ? ' • ${formatConfidencePercent(record.topConfidence!)}' : ''}',
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5),
          ),
        ),
        trailing: IconButton(
          icon: Icon(
            record.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
            color: record.isFavorite
                ? const Color(0xFFF59F00)
                : scheme.outline,
          ),
          onPressed: () =>
              ref.read(historyProvider.notifier).toggleFavorite(record.id),
        ),
      ),
    );
  }
}

/// أزرار إجراءات النتيجة: استماع/إيقاف + نسخ للحافظة.
/// تعمل في شاشة التحليل وشاشة تفاصيل السجل معًا.
class ResultActions extends ConsumerWidget {
  const ResultActions({super.key, required this.textToSpeak});

  final String textToSpeak;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final s = settings.strings;
    final tts = ref.watch(ttsServiceProvider);

    return ValueListenableBuilder<bool>(
      valueListenable: tts.isSpeaking,
      builder: (context, speaking, _) {
        return Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () {
                  if (speaking) {
                    tts.stop();
                  } else {
                    tts.speak(
                      textToSpeak,
                      languageCode: settings.languageCode,
                      rate: settings.speechRate,
                    );
                  }
                },
                icon: Icon(
                  speaking
                      ? Icons.stop_circle_rounded
                      : Icons.volume_up_rounded,
                ),
                label: Text(speaking ? s.t('stopSpeaking') : s.t('speak')),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: textToSpeak));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(s.t('copied'))),
                    );
                  }
                },
                icon: const Icon(Icons.copy_rounded),
                label: Text(s.t('copy')),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// رسم بياني أعمدة بسيط مرسوم بـ CustomPainter من بيانات حقيقية،
/// دون مكتبة رسوم خارجية.
class SimpleBarChart extends StatelessWidget {
  const SimpleBarChart({
    super.key,
    required this.values,
    required this.labels,
    required this.colors,
    this.height = 170,
  });

  final List<int> values;
  final List<String> labels;
  final List<Color> colors;
  final double height;

  @override
  Widget build(BuildContext context) {
    final maxValue = values.fold<int>(0, (a, b) => a > b ? a : b);
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '${values[i]}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOut,
                    width: 34,
                    height: maxValue == 0
                        ? 6
                        : 14 + (values[i] / maxValue) * (height - 78),
                    decoration: BoxDecoration(
                      color: colors[i % colors.length],
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    labels[i],
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
