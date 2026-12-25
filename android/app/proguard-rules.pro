# نماذج خطوط OCR الأخرى (صيني/ياباني/كوري/ديفاناغاري) اختيارية في
# إضافة ML Kit ومعلنة compileOnly، فنحن نستخدم النموذج اللاتيني فقط.
# هذه القواعد تمنع R8 من إيقاف البناء بسبب غياب تلك الفئات.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
