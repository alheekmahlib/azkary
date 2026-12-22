import 'dart:async';

import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../core/routes/app_routes.dart';
import '../../core/services/reader_requests.dart';
import '../../data/content/content_repository.dart';
import '../../presentation/controllers/appearance_controller.dart';
import '../library/library_controller.dart';
import '../reader/reader_controller.dart';
import '../today/hijri_controller.dart';
import '../wird/wird_controller.dart';

/// التبويبات، والترحيب عند أول تشغيل / Tabs, and the welcome on first launch
class ShellController extends GetxController {
  static const int today = 0, library = 1, wird = 2, settings = 3;
  static const String _seenKey = 'is_first_time';

  final RxInt tab = today.obs;
  late final Worker _requests;

  @override
  void onReady() {
    super.onReady();
    unawaited(_showWelcomeOnce());
    _requests =
        ever(ReaderRequests.pending, (_) => unawaited(_openRequested()));
    unawaited(_openRequested());
  }

  @override
  void onClose() {
    _requests.dispose();
    super.onClose();
  }

  /// لمس التذكير أو الودجت يفتح ورده مكان أي قراءة مفتوحة، وتقدمها محفوظ
  /// Tapping a reminder or widget opens its wird in place of any open reading,
  /// whose progress is saved
  Future<void> _openRequested() async {
    final request = ReaderRequests.take();
    if (request == null) return;
    final (:id, :startId) = request;
    if (!WirdController.instance.canRead(id)) return;
    // شاشة القراءة تشترك في متحكم واحد، فلا تُفتح ثانية حتى تُغلق الأولى
    // Readers share one controller, so the open one must close first
    while (Get.isRegistered<ReaderController>()) {
      final reader = Get.find<ReaderController>();
      if (startId == null && reader.collection.id == id && !reader.showDone) {
        return;
      }
      Get.until((route) => route.isFirst);
      await reader.closed;
      // يُحذف المتحكم بعد إغلاقه مباشرة / It is unregistered right after
      await Future<void>.delayed(Duration.zero);
    }
    _refreshTime();
    await openReader(id, startId: startId);
  }

  void select(int index) {
    tab.value = index;
    _refreshTime();
  }

  void _refreshTime() {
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
