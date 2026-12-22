import '../today/occasions.dart';

/// أيام الشهر الهجري الجاري، بتعديل المستخدم
/// The days of the current Hijri month, with the user's shift
class HijriMonth {
  HijriMonth._(this.month, this.year, this.days, this.todayIndex);

  factory HijriMonth.around(DateTime today, int adjustment) {
    final hijri = hijriOf(today, adjustment);
    DateTime at(int offset) =>
        DateTime(today.year, today.month, today.day + offset);
    final before = hijri.hDay - 1;
    var after = 1;
    while (hijriOf(at(after), adjustment).hMonth == hijri.hMonth) {
      after++;
    }
    return HijriMonth._(
      hijri.hMonth,
      hijri.hYear,
      [for (var i = -before; i < after; i++) at(i)],
      before,
    );
  }

  final int month;
  final int year;
  final List<DateTime> days;
  final int todayIndex;

  /// خانات فارغة قبل أول الشهر والأسبوع يبدأ بالأحد
  /// Blank cells before the first day; weeks start on Sunday
  int get leadingBlanks => days.first.weekday % 7;

  Iterable<DateTime> get past => days.take(todayIndex + 1);
}
