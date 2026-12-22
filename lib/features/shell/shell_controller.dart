import 'dart:async';

import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../core/theme/legacy_theme.dart';
import '../../data/content/content_repository.dart';
import '../../presentation/controllers/appearance_controller.dart';
import '../../presentation/screens/onboarding/onboarding.dart';
import '../library/library_controller.dart';

/// التبويبات، والترحيب عند أول تشغيل / Tabs, and onboarding on first launch
class ShellController extends GetxController {
  static const int today = 0, library = 1, settings = 2;

  final RxInt tab = today.obs;

  @override
  void onReady() {
    super.onReady();
    unawaited(_showOnboardingOnce());
  }

  void select(int index) {
    tab.value = index;
    AppearanceController.instance.refreshPeriod();
  }

  Future<void> _showOnboardingOnce() async {
    final box = GetStorage();
    if (box.hasData('is_first_time')) return;
    // لوحة خارج مسارات GetPage، فلا يُسجَّل متحكمها تلقائياً
    // A sheet outside GetPage routes, so its controller is registered here
    OnboardingBinding().dependencies();
    await Get.bottomSheet<void>(
      const LegacyTheme(child: OnboardingScreen()),
      isScrollControlled: true,
    );
    await Get.delete<OnboardingController>();
    await box.write('is_first_time', false);
  }
}

class ShellBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(ShellController());
    Get.put(LibraryController(Get.find<ContentRepository>()));
  }
}
