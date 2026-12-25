import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/format.dart';
import '../../data/models/analysis_record.dart';
import '../../data/models/stats.dart';
import '../../providers/history_provider.dart';
import '../../providers/settings_provider.dart';
import '../../shared/widgets/common_widgets.dart';

/// شاشة الإحصائيات: كل الأرقام والرسوم محسوبة من السجل الحقيقي.
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final s = settings.strings;
    final arabic = settings.languageCode == 'ar';
    final history = ref.watch(historyProvider);
    final stats = computeStats(history);

    return Scaffold(
      appBar: AppBar(title: Text(s.t('stats'))),
      body: history.isEmpty
          ? EmptyState(
              icon: Icons.bar_chart_rounded,
              message: s.t('emptyStats'),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                Row(
                  children: [
                    _statCard(
                      context,
                      icon: Icons.analytics_rounded,
                      value: '${stats.total}',
                      label: s.t('totalAnalyses'),
                    ),
                    const SizedBox(width: 12),
                    _statCard(
                      context,
                      icon: Icons.star_rounded,
                      value: '${stats.favoritesCount}',
                      label: s.t('favoritesCount'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _statCard(
                  context,
                  icon: Icons.verified_rounded,
                  value: stats.averageTopConfidence == null
                      ? '—'
                      : formatConfidencePercent(stats.averageTopConfidence!),
                  label: s.t('avgConfidence'),
                  wide: true,
                ),
                const SizedBox(height: 22),
                Text(
                  s.t('byType'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
                    child: SimpleBarChart(
                      values: [
                        for (final t in AnalysisType.values)
                          stats.countByType[t] ?? 0,
                      ],
                      labels: [
                        for (final t in AnalysisType.values)
                          nameForType(t, arabic),
                      ],
                      colors: [
                        for (final t in AnalysisType.values) colorForType(t),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  s.t('last7Days'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 18, 8, 12),
                    child: SimpleBarChart(
                      values: [for (final d in stats.last7Days) d.count],
                      labels: [
                        for (final d in stats.last7Days)
                          shortDayName(d.day, arabic: arabic),
                      ],
                      colors: const [Color(0xFF0B7285)],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _statCard(
    BuildContext context, {
    required IconData icon,
    required String value,
    required String label,
    bool wide = false,
  }) {
    final card = Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
            ),
            Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
    return wide ? card : Expanded(child: card);
  }
}
