import 'package:adhan/adhan.dart';
import 'package:get_storage/get_storage.dart';

import '../models/place.dart';

/// المدينة وطريقة الحساب، على الجهاز وحده / City and method, on device only
class PrayerRepository {
  PrayerRepository([GetStorage? box]) : _box = box ?? GetStorage();

  static const String _placeKey = 'prayer_place';
  static const String _methodKey = 'prayer_method';
  static const String _madhabKey = 'prayer_madhab';
  static const String _offsetKey = 'prayer_place_utc_offset';

  final GetStorage _box;

  Place? get place {
    final json = _box.read<Map<dynamic, dynamic>>(_placeKey);
    return json == null ? null : Place.fromJson(json.cast<String, dynamic>());
  }

  /// فرق التوقيت حين حُدد المكان، ومنه يُعرف السفر
  /// UTC offset when the place was set; a change suggests travel
  int? get utcOffset => _box.read<int>(_offsetKey);

  Future<void> setPlace(Place place, {required int utcOffset}) async {
    await _box.write(_placeKey, place.toJson());
    await _box.write(_offsetKey, utcOffset);
  }

  /// null: المتبع في بلد المدينة / null: the usual one in the city's country
  CalculationMethod? get method =>
      CalculationMethod.values.asNameMap()[_box.read<String>(_methodKey)];

  Future<void> setMethod(CalculationMethod? value) => value == null
      ? _box.remove(_methodKey)
      : _box.write(_methodKey, value.name);

  Madhab? get madhab =>
      Madhab.values.asNameMap()[_box.read<String>(_madhabKey)];

  Future<void> setMadhab(Madhab? value) => value == null
      ? _box.remove(_madhabKey)
      : _box.write(_madhabKey, value.name);
}
