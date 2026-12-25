import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/analysis_record.dart';
import '../../data/models/stats.dart';
import '../../providers/history_provider.dart';
import '../../providers/settings_provider.dart';
import '../../shared/widgets/common_widgets.dart';
import 'record_detail_screen.dart';

/// شاشة السجل: بحث + تصفية حسب النوع/المفضلة + حذف بالسحب.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  String _query = '';

  /// null = الكل، 'favorites' = المفضلة، أو نوع تحليل محدد.
  Object? _filter;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final s = settings.strings;
    final arabic = settings.languageCode == 'ar';
    final history = ref.watch(historyProvider);

    final filtered = filterRecords(
      history,
      typeFilter: _filter is AnalysisType ? _filter as AnalysisType : null,
      favoritesOnly: _filter == 'favorites',
      query: _query,
    );

    return Scaffold(
      appBar: AppBar(title: Text(s.t('history'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: s.t('searchHint'),
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _chip(null, s.t('filterAll')),
                for (final type in AnalysisType.values)
                  _chip(type, nameForType(type, arabic)),
                _chip('favorites', s.t('filterFavorites')),
              ],
            ),
          ),
          Expanded(
            child: history.isEmpty
                ? EmptyState(
                    icon: Icons.history_rounded,
                    message: s.t('emptyHistory'),
                  )
                : filtered.isEmpty
                    ? EmptyState(
                        icon: Icons.search_off_rounded,
                        message: s.t('emptySearch'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 20),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final record = filtered[index];
                          return Dismissible(
                            key: ValueKey(record.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.error,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              alignment: AlignmentDirectional.centerEnd,
                              child: const Icon(
                                Icons.delete_rounded,
                                color: Colors.white,
                              ),
                            ),
                            onDismissed: (_) async {
                              await ref
                                  .read(historyProvider.notifier)
                                  .delete(record.id);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(s.t('deleted'))),
                                );
                              }
                            },
                            child: RecordTile(
                              record: record,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      RecordDetailScreen(recordId: record.id),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _chip(Object? value, String label) {
    final selected = _filter == value;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _filter = value),
      ),
    );
  }
}
