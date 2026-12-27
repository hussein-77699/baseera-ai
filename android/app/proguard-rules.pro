# نماذج خطوط OCR الأخرى (صيني/ياباني/كوري/ديفاناغاري) اختيارية في
# إضافة ML Kit ومعلنة compileOnly، فنحن نستخدم النموذج اللاتيني فقط.
# هذه القواعد تمنع R8 من إيقاف البناء بسبب غياب تلك الفئات.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# إن أُعيد تفعيل R8 لاحقًا: إبقاء فئات ML Kit وFirebase Components
# التي تُكتشف بالانعكاس عبر meta-data في المانيفست.
-keep class com.google.mlkit.** { *; }
-keep class com.google.firebase.components.** { *; }
-dontwarn com.google.mlkit.**
