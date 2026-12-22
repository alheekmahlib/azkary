import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../text/local_text.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import 'kufi_logo.dart';

/// يوسّط المحتوى ويحد عرضه على الشاشات العريضة
/// Centres content and caps its width on wide screens
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child}) : _heightFactor = null;

  /// بارتفاع محتواه، لما يثبت أسفل الشاشة / As tall as its child
  const ContentWidth.shrink({super.key, required this.child})
      : _heightFactor = 1;

  final Widget child;
  final double? _heightFactor;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        heightFactor: _heightFactor,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: Gaps.maxContent),
          child: child,
        ),
      );
}

/// عنوان قسم صغير / Small section heading
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Padding(
          padding: const EdgeInsets.only(top: Gaps.xl, bottom: Gaps.xs),
          child: Text(text, style: context.texts.bodySmall),
        ),
      );
}

/// سطر يُلمس في قائمة / Tappable list row
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.value,
    this.chevron = false,
    this.onTap,
    this.divider = true,
    this.minHeight = 56,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? trailing;

  /// قيمة خافتة في آخر السطر / Muted value at the row's end
  final String? value;

  /// سهم يدل على أن السطر يفتح شيئاً / Shows that the row opens something
  final bool chevron;
  final VoidCallback? onTap;
  final bool divider;
  final double minHeight;

  @override
  Widget build(BuildContext context) => Semantics(
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: minHeight),
          padding: const EdgeInsets.symmetric(vertical: Gaps.s),
          decoration: divider
              ? BoxDecoration(
                  border:
                      Border(bottom: BorderSide(color: context.colors.line)),
                )
              : null,
          child: LayoutBuilder(
            builder: (context, box) => Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [title, if (subtitle != null) subtitle!],
                ),
              ),
              if (value case final value?) ...[
                const SizedBox(width: Gaps.m),
                // للقيمة ما تحتاجه حتى نصف السطر، وللعنوان الباقي كله
                // The value takes what it needs, up to half; the title the rest
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth / 2),
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: context.texts.bodyLarge!
                        .copyWith(color: context.colors.muted),
                  ),
                ),
              ],
              if (chevron) ...[
                const SizedBox(width: Gaps.xs),
                Icon(Icons.chevron_right,
                    size: 20, color: context.colors.muted),
              ],
              if (trailing != null) ...[
                const SizedBox(width: Gaps.m),
                // النص يلتف مع تكبير الخط، والأزرار تبقى بحجمها
                // Text wraps when enlarged; controls keep their size
                trailing is Text
                    ? ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: box.maxWidth / 2),
                        child: trailing,
                      )
                    : trailing!,
              ],
            ]),
          ),
        ),
      ));
}

/// رأس لوحة سفلية بعنوان وزر إغلاق / Bottom sheet header
class SheetHeader extends StatelessWidget {
  const SheetHeader(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: context.texts.titleLarge),
            ),
          ),
          IconButton(
            tooltip: 'close'.tr,
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
          ),
        ],
      );
}

/// زر حجم النص، لشاشة القراءة والإعدادات / Text size stepper
class TextSizeStepper extends StatelessWidget {
  const TextSizeStepper({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    Widget button(IconData icon, String tooltip, double next) => IconButton(
          tooltip: tooltip,
          onPressed: next < ReadingFonts.minSize || next > ReadingFonts.maxSize
              ? null
              : () => onChanged(next),
          icon: Icon(icon),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(Icons.remove, 'smaller'.tr, value - 2),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 32),
          child: Text(label, textAlign: TextAlign.center),
        ),
        button(Icons.add, 'larger'.tr, value + 2),
      ],
    );
  }
}

/// زر رئيسي ثانوي بإطار / Outlined counterpart of the main button
class OutlineButton extends StatelessWidget {
  const OutlineButton(
      {super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final accent = context.colors.accent;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: accent,
        minimumSize: const Size.fromHeight(56),
        side: BorderSide(color: accent, width: 1.5),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
        ),
        textStyle: context.texts.labelLarge,
      ),
      child: Text(label, textAlign: TextAlign.center),
    );
  }
}

/// زر نصي بعلامة زائد، لإضافة ورد أو تذكير / Text button that adds something
class AddButton extends StatelessWidget {
  const AddButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton.icon(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          iconColor: context.colors.accent,
        ),
        icon: const Icon(Icons.add, size: 20),
        label: Text(label),
      );
}

/// مفتاح مربع على هيئة الشعار / A square switch in the wordmark's style
class SquareSwitch extends StatelessWidget {
  const SquareSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  /// اسمه لقارئ الشاشة إن لم يكن داخل سطر مدموج
  /// Spoken name unless the row around it is merged
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final duration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 180);
    return Semantics(
      enabled: true,
      toggled: value,
      label: label,
      child: InkWell(
        onTap: () => onChanged(!value),
        child: SizedBox(
          width: Gaps.touch,
          height: Gaps.touch,
          child: Center(
            child: AnimatedContainer(
              duration: duration,
              width: Gaps.touch,
              height: 28,
              padding: const EdgeInsets.all(Gaps.xs),
              alignment: value
                  ? AlignmentDirectional.centerEnd
                  : AlignmentDirectional.centerStart,
              decoration: BoxDecoration(
                color: value ? colors.accent : colors.track,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: value ? colors.onAccent : colors.muted,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// خانة نص بلا إطار حتى يصلها التركيز / A field framed only when focused
InputDecoration fieldDecoration(BuildContext context, {String? hint}) {
  final colors = context.colors;
  OutlineInputBorder border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: BorderSide(color: color, width: 2),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: context.texts.bodyLarge!.copyWith(color: colors.muted),
    counterText: '',
    filled: true,
    fillColor: colors.surface,
    contentPadding: const EdgeInsets.all(Gaps.l),
    enabledBorder: border(Colors.transparent),
    focusedBorder: border(colors.accent),
  );
}

/// زر ثابت أسفل الشاشة / Button pinned to the bottom of a screen
class BottomAction extends StatelessWidget {
  const BottomAction({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: ContentWidth.shrink(
          child: Padding(
            padding:
                const EdgeInsets.fromLTRB(Gaps.xl, Gaps.m, Gaps.xl, Gaps.l),
            child: child,
          ),
        ),
      );
}

/// وقت الساعة بلغة الواجهة وأرقامها / Clock time in the UI's language
String timeLabel(BuildContext context, TimeOfDay time) => localDigits(
      MaterialLocalizations.of(context).formatTimeOfDay(
        time,
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
      ),
    );

/// مربع اختيار على هيئة الشعار / Selection square in the wordmark's style
class SquareMark extends StatelessWidget {
  const SquareMark({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border.all(
          color: selected ? colors.accent : colors.muted,
          width: 1.6,
        ),
      ),
      child: selected
          ? Container(width: 10, height: 10, color: colors.accent)
          : null,
    );
  }
}

/// خيار واحد من مجموعة، بمربع على هيئة الشعار / One choice of a group
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.detail,
  });

  final String label;
  final String? detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: ListRow(
        onTap: onTap,
        title: Row(
          children: [
            SquareMark(selected: selected),
            const SizedBox(width: Gaps.m),
            Flexible(child: Text(label)),
          ],
        ),
        trailing: detail == null
            ? null
            : Text(detail!, style: context.texts.bodySmall),
      ),
    );
  }
}

/// أربعة مربعات تمتلئ تباعاً أثناء التحميل / Squares filling while loading
class LoadingSquares extends StatefulWidget {
  const LoadingSquares({super.key, this.color, this.emptyColor});

  final Color? color;
  final Color? emptyColor;

  @override
  State<LoadingSquares> createState() => _LoadingSquaresState();
}

class _LoadingSquaresState extends State<LoadingSquares>
    with SingleTickerProviderStateMixin {
  static const int _count = 4;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void initState() {
    super.initState();
    if (!reduceMotion) _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: 'loading'.tr,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, __) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < _count; i++)
              Container(
                width: 12,
                height: 12,
                margin: EdgeInsetsDirectional.only(end: i < _count - 1 ? 4 : 0),
                color: i <= (_controller.value * _count).floor()
                    ? widget.color ?? colors.accent
                    : widget.emptyColor ?? colors.track,
              ),
          ],
        ),
      ),
    );
  }
}

/// حالة فارغة أو خطأ، ومعها ما يفعله المستخدم
/// An empty or failed state, with what to do about it
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.title,
    this.hint,
    this.action,
    this.onAction,
  });

  final String title;
  final String? hint;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.all(Gaps.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: Gaps.xl),
            const SizedBox(width: 170, child: KufiLogo(progress: 0)),
            const SizedBox(height: Gaps.xl),
            SizedBox(
              width: double.infinity,
              child: Text(title, style: context.texts.titleLarge),
            ),
            if (hint case final hint?) ...[
              const SizedBox(height: Gaps.xs),
              Text(
                hint,
                style: context.texts.bodyLarge!
                    .copyWith(color: context.colors.muted),
              ),
            ],
            if (action case final action?) ...[
              const SizedBox(height: Gaps.l),
              FilledButton(onPressed: onAction, child: Text(action)),
            ],
          ],
        ),
      );
}
