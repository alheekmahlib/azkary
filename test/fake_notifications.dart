import 'package:azkary/core/services/notifications_helper.dart';
import 'package:azkary/features/prayers/device_location.dart';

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

  /// ما جُدول لمرة واحدة / One-off schedules
  final Map<int, DateTime> once = {};

  /// كم مرة طُلبت الجدولة / How many schedule calls were made
  int onceCalls = 0;

  @override
  Future<void> scheduleOnce({
    required int notificationId,
    required String name,
    required DateTime at,
    String? wirdId,
  }) async {
    onceCalls++;
    once[notificationId] = at;
    scheduled[notificationId] = '$name>${wirdId ?? ''}';
  }

  @override
  Future<void> cancelNotification(int notificationId) async {
    scheduled.remove(notificationId);
    once.remove(notificationId);
  }

  @override
  Future<void> cancelAllSchedules() async => scheduled.clear();

  int settingsOpened = 0;

  @override
  Future<void> openSystemSettings() async => settingsOpened++;
}

class FakeLocation implements DeviceLocation {
  bool granted = false;
  LocationFailure? failure;
  (double, double) position = (21.42, 39.83);
  int settingsOpened = 0;

  @override
  bool get isSupported => true;

  @override
  Future<bool> isGranted() async => granted;

  @override
  Future<(double, double)> locate() async {
    if (failure case final failure?) throw LocationException(failure);
    return position;
  }

  @override
  Future<void> openSettings(LocationFailure failure) async => settingsOpened++;
}
