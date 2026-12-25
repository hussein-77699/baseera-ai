import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/format.dart';
import '../../providers/history_provider.dart';
import '../../providers/settings_provider.dart';

/// شاشة الإعدادات: اللغة، المظهر، حد الثقة، النطق، مسح السجل، عن التطبيق.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final s = settings.strings;
    final notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(s.t('settings'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          _sectionTitle(s.t('language')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'ar', label: Text(s.t('arabic'))),
                  ButtonSegment(value: 'en', label: Text(s.t('english'))),
                ],
                selected: {settings.languageCode},
                onSelectionChanged: (v) => notifier.setLanguage(v.first),
              ),
            ),
          ),
          const SizedBox(height: 18),
          _sectionTitle(s.t('appearance')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: SegmentedButton<ThemeMode>(
                segments: [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text(s.t('themeSystem')),
                    icon: const Icon(Icons.brightness_auto_rounded),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text(s.t('themeLight')),
                    icon: const Icon(Icons.light_mode_rounded),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text(s.t('themeDark')),
                    icon: const Icon(Icons.dark_mode_rounded),
                  ),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (v) => notifier.setThemeMode(v.first),
              ),
            ),
          ),
          const SizedBox(height: 18),
          _sectionTitle(s.t('confidenceThreshold')),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('confidenceThresholdDesc'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Slider(
                          value: settings.confidenceThreshold,
                          min: 0.3,
                          max: 0.9,
                          divisions: 12,
                          onChanged: notifier.setConfidenceThreshold,
                        ),
                      ),
                      Text(
                        formatConfidencePercent(settings.confidenceThreshold),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: Text(s.t('autoSpeak')),
                  secondary: const Icon(Icons.volume_up_rounded),
                  value: settings.autoSpeak,
                  onChanged: notifier.setAutoSpeak,
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.speed_rounded),
                          const SizedBox(width: 12),
                          Expanded(child: Text(s.t('speechRate'))),
                          Text(
                            settings.speechRate.toStringAsFixed(2),
                            style:
                                const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                      Slider(
                        value: settings.speechRate,
                        min: 0.25,
                        max: 0.75,
                        divisions: 10,
                        onChanged: notifier.setSpeechRate,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: ListTile(
              leading: Icon(
                Icons.delete_sweep_rounded,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(
                s.t('clearHistory'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              onTap: () => _confirmClearHistory(context, ref),
            ),
          ),
          const SizedBox(height: 18),
          _sectionTitle(s.t('about')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.t('aboutText'), style: const TextStyle(height: 1.55)),
                  const SizedBox(height: 12),
                  Text(
                    '${s.t('version')}: 1.0.0',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      ),
    );
  }

  Future<void> _confirmClearHistory(BuildContext context, WidgetRef ref) async {
    final s = ref.read(settingsProvider).strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.t('clearHistory')),
        content: Text(s.t('clearHistoryConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(s.t('confirm')),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(historyProvider.notifier).clearAll();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.t('historyCleared'))),
        );
      }
    }
  }
}
