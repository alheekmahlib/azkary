import 'dart:math';

import 'package:adhan/adhan.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../content/arabic_text.dart';
import '../models/place.dart';

/// بلد وما يتبعه في الحساب / A country and its usual calculation
class Country {
  const Country(this._names, this.method, this.madhab);

  final Map<String, String> _names;
  final CalculationMethod method;
  final Madhab madhab;

  String get title => _names[Get.locale?.languageCode] ?? _names['ar']!;
}

class City {
  City(this.name, this.arabicName, this.country, this.latitude, this.longitude,
      String spelling)
      : _keys = [
          for (final text in [name, arabicName, spelling])
            if (text.isNotEmpty) CityRepository.normalize(text),
        ];

  final String name;
  final String arabicName;
  final Country country;
  final double latitude;
  final double longitude;
  final List<String> _keys;

  Place toPlace() => _place(latitude, longitude);

  Place _place(double latitude, double longitude, {bool isDevice = false}) =>
      Place(
        name: name,
        arabicName: arabicName,
        latitude: latitude,
        longitude: longitude,
        method: country.method,
        madhab: country.madhab,
        isDevice: isDevice,
      );
}

/// مدن العالم محفوظة في التطبيق، فلا يُرسل الموقع ولا اسم المدينة
/// World cities ship with the app, so no location or query leaves the device
///
/// البيانات من GeoNames، ويبنيها `tool/build_cities.py`.
/// Data from GeoNames, built by `tool/build_cities.py`.
class CityRepository {
  CityRepository.parse(String cities, String countries) {
    final byCode = {
      for (final [code, ar, en, es, method, madhab] in _rows(countries))
        code: Country(
          {'ar': ar, 'en': en, 'es': es},
          CalculationMethod.values.byName(method),
          Madhab.values.byName(madhab),
        ),
    };
    _cities = [
      for (final [name, ar, code, lat, lng, spelling] in _rows(cities))
        City(name, ar, byCode[code]!, double.parse(lat), double.parse(lng),
            spelling),
    ];
  }

  static Future<CityRepository> load() async => CityRepository.parse(
        await rootBundle.loadString('assets/geo/cities.tsv', cache: false),
        await rootBundle.loadString('assets/geo/countries.tsv', cache: false),
      );

  static const int maxResults = 40;

  /// أبعد من هذا لا يصدق اسم أقرب مدينة / Beyond this, no city name fits
  static const double _maxNamedKm = 150;

  /// من الأكثر سكاناً إلى الأقل / Largest population first
  late final List<City> _cities;

  static Iterable<List<String>> _rows(String text) => [
        for (final line in text.split('\n'))
          if (line.isNotEmpty) line.split('\t'),
      ];

  static final RegExp _arabic = RegExp('[\u0621-\u064a]');
  static final RegExp _separators = RegExp(r"[\s\-'’‘.,]+");

  static String normalize(String text) => _arabic.hasMatch(text)
      ? ArabicText.normalize(text)
      : text.toLowerCase().replaceAll(_separators, ' ').trim();

  /// ما يبدأ بالكلمة قبل ما يحويها، مع «ال» أو دونها
  /// Names starting with the query first, with or without the Arabic article
  List<City> search(String query) {
    final phrase = normalize(query);
    if (phrase.length < 2) return const [];
    final starts = <City>[], contains = <City>[];
    for (final city in _cities) {
      if (city._keys.any((k) => k.startsWith(phrase) || k == 'ال$phrase')) {
        starts.add(city);
      } else if (city._keys
          .any((k) => k.contains(' $phrase') || k.startsWith('ال$phrase'))) {
        contains.add(city);
      }
    }
    return [...starts, ...contains].take(maxResults).toList();
  }

  /// موقع الجهاز باسم أقرب مدينة / The device's position, named by its city
  Place nearest(double latitude, double longitude) {
    City? best;
    var bestKm = double.infinity;
    for (final city in _cities) {
      final km = _distance(latitude, longitude, city.latitude, city.longitude);
      if (km < bestKm) {
        best = city;
        bestKm = km;
      }
    }
    // تقريب إلى كيلومتر يكفي المواقيت، ولا يُحفظ موضع أدق
    // A kilometre is enough for prayer times; nothing finer is stored
    final lat = _round(latitude), lng = _round(longitude);
    final place = best!._place(lat, lng, isDevice: true);
    if (bestKm <= _maxNamedKm) return place;
    return Place(
      name: '',
      arabicName: '',
      latitude: lat,
      longitude: lng,
      method: place.method,
      madhab: place.madhab,
      isDevice: true,
    );
  }

  static double _round(double degrees) => (degrees * 100).round() / 100;

  static double _distance(double lat1, double lng1, double lat2, double lng2) {
    const radius = 6371.0, degree = pi / 180;
    final a = pow(sin((lat2 - lat1) * degree / 2), 2) +
        cos(lat1 * degree) *
            cos(lat2 * degree) *
            pow(sin((lng2 - lng1) * degree / 2), 2);
    return 2 * radius * asin(min(1, sqrt(a)));
  }
}
