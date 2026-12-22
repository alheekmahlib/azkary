import UIKit
import Flutter
// awesome_notifications
import awesome_notifications
import IosAwnCore

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var notifications: AwesomeNotifications?
  /// لمسة وصلت قبل جاهزية الإضافات، حين يفتح الإشعارُ التطبيق
  /// A tap that came before the plugins were ready, when it launched the app
  private var pendingTap: (response: UNNotificationResponse, done: () -> Void)?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
      // awsome_notifications
      // This function registers the desired plugins to be used within a notification background action
        SwiftAwesomeNotificationsPlugin.setPluginRegistrantCallback { registry in
            SwiftAwesomeNotificationsPlugin.register(
              with: registry.registrar(forPlugin: "io.flutter.plugins.awesomenotifications.AwesomeNotificationsPlugin")!)
        }
      // awsome_notifications
    if #available(iOS 10.0, *) {
       UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // مع دورة حياة المشاهد تُسجَّل الإضافات بعد إنشاء المحرك
  // With the scene life cycle, plugins register once the engine exists
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    attachNotifications()
  }

  /// تستلم الإضافة الإشعارات عند اكتمال الإقلاع، وقد فات قبل تسجيلها هنا
  /// The plugin takes over notifications when launching finishes, which has
  /// already happened by the time it registers here
  private func attachNotifications() {
    guard notifications == nil else { return }
    let receiver = AwesomeNotifications()
    receiver.didFinishLaunch(UIApplication.shared)
    notifications = receiver
    if let tap = pendingTap {
      pendingTap = nil
      receiver.userNotificationCenter(
        .current(), didReceive: tap.response, withCompletionHandler: tap.done)
    }
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    if let notifications {
      notifications.userNotificationCenter(
        center, didReceive: response, withCompletionHandler: completionHandler)
    } else {
      pendingTap = (response, completionHandler)
    }
  }
}
