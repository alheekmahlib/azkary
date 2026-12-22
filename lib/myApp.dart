import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'core/routes/app_pages.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'core/translations/app_translations.dart';
import 'presentation/controllers/appearance_controller.dart';
import 'presentation/controllers/azkary_controller.dart';

/// مفتاح التنقّل العام لـ GetMaterialApp / Global navigator key
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // تُنشأ مرة واحدة حتى لا تُعاد طبقة التنبيهات مع كل بناء
  // Created once so the toast layer is not rebuilt with every build
  static final TransitionBuilder _toastBuilder = BotToastInit();

  /// أيقونات شريط الحالة تتباين مع خلفية الشاشة / Status icons contrast the page
  static SystemUiOverlayStyle _overlayStyle(BuildContext context) {
    final background = Theme.of(context).scaffoldBackgroundColor;
    final base =
        ThemeData.estimateBrightnessForColor(background) == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark;
    return base.copyWith(statusBarColor: Colors.transparent);
  }

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(360, 690),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return Obx(() {
          return GetMaterialApp(
            navigatorKey: navigatorKey,
            debugShowCheckedModeBanner: false,
            title: 'Azkary',
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('ar', 'AE'),
              Locale('en'),
              Locale('es'),
            ],
            // locale يُدار بالكامل عبر Get.updateLocale في AzkaryController.changeLocale
            // locale is fully managed via Get.updateLocale in changeLocale
            locale: AzkaryController.instance.initialLang.value,
            // مصدر الترجمات لـ '.tr' و '.trParams' — مهاجَر من ARB/gen-l10n
            translations: AppTranslations(),
            // اللغة الاحتياطية إذا لم توجد ترجمة لمفتاح في اللغة الحالية
            fallbackLocale: const Locale('ar', 'AE'),
            theme: AppTheme.of(AppearanceController.instance.period.value),
            builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
              value: _overlayStyle(context),
              child: _toastBuilder(context, child),
            ),
            navigatorObservers: [BotToastNavigatorObserver()],
            initialRoute: AppRoutes.home,
            getPages: AppPages.pages,
          );
        });
      },
    );
  }
}
