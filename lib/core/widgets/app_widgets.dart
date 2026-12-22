import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// يوسّط المحتوى ويحد عرضه على الشاشات العريضة
/// Centres content and caps its width on wide screens
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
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
    this.onTap,
    this.divider = true,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool divider;

  @override
  Widget build(BuildContext context) => Semantics(
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(vertical: Gaps.s),
          decoration: divider
              ? BoxDecoration(
                  border:
                      Border(bottom: BorderSide(color: context.colors.line)),
                )
              : null,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [title, if (subtitle != null) subtitle!],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: Gaps.m),
                // النص يلتف مع تكبير الخط، والأزرار تبقى بحجمها
                // Text wraps when enlarged; controls keep their size
                trailing is Text
                    ? Flexible(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          heightFactor: 1,
                          child: trailing,
                        ),
                      )
                    : trailing!,
              ],
            ],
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
