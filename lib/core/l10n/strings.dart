/// نصوص واجهة التطبيق بالعربية والإنجليزية.
///
/// اخترنا نظام ترجمة بسيطًا داخل الكود بدل توليد ملفات ARB، حتى يستطيع
/// الطالب شرح كل نص وتعديله بسهولة. كل مفتاح له نسخة عربية وإنجليزية،
/// والدالة [AppStrings.t] تختار النسخة حسب لغة الواجهة الحالية.
class AppStrings {
  const AppStrings(this.languageCode);

  /// 'ar' أو 'en'
  final String languageCode;

  bool get isArabic => languageCode == 'ar';

  String t(String key) {
    final entry = _strings[key];
    if (entry == null) return key;
    return isArabic ? entry.$1 : entry.$2;
  }

  // (العربية، الإنجليزية)
  static const Map<String, (String, String)> _strings = {
    'appName': ('بصيرة AI', 'BASEERA AI'),
    'tagline': (
      'مساعدك البصري الذكي — يعمل على جهازك دون إنترنت',
      'Your smart visual assistant — fully on-device, no internet',
    ),
    'home': ('الرئيسية', 'Home'),
    'history': ('السجل', 'History'),
    'stats': ('الإحصائيات', 'Statistics'),
    'settings': ('الإعدادات', 'Settings'),

    'toolLabels': ('التعرف على الأشياء', 'Object recognition'),
    'toolLabelsDesc': (
      'صوّر أي شيء وسيخبرك التطبيق ما هو مع نسبة الثقة',
      'Photograph anything and the app tells you what it is, with confidence',
    ),
    'toolText': ('قراءة النصوص', 'Read text (OCR)'),
    'toolTextDesc': (
      'استخرج النص الإنجليزي/اللاتيني من صورة أو لافتة أو كتاب',
      'Extract Latin-script text from a photo, sign or book',
    ),
    'toolBarcode': ('قراءة الباركود وQR', 'Barcode & QR scanner'),
    'toolBarcodeDesc': (
      'اقرأ محتوى أي باركود أو رمز QR من صورة',
      'Read the content of any barcode or QR code from a photo',
    ),

    'recentAnalyses': ('أحدث التحليلات', 'Recent analyses'),
    'noRecent': (
      'لا توجد تحليلات بعد. ابدأ بأول صورة!',
      'No analyses yet. Start with your first photo!',
    ),
    'viewAll': ('عرض الكل', 'View all'),
    'offlineBadge': ('يعمل دون إنترنت', 'Works offline'),
    'onDeviceBadge': ('المعالجة على الجهاز', 'On-device AI'),
    'noPermissionsBadge': ('بلا أذونات خاصة', 'No special permissions'),

    'chooseSource': ('اختر مصدر الصورة', 'Choose image source'),
    'camera': ('الكاميرا', 'Camera'),
    'gallery': ('المعرض', 'Gallery'),
    'analyzing': ('جارٍ التحليل على الجهاز…', 'Analyzing on-device…'),
    'result': ('النتيجة', 'Result'),
    'speak': ('استمع', 'Listen'),
    'stopSpeaking': ('إيقاف النطق', 'Stop'),
    'copy': ('نسخ', 'Copy'),
    'copied': ('تم نسخ النتيجة', 'Result copied'),
    'savedToHistory': ('حُفظ في السجل', 'Saved to history'),
    'confidence': ('الثقة', 'Confidence'),
    'tryAnother': ('صورة أخرى', 'Another photo'),

    'noLabelsFound': (
      'لم يتعرف النموذج على شيء في هذه الصورة حتى عند أدنى حد ثقة. جرّب صورة أوضح وأقرب للشيء، أو جرّب الصورة الجاهزة للتأكد أن النموذج يعمل.',
      'The model recognized nothing in this photo even at the lowest threshold. Try a clearer, closer photo, or the built-in sample to verify the model works.',
    ),
    'noTextFound': (
      'لم يتم العثور على نص لاتيني في الصورة. ملاحظة: قراءة النص العربي غير مدعومة في ML Kit حاليًا.',
      'No Latin-script text found. Note: Arabic OCR is not supported by ML Kit yet.',
    ),
    'noBarcodeFound': (
      'لم يتم العثور على باركود أو QR في الصورة. قرّب الكاميرا وحاول مجددًا.',
      'No barcode or QR code found. Move closer and try again.',
    ),
    'pickerError': (
      'تعذّر فتح الكاميرا أو المعرض. تأكد من منح الإذن عند الطلب وحاول مجددًا.',
      'Could not open camera or gallery. Make sure permission is granted and try again.',
    ),
    'analysisError': (
      'حدث خطأ أثناء التحليل. انسخ نص الخطأ بالأسفل وأرسله للمسؤول عن التطبيق، أو حاول بصورة مختلفة.',
      'Something went wrong during analysis. Copy the error text below and send it to the app maintainer, or try a different photo.',
    ),
    'errorDetails': ('نص الخطأ الحقيقي:', 'Actual error:'),
    'saveFailedNote': (
      'ظهرت النتيجة لكن تعذّر حفظها في السجل.',
      'The result is shown, but saving it to history failed.',
    ),
    'copyError': ('نسخ الخطأ', 'Copy error'),
    'trySample': ('جرّب صورة جاهزة', 'Try a built-in sample'),
    'trySampleDesc': (
      'صورة مدمجة في التطبيق تثبت العمل دون إنترنت ودون كاميرا',
      'A built-in image that proves offline work without a camera',
    ),
    'lowConfidenceNote': (
      'ملاحظة: لم نجد تصنيفات عند حد الثقة المختار، فعرضنا أفضل ما وجده النموذج بثقة أقل كما هي.',
      'Note: nothing passed your confidence threshold, so we show the best the model found at lower confidence, as-is.',
    ),
    'ocrArabicNote': (
      'تنبيه صريح: ML Kit لا يدعم قراءة الخط العربي حتى الآن، لذا تقرأ هذه الأداة النصوص الإنجليزية واللاتينية فقط.',
      'Honest note: ML Kit does not support Arabic script yet, so this tool reads English/Latin text only.',
    ),

    'searchHint': ('ابحث في السجل…', 'Search history…'),
    'filterAll': ('الكل', 'All'),
    'filterFavorites': ('المفضلة', 'Favorites'),
    'emptyHistory': (
      'السجل فارغ. حلّل أول صورة وستظهر هنا.',
      'History is empty. Analyze your first photo and it will appear here.',
    ),
    'emptySearch': (
      'لا نتائج مطابقة لبحثك أو التصفية الحالية.',
      'No results match your search or filter.',
    ),
    'delete': ('حذف', 'Delete'),
    'deleted': ('تم الحذف', 'Deleted'),
    'favorite': ('مفضلة', 'Favorite'),
    'details': ('التفاصيل', 'Details'),
    'date': ('التاريخ', 'Date'),
    'type': ('النوع', 'Type'),

    'totalAnalyses': ('إجمالي التحليلات', 'Total analyses'),
    'byType': ('التحليلات حسب النوع', 'Analyses by type'),
    'last7Days': ('آخر ٧ أيام', 'Last 7 days'),
    'favoritesCount': ('المفضلة', 'Favorites'),
    'avgConfidence': ('متوسط ثقة التعرف', 'Avg. recognition confidence'),
    'emptyStats': (
      'لا توجد بيانات بعد. بعد أول تحليل ستظهر الإحصائيات هنا.',
      'No data yet. Statistics will appear after your first analysis.',
    ),

    'language': ('اللغة', 'Language'),
    'arabic': ('العربية', 'Arabic'),
    'english': ('الإنجليزية', 'English'),
    'appearance': ('المظهر', 'Appearance'),
    'themeSystem': ('حسب النظام', 'System'),
    'themeLight': ('فاتح', 'Light'),
    'themeDark': ('داكن', 'Dark'),
    'confidenceThreshold': (
      'حد الثقة الأدنى للتصنيفات',
      'Minimum label confidence',
    ),
    'confidenceThresholdDesc': (
      'التصنيفات الأقل من هذا الحد لا تظهر في النتيجة',
      'Labels below this threshold are hidden from results',
    ),
    'autoSpeak': ('النطق التلقائي للنتيجة', 'Speak results automatically'),
    'speechRate': ('سرعة النطق', 'Speech rate'),
    'clearHistory': ('مسح السجل كاملًا', 'Clear all history'),
    'clearHistoryConfirm': (
      'سيتم حذف كل التحليلات والصور المصغرة نهائيًا. متابعة؟',
      'All analyses and thumbnails will be permanently deleted. Continue?',
    ),
    'cancel': ('إلغاء', 'Cancel'),
    'confirm': ('تأكيد', 'Confirm'),
    'historyCleared': ('تم مسح السجل', 'History cleared'),
    'about': ('عن التطبيق', 'About'),
    'aboutText': (
      'بصيرة AI مساعد بصري يستخدم نماذج Google ML Kit المضمّنة داخل التطبيق، فتتم كل المعالجة على الهاتف نفسه دون إنترنت ودون إرسال الصور لأي خادم. قراءة النصوص تدعم الخط اللاتيني فقط لأن ML Kit لا يدعم العربية بعد.',
      'BASEERA AI uses Google ML Kit models bundled inside the app, so all processing happens on the phone with no internet and no photos sent to any server. Text reading supports Latin script only because ML Kit does not support Arabic yet.',
    ),
    'version': ('الإصدار', 'Version'),
  };
}
