import 'package:flutter/widgets.dart';

/// هل طلب المستخدم من نظامه تقليل الحركة / Did the user ask for less motion
bool get reduceMotion {
  final features =
      WidgetsBinding.instance.platformDispatcher.accessibilityFeatures;
  return features.disableAnimations || features.reduceMotion;
}
