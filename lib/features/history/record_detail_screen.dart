import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/format.dart';
import '../../data/models/analysis_record.dart';
import '../../providers/history_provider.dart';
import '../../providers/settings_provider.dart';
import '../../shared/widgets/common_widgets.dart';

/// تفاصيل سجل تحليل واحد: الصورة كاملة + النتيجة + نطق/نسخ/مفضلة/حذف.
class RecordDetailScreen extends ConsumerWidget {
  const RecordDetailScreen({super.key, required this.recordId});

  final String recordId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final s = settings.strings;
    final arabic = settings.languageCode == 'ar';
    final history = ref.watch(historyProvider);
    final record = history.where((r) => r.id == recordId).firstOrNull;

    if (record == null) {
      // حُذف السجل أثناء فتح الشاشة.
      return Scaffold(
        appBar: AppBar(title: Text(s.t('details'))),
        body: EmptyState(
          icon: Icons.delete_outline_rounded,
          message: s.t('deleted'),
        ),
      );
    }

    final summary = arabic ? record.summaryAr : record.summaryEn;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('details')),
        actions: [
          IconButton(
            icon: Icon(
              record.isFavorite
                  ? Icons.star_rounded
                  : Icons.star_border_rounded,
              color: record.isFavorite ? const Color(0xFFF59F00) : null,
            ),
            onPressed: () =>
                ref.read(historyProvider.notifier).toggleFavorite(record.id),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () async {
              await ref.read(historyProvider.notifier).delete(record.id);
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Image.file(
              File(record.imagePath),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                height: 220,
                color: colorForType(record.type).withValues(alpha: 0.12),
                child: Icon(
                  iconForType(record.type),
                  size: 80,
                  color: colorForType(record.type),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(
                avatar: Icon(iconForType(record.type), size: 17),
                label: Text(nameForType(record.type, arabic)),
              ),
              Chip(
                avatar: const Icon(Icons.schedule_rounded, size: 17),
                label: Text(formatDateTime(record.createdAt)),
              ),
              if (record.barcodeFormat != null)
                Chip(label: Text(record.barcodeFormat!)),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(
                    summary,
                    style: const TextStyle(
                      fontSize: 17.5,
                      fontWeight: FontWeight.w700,
                      height: 1.5,
                    ),
                  ),
                  if (record.type == AnalysisType.labels) ...[
                    const Divider(height: 28),
                    for (final label in record.labels)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                arabic
                                    ? '${label.labelAr} (${label.labelEn})'
                                    : label.labelEn,
                              ),
                            ),
                            Text(
                              formatConfidencePercent(label.confidence),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ResultActions(textToSpeak: summary),
        ],
      ),
    );
  }
}
