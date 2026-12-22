import 'dart:developer' show log;

import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:flutter/material.dart' show Colors;

import '../../presentation/screens/local_notification/local_notification.dart';
import 'reader_requests.dart';

/// ما يحتاجه منطق التذكيرات من نظام الإشعارات (يُستبدل في الاختبارات)
/// What the reminder logic needs from notifications (faked in tests)
abstract interface class ReminderNotifications {
  Future<bool> isAllowed();

  /// يعيد true إن كان الإذن ممنوحاً بعد الطلب / True when granted after asking
  Future<bool> requestPermission();

  Future<void> scheduleDaily({
    required int notificationId,
    required String name,
    required int hour,
    required int minute,
    String? wirdId,
  });

  /// مرة واحدة في موعد بعينه / Once, at one moment
  Future<void> scheduleOnce({
    required int notificationId,
    required String name,
    required DateTime at,
    String? wirdId,
  });

  Future<void> cancelNotification(int notificationId);

  Future<void> cancelAllSchedules();

  Future<void> openSystemSettings();
}

class NotifyHelper implements ReminderNotifications {
  /// جدول يومي: الساعة والدقيقة فقط. تحديد السنة أو الشهر أو اليوم يجعله يعمل مرة واحدة
  /// Daily schedule: hour and minute only. Setting year/month/day makes it fire once
  static NotificationCalendar dailySchedule(int hour, int minute) =>
      NotificationCalendar(
        hour: hour,
        minute: minute,
        second: 0,
        millisecond: 0,
        repeats: true,
        allowWhileIdle: true,
      );

  @override
  Future<void> scheduleDaily({
    required int notificationId,
    required String name,
    required int hour,
    required int minute,
    String? wirdId,
  }) =>
      _scheduleReminder(
          notificationId, name, wirdId, dailySchedule(hour, minute));

  @override
  Future<void> scheduleOnce({
    required int notificationId,
    required String name,
    required DateTime at,
    String? wirdId,
  }) =>
      _scheduleReminder(
          notificationId,
          name,
          wirdId,
          NotificationCalendar.fromDate(
              date: at, allowWhileIdle: true, preciseAlarm: true));

  Future<void> _scheduleReminder(
          int id, String name, String? wirdId, NotificationCalendar schedule) =>
      AwesomeNotifications().createNotification(
        content: _content(
          id: id,
          title: 'أذكاري - مكتبة الحكمة',
          summary: 'تذكير بالأذكار',
          body: name.isEmpty ? 'حان وقت الذكر والدعاء' : name,
          payload: {
            'type': 'reminder',
            'reminder_id': '$id',
            'reminder_name': name,
            if (wirdId != null) 'wird': wirdId,
          },
        ),
        schedule: schedule,
      );

  /// عرض إشعار فوري دون جدولة، ويُتجاهل إن لم يُمنح إذن الإشعارات
  /// Show a notification now; skipped when notifications are not allowed
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? summary,
    Map<String, String?>? payload,
  }) async {
    if (!await isAllowed()) return;
    await AwesomeNotifications().createNotification(
      content: _content(
        id: id,
        title: title,
        summary: summary,
        body: body,
        payload: payload,
      ),
    );
    log('Notification shown: $title', name: 'NotifyHelper');
  }

  NotificationContent _content({
    required int id,
    required String title,
    required String body,
    String? summary,
    Map<String, String?>? payload,
  }) =>
      NotificationContent(
        id: id,
        groupKey: 'notifications_channel_ak_notification_group',
        channelKey: 'notifications_channel_ak_notification',
        actionType: ActionType.Default,
        title: title,
        summary: summary,
        body: body,
        payload: payload,
        customSound: 'resource://raw/notification',
        wakeUpScreen: true,
        badge: LocalNotificationsController.instance.unreadCount,
      );

  static Future<void> initAwesomeNotifications() async {
    await AwesomeNotifications().initialize(
      'resource://drawable/icon',
      [
        NotificationChannel(
          channelGroupKey: 'notifications_channel_ak_notification_group',
          channelKey: 'notifications_channel_ak_notification',
          channelName: 'Reminder Notifications',
          channelDescription: 'Notification channel for Reminder',
          ledColor: Colors.white,
          importance: NotificationImportance.Max,
          playSound: true,
          // Ensure the audio file exists in res/raw and is correctly named
          soundSource: 'resource://raw/notification',
        ),
      ],
      channelGroups: [
        NotificationChannelGroup(
          channelGroupKey: 'notifications_channel_ak_notification_group',
          channelGroupName: 'Reminder Notifications',
        ),
      ],
      debug: false,
    );
    log('Awesome Notifications Initialized', name: 'NotifyHelper');
  }

  Future<void> notificationBadgeListener() async {
    await AwesomeNotifications().getGlobalBadgeCounter().then((_) async {
      await AwesomeNotifications().setGlobalBadgeCounter(
        LocalNotificationsController.instance.unreadCount,
      );
    });
  }

  @override
  Future<void> cancelNotification(int notificationId) {
    log('Notification ID $notificationId was cancelled', name: 'NotifyHelper');
    return AwesomeNotifications().cancelSchedule(notificationId);
  }

  @override
  Future<void> cancelAllSchedules() =>
      AwesomeNotifications().cancelAllSchedules();

  @override
  Future<void> openSystemSettings() =>
      AwesomeNotifications().showNotificationConfigPage();

  @override
  Future<bool> isAllowed() => AwesomeNotifications().isNotificationAllowed();

  @override
  Future<bool> requestPermission() async {
    if (await isAllowed()) return true;
    await AwesomeNotifications().requestPermissionToSendNotifications();
    return isAllowed();
  }

  Future<void> setNotificationsListeners() async {
    // Only after at least the action method is set, the notification events are delivered
    await AwesomeNotifications().setListeners(
      onActionReceivedMethod: onActionReceivedMethod,
      onNotificationCreatedMethod: onNotificationCreatedMethod,
      onNotificationDisplayedMethod: onNotificationDisplayedMethod,
      onDismissActionReceivedMethod: onDismissActionReceivedMethod,
    );
  }

  /// Use this method to detect when a new notification or a schedule is created
  @pragma("vm:entry-point")
  static Future<void> onNotificationCreatedMethod(
    ReceivedNotification receivedNotification,
  ) async {
    log(
      'Notification Created: ${receivedNotification.title}',
      name: 'NotifyHelper',
    );
  }

  /// Use this method to detect every time that a new notification is displayed
  @pragma("vm:entry-point")
  static Future<void> onNotificationDisplayedMethod(
    ReceivedNotification receivedNotification,
  ) async {
    log(
      'notificationDisplayed 2: ${receivedNotification.body}',
      name: 'NotifyHelper',
    );
    // log('audioPlayer.allowsExternalPlayback : ${PrayersNotificationsCtrl.instance.state.adhanPlayer.allowsExternalPlayback}',
    //     name: 'NotifyHelper');
    // if (prayerList.contains(receivedNotification.title!) ||
    //     receivedNotification.payload?['sound_type'] == 'sound') {
    //   await PrayersNotificationsCtrl.instance
    //       .fullAthanForIos(receivedNotification);
    // }
    if (receivedNotification.payload?['sound_type'] == 'sound') {
      // playAudio(receivedNotification.id, receivedNotification.title,
      //     receivedNotification.body);
    }
  }

  /// Use this method to detect if the user dismissed a notification
  @pragma("vm:entry-point")
  static Future<void> onDismissActionReceivedMethod(
    ReceivedAction receivedAction,
  ) async {
    log('Notification Dismessed: ${receivedAction.body}', name: 'NotifyHelper');
    // notiCtrl.state.adhanPlayer.stop();
  }

  /// Use this method to detect when the user taps on a notification or action button
  @pragma("vm:entry-point")
  static Future<void> onActionReceivedMethod(
    ReceivedAction receivedAction,
  ) async {
    ReaderRequests.notificationTapped(receivedAction.payload);
  }
}
