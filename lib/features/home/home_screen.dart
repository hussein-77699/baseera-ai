import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/analysis_record.dart';
import '../../providers/history_provider.dart';
import '../../providers/settings_provider.dart';
import '../../shared/widgets/common_widgets.dart';
import '../analyze/analyze_screen.dart';
import '../history/record_detail_screen.dart';

/// الشاشة الرئيسية: هوية التطبيق + أدوات التحليل الثلاث + أحدث النتائج.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, required this.onOpenHistory});

  /// الانتقال لتبويب السجل عند ضغط "عرض الكل".
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final s = settings.strings;
    final history = ref.watch(historyProvider);
    final recent = history.take(3).toList();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            _HeroHeader(tagline: s.t('tagline')),
            const SizedBox(height: 8),
            _ToolCard(
              type: AnalysisType.labels,
              title: s.t('toolLabels'),
              description: s.t('toolLabelsDesc'),
            ),
            _ToolCard(
              type: AnalysisType.text,
              title: s.t('toolText'),
              description: s.t('toolTextDesc'),
            ),
            _ToolCard(
              type: AnalysisType.barcode,
              title: s.t('toolBarcode'),
              description: s.t('toolBarcodeDesc'),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.t('recentAnalyses'),
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (history.isNotEmpty)
                    TextButton(
                      onPressed: onOpenHistory,
                      child: Text(s.t('viewAll')),
                    ),
                ],
              ),
            ),
            if (recent.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Text(
                  s.t('noRecent'),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              for (final record in recent)
                RecordTile(
                  record: record,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => RecordDetailScreen(recordId: record.id),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

/// رأس الشاشة بهوية «العين الذكية» وشارات الثقة (دون إنترنت/على الجهاز).
class _HeroHeader extends ConsumerWidget {
  const _HeroHeader({required this.tagline});

  final String tagline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider).strings;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [AppColors.deepNavy, AppColors.seed],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.asset(
                  'assets/icon/app_icon.png',
                  width: 64,
                  height: 64,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('appName'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      tagline,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _badge(Icons.cloud_off_rounded, s.t('offlineBadge')),
              _badge(Icons.memory_rounded, s.t('onDeviceBadge')),
              _badge(Icons.lock_rounded, s.t('noPermissionsBadge')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _badge(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: const Color(0xFFFFD43B)),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// بطاقة أداة تحليل واحدة تفتح شاشة التحليل بنوعها.
class _ToolCard extends StatelessWidget {
  const _ToolCard({
    required this.type,
    required this.title,
    required this.description,
  });

  final AnalysisType type;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final color = colorForType(type);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => AnalyzeScreen(type: type)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(iconForType(type), size: 32, color: color),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        color:
                            Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
