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
import 'package:azkary/core/theme/app_theme.dart';
import 'package:azkary/core/time/day_clock.dart';
import 'package:azkary/core/widgets/kufi_logo.dart';
import 'package:azkary/core/widgets/kufi_logo_cells.dart';
import 'package:azkary/data/content/content_repository.dart';
import 'package:azkary/data/models/wird.dart';
import 'package:azkary/data/storage/favorites_repository.dart';
import 'package:azkary/data/storage/progress_repository.dart';
import 'package:azkary/features/favorites/favorites_controller.dart';
import 'package:azkary/features/home_widgets/widget_plan.dart';
import 'package:azkary/features/reminders/reminders_screen.dart';
import 'package:azkary/features/shell/shell_controller.dart';
import 'package:azkary/features/shell/shell_screen.dart';
import 'package:azkary/features/wird/wird_builder_controller.dart';
import 'package:azkary/features/wird/wird_builder_screen.dart';
import 'package:azkary/features/wird/wird_controller.dart';
import 'package:azkary/presentation/controllers/appearance_controller.dart';
import 'package:azkary/presentation/controllers/reminder_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../test/screen_harness.dart';

/// مقاس الصورة، ومقاس الشاشة المرسومة فيها / Image size, and the screen in it
typedef _Device = ({
  String name,
  Size image,
  Size screen,
  double top,
  double corner,
});

const List<_Device> _devices = [
  (
    name: 'app-store/iphone-6.9',
    image: Size(1320, 2868),
    screen: Size(440, 956),
    top: 62,
    corner: 60,
  ),
  (
    name: 'app-store/ipad-13',
    image: Size(2064, 2752),
    screen: Size(834, 1112),
    top: 28,
    corner: 28,
  ),
  (
    name: 'google-play/phone',
    image: Size(1080, 1920),
    screen: Size(400, 780),
    top: 34,
    corner: 36,
  ),
];

const _Device _mac = (
  name: 'app-store/mac',
  image: Size(2880, 1800),
  screen: Size(1100, 690),
  top: 0,
  corner: 11,
);

/// شاشة من التطبيق في وقت بعينه / One app screen at one time
class _Shot {
  const _Shot(this.time, this.show,
      {this.home = const ShellScreen(),
      this.tab = ShellController.today,
      this.today = const []});

  final DateTime time;
  final Widget home;
  final int tab;

  /// ما اكتمل في يوم المشهد / Completed on the scene's own day
  final List<String> today;
  final Future<void> Function(WidgetTester tester) show;
}

/// لوحة: عنوان وشرح وشاشة، وقد تجاورها شاشتان / A title, a line and a screen,
/// sometimes with two more beside it
class _Panel {
  const _Panel(this.name, this.text, this.shots,
      {this.notice = false, this.keys = false});

  final String name;
  final Map<String, (String, String)> text;
  final List<_Shot> shots;

  /// إشعار فوق الشاشة / A notification over the screen
  final bool notice;

  /// مفاتيح القارئ بجانب النافذة / The reader's keys beside the window
  final bool keys;
}

Future<void> _settle(WidgetTester tester) async {
  await tester
      .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
  await tester.pumpAndSettle();
}

Future<void> _nothing(WidgetTester tester) async {}

/// يقرأ أول الورد / Reads the start of a wird
Future<void> Function(WidgetTester) _read(String id, int count) =>
    (tester) async {
      final adhkar =
          Get.find<ContentRepository>().category(id)!.adhkar.take(count);
      await tester.runAsync(() => Get.find<ProgressRepository>().save(
          id, {for (final d in adhkar) d.id: d.repeat},
          completed: false));
    };

final List<_Panel> _panels = [
  _Panel('1-today', {
    'ar': ('أذكار اليوم والليلة', 'وردك لهذا الوقت أمامك، وألوانه من وقتك'),
    'en': ('Daily adhkar, on time', 'The wird of the hour, in its own colors'),
    'es': ('Adhkar, cada uno a su hora', 'El wird del momento, con su color'),
  }, [
    _Shot(DateTime(2026, 12, 21, 9, 30), _read('cat-001', 14)),
    _Shot(DateTime(2026, 12, 21, 16, 30), _read('cat-002', 9)),
    _Shot(DateTime(2026, 12, 21, 21, 15), _read('cat-029', 6)),
  ]),
  _Panel('2-reader', {
    'ar': ('اقرأ وعُدّ بلمسة', 'تراجع عن الخطأ، وأكمل من حيث وقفت'),
    'en': ('Read and count with a tap', 'Undo a mistake, continue any time'),
    'es': (
      'Lee y cuenta con un toque',
      'Deshaz un error y sigue cuando quieras'
    ),
  }, [
    _Shot(DateTime(2026, 12, 21, 16, 30), (tester) async {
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
    }),
  ]),
  _Panel(
      '3-reminders',
      {
        'ar': ('تذكير مع صلاتك', 'بعد الصلاة التي تختارها، أو في وقت ثابت'),
        'en': (
          'Reminders with your prayer',
          'After the prayer you pick, or at a set time'
        ),
        'es': (
          'Avisos con tu oración',
          'Tras la oración que elijas o a hora fija'
        ),
      },
      [
        _Shot(DateTime(2026, 12, 22, 5, 53), (tester) async {
          final controller = ReminderController.instance;
          controller.reminders.addAll([
            for (final (i, wird) in Wird.daily.indexed)
              controller.draftFor(wird, id: i)..isEnabled = true,
          ]);
        }, home: const RemindersScreen()),
      ],
      notice: true),
  _Panel('4-month', {
    'ar': ('وردك عبر الشهر الهجري', 'أنشئ أورادك، وتابع ما أتممت كل يوم'),
    'en': (
      'Your wird by Hijri month',
      'Build your awrad, see each day you complete'
    ),
    'es': ('Tu wird en el mes hijri', 'Crea tus awrad y sigue cada día'),
  }, [
    _Shot(DateTime(2026, 12, 31, 20, 30), _nothing,
        tab: 2, today: ['cat-001', 'cat-002']),
  ]),
  _Panel('5-widgets', {
    'ar': ('على شاشتك الرئيسية', 'ودجت لورد الوقت، وآخر لدعاء اليوم'),
    'en': ('On your home screen', 'The current wird and a dua for the day'),
    'es': ('En tu pantalla de inicio', 'El wird actual y la súplica del día'),
  }, [
    _Shot(DateTime(2026, 12, 21, 16, 45), (tester) async {
      await _read('cat-002', 9)(tester);
      tester.element(find.byType(_HomeScreen)).markNeedsBuild();
    }, home: const _HomeScreen()),
  ]),
  _Panel('6-library', {
    'ar': ('من الكتاب والسنة', 'حصن المسلم، وأدعية القرآن، والطب النبوي'),
    'en': (
      'From the Quran and Sunnah',
      'Hisn al-Muslim, Quranic duas and more'
    ),
    'es': ('Del Corán y la Sunna', 'Hisn al-Muslim, súplicas del Corán y más'),
  }, [
    _Shot(DateTime(2026, 12, 21, 10), (tester) async {
      final adhkar = Get.find<ContentRepository>().category('cat-001')!.adhkar;
      FavoritesController.instance.all.addAll([
        for (final d in adhkar.take(7)) Favorite(d.id, categoryId: 'cat-001'),
      ]);
    }, tab: 1),
  ]),
];

/// التذكيرات والودجت لا تعمل على الماك، فلا تظهر في صوره
/// Reminders and widgets do not work on the Mac, so its images leave them out
final List<_Panel> _macPanels = [
  _panels[0],
  _Panel(
      '2-reader',
      {
        'ar': ('اقرأ وعُدّ من لوحة المفاتيح', 'المسافة للعدّ، والأسهم للتنقل'),
        'en': ('Read and count from the keyboard', 'Space counts, arrows move'),
        'es': (
          'Lee y cuenta con el teclado',
          'Espacio cuenta, las flechas mueven'
        ),
      },
      _panels[1].shots,
      keys: true),
  _panels[3],
  _Panel('4-builder', {
    'ar': ('أنشئ وردك بنفسك', 'اختر أذكارك، ورتّبها، وحدد تكرارها'),
    'en': ('Build your own wird', 'Pick the adhkar, their order and count'),
    'es': ('Crea tu propio wird', 'Elige los adhkar, su orden y repeticiones'),
  }, [
    _Shot(DateTime(2026, 12, 21, 5, 53), (tester) async {
      final builder = Get.put(WirdBuilderController(null));
      builder.name.text = switch (Get.locale?.languageCode) {
        'ar' => 'وردي الصباحي',
        'es' => 'Mi wird matinal',
        _ => 'My morning wird',
      };
      final adhkar = Get.find<ContentRepository>().category('cat-001')!.adhkar;
      builder.add([
        for (final d in adhkar.skip(4).take(6))
          WirdItem(d.id, repeat: d.repeat),
      ]);
      unawaited(Get.to<void>(() => const WirdBuilderScreen()));
    }),
  ]),
  _panels[5],
];

/// شاشة رئيسية فيها ودجتا التطبيق، بمقاسات `AzkaryWidgets.swift` ومن خطته
/// A home screen with both widgets, laid out as in `AzkaryWidgets.swift`
class _HomeScreen extends StatelessWidget {
  const _HomeScreen();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    final plan = WidgetPlan.build(
      awrad: WirdController.instance,
      appearance: AppearanceController.instance,
      content: Get.find<ContentRepository>(),
      now: DateTime(2026, 12, 21, 16, 45),
    );
    final wird = (plan['wirds'] as List).first as Map<String, dynamic>;
    final dhikr = (plan['dhikrs'] as List).first as Map<String, dynamic>;
    final progress = (wird['progress'] as num).toDouble();
    TextStyle style(double size, Color color, [double weight = 400]) =>
        texts.bodyMedium!.copyWith(
          fontSize: size,
          height: 1.4,
          color: color,
          fontVariations: [FontVariation.weight(weight)],
        );
    Widget card({required double height, required Widget child}) => Container(
          height: height,
          width: _oneLine,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            color: colors.background,
            borderRadius: BorderRadius.circular(24),
          ),
          child: child,
        );
    Widget logo() => AspectRatio(
          aspectRatio: 20 / 9,
          child: CustomPaint(painter: KufiLogoPainter(progress, colors)),
        );
    Widget label(String text) => Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 18),
          child: Text(text, style: style(12, colors.onAccent)),
        );
    final blank = Container(
      decoration: BoxDecoration(
        color: colors.onAccent.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(15),
      ),
    );
    // الاسم تحت الأيقونة / The name under the icon
    final name = Get.locale?.languageCode == 'ar' ? 'أذكاري' : 'Athkary';
    final screen = MediaQuery.sizeOf(context);
    final isWide = screen.width > 600;
    final width = isWide ? 460.0 : 400.0;
    return Scaffold(
      backgroundColor: colors.accent,
      body: Center(
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: width,
            height: width * screen.height / screen.width,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(26, 74, 26, 20),
              child: Column(
                children: [
                  card(
                    height: 164,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(plan['label'] as String,
                                  style: style(13, colors.muted)),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(wird['title'] as String,
                                    style: style(20, colors.text, 600)),
                              ),
                              Text(wird['count'] as String,
                                  style: style(16, colors.text)),
                              const SizedBox(height: 6),
                              Text(wird['action'] as String,
                                  style: style(13, colors.accent, 600)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        SizedBox(width: 132, child: logo()),
                      ],
                    ),
                  ),
                  label(name),
                  card(
                    height: 164,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(dhikr['place'] as String,
                            style: style(13, colors.muted)),
                        Expanded(
                          child: Center(
                            child: Text(
                              dhikr['text'] as String,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: ReadingFonts.quran,
                                fontSize: 23,
                                height: 1.75,
                                color: colors.text,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  label(name),
                  for (var row = 0; row < (isWide ? 1 : 2); row++) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (var i = 0; i < 4; i++)
                          SizedBox.square(
                            dimension: 64,
                            child: row == 0 && i == 0
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(15),
                                    child: RawImage(image: _appIcon),
                                  )
                                : blank,
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                  const Spacer(),
                  if (!isWide)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colors.onAccent.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (var i = 0; i < 4; i++)
                            SizedBox.square(dimension: 64, child: blank),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

late final ui.Image _appIcon;
late final ui.Image _libraryLogo;

Future<ui.Image> _load(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  return (await codec.getNextFrame()).image;
}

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

/// عرض يكفي أي سطر. العرض اللانهائي يعيد القياس بعرض مقرّب فقد ينكسر السطر
/// Wide enough for any line. An infinite width is measured again at a rounded
/// width, which can break the line
const double _oneLine = 10000;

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

/// شعارا التطبيق والمكتبة / The app's logo and the library's
void _paintAppLogo(Canvas canvas, Rect box, AppColors colors) {
  canvas
    ..save()
    ..translate(box.left, box.top);
  KufiLogoPainter(1, colors).paint(canvas, box.size);
  canvas.restore();
}

void _paintLibraryLogo(Canvas canvas, Rect box, Color color) =>
    canvas.drawImageRect(
      _libraryLogo,
      Offset.zero &
          Size(_libraryLogo.width.toDouble(), _libraryLogo.height.toDouble()),
      box,
      Paint()
        ..filterQuality = FilterQuality.high
        ..colorFilter = ColorFilter.mode(color, BlendMode.srcIn),
    );

double get _libraryRatio => _libraryLogo.width / _libraryLogo.height;

/// مربعات الشعار كبيرة خلف الأجهزة، كما يعرضها التطبيق قبل أن تمتلئ
/// The logo's squares, large, as the app shows them before they fill
void _paintPattern(Canvas canvas, Offset origin, double width, Color color) {
  final cell = width / KufiLogoPainter.columns;
  final paint = Paint()..color = color;
  for (final (x, y, _) in kufiLogoCells) {
    canvas.drawRect(
        Rect.fromCenter(
            center: origin + Offset((x + .5) * cell, (y + .5) * cell),
            width: cell * .42,
            height: cell * .42),
        paint);
  }
}

typedef _Screen = ({
  ui.Image image,
  AppColors colors,
  Color ink,
  DateTime time,
});

/// جهاز بإطاره وشريط حالته / A device with its frame and status bar
void _paintDevice(Canvas canvas, Rect box, _Screen screen, _Device device,
    {required bool rtl}) {
  final unit = box.width / device.screen.width;
  final corner = Radius.circular(device.corner * unit);
  final bezel = 9 * unit;
  final body = RRect.fromRectAndRadius(
      box.inflate(bezel), Radius.circular(device.corner * unit + bezel));
  canvas
    ..drawRRect(
        body.shift(Offset(0, 18 * unit)),
        Paint()
          ..color = const Color(0x40101812)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 22 * unit))
    ..drawRRect(body, Paint()..color = const Color(0xFF0E1511))
    ..drawRRect(
        body,
        Paint()
          ..color = screen.colors.track
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5 * unit)
    ..save()
    ..clipRRect(RRect.fromRectAndRadius(box, corner))
    ..drawImageRect(
      screen.image,
      Offset.zero &
          Size(screen.image.width.toDouble(), screen.image.height.toDouble()),
      box,
      Paint()..filterQuality = FilterQuality.high,
    )
    ..restore();

  final isPhone = device.screen.width < 600;
  final y = box.top + (isPhone ? device.top * .52 : device.top * .6) * unit;
  if (device.name.contains('iphone')) {
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(box.center.dx, y),
                width: 112 * unit,
                height: 33 * unit),
            Radius.circular(17 * unit)),
        Paint()..color = const Color(0xFF000000));
  } else if (isPhone) {
    canvas.drawCircle(Offset(box.center.dx, y), 8 * unit,
        Paint()..color = const Color(0xFF000000));
  }
  final ink = screen.ink;
  final minute = screen.time.minute.toString().padLeft(2, '0');
  final clock = _text('${screen.time.hour}:$minute', 15 * unit, ink, 90 * unit,
      rtl: false);
  final inset = (isPhone ? 38 : 24) * unit;
  // في الواجهة العربية الساعة يميناً / The clock sits on the right in Arabic
  double from(double width) =>
      rtl ? box.right - inset - width : box.left + inset;
  double to(double width) => rtl ? box.left + inset : box.right - inset - width;
  clock.paint(canvas, Offset(from(clock.width), y - clock.height / 2));
  final battery =
      Rect.fromLTWH(to(25 * unit), y - 6 * unit, 25 * unit, 12 * unit);
  final paint = Paint()..color = ink;
  canvas
    ..drawRRect(
        RRect.fromRectAndRadius(battery, Radius.circular(3.5 * unit)),
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2 * unit)
    ..drawRRect(
        RRect.fromRectAndRadius(
            battery.deflate(2.4 * unit), Radius.circular(1.6 * unit)),
        paint);
}

/// نافذة الماك وشريط عنوانها / A Mac window with its title bar
void _paintWindow(Canvas canvas, Rect box, _Screen screen, _Device device,
    {required bool rtl}) {
  final unit = box.width / device.screen.width;
  final bar = 28 * unit;
  final window = RRect.fromRectAndRadius(
      Rect.fromLTRB(box.left, box.top - bar, box.right, box.bottom),
      Radius.circular(device.corner * unit));
  canvas
    ..drawRRect(
        window.shift(Offset(0, 16 * unit)),
        Paint()
          ..color = const Color(0x59101812)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 24 * unit))
    ..save()
    ..clipRRect(window)
    ..drawRect(window.outerRect, Paint()..color = screen.colors.surface)
    ..drawImageRect(
        screen.image,
        Offset.zero &
            Size(screen.image.width.toDouble(), screen.image.height.toDouble()),
        box,
        Paint()..filterQuality = FilterQuality.high)
    ..restore()
    ..drawRRect(
        window,
        Paint()
          ..color = screen.colors.track
          ..style = PaintingStyle.stroke
          ..strokeWidth = unit);
  // الأزرار يميناً في النظام العربي / The buttons sit right in Arabic
  for (final (i, color) in const [
    Color(0xFFFF5F57),
    Color(0xFFFEBC2E),
    Color(0xFF28C840),
  ].indexed) {
    final x = (20 + i * 20) * unit;
    canvas.drawCircle(
        Offset(rtl ? box.right - x : box.left + x, box.top - bar / 2),
        6 * unit,
        Paint()..color = color);
  }
}

/// مفاتيح القارئ كما في `reader_screen.dart` / The keys `reader_screen.dart` binds
void _paintKeys(Canvas canvas, Offset center, AppColors colors, String lang) {
  final names = switch (lang) {
    'ar' => ('عُدّ', 'تراجع', 'تنقّل'),
    'es' => ('Contar', 'Deshacer', 'Mover'),
    _ => ('Count', 'Undo', 'Move'),
  };
  for (final (i, (icons, name)) in [
    ([Icons.space_bar], names.$1),
    ([Icons.backspace_outlined], names.$2),
    ([Icons.arrow_back, Icons.arrow_forward], names.$3),
  ].indexed) {
    final y = center.dy + (i - 1) * 300;
    final gap = icons.length == 1 ? 0.0 : 124.0;
    for (final (j, icon) in icons.indexed) {
      final key = RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: center.translate((j * 2 - 1) * gap / 2, 0) +
                  Offset(0, y - center.dy),
              width: icons.length == 1 ? 232 : 108,
              height: 116),
          const Radius.circular(22));
      canvas
        ..drawRRect(
            key.shift(const Offset(0, 9)), Paint()..color = colors.track)
        ..drawRRect(key, Paint()..color = colors.surface);
      final glyph = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(icon.codePoint),
          style: TextStyle(
              fontFamily: 'MaterialIcons', fontSize: 58, color: colors.text),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      glyph.paint(
          canvas, key.center - Offset(glyph.width / 2, glyph.height / 2));
    }
    final label = _text(name, 44, colors.text, _oneLine, rtl: lang == 'ar');
    label.paint(canvas, Offset(center.dx - label.width / 2, y + 76));
  }
}

/// الإشعار كما يصل من التطبيق / The notification the app sends
void _paintNotice(Canvas canvas, Rect box, AppColors colors, String text,
    {required bool rtl}) {
  final unit = box.width / 380;
  final icon = Rect.fromLTWH(rtl ? box.right - 62 * unit : box.left + 14 * unit,
      box.center.dy - 24 * unit, 48 * unit, 48 * unit);
  canvas
    ..drawRRect(
        RRect.fromRectAndRadius(
            box.shift(Offset(0, 10 * unit)), Radius.circular(24 * unit)),
        Paint()
          ..color = const Color(0x4D101812)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 16 * unit))
    ..drawRRect(RRect.fromRectAndRadius(box, Radius.circular(24 * unit)),
        Paint()..color = colors.surface)
    ..save()
    ..clipRRect(RRect.fromRectAndRadius(icon, Radius.circular(11 * unit)))
    ..drawImageRect(
        _appIcon,
        Offset.zero &
            Size(_appIcon.width.toDouble(), _appIcon.height.toDouble()),
        icon,
        Paint()..filterQuality = FilterQuality.high)
    ..restore();
  // عنوان الإشعار عربي في كل اللغات / Its title is Arabic in every language
  final title = _text(
      'أذكاري - مكتبة الحكمة', 15 * unit, colors.muted, 280 * unit,
      weight: FontWeight.w500);
  final body = _text(text, 19 * unit, colors.text, 290 * unit, rtl: rtl);
  double x(double width) =>
      rtl ? icon.left - 12 * unit - width : icon.right + 12 * unit;
  final top = box.center.dy - (title.height + body.height) / 2;
  title.paint(canvas, Offset(x(title.width), top));
  body.paint(canvas, Offset(x(body.width), top + title.height));
}

Future<ui.Image> _compose(
  _Panel panel,
  int index,
  List<_Screen> screens,
  _Device device,
  String lang,
  String notice,
) {
  final rtl = lang == 'ar';
  final Size(:width, :height) = device.image;
  final isMac = device == _mac;
  final colors = screens.first.colors;
  final background = Color.lerp(colors.background, colors.track, .34)!;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawRect(Offset.zero & device.image, Paint()..color = background);
  // كل لوحة تُظهر جزءاً آخر من الشعار / Each panel shows another part of it
  final pattern = width * (isMac ? 1.2 : 2);
  if (!panel.keys) {
    _paintPattern(
        canvas,
        Offset(
            -(pattern - width) * (index / (_panels.length - 1)), height * .4),
        pattern,
        Color.lerp(background, colors.track, .62)!);
  }

  final margin = width * .07;
  final row = height * .058;
  final appHeight = min(width * .1, height * (isMac ? .062 : .046));
  final app = Size(appHeight * 20 / 9, appHeight);
  final library = Size(appHeight * _libraryRatio, appHeight);
  Rect at(Size size, {required bool start}) => Rect.fromLTWH(
      start == rtl ? width - margin - size.width : margin,
      row - size.height / 2,
      size.width,
      size.height);
  _paintAppLogo(canvas, at(app, start: true), colors);
  _paintLibraryLogo(canvas, at(library, start: false), colors.text);

  final (titleText, lineText) = panel.text[lang]!;
  TextPainter fit(String text, double size, Color color, FontWeight weight) {
    var painter = _text(text, size, color, _oneLine, rtl: rtl, weight: weight);
    if (painter.width > width * .88) {
      painter = _text(text, size * width * .88 / painter.width, color, _oneLine,
          rtl: rtl, weight: weight);
    }
    expect(painter.computeLineMetrics(), hasLength(1), reason: text);
    return painter;
  }

  final title = fit(titleText, min(width * .088, height * .046), colors.text,
      FontWeight.w700);
  final line = fit(lineText, min(width * .044, height * .024), colors.muted,
      FontWeight.w500);
  final titleTop = height * .102;
  title.paint(canvas, Offset((width - title.width) / 2, titleTop));
  line.paint(canvas, Offset((width - line.width) / 2, titleTop + title.height));

  final paintScreen = isMac ? _paintWindow : _paintDevice;
  final area =
      Rect.fromLTRB(0, height * (isMac ? .258 : .235), width, height * .965);
  final ratio = device.screen.width / device.screen.height;
  final isGroup = screens.length > 1;
  final tall = area.height * (isGroup ? .97 : 1);
  final front = Rect.fromCenter(
      center: area.center.translate(0, isGroup ? tall * .015 : 0),
      width: tall * ratio,
      height: tall);
  if (isGroup) {
    for (final (screen, side) in [(screens[1], -1), (screens[2], 1)]) {
      final box = Rect.fromCenter(
          center: Offset.zero, width: front.width * .86, height: tall * .86);
      canvas
        ..save()
        ..translate(front.center.dx + side * width * (isMac ? .17 : .31),
            front.center.dy)
        ..rotate(isMac ? 0 : side * .07);
      paintScreen(canvas, box, screen, device, rtl: rtl);
      canvas.restore();
    }
  }
  paintScreen(canvas, front, screens.first, device, rtl: rtl);
  if (panel.keys) {
    final side = rtl ? front.left / 2 : (front.right + width) / 2;
    _paintKeys(canvas, Offset(side, front.center.dy), colors, lang);
  }
  if (panel.notice) {
    final wide = device.screen.width < 600 ? width * .86 : front.width * .72;
    _paintNotice(
        canvas,
        Rect.fromCenter(
            center: Offset(width / 2, front.bottom - tall * .17),
            width: wide,
            height: wide * .235),
        colors,
        notice,
        rtl: rtl);
  }
  return recorder.endRecording().toImage(width.toInt(), height.toInt());
}

Future<_Screen> _capture(
    WidgetTester tester, _Shot shot, _Device device, String lang) async {
  final padding =
      FakeViewPadding(top: device.top, bottom: device == _mac ? 0 : 20);
  tester.view.padding = padding;
  tester.view.viewPadding = padding;
  await openApp(
    tester,
    home: shot.home,
    size: device.screen,
    lang: lang,
    now: shot.time,
    place: cities.search('مكة').first.toPlace(),
    before: () {
      _seedMonth(shot.time, shot.today);
      Get.put(ShellController()).select(shot.tab);
    },
  );
  await _settle(tester);
  await shot.show(tester);
  await _settle(tester);
  final colors = Theme.of(tester.element(find.byType(Scaffold).last))
      .extension<AppColors>()!;
  // ignore: invalid_use_of_protected_member
  final layer = tester.binding.renderViews.first.layer! as OffsetLayer;
  final image = await tester.runAsync(() => layer.toImage(
      Offset.zero & device.screen,
      pixelRatio: device.image.width * .72 / device.screen.width));
  return (
    image: image!,
    colors: colors,
    ink: shot.home is _HomeScreen ? colors.onAccent : colors.text,
    time: shot.time,
  );
}

/// الصورة البارزة في Google Play / The Google Play feature graphic
Future<ui.Image> _composeFeature(List<_Screen> screens, String text,
    {required bool rtl}) {
  const size = Size(1024, 500);
  final colors = screens.first.colors;
  final background = Color.lerp(colors.background, colors.track, .34)!;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawRect(Offset.zero & size, Paint()..color = background);
  // الأجهزة في جهة والشعاران في الأخرى / Devices on one side, logos opposite
  final devices = rtl ? 265.0 : size.width - 265;
  final words = rtl ? size.width - 262 : 262.0;
  final device = _devices.first;
  final ratio = device.screen.width / device.screen.height;
  for (final (screen, side, height, top) in [
    (screens[1], -1, 500.0, 100.0),
    (screens[2], 1, 500.0, 100.0),
    (screens[0], 0, 590.0, 46.0),
  ]) {
    canvas
      ..save()
      ..translate(devices + side * 148, top + height / 2)
      ..rotate(side * .07);
    _paintDevice(
        canvas,
        Rect.fromCenter(
            center: Offset.zero, width: height * ratio, height: height),
        screen,
        device,
        rtl: rtl);
    canvas.restore();
  }
  _paintAppLogo(
      canvas,
      Rect.fromCenter(center: Offset(words, 176), width: 330, height: 148.5),
      colors);
  var line =
      _text(text, 27, colors.text, _oneLine, rtl: rtl, weight: FontWeight.w500);
  if (line.width > 420) {
    line = _text(text, 27 * 420 / line.width, colors.text, _oneLine,
        rtl: rtl, weight: FontWeight.w500);
  }
  line.paint(canvas, Offset(words - line.width / 2, 282));
  _paintLibraryLogo(
      canvas,
      Rect.fromCenter(
          center: Offset(words, 392), width: 50 * _libraryRatio, height: 50),
      colors.text);
  return recorder.endRecording().toImage(1024, 500);
}

/// ألوان صورتي App Store العريضتين / The colors of the two wide App Store images
final Color _deepGreen =
    Color.lerp(AppColors.night.background, AppColors.day.accent, .5)!;

void _paintTilted(
    Canvas canvas, _Screen screen, Offset center, double height, double angle,
    {required bool rtl}) {
  final device = _devices.first;
  canvas
    ..save()
    ..translate(center.dx, center.dy)
    ..rotate(angle);
  _paintDevice(
      canvas,
      Rect.fromCenter(
          center: Offset.zero,
          width: height * device.screen.width / device.screen.height,
          height: height),
      screen,
      device,
      rtl: rtl);
  canvas.restore();
}

/// رأس صفحة التطبيق في App Store. تقص Apple ما خرج عن المنطقة الآمنة على بعض
/// الأجهزة، ففيها الشعاران وحدهما
/// The App Store product page header. Some devices crop to the safe area, so
/// it holds the two logos alone
Future<ui.Image> _composeHeader(List<_Screen> screens, {required bool rtl}) {
  const size = Size(3840, 1646);
  const safe = Rect.fromLTWH(1097, 493, 1646, 661);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawRect(Offset.zero & size, Paint()..color = _deepGreen);
  // اليوم من الفجر إلى الليل باتجاه القراءة / Dawn to night, as one reads
  final [day, evening, night, fajr] = screens;
  for (final (screen, x, y, angle) in [
    (fajr, -1640.0, 1130.0, -.1),
    (day, -1130.0, 1010.0, -.05),
    (night, 1640.0, 1130.0, .1),
    (evening, 1130.0, 1010.0, .05),
  ]) {
    final side = rtl ? -1 : 1;
    _paintTilted(canvas, screen, Offset(size.width / 2 + x * side, y), 1500,
        angle * side,
        rtl: rtl);
  }
  const logo = Size(980, 441);
  _paintAppLogo(
      canvas,
      Rect.fromLTWH(
          safe.center.dx - logo.width / 2, safe.top, logo.width, logo.height),
      AppColors.night);
  const library = 150.0;
  _paintLibraryLogo(
      canvas,
      Rect.fromLTWH(safe.center.dx - library * _libraryRatio / 2,
          safe.bottom - library, library * _libraryRatio, library),
      AppColors.night.text);
  return recorder.endRecording().toImage(3840, 1646);
}

/// صورة نتائج البحث في App Store: الغرض والواجهة معاً في المنطقة الآمنة
/// The App Store search results image: purpose and interface in the safe area
Future<ui.Image> _composeSearch(List<_Screen> screens, (String, String) text,
    {required bool rtl}) {
  const size = Size(3840, 2560);
  const safe = Rect.fromLTWH(836, 765, 2168, 1030);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawRect(Offset.zero & size, Paint()..color = _deepGreen);
  // الأجهزة يساراً في العربية / The devices sit on the left in Arabic
  final side = rtl ? -1 : 1;
  final front = Offset(size.width / 2 + side * 590, 1670);
  final [day, evening, night, fajr] = screens;
  _paintTilted(canvas, fajr, Offset(size.width / 2 - side * 1760, 1790), 2000,
      -side * .1,
      rtl: rtl);
  _paintTilted(
      canvas, night, front + Offset(side * 1010, 190), 2000, side * .12,
      rtl: rtl);
  _paintTilted(
      canvas, evening, front + Offset(side * 530, 90), 2080, side * .06,
      rtl: rtl);
  _paintTilted(canvas, day, front, 2160, 0, rtl: rtl);

  const column = 900.0;
  final x = size.width / 2 - side * 520;
  const logo = Size(840, 378);
  _paintAppLogo(
      canvas,
      Rect.fromLTWH(x - logo.width / 2, safe.top, logo.width, logo.height),
      AppColors.night);
  var top = safe.top + logo.height + 60;
  for (final (words, height, color, weight) in [
    (text.$1, 130.0, AppColors.night.text, FontWeight.w700),
    (text.$2, 92.0, AppColors.night.accent, FontWeight.w500),
  ]) {
    var line = _text(words, height, color, _oneLine, rtl: rtl, weight: weight);
    if (line.width > column) {
      line = _text(words, height * column / line.width, color, _oneLine,
          rtl: rtl, weight: weight);
    }
    line.paint(canvas, Offset(x - line.width / 2, top));
    top += line.height;
  }
  const library = 150.0;
  _paintLibraryLogo(
      canvas,
      Rect.fromLTWH(x - library * _libraryRatio / 2, safe.bottom - library,
          library * _libraryRatio, library),
      AppColors.night.text);
  return recorder.endRecording().toImage(3840, 2560);
}

void main() {
  setUpAll(() async {
    WidgetsApp.debugAllowBannerOverride = false;
    await setUpScreens();
    _appIcon = await _load('assets/app_icon.png');
    _libraryLogo = await _load('tool/store/library_logo.png');
    final flutter = Platform.environment['FLUTTER_ROOT'];
    final icons = File(
            '$flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.sublistView(icons))))
        .load();
  });

  for (final (device, panels) in [
    for (final device in _devices) (device, _panels),
    (_mac, _macPanels),
  ]) {
    for (final lang in ['ar', 'en', 'es']) {
      testWidgets('${device.name} $lang', (tester) async {
        for (final (index, panel) in panels.indexed) {
          final screens = [
            for (final shot in panel.shots)
              await _capture(tester, shot, device, lang),
          ];
          await tester.runAsync(() async => _save(
              await _compose(panel, index, screens, device, lang,
                  WirdController.wirdAt(panel.shots.first.time).title),
              '${device.name}/$lang/${index + 1}-${panel.name.substring(2)}.png'));
        }
      });
    }
  }

  testWidgets('feature graphic', (tester) async {
    for (final (lang, text) in [
      ('ar', 'أذكار اليوم والليلة، كلٌّ في وقته'),
      ('en', 'Daily adhkar, each in its time'),
      ('es', 'Adhkar diarios, cada uno a su hora'),
    ]) {
      final screens = [
        for (final shot in _panels.first.shots)
          await _capture(tester, shot, _devices.first, lang),
      ];
      await tester.runAsync(() async => _save(
          await _composeFeature(screens, text, rtl: lang == 'ar'),
          'google-play/feature-graphic/$lang.png'));
    }
  });

  for (final (lang, text) in [
    ('ar', ('أذكار اليوم والليلة', 'كلٌّ في وقته')),
    ('en', ('Daily adhkar', 'Each in its time')),
    ('es', ('Adhkar diarios', 'Cada uno a su hora')),
  ]) {
    testWidgets('app-store wide $lang', (tester) async {
      final screens = [
        for (final shot in [
          ..._panels.first.shots,
          _Shot(DateTime(2026, 12, 22, 5, 53), _read('cat-001', 4)),
        ])
          await _capture(tester, shot, _devices.first, lang),
      ];
      await tester.runAsync(() async {
        final rtl = lang == 'ar';
        await _save(await _composeHeader(screens, rtl: rtl),
            'app-store/header/$lang.png');
        await _save(await _composeSearch(screens, text, rtl: rtl),
            'app-store/search-results/$lang.png');
      });
    });
  }

  // مربع كامل بلا شفافية، فمتجر Google يقص الزوايا بنفسه. النسب من أيقونة التطبيق
  // A full opaque square, as Google Play rounds the corners itself. The
  // proportions come from the app icon
  testWidgets('play icon', (tester) async {
    await tester.runAsync(() async {
      const colors = AppColors.day;
      const side = 512.0;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)
        ..drawRect(Offset.zero & const Size.square(side),
            Paint()..color = colors.background)
        ..drawRect(const Rect.fromLTWH(0, 461, side, 51),
            Paint()..color = colors.accent);
      // خلايا بعدد صحيح من البكسلات فتبقى الحواف حادة / Whole pixels, sharp edges
      const cell = 22.0;
      const left = (side - KufiLogoPainter.columns * cell) / 2;
      for (final (x, y, isAccent) in kufiLogoCells) {
        canvas.drawRect(
            Rect.fromLTWH(left + x * cell, 140 + y * cell, cell, cell),
            Paint()..color = isAccent ? colors.accent : colors.text);
      }
      final image = await recorder.endRecording().toImage(512, 512);
      // يطلب Google صيغة 32-bit / Google asks for a 32-bit PNG
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/store/google-play/icon.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(data!.buffer.asUint8List());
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
