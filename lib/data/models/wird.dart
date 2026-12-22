import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// متى يُقرأ الورد / When a wird is read
///
/// اسم القيمة محفوظ في التخزين، فلا يُغيّر / Names are stored; do not rename.
enum WirdTime {
  fajr,
  dhuhr,
  asr,
  maghrib,
  isha,
  fixed,
  none;

  bool get isPrayer => index <= isha.index;

  /// «الفجر» / The prayer or option name
  String get label => 'wirdTime_$name'.tr;
}

/// ذكر في ورد مخصص بتكراره / A dhikr in a custom wird with its repeat
@immutable
class WirdItem {
  const WirdItem(this.id, {required this.repeat, this.categoryId});

  factory WirdItem.fromJson(Map<String, dynamic> json) => WirdItem(
        json['id'] as String,
        repeat: json['repeat'] as int,
        categoryId: json['category'] as String?,
      );

  static const int maxRepeat = 1000;

  final String id;
  final int repeat;

  /// الباب الذي أُخذ منه، ليبقى فضله ومصدره / Where its virtue comes from
  final String? categoryId;

  WirdItem withRepeat(int value) => WirdItem(
        id,
        repeat: value.clamp(1, maxRepeat),
        categoryId: categoryId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'repeat': repeat,
        if (categoryId != null) 'category': categoryId,
      };
}

/// ورد يومي: من الحصن، أو ركّبه المستخدم / A daily wird, built in or custom
@immutable
class Wird {
  const Wird({
    required this.id,
    required String name,
    required this.time,
    this.items = const [],
  }) : _name = name;

  factory Wird.fromJson(Map<String, dynamic> json) => Wird(
        id: json['id'] as String,
        name: json['name'] as String,
        time: WirdTime.values.asNameMap()[json['time']] ?? WirdTime.none,
        items: [
          for (final item in json['items'] as List)
            WirdItem.fromJson((item as Map).cast<String, dynamic>()),
        ],
      );

  static const String customPrefix = 'wird-';

  static const Wird morning =
      Wird(id: 'cat-001', name: 'wirdMorning', time: WirdTime.fajr);
  static const Wird afterPrayer =
      Wird(id: 'cat-027', name: 'wirdAfterPrayer', time: WirdTime.none);
  static const Wird evening =
      Wird(id: 'cat-002', name: 'wirdEvening', time: WirdTime.asr);
  static const Wird sleep =
      Wird(id: 'cat-029', name: 'wirdSleep', time: WirdTime.isha);

  /// الأربعة التي يمثلها كل يوم في التقويم / The calendar's four squares
  static const List<Wird> daily = [morning, afterPrayer, evening, sleep];

  /// معرّف ما يُقرأ في شاشة القراءة / Id the reader opens
  final String id;
  final String _name;
  final WirdTime time;

  /// فارغة لأوراد الحصن / Empty for the built-in ones
  final List<WirdItem> items;

  bool get isCustom => id.startsWith(customPrefix);

  String get title => isCustom ? _name : _name.tr;

  /// «الصباح» / Short name for the statistics
  String get shortTitle => isCustom ? _name : '${_name}Short'.tr;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': _name,
        'time': time.name,
        'items': [for (final item in items) item.toJson()],
      };
}
