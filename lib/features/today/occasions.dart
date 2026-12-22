import 'package:hijri_date/hijri_date.dart';

import '../../data/content/content_repository.dart';
import '../../data/models/content_models.dart';

/// مناسبات لها أبواب في المحتوى / Occasions that have content to read
///
/// `titleKey` مفتاح ترجمة، والأبواب معرّفات من الحصن أو من الأدعية الجامعة.
/// `titleKey` is a translation key; ids are Hisn or collection categories.
enum Occasion {
  ramadan('occasionRamadan', ['cat-069']),
  lastTen('occasionLastTen', ['dua-qadr', 'cat-069']),
  dhulHijjah('occasionDhulHijjah', ['cat-131']),
  arafah('occasionArafah', ['cat-120', 'cat-131']),
  eidFitr('occasionEidFitr', ['cat-131']),
  eidAdha('occasionEidAdha', ['cat-131']),
  friday('occasionFriday', ['cat-108']);

  const Occasion(this.titleKey, this._categoryIds);

  final String titleKey;
  final List<String> _categoryIds;

  /// ما لم يُعتمد بعد لا يصل المحتوى، فيسقط هنا
  /// What is not approved yet is missing from the content, so it drops out
  List<DhikrCategory> categories(ContentRepository content) => [
        for (final id in _categoryIds)
          if (content.category(id) case final category?) category,
      ];

  /// مناسبات اليوم، والسنوية قبل الجمعة / Today's, yearly ones before Friday
  static List<Occasion> on(DateTime day, {int adjustment = 0}) {
    final hijri = hijriOf(day, adjustment);
    final yearly = switch ((hijri.hMonth, hijri.hDay)) {
      (9, >= 21) => lastTen,
      (9, _) => ramadan,
      (10, 1) => eidFitr,
      (12, 9) => arafah,
      (12, 10) => eidAdha,
      (12, < 9) => dhulHijjah,
      _ => null,
    };
    return [
      if (yearly != null) yearly,
      if (day.weekday == DateTime.friday) friday,
    ];
  }
}

/// التاريخ بأم القرى بعد تعديل المستخدم
/// The Umm al-Qura date, shifted by the user's adjustment
HijriDate hijriOf(DateTime day, int adjustment) =>
    HijriDate.fromDate(DateTime(day.year, day.month, day.day + adjustment));
