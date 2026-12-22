import 'package:adhan/adhan.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

/// مكان تُحسب له المواقيت، ومعه المتبع في بلده
/// Where prayer times are calculated, with its country's usual method
@immutable
class Place {
  const Place({
    required this.name,
    required this.arabicName,
    required this.latitude,
    required this.longitude,
    required this.method,
    required this.madhab,
    this.isDevice = false,
  });

  factory Place.fromJson(Map<String, dynamic> json) => Place(
        name: json['name'] as String,
        arabicName: json['ar'] as String,
        latitude: (json['lat'] as num).toDouble(),
        longitude: (json['lng'] as num).toDouble(),
        method: CalculationMethod.values.asNameMap()[json['method']] ??
            CalculationMethod.muslim_world_league,
        madhab: Madhab.values.asNameMap()[json['madhab']] ?? Madhab.shafi,
        isDevice: json['device'] as bool? ?? false,
      );

  /// فارغ إن كان الموقع بعيداً عن كل مدينة / Empty far from every city
  final String name;
  final String arabicName;
  final double latitude;
  final double longitude;
  final CalculationMethod method;
  final Madhab madhab;

  /// من موقع الجهاز لا من القائمة / From the device rather than the list
  final bool isDevice;

  String get title {
    if (name.isEmpty) return 'currentLocation'.tr;
    final isArabic = Get.locale?.languageCode == 'ar';
    return isArabic && arabicName.isNotEmpty ? arabicName : name;
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'ar': arabicName,
        'lat': latitude,
        'lng': longitude,
        'method': method.name,
        'madhab': madhab.name,
        'device': isDevice,
      };
}
