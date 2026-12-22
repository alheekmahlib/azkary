import 'package:get/get.dart';

/// أرقام عربية في الواجهة العربية / Arabic digits in the Arabic UI
String localDigits(Object value) {
  final text = '$value';
  if (Get.locale?.languageCode != 'ar') return text;
  return text.replaceAllMapped(
    RegExp('[0-9]'),
    (m) => String.fromCharCode(0x0660 + m[0]!.codeUnitAt(0) - 0x30),
  );
}

/// العدد مع معدوده بصيغته الصحيحة / A count with its noun in the right form
String counted(String key, int count) {
  final form = switch (count) {
    1 => 'one',
    2 => 'two',
    _ when count % 100 >= 3 && count % 100 <= 10 => 'few',
    _ => 'many',
  };
  return '${key}_$form'.trParams({'count': localDigits(count)});
}
