import 'dart:io';

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

enum LocationFailure {
  /// رُفض هذه المرة / Refused this time
  denied,

  /// لا يُسأل مرة أخرى إلا من إعدادات الجهاز / Only settings can allow it now
  blocked,

  /// الموقع مغلق في الجهاز كله / Location is off on the device
  off,
  unavailable,
}

class LocationException implements Exception {
  const LocationException(this.failure);

  final LocationFailure failure;
}

/// موقع الجهاز التقريبي (يُستبدل في الاختبارات)
/// The device's approximate location (faked in tests)
abstract interface class DeviceLocation {
  bool get isSupported;

  /// هل مُنح الإذن من قبل؟ لا يسأل المستخدم / Already granted? Never asks
  Future<bool> isGranted();

  /// يسأل عن الإذن عند الحاجة / Asks for permission when needed
  Future<(double latitude, double longitude)> locate();

  Future<void> openSettings(LocationFailure failure);
}

class PlatformLocation implements DeviceLocation {
  const PlatformLocation();

  static const MethodChannel _channel =
      MethodChannel('com.alheekmah.azkaryapp/location');
  static const Duration _timeout = Duration(seconds: 20);

  @override
  bool get isSupported => Platform.isAndroid || Platform.isIOS;

  static bool _allows(LocationPermission permission) =>
      permission == LocationPermission.whileInUse ||
      permission == LocationPermission.always;

  @override
  Future<bool> isGranted() async =>
      isSupported && _allows(await Geolocator.checkPermission());

  @override
  Future<(double, double)> locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const LocationException(LocationFailure.off);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!_allows(permission)) {
        throw LocationException(permission == LocationPermission.deniedForever
            ? LocationFailure.blocked
            : LocationFailure.denied);
      }
      return Platform.isAndroid ? await _android() : await _apple();
    } on LocationException {
      rethrow;
    } catch (_) {
      throw const LocationException(LocationFailure.unavailable);
    }
  }

  /// من نظام أندرويد نفسه لا من خدمات غوغل، فيعمل على أجهزة هواوي أيضاً
  /// From Android itself, not Google services, so Huawei devices work too
  static Future<(double, double)> _android() async {
    final position = await _channel
        .invokeListMethod<double>('approximate')
        .timeout(_timeout);
    if (position case [final latitude, final longitude]) {
      return (latitude, longitude);
    }
    throw const LocationException(LocationFailure.unavailable);
  }

  static Future<(double, double)> _apple() async {
    final last = await Geolocator.getLastKnownPosition();
    if (last != null &&
        DateTime.now().difference(last.timestamp) < const Duration(hours: 1)) {
      return (last.latitude, last.longitude);
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: _timeout,
      ),
    );
    return (position.latitude, position.longitude);
  }

  @override
  Future<void> openSettings(LocationFailure failure) =>
      failure == LocationFailure.off
          ? Geolocator.openLocationSettings()
          : Geolocator.openAppSettings();
}
