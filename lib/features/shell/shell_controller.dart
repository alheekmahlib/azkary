import 'dart:async';

import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../core/routes/app_routes.dart';
import '../../data/content/content_repository.dart';
import '../../presentation/controllers/appearance_controller.dart';
import '../library/library_controller.dart';
import '../today/hijri_controller.dart';
import '../wird/wird_controller.dart';

/// التبويبات، والترحيب عند أول تشغيل / Tabs, and the welcome on first launch
class ShellController extends GetxController {
  static const int today = 0, library = 1, wird = 2, settings = 3;
  static const String _seenKey = 'is_first_time';

  final RxInt tab = today.obs;

  @override
  void onReady() {
    super.onReady();
    unawaited(_showWelcomeOnce());
  }

  void select(int index) {
    tab.value = index;
    AppearanceController.instance.refreshPeriod();
    HijriController.instance.refreshDay();
    WirdController.instance.refreshTime();
  }

  Future<void> _showWelcomeOnce() async {
    final box = GetStorage();
    if (box.hasData(_seenKey)) return;
    await Get.toNamed(AppRoutes.welcome);
    await box.write(_seenKey, false);
  }
}

class ShellBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(ShellController());
    Get.put(LibraryController(Get.find<ContentRepository>()));
  }
}
