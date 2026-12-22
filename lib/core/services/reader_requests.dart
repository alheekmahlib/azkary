import 'package:get/get.dart';

/// ما يُفتح للقراءة، ومن أي ذكر / What to open for reading, and from where
typedef ReaderRequest = ({String id, String? startId});

/// طلب قراءة من إشعار أو ودجت، ينتظر حتى تجهز الواجهة لفتحه
/// A reading asked for by a notification or a widget, waiting for the UI
///
/// قد يصل اللمس قبل بناء أي شاشة حين يفتح الإشعارُ التطبيق.
/// A tap that launches the app arrives before any screen exists.
abstract final class ReaderRequests {
  static final Rxn<ReaderRequest> pending = Rxn();

  static void open(ReaderRequest request) => pending.value = request;

  static void notificationTapped(Map<String, String?>? payload) {
    if (payload?['type'] != 'reminder') return;
    if (payload?['wird'] case final id?) open((id: id, startId: null));
  }

  static ReaderRequest? take() {
    final request = pending.value;
    pending.value = null;
    return request;
  }
}
