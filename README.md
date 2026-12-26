<p align="center">
  <img src="docs/images/cover.png" alt="أذكاري: أذكار اليوم والليلة، كلٌّ في وقته" width="100%">
</p>

# أذكاري - مكتبة الحكمة

أذكار اليوم والليلة من الكتاب والسنة، كلٌّ في وقته. لآيفون وآيباد وأندرويد، بواجهة عربية وإنجليزية وإسبانية.

<p align="center">
  <img src="docs/images/today.png" alt="شاشة اليوم" width="32%">
  <img src="docs/images/reader.png" alt="القارئ والعداد" width="32%">
  <img src="docs/images/reminders.png" alt="التذكيرات" width="32%">
  <img src="docs/images/month.png" alt="الشهر الهجري" width="32%">
  <img src="docs/images/widgets.png" alt="الودجت" width="32%">
  <img src="docs/images/library.png" alt="مكتبة الأذكار" width="32%">
</p>

## التحميل

[آيفون وآيباد وماك](https://apps.apple.com/app/id6451125110) · [أندرويد](https://play.google.com/store/apps/details?id=com.alheekmah.azkaryapp) · [هواوي](https://appgallery.huawei.com/#/app/C108793805)

## المزايا

- شاشة «اليوم» تعرض ورد الوقت، وألوانها تتبدل مع الفجر والنهار والمساء والليل.
- قارئ يعدّ بلمسة واحدة، ويتراجع عن الخطأ، ويكمل من حيث وقفت، بثلاث طرق للعرض: صفحات وبطاقات مكدّسة وقائمة.
- تذكير يومي لكل ورد في الوقت الذي تحدده.
- أوراد تنشئها بنفسك، ومتابعة عبر الشهر الهجري.
- ودجت لورد الوقت، وآخر لدعاء اليوم.
- بحث لا يلزمه التشكيل، ومفضلة، ومشاركة نصاً أو صورة.

لا حساب ولا إعلانات، والأذكار تُقرأ بلا اتصال. التفصيل في [الخصوصية](docs/store/privacy.md).

## التشغيل

يلزم Flutter 3.50 أو أحدث.

```bash
flutter pub get
flutter run
```

الاختبارات:

```bash
flutter test
```

| المسار | ما فيه |
|---|---|
| `lib/features` | الشاشات ومتحكماتها، مجلد لكل ميزة |
| `lib/data` | النماذج والتخزين وقراءة المحتوى |
| `assets/content` | نصوص الأذكار بصيغة JSON |
| `ios/AzkaryWidgets`، `android/app/src/main/kotlin` | الودجت |
| `tool` | تحويل المحتوى وصور المتجرين |

إدارة الحالة والتنقل بـ GetX، والتخزين بـ GetStorage.

## المحتوى

نصوص الأذكار لا تُعدّل يدوياً في `assets/content`. الإضافات تُعتمد في [`docs/content-review.md`](docs/content-review.md)، ثم يُحدّث المحتوى:

```bash
dart run tool/convert_content.dart
```

إن وجدت خطأ في ذكر أو تخريجه فأرسله من «الملاحظات» في التطبيق، أو افتح issue مع ذكر المصدر.

## المساهمة

المساهمة مرحّب بها. افتح issue قبل أي تغيير كبير.

أسماء المدن وإحداثياتها من [GeoNames](https://www.geonames.org) برخصة [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
