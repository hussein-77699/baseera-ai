import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/l10n/strings.dart';

/// إعدادات التطبيق المحفوظة محليًا.
class AppSettings {
  const AppSettings({
    this.languageCode = 'ar',
    this.themeMode = ThemeMode.system,
    this.confidenceThreshold = 0.3,
    this.autoSpeak = true,
    this.speechRate = 0.5,
  });

  /// 'ar' افتراضيًا أو 'en'.
  final String languageCode;
  final ThemeMode themeMode;

  /// حد الثقة الأدنى لعرض تصنيفات الأشياء (0.15 - 0.9)، والافتراضي
  /// 0.3 لأن 0.5 كان يخفي تصنيفات حقيقية كثيرة في الصور العادية.
  final double confidenceThreshold;

  /// نطق النتيجة تلقائيًا فور ظهورها.
  final bool autoSpeak;

  /// سرعة النطق (0.25 - 0.75 عمليةً، الافتراضي 0.5).
  final double speechRate;

  AppStrings get strings => AppStrings(languageCode);

  AppSettings copyWith({
    String? languageCode,
    ThemeMode? themeMode,
    double? confidenceThreshold,
    bool? autoSpeak,
    double? speechRate,
  }) {
    return AppSettings(
      languageCode: languageCode ?? this.languageCode,
      themeMode: themeMode ?? this.themeMode,
      confidenceThreshold: confidenceThreshold ?? this.confidenceThreshold,
      autoSpeak: autoSpeak ?? this.autoSpeak,
      speechRate: speechRate ?? this.speechRate,
    );
  }
}

/// مدير الإعدادات بـ Riverpod: يقرأ من SharedPreferences عند الإقلاع
/// ويحفظ كل تغيير فورًا.
class SettingsNotifier extends Notifier<AppSettings> {
  static const _prefix = 'baseera_settings_';

  @override
  AppSettings build() {
    _load();
    return const AppSettings();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = AppSettings(
      languageCode: prefs.getString('${_prefix}language') ?? 'ar',
      themeMode: ThemeMode.values.firstWhere(
        (m) => m.name == prefs.getString('${_prefix}theme'),
        orElse: () => ThemeMode.system,
      ),
      confidenceThreshold: prefs.getDouble('${_prefix}confidence') ?? 0.3,
      autoSpeak: prefs.getBool('${_prefix}autoSpeak') ?? true,
      speechRate: prefs.getDouble('${_prefix}speechRate') ?? 0.5,
    );
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('${_prefix}language', state.languageCode);
    await prefs.setString('${_prefix}theme', state.themeMode.name);
    await prefs.setDouble('${_prefix}confidence', state.confidenceThreshold);
    await prefs.setBool('${_prefix}autoSpeak', state.autoSpeak);
    await prefs.setDouble('${_prefix}speechRate', state.speechRate);
  }

  void setLanguage(String code) {
    state = state.copyWith(languageCode: code);
    _persist();
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    _persist();
  }

  void setConfidenceThreshold(double value) {
    state = state.copyWith(confidenceThreshold: value);
    _persist();
  }

  void setAutoSpeak(bool value) {
    state = state.copyWith(autoSpeak: value);
    _persist();
  }

  void setSpeechRate(double value) {
    state = state.copyWith(speechRate: value);
    _persist();
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);
