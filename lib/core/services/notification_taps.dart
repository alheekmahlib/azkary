import 'package:get/get.dart';

/// ورد لُمس تذكيره، ينتظر حتى تجهز الواجهة لفتحه
/// The wird whose reminder was tapped, waiting for the UI to open it
///
/// قد يصل اللمس قبل بناء أي شاشة حين يفتح الإشعارُ التطبيق.
/// A tap that launches the app arrives before any screen exists.
abstract final class NotificationTaps {
  static final RxnString wirdId = RxnString();

  static void received(Map<String, String?>? payload) {
    if (payload?['type'] != 'reminder') return;
    if (payload?['wird'] case final id?) wirdId.value = id;
  }

  static String? take() {
    final id = wirdId.value;
    wirdId.value = null;
    return id;
  }
}
