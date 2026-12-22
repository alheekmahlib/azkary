/// يرسم لقطات المتاجر من شاشات التطبيق نفسها، بكل اللغات والمقاسات
/// Draws the store screenshots from the app's own screens
///
///     TZ=Asia/Riyadh flutter test tool/store/screenshots_test.dart
///
/// والناتج في `build/store` / Written to `build/store`
library;

import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:azkary/core/routes/app_routes.dart';
import 'package:azkary/core/theme/app_colors.dart';
import 'package:azkary/core/time/day_clock.dart';
import 'package:azkary/core/widgets/kufi_logo.dart';
import 'package:azkary/data/content/content_repository.dart';
import 'package:azkary/data/models/wird.dart';
import 'package:azkary/data/storage/favorites_repository.dart';
import 'package:azkary/data/storage/progress_repository.dart';
import 'package:azkary/features/favorites/favorites_controller.dart';
import 'package:azkary/features/reminders/reminders_screen.dart';
import 'package:azkary/features/shell/shell_controller.dart';
import 'package:azkary/features/shell/shell_screen.dart';
import 'package:azkary/presentation/controllers/reminder_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../test/screen_harness.dart';

/// مقاس الصورة، ومقاس الشاشة المرسومة فيها / Image size, and the screen in it
typedef _Device = ({String name, Size image, Size screen, double top});

const List<_Device> _devices = [
  (
    name: 'app-store/iphone-6.9',
    image: Size(1320, 2868),
    screen: Size(440, 956),
    top: 62,
  ),
  (
    name: 'app-store/ipad-13',
    image: Size(2064, 2752),
    screen: Size(834, 1112),
    top: 24,
  ),
  (
    name: 'google-play/phone',
    image: Size(1080, 1920),
    screen: Size(400, 712),
    top: 32,
  ),
];

class _Scene {
  const _Scene(this.name, this.time, this.captions, this.show,
      {this.home = const ShellScreen(),
      this.tab = ShellController.today,
      this.today = const []});

  final String name;
  final DateTime time;
  final Map<String, String> captions;
  final Widget home;
  final int tab;

  /// ما اكتمل في يوم المشهد / Completed on the scene's own day
  final List<String> today;
  final Future<void> Function(WidgetTester tester) show;
}

Future<void> _settle(WidgetTester tester) async {
  await tester
      .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
  await tester.pumpAndSettle();
}

final List<_Scene> _scenes = [
  _Scene(
    '1-today',
    DateTime(2026, 12, 21, 9, 30),
    {
      'ar': 'وردك لهذا الوقت أمامك',
      'en': 'The right wird, right on time',
      'es': 'Tu wird, a su hora',
    },
    (tester) async {
      final adhkar =
          Get.find<ContentRepository>().category('cat-001')!.adhkar.take(14);
      await tester.runAsync(() => Get.find<ProgressRepository>().save(
          'cat-001', {for (final d in adhkar) d.id: d.repeat},
          completed: false));
    },
  ),
  _Scene(
    '2-reader',
    DateTime(2026, 12, 21, 16, 30),
    {
      'ar': 'اقرأ وعدّ بلمسة واحدة',
      'en': 'Read and count with one tap',
      'es': 'Lee y cuenta con un toque',
    },
    (tester) async {
      final adhkar = Get.find<ContentRepository>().category('cat-002')!.adhkar;
      final dhikr = adhkar.skip(5).firstWhere(
          (d) => d.repeat == 3 && d.text.length > 60 && d.text.length < 190);
      await tester.runAsync(() => Get.find<ProgressRepository>().save(
          'cat-002',
          {
            for (final d in adhkar.takeWhile((d) => d.id != dhikr.id))
              d.id: d.repeat,
            dhikr.id: 2,
          },
          completed: false));
      unawaited(openReader('cat-002'));
    },
  ),
  _Scene(
    '3-reminders',
    DateTime(2026, 12, 22, 5, 50),
    {
      'ar': 'تذكير مرتبط بصلاتك',
      'en': 'Reminders tied to prayer',
      'es': 'Avisos según la oración',
    },
    (tester) async {
      final controller = ReminderController.instance;
      controller.reminders.addAll([
        for (final (i, wird) in Wird.daily.indexed)
          controller.draftFor(wird, id: i)..isEnabled = true,
      ]);
    },
    home: const RemindersScreen(),
  ),
  _Scene(
    '4-month',
    DateTime(2026, 12, 31, 20, 30),
    {
      'ar': 'تابع أورادك عبر الشهر الهجري',
      'en': 'Your adhkar by Hijri month',
      'es': 'Tus adhkar en el mes hijri',
    },
    (_) async {},
    tab: 2,
    today: ['cat-001', 'cat-002'],
  ),
  _Scene(
    '5-library',
    DateTime(2026, 12, 21, 10),
    {
      'ar': 'أذكار الكتاب والسنة في مكان واحد',
      'en': 'Adhkar of Quran and Sunnah',
      'es': 'Adhkar del Corán y la Sunna',
    },
    (tester) async {
      final adhkar = Get.find<ContentRepository>().category('cat-001')!.adhkar;
      FavoritesController.instance.all.addAll([
        for (final d in adhkar.take(7)) Favorite(d.id, categoryId: 'cat-001'),
      ]);
    },
    tab: 1,
  ),
];

/// أيام سابقة بأوراد متفاوتة / Earlier days with varying awrad
void _seedMonth(DateTime now, List<String> today) {
  final box = GetStorage(ProgressRepository.container);
  const daily = ['cat-001', 'cat-002', 'cat-029', 'cat-027'];
  for (var ago = 1; ago <= 20; ago++) {
    final count = ago == 9 ? 0 : const [4, 3, 4, 2, 4, 3, 1][ago % 7];
    final day = DateTime(now.year, now.month, now.day - ago);
    unawaited(box.write(
        'day_${DayClock.keyOf(day)}', {'done': daily.take(count).toList()}));
  }
  if (today.isNotEmpty) {
    unawaited(box.write('day_${DayClock.keyOf(now)}', {'done': today}));
  }
}

/// PNG بلا قناة شفافية، فالمتجران يرفضانها
/// A PNG without an alpha channel, which both stores refuse
Uint8List _opaquePng(Uint8List rgba, int width, int height) {
  final rows = Uint8List(height * (width * 3 + 1));
  var at = 0;
  for (var pixel = 0; pixel < width * height; pixel++) {
    if (pixel % width == 0) at++; // بلا ترشيح / Filter type none
    rows.setRange(at, at + 3, rgba, pixel * 4);
    at += 3;
  }
  final out = BytesBuilder()
    ..add([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  void chunk(String type, List<int> data) {
    final body = Uint8List.fromList([...type.codeUnits, ...data]);
    out
      ..add(_uint32(data.length))
      ..add(body)
      ..add(_uint32(_crc32(body)));
  }

  chunk('IHDR', [..._uint32(width), ..._uint32(height), 8, 2, 0, 0, 0]);
  chunk('IDAT', zlib.encode(rows));
  chunk('IEND', const []);
  return out.takeBytes();
}

List<int> _uint32(int value) =>
    [for (var shift = 24; shift >= 0; shift -= 8) value >> shift & 0xFF];

int _crc32(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final byte in bytes) {
    crc ^= byte;
    for (var bit = 0; bit < 8; bit++) {
      crc = crc.isOdd ? crc >> 1 ^ 0xEDB88320 : crc >> 1;
    }
  }
  return crc ^ 0xFFFFFFFF;
}

Future<void> _save(ui.Image image, String path) async {
  final data = await image.toByteData();
  File('build/store/$path')
    ..createSync(recursive: true)
    ..writeAsBytesSync(
        _opaquePng(data!.buffer.asUint8List(), image.width, image.height));
}

TextPainter _text(String text, double size, Color color, double width,
        {bool rtl = true, FontWeight weight = FontWeight.w600}) =>
    TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Kufam',
          fontVariations: [FontVariation.weight(weight.value.toDouble())],
          fontWeight: weight,
          fontSize: size,
          height: 1.4,
          color: color,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
    )..layout(maxWidth: width);

/// العنوان فوق الشاشة، وكلاهما على لون وقتها / Caption above the screen
Future<ui.Image> _compose(
  ui.Image screen,
  String caption,
  AppColors colors,
  _Device device, {
  required bool rtl,
}) {
  final Size(:width, :height) = device.image;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(Offset.zero & device.image, Paint()..color = colors.accent);
  final captionHeight = height * .145;
  // سطر واحد ما أمكن، وإلا فسطران / One line when it fits, else two
  final largest = min(width * .068, height * .036);
  TextPainter write(double size) =>
      _text(caption, size, colors.onAccent, width * .9, rtl: rtl);
  var text = write(largest);
  for (var size = largest;
      size > largest * .78 && text.computeLineMetrics().length > 1;
      size -= 2) {
    text = write(size);
  }
  if (text.computeLineMetrics().length > 1) text = write(largest * .9);
  text.paint(canvas,
      Offset((width - text.width) / 2, (captionHeight - text.height) / 2));
  final scale = (height - captionHeight - width * .05) / screen.height;
  final target = Rect.fromLTWH((width - screen.width * scale) / 2,
      captionHeight, screen.width * scale, screen.height * scale);
  canvas
    ..clipRRect(RRect.fromRectAndRadius(target, Radius.circular(width * .045)))
    ..drawImageRect(
      screen,
      Offset.zero & Size(screen.width.toDouble(), screen.height.toDouble()),
      target,
      Paint()..filterQuality = FilterQuality.high,
    );
  return recorder.endRecording().toImage(width.toInt(), height.toInt());
}

void main() {
  setUpAll(() async {
    WidgetsApp.debugAllowBannerOverride = false;
    await setUpScreens();
    final flutter = Platform.environment['FLUTTER_ROOT'];
    final icons = File(
            '$flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.sublistView(icons))))
        .load();
  });

  for (final device in _devices) {
    for (final lang in ['ar', 'en', 'es']) {
      testWidgets('${device.name} $lang', (tester) async {
        final ratio = device.image.width / device.screen.width;
        for (final scene in _scenes) {
          tester.view.padding = FakeViewPadding(top: device.top, bottom: 20);
          tester.view.viewPadding =
              FakeViewPadding(top: device.top, bottom: 20);
          await openApp(
            tester,
            home: scene.home,
            size: device.screen,
            lang: lang,
            now: scene.time,
            place: cities.search('مكة').first.toPlace(),
            before: () {
              _seedMonth(scene.time, scene.today);
              Get.put(ShellController()).select(scene.tab);
            },
          );
          await _settle(tester);
          await scene.show(tester);
          await _settle(tester);
          final view = tester.binding.renderViews.first;
          final colors = Theme.of(tester.element(find.byType(Scaffold).last))
              .extension<AppColors>()!;
          await tester.runAsync(() async {
            // ignore: invalid_use_of_protected_member
            final layer = view.layer! as OffsetLayer;
            final screen = await layer.toImage(Offset.zero & device.screen,
                pixelRatio: ratio);
            await _save(
              await _compose(screen, scene.captions[lang]!, colors, device,
                  rtl: lang == 'ar'),
              '${device.name}/$lang/${scene.name}.png',
            );
          });
        }
      });
    }
  }

  testWidgets('feature graphic', (tester) async {
    await tester.runAsync(() async {
      const size = Size(1024, 500);
      for (final (lang, text) in [
        ('ar', 'أذكار اليوم والليلة، كلٌّ في وقته'),
        ('en', 'Daily adhkar, each in its time'),
        ('es', 'Adhkar diarios, cada uno a su hora'),
      ]) {
        const colors = AppColors.day;
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder)
          ..drawRect(Offset.zero & size, Paint()..color = colors.background)
          ..save()
          ..translate((size.width - 460) / 2, 84);
        KufiLogoPainter(1, colors).paint(canvas, const Size(460, 207));
        canvas.restore();
        final line = _text(text, 38, colors.muted, 900, rtl: lang == 'ar');
        line.paint(canvas, Offset((size.width - line.width) / 2, 350));
        await _save(await recorder.endRecording().toImage(1024, 500),
            'google-play/feature-graphic/$lang.png');
      }
    });
  });

  // ثم `dart run flutter_native_splash:create` / Then run the package
  testWidgets('launch images', (tester) async {
    await tester.runAsync(() async {
      // يقص أندرويد 12 ما خرج عن دائرة قطرها ثلثا الصورة
      // Android 12 clips to a circle two thirds of the image wide
      for (final (file, side, width) in [
        ('launch', 800.0, 720.0),
        ('launch_android12', 1152.0, 660.0),
      ]) {
        for (final (suffix, colors) in [
          ('', AppColors.day),
          ('_dark', AppColors.night),
        ]) {
          final logo = Size(width, width * .45);
          final recorder = ui.PictureRecorder();
          final canvas = Canvas(recorder)
            ..translate((side - logo.width) / 2, (side - logo.height) / 2);
          KufiLogoPainter(1, colors).paint(canvas, logo);
          final image =
              await recorder.endRecording().toImage(side.toInt(), side.toInt());
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('tool/store/splash/$file$suffix.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png!.buffer.asUint8List());
        }
      }
    });
  });
}
