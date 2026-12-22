import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/models/wird.dart';
import '../../data/storage/wird_repository.dart';
import '../../presentation/controllers/reminder_controller.dart';
import '../../presentation/controllers/reminder_model.dart';
import '../prayers/prayer_controller.dart';
import '../reader/reading_session.dart';
import 'wird_controller.dart';

/// تركيب ورد جديد أو تعديل قائم / Building a wird, or editing one
class WirdBuilderController extends GetxController {
  WirdBuilderController(this.original);

  static const int maxName = 40;

  final Wird? original;

  late final TextEditingController name =
      TextEditingController(text: original?.title);
  late final Rx<WirdTime> time = (original?.time ?? WirdTime.none).obs;
  late final RxList<WirdItem> items = [...?original?.items].obs;
  late final Rx<TimeOfDay> fixedTime = Rx(_reminderTime ?? TimeOfDay.now());

  /// ما ينقص عند محاولة الحفظ / What is missing when saving was tried
  final RxnString error = RxnString();

  TimeOfDay? get _reminderTime => original == null
      ? null
      : ReminderController.instance.forWird(original!.id)?.time;

  @override
  void onClose() {
    name.dispose();
    super.onClose();
  }

  ReadingItem? reading(WirdItem item) => WirdController.instance.itemOf(item);

  void add(Iterable<WirdItem> picked) {
    final present = {for (final item in items) item.id};
    items.addAll(picked.where((item) => present.add(item.id)));
    error.value = null;
  }

  void setRepeat(int index, int repeat) =>
      items[index] = items[index].withRepeat(repeat);

  void removeAt(int index) => items.removeAt(index);

  void move(int from, int to) => items.insert(to, items.removeAt(from));

  Future<Wird?> save() async {
    final title = name.text.trim();
    error.value = title.isEmpty
        ? 'wirdNeedsName'
        : items.isEmpty
            ? 'wirdNeedsItems'
            : null;
    if (error.value != null) return null;
    final wird = await WirdController.instance.save(
      id: original?.id,
      name: title,
      time: time.value,
      items: items.toList(),
    );
    await _syncReminder(wird);
    return wird;
  }

  /// الوقت الثابت يذكّر دائماً، والصلاة حين تُعرف مدينة المستخدم
  /// A set time always reminds; a prayer does once the city is known
  Future<void> _syncReminder(Wird wird) async {
    final reminders = ReminderController.instance;
    final existing = reminders.forWird(wird.id);
    final isFixed = wird.time == WirdTime.fixed;
    final canRemind = isFixed ||
        wird.time.isPrayer && PrayerController.instance.place.value != null;
    if (!canRemind) {
      if (existing != null) await reminders.delete(existing);
      return;
    }
    final time = isFixed ? fixedTime.value : null;
    final reminder = await reminders.ensureForWird(wird, time: time);
    await reminders.edit(
      reminder,
      name: wird.title,
      time: time,
      prayers: isFixed ? const [] : [wird.time],
      // كان بوقت ثابت فصار بعد صلاة / It had a set time and now has a prayer
      offset: !isFixed && (existing?.prayers.isEmpty ?? false)
          ? WirdReminder.of(wird)?.offset
          : null,
    );
    if (existing == null) await reminders.enable(reminder);
  }

  Future<void> delete() async {
    final wird = original!;
    final reminder = ReminderController.instance.forWird(wird.id);
    if (reminder != null) await ReminderController.instance.delete(reminder);
    await WirdController.instance.delete(wird);
  }
}

class WirdBuilderBinding extends Bindings {
  @override
  void dependencies() {
    final id = Get.parameters['id'] ?? '';
    Get.put(WirdBuilderController(Get.find<WirdRepository>().find(id)));
  }
}
