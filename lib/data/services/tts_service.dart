import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// خدمة النطق الصوتي للنتيجة.
///
/// تستخدم محرك TTS المدمج في الهاتف نفسه، لذا جودة الصوت العربي
/// وتوفره يعتمدان على الجهاز (أغلب أجهزة أندرويد الحديثة توفر صوتًا
/// عربيًا عبر محرك Google TTS، وقد يحتاج تنزيل بيانات اللغة مرة
/// واحدة من إعدادات النظام إن لم تكن مثبتة).
class TtsService {
  TtsService() {
    _tts.setCompletionHandler(() => isSpeaking.value = false);
    _tts.setCancelHandler(() => isSpeaking.value = false);
    _tts.setErrorHandler((_) => isSpeaking.value = false);
  }

  final FlutterTts _tts = FlutterTts();

  /// حالة النطق الحالية لعرض زر الإيقاف في الواجهة.
  final ValueNotifier<bool> isSpeaking = ValueNotifier(false);

  /// نطق [text] بلغة الواجهة الحالية وبسرعة [rate] (0.1 إلى 1.0).
  Future<void> speak(
    String text, {
    required String languageCode,
    required double rate,
  }) async {
    if (text.trim().isEmpty) return;
    await _tts.stop();
    await _tts.setLanguage(languageCode == 'ar' ? 'ar-SA' : 'en-US');
    await _tts.setSpeechRate(rate);
    await _tts.setPitch(1.0);
    isSpeaking.value = true;
    await _tts.speak(text);
  }

  Future<void> stop() async {
    await _tts.stop();
    isSpeaking.value = false;
  }
}
