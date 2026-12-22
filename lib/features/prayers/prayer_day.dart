import 'package:adhan/adhan.dart';

import '../../core/time/day_clock.dart';
import '../../data/models/place.dart';
import '../../data/models/wird.dart';

/// مواقيت يوم واحد بتوقيت الجهاز / One day's prayer times in device time
class PrayerDay {
  const PrayerDay({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  /// null حين لا تشرق الشمس أو لا تغرب، قرب القطبين
  /// Null when the sun does not rise or set, near the poles
  static PrayerDay? calculate(
    DateTime day, {
    required Place place,
    required CalculationMethod method,
    required Madhab madhab,
    bool isRamadan = false,
  }) {
    final parameters = method.getParameters()..madhab = madhab;
    // تقويم أم القرى يؤخر العشاء نصف ساعة في رمضان
    // Umm al-Qura delays Isha by half an hour in Ramadan
    if (isRamadan && method == CalculationMethod.umm_al_qura) {
      parameters.adjustments.isha = 30;
    }
    try {
      final times = PrayerTimes(
        Coordinates(place.latitude, place.longitude),
        DateComponents(day.year, day.month, day.day),
        parameters,
      );
      final result = PrayerDay(
        fajr: times.fajr,
        sunrise: times.sunrise,
        dhuhr: times.dhuhr,
        asr: times.asr,
        maghrib: times.maghrib,
        isha: times.isha,
      );
      return result._isOrdered ? result : null;
    } catch (_) {
      // الحزمة ترمي خطأ حين لا يكون للشمس شروق / Thrown when no sunrise exists
      return null;
    }
  }

  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;

  bool get _isOrdered =>
      fajr.isBefore(sunrise) &&
      sunrise.isBefore(dhuhr) &&
      dhuhr.isBefore(asr) &&
      asr.isBefore(maghrib) &&
      maghrib.isBefore(isha);

  DateTime? of(WirdTime time) => switch (time) {
        WirdTime.fajr => fajr,
        WirdTime.dhuhr => dhuhr,
        WirdTime.asr => asr,
        WirdTime.maghrib => maghrib,
        WirdTime.isha => isha,
        WirdTime.fixed || WirdTime.none => null,
      };

  /// حدود أقسام اليوم، أو null إن كانت المدينة في توقيت بعيد عن الجهاز
  /// Day-part bounds; null when the city's time is far from the device's
  DayBounds? boundsFor(DateTime day) =>
      fajr.day != day.day || maghrib.day != day.day
          ? null
          : (
              fajr: fajr,
              sunrise: sunrise,
              asr: asr,
              maghrib: maghrib,
              isha: isha,
            );
}
