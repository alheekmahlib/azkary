import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/text/local_text.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/time_sheet.dart';
import '../../data/content/arabic_text.dart';
import '../../data/models/wird.dart';
import '../../presentation/controllers/reminder_controller.dart';
import '../prayers/prayer_controller.dart';
import 'dhikr_picker_screen.dart';
import 'wird_builder_controller.dart';

class WirdBuilderScreen extends GetView<WirdBuilderController> {
  const WirdBuilderScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title:
              Text((controller.original == null ? 'newWird' : 'wirdEdit').tr),
        ),
        bottomNavigationBar: BottomAction(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Obx(() {
                final error = controller.error.value;
                return error == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(bottom: Gaps.s),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            error.tr,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error),
                          ),
                        ),
                      );
              }),
              FilledButton(
                onPressed: () => _save(context),
                child: Text('saveWird'.tr),
              ),
            ],
          ),
        ),
        body: ContentWidth(
          child: Obx(() => ReorderableListView.builder(
                padding: const EdgeInsets.fromLTRB(
                    Gaps.xl, Gaps.m, Gaps.xl, Gaps.xl),
                buildDefaultDragHandles: false,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                proxyDecorator: (child, _, __) =>
                    Material(color: Colors.transparent, child: child),
                header: _Form(controller),
                footer: controller.original == null
                    ? null
                    : Padding(
                        padding: const EdgeInsets.only(top: Gaps.xl),
                        child: TextButton(
                          onPressed: () => _confirmDelete(context),
                          style: TextButton.styleFrom(
                            foregroundColor:
                                Theme.of(context).colorScheme.error,
                          ),
                          child: Text('deleteWird'.tr),
                        ),
                      ),
                itemCount: controller.items.length,
                onReorderItem: controller.move,
                itemBuilder: (_, i) => _ItemRow(
                  key: ValueKey(controller.items[i].id),
                  controller: controller,
                  index: i,
                ),
              )),
        ),
      );

  Future<void> _save(BuildContext context) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final wird = await controller.save();
    if (wird == null) return;
    navigator.pop();
    if (ReminderController.instance.forWird(wird.id) != null &&
        !ReminderController.instance.isAllowed.value) {
      messenger
          .showSnackBar(SnackBar(content: Text('wirdSavedWithoutReminder'.tr)));
    }
  }

  Future<void> _confirmDelete(BuildContext context) {
    final navigator = Navigator.of(context);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
              Gaps.xl, Gaps.m, Gaps.m, Gaps.l),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SheetHeader('deleteWirdTitle'
                  .trParams({'name': controller.original!.title})),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: Gaps.m),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('deleteWirdHint'.tr),
                    const SizedBox(height: Gaps.l),
                    FilledButton(
                      onPressed: () async {
                        Navigator.pop(sheet);
                        await controller.delete();
                        navigator.pop();
                      },
                      child: Text('deleteWird'.tr),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Form extends StatelessWidget {
  const _Form(this.c);

  final WirdBuilderController c;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('wirdName'.tr, style: context.texts.bodySmall),
          const SizedBox(height: Gaps.s),
          Semantics(
            label: 'wirdName'.tr,
            child: TextField(
              controller: c.name,
              maxLength: WirdBuilderController.maxName,
              textInputAction: TextInputAction.done,
              onChanged: (_) => c.error.value = null,
              style: context.texts.titleLarge!.copyWith(
                fontWeight: FontWeight.w400,
                fontVariations: const [FontVariation('wght', 400)],
              ),
              cursorColor: context.colors.accent,
              decoration: fieldDecoration(context, hint: 'wirdNameHint'.tr),
            ),
          ),
          const SizedBox(height: Gaps.xl),
          Text('wirdTime'.tr, style: context.texts.bodySmall),
          const SizedBox(height: Gaps.s),
          _TimeChoices(c),
          const SizedBox(height: Gaps.xl),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Obx(() => Text(
                    c.items.isEmpty
                        ? 'wirdNoItems'.tr
                        : c.items.length < 2
                            ? counted('dhikr', c.items.length)
                            : 'wirdReorder'.trParams(
                                {'count': counted('dhikr', c.items.length)}),
                    style: context.texts.bodySmall,
                  )),
              AddButton(
                label: 'addDhikr'.tr,
                onPressed: () async {
                  final picked = await Navigator.of(context).push(
                    MaterialPageRoute<List<WirdItem>>(
                      fullscreenDialog: true,
                      builder: (_) => DhikrPickerScreen(
                        present: {for (final item in c.items) item.id},
                      ),
                    ),
                  );
                  if (picked != null) c.add(picked);
                },
              ),
            ],
          ),
          const SizedBox(height: Gaps.xs),
        ],
      );
}

class _TimeChoices extends StatelessWidget {
  const _TimeChoices(this.c);

  final WirdBuilderController c;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          // أربعة في الصف، وتقل حين يكبر الخط / Four a row, fewer when enlarged
          final scale = MediaQuery.textScalerOf(context).scale(15) / 15;
          final columns = scale > 1.6 ? 2 : (scale > 1.2 ? 3 : 4);
          final width = (box.maxWidth - Gaps.s * (columns - 1)) / columns - .01;
          return Obx(() => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: Gaps.s,
                    runSpacing: Gaps.s,
                    children: [
                      for (final time in WirdTime.values)
                        SizedBox(
                          width: width,
                          child: _TimeChoice(
                            label: time.label,
                            selected: c.time.value == time,
                            onTap: () => _pick(context, time),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: Gaps.s),
                  Text(_explain(context), style: context.texts.bodySmall),
                ],
              ));
        },
      );

  Future<void> _pick(BuildContext context, WirdTime time) async {
    FocusScope.of(context).unfocus();
    if (time == WirdTime.fixed) {
      final picked = await pickTime(context, c.fixedTime.value);
      if (picked == null) return;
      c.fixedTime.value = picked;
    }
    c.time.value = time;
  }

  String _explain(BuildContext context) => switch (c.time.value) {
        WirdTime.fixed => 'wirdTimeFixed'
            .trParams({'time': timeLabel(context, c.fixedTime.value)}),
        WirdTime.none => 'wirdTimeNone'.tr,
        final prayer => (PrayerController.instance.place.value == null
                ? 'wirdTimePrayer'
                : 'wirdTimeAfterPrayer')
            .trParams({'prayer': prayer.label}),
      };
}

class _TimeChoice extends StatelessWidget {
  const _TimeChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: Material(
        color: selected ? colors.accent : colors.surface,
        borderRadius: BorderRadius.circular(4),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: Gaps.touch),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(Gaps.xs),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: context.texts.bodyLarge!.copyWith(
                fontSize: 15,
                color: selected ? colors.onAccent : colors.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({super.key, required this.controller, required this.index});

  final WirdBuilderController controller;
  final int index;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final item = controller.items[index];
    final reading = controller.reading(item);
    Widget button(IconData icon, String tooltip, VoidCallback? onTap) =>
        IconButton(
          tooltip: tooltip,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 44, height: 48),
          onPressed: onTap,
          icon: Icon(icon, size: 20),
        );
    final isLast = item.repeat == 1;
    return Padding(
      padding: const EdgeInsets.only(bottom: Gaps.s),
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            ReorderableDragStartListener(
              index: index,
              child: SizedBox(
                width: 40,
                height: 64,
                child: Icon(Icons.drag_indicator, color: colors.muted),
              ),
            ),
            Expanded(
              child: Text(
                // بلا الاستعاذة والبسملة لتتمايز الصفوف
                // Without the opening formulas, so rows can be told apart
                ArabicText.opening(reading?.text ?? '', words: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.rtl,
                style: ReadingFonts.style(
                  size: 18,
                  color: colors.text,
                  quranFont: reading?.quranFont ?? false,
                ),
              ),
            ),
            // عند المرة الواحدة يصير الإنقاص حذفاً / At one, less means remove
            button(
              isLast ? Icons.close : Icons.remove,
              (isLast ? 'removeDhikr' : 'fewerTimes').tr,
              () => isLast
                  ? controller.removeAt(index)
                  : controller.setRepeat(index, item.repeat - 1),
            ),
            _RepeatField(controller: controller, index: index),
            button(
              Icons.add,
              'moreTimes'.tr,
              () => controller.setRepeat(index, item.repeat + 1),
            ),
          ],
        ),
      ),
    );
  }
}

/// عدد التكرار، ويُلمس ليُكتب مباشرة / Repeat count; tap to type it
class _RepeatField extends StatelessWidget {
  const _RepeatField({required this.controller, required this.index});

  final WirdBuilderController controller;
  final int index;

  @override
  Widget build(BuildContext context) {
    final repeat = controller.items[index].repeat;
    return Semantics(
      button: true,
      label: counted('times', repeat),
      excludeSemantics: true,
      child: InkWell(
        onTap: () => _type(context, repeat),
        child: Container(
          constraints: const BoxConstraints(minWidth: 32, minHeight: 48),
          alignment: Alignment.center,
          child: Text(localDigits(repeat)),
        ),
      ),
    );
  }

  Future<void> _type(BuildContext context, int repeat) async {
    final value = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _RepeatSheet(repeat),
    );
    if (value != null) controller.setRepeat(index, value);
  }
}

class _RepeatSheet extends StatefulWidget {
  const _RepeatSheet(this.initial);

  final int initial;

  @override
  State<_RepeatSheet> createState() => _RepeatSheetState();
}

class _RepeatSheetState extends State<_RepeatSheet> {
  late final TextEditingController _field = TextEditingController(
      text: '${widget.initial}')
    ..selection =
        TextSelection(baseOffset: 0, extentOffset: '${widget.initial}'.length);

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  /// لوحة المفاتيح العربية تكتب أرقاماً عربية / Arabic keyboards type ٠-٩
  void _submit() {
    final latin = _field.text.replaceAllMapped(
        RegExp('[٠-٩]'), (m) => '${m[0]!.codeUnitAt(0) - 0x0660}');
    Navigator.pop(context, int.tryParse(latin));
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(Gaps.xl, Gaps.m, Gaps.m,
              Gaps.l + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SheetHeader('repeatCount'.tr),
              Padding(
                padding:
                    const EdgeInsetsDirectional.only(top: Gaps.s, end: Gaps.m),
                child: Column(
                  children: [
                    TextField(
                      controller: _field,
                      autofocus: true,
                      maxLength: 4,
                      keyboardType: TextInputType.number,
                      onSubmitted: (_) => _submit(),
                      style: context.texts.titleLarge,
                      cursorColor: context.colors.accent,
                      decoration: fieldDecoration(context)
                          .copyWith(fillColor: context.colors.background),
                    ),
                    const SizedBox(height: Gaps.m),
                    FilledButton(onPressed: _submit, child: Text('done'.tr)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
