/// نطاقات أرقام الإشعارات: نطاق مستقل لكل نوع حتى لا يلغي أحدها الآخر
/// Notification id ranges: one per kind so none overwrites another
///
/// الأرقام دون [_reminderBase] تركتها الإصدارات حتى 1.0.13.
/// Ids below [_reminderBase] were used by releases up to 1.0.13.
abstract final class NotificationIds {
  static const int _span = 1000000;
  static const int _reminderBase = 1 * _span;
  static const int _postBase = 2 * _span;
  static const int _replyBase = 3 * _span;
  static const int _prayerBase = 4 * _span;

  static int reminder(int reminderId) => _reminderBase + reminderId % _span;

  /// تذكير مع الصلاة بترتيبه بين المواعيد القادمة
  /// A prayer reminder by its place among the coming ones
  static int prayer(int slot) => _prayerBase + slot;

  /// يدعو إلى فتح التطبيق لتجديد الجدول / Invites the user to renew
  static const int renewal = _prayerBase + _span - 1;

  static int post(int postId) => _postBase + postId % _span;

  static int feedbackReply(String replyId) =>
      _replyBase + replyId.hashCode % _span;
}
