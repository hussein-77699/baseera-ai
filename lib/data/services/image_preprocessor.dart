import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

/// تجهيز الصورة قبل إرسالها إلى ML Kit.
///
/// لماذا؟ صور الكاميرا والمعرض تأتي بصيغ وأحجام واتجاهات مختلفة
/// (EXIF rotation، أبعاد ضخمة، PNG/HEIC أحيانًا). تمرير الملف الخام
/// مباشرة إلى InputImage.fromFilePath قد يعطي نتيجة فارغة أو خطأ
/// على بعض الأجهزة. هنا نعيد ترميز الصورة JPEG نظيفة: اتجاه صحيح،
/// أبعاد معقولة، وبدون بيانات EXIF.
class ImagePreprocessor {
  /// أطول ضلع مسموح به بعد التصغير؛ أكبر من ذلك لا يفيد النماذج
  /// ويبطئ التحليل فقط.
  static const int maxDimension = 1600;

  /// يعيد مسار ملف JPEG مؤقت جاهز للتحليل.
  ///
  /// إن تعذّر فك ترميز الصورة (صيغة غير مدعومة مثل HEIC) نعيد
  /// المسار الأصلي كما هو، فيحاول ML Kit بنفسه ويظهر خطؤه الحقيقي
  /// للمستخدم بدل أن نخفيه.
  static Future<String> prepareForMlKit(String sourcePath) async {
    final bytes = await File(sourcePath).readAsBytes();
    // فك الترميز وإعادة الترميز عمل ثقيل: نشغّله في isolate منفصل
    // حتى لا تتجمد الواجهة.
    final processed = await compute(processImageBytes, bytes);
    if (processed == null) return sourcePath;
    final dir = await getTemporaryDirectory();
    final out = File(
      '${dir.path}/baseera_ml_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );
    await out.writeAsBytes(processed, flush: true);
    return out.path;
  }
}

/// منطق المعالجة النقي (قابل للاختبار): فك ترميز ← تصحيح اتجاه
/// EXIF ← تصغير عند الحاجة ← ترميز JPEG بجودة عالية.
///
/// يعيد null إن لم تكن البايتات صورة قابلة لفك الترميز.
Uint8List? processImageBytes(Uint8List bytes) {
  img.Image? decoded;
  try {
    decoded = img.decodeImage(bytes);
  } catch (_) {
    return null; // صيغة لا يعرفها مفكك الترميز (مثل HEIC)
  }
  if (decoded == null) return null;
  // bakeOrientation يطبّق اتجاه EXIF على البكسلات نفسها.
  var image = img.bakeOrientation(decoded);
  final size = targetSize(image.width, image.height);
  if (size != null) {
    image = img.copyResize(
      image,
      width: size.$1,
      height: size.$2,
      interpolation: img.Interpolation.linear,
    );
  }
  return img.encodeJpg(image, quality: 95);
}

/// الأبعاد المستهدفة بعد التصغير مع الحفاظ على نسبة العرض،
/// أو null إن كانت الصورة ضمن الحد أصلًا.
(int, int)? targetSize(int width, int height, {int max = 1600}) {
  final longest = width > height ? width : height;
  if (longest <= max) return null;
  final scale = max / longest;
  return ((width * scale).round(), (height * scale).round());
}
