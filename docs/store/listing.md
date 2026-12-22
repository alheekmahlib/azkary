# نصوص المتجرين للإصدار 2.0.0

ملاحظات الإصدار في [`release_notes/2.0.0+14`](../../release_notes/2.0.0+14). نصوص الأذكار نفسها بالعربية في كل اللغات، والوصف يصرّح بذلك.

الحدود: الاسم 30 حرفاً، والعنوان الفرعي 30، والكلمات المفتاحية 100، ووصف Google القصير 80.

## العربية

- **الاسم:** أذكاري - مكتبة الحكمة
- **العنوان الفرعي (App Store):** أذكار الصباح والمساء والنوم
- **الكلمات المفتاحية (App Store):** حصن المسلم,أدعية,دعاء,تسبيح,ورد,استغفار,مواقيت,الصلاة,قرآن,سنة,تذكير,ودجت,عداد,رقية,ذكر
- **الوصف القصير (Google Play):** أذكار الصباح والمساء والنوم في وقتها، مع تذكير مرتبط بالصلاة وودجت

**الوصف الكامل:**

أذكار اليوم والليلة من الكتاب والسنة، كلٌّ في وقته. افتح التطبيق فتجد ورد هذا الوقت أمامك.

في وقتها
• شاشة «اليوم» تعرض ورد الوقت: الصباح أو المساء أو النوم أو بعد الصلاة.
• تذكير بعد الصلاة التي تختارها، أو في وقت ثابت.
• ودجت لورد الوقت، وآخر لدعاء من القرآن كل يوم.

قراءة مريحة
• عدّ بلمسة واحدة، وتراجع عن الخطأ، وتكمل من حيث وقفت.
• خط بالحجم الذي يناسبك، وألوان تتبدل مع الفجر والنهار والمساء والليل.
• التخريج مع الذكر، والفضل حيث ورد.

وردك أنت
• أنشئ أورادك من أي أذكار تختارها.
• تابع ما أتممت عبر الشهر الهجري، أو أخفِ المتابعة من الإعدادات.
• احفظ ما تحب في المفضلة، وشاركه نصاً أو صورة.

المحتوى
• أبواب حصن المسلم.
• أدعية القرآن الكريم.
• فصول من الطب النبوي.

بلا حساب ولا إعلانات. تُقرأ الأذكار بلا اتصال، وتُحسب المواقيت على جهازك ولا يُرسل موقعك.

## English

- **Name:** Athkary: Daily Adhkar
- **Subtitle (App Store):** Morning, evening & sleep duas
- **Keywords (App Store):** azkar,hisn,muslim,dhikr,wird,tasbih,counter,islam,quran,sunnah,prayer,hijri,widget,reminder,dua
- **Short description (Google Play):** Morning, evening and sleep adhkar on time, with prayer reminders and widgets

**Full description:**

Daily adhkar from the Quran and Sunnah, each in its time. Open the app and the wird for this moment is in front of you.

The adhkar are in Arabic. The interface is in Arabic, English and Spanish.

On time
• Today shows the wird of the hour: morning, evening, sleep or after prayer.
• Get a reminder after the prayer you choose, or at a fixed time.
• Add a widget for the current wird, and another with a dua from the Quran each day.

Comfortable reading
• Count with one tap, undo a mistake, and continue where you stopped.
• Pick the text size that suits you. Colors change from dawn to day, evening and night.
• Each dhikr comes with its source, and its virtue where one is recorded.

Your own wird
• Build awrad from any adhkar you choose.
• Follow what you completed through the Hijri month, or hide tracking in settings.
• Keep favourites, and share them as text or as an image.

What is inside
• The chapters of Hisn al-Muslim.
• Duas from the Quran.
• Chapters on Prophetic medicine.

No account and no ads. The adhkar work offline. Prayer times are calculated on your device and your location is never sent.

## Español

- **Nombre:** Athkary: Adhkar diarios
- **Subtítulo (App Store):** Mañana, tarde y al dormir
- **Palabras clave (App Store):** azkar,dua,súplicas,islam,musulmán,corán,sunna,dhikr,tasbih,contador,oración,hijri,widget,avisos
- **Descripción breve (Google Play):** Adhkar de mañana, tarde y noche a su hora, con avisos de oración y widgets

**Descripción completa:**

Adhkar diarios del Corán y la Sunna, cada uno a su hora. Abre la aplicación y verás el wird de este momento.

Los adhkar están en árabe. La interfaz está en árabe, inglés y español.

A su hora
• Hoy muestra el wird del momento: mañana, tarde, antes de dormir o tras la oración.
• Recibe un aviso después de la oración que elijas o a una hora fija.
• Añade un widget con el wird actual y otro con una súplica del Corán cada día.

Lectura cómoda
• Cuenta con un toque, deshaz un error y continúa donde lo dejaste.
• Elige el tamaño del texto. Los colores cambian del alba al día, la tarde y la noche.
• Cada dhikr incluye su fuente, y su virtud cuando consta.

Tu propio wird
• Crea awrad con los adhkar que elijas.
• Sigue lo completado durante el mes hijri u oculta el seguimiento en los ajustes.
• Guarda favoritos y compártelos como texto o imagen.

Contenido
• Los capítulos de Hisn al-Muslim.
• Súplicas del Corán.
• Capítulos sobre medicina profética.

Sin cuenta ni anuncios. Los adhkar funcionan sin conexión. Los horarios de oración se calculan en tu dispositivo y tu ubicación no se envía.

## الصور

```bash
TZ=Asia/Riyadh flutter test tool/store/screenshots_test.dart
```

يرسم الأمر الصور من شاشات التطبيق نفسها إلى `build/store`، بالعربية والإنجليزية والإسبانية: خمساً لآيفون 6.9 بوصة، وخمساً لآيباد 13 بوصة، وخمساً لهواتف أندرويد، والصورة البارزة في Google Play. المجلد خارج git، و`flutter clean` يحذفه.

شعار شاشة البداية يرسمه الأمر نفسه إلى `tool/store/splash`. إن تغيّر الشعار فشغّل بعده:

```bash
dart run flutter_native_splash:create
```

هذه الأداة تعيد تنسيق `ios/Runner/Info.plist` كاملاً دون تغيير قيمه، فاستعده من git بعدها.
