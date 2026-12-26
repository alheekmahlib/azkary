import 'package:azkary/core/services/notifications_helper.dart';

class FakeNotifications implements ReminderNotifications {
  bool allowed = true;

  /// رقم الإشعار ← وصفه / notification id -> description
  final Map<int, String> scheduled = {};

  @override
  Future<bool> isAllowed() async => allowed;

  @override
  Future<bool> requestPermission() async => allowed;

  @override
  Future<void> scheduleDaily({
    required int notificationId,
    required String name,
    required int hour,
    required int minute,
    String? wirdId,
  }) async =>
      scheduled[notificationId] = '$name@$hour:$minute';

  @override
  Future<void> cancelNotification(int notificationId) async {
    scheduled.remove(notificationId);
  }

  @override
  Future<void> cancelAllSchedules() async => scheduled.clear();

  int settingsOpened = 0;

  @override
  Future<void> openSystemSettings() async => settingsOpened++;
}
