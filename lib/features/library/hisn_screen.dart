import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/text/local_text.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/models/content_models.dart';
import 'library_controller.dart';

/// أبواب حصن المسلم في مجموعاتها / The categories of Hisn, in their groups
class HisnScreen extends GetView<LibraryController> {
  const HisnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final content = controller.content;
    return Scaffold(
      appBar: AppBar(title: Text('hisn'.tr)),
      body: ContentWidth(
        child: ListView(
          padding: EdgeInsets.fromLTRB(Gaps.xl, 0, Gaps.xl,
              Gaps.xl + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            for (final group in content.groups)
              _GroupTile(
                c: controller,
                group: group,
                categories: [
                  for (final category in content.categories)
                    if (category.groupId == group.id) category,
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({
    required this.c,
    required this.group,
    required this.categories,
  });

  final LibraryController c;
  final DhikrGroup group;
  final List<DhikrCategory> categories;

  @override
  Widget build(BuildContext context) => Obx(() {
        final isOpen = c.openGroup.value == group.id;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              expanded: isOpen,
              button: true,
              child: ListRow(
                divider: !isOpen,
                onTap: () => c.toggleGroup(group.id),
                title: Text(
                  group.title,
                  style: isOpen
                      ? context.texts.labelLarge
                      : context.texts.bodyLarge,
                ),
                trailing: Row(
                  children: [
                    Text(
                      localDigits(categories.length),
                      style: context.texts.bodyLarge!
                          .copyWith(color: context.colors.muted),
                    ),
                    const SizedBox(width: Gaps.s),
                    Icon(
                      isOpen
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      color: context.colors.muted,
                    ),
                  ],
                ),
              ),
            ),
            if (isOpen)
              for (final category in categories)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Material(
                    color: context.colors.surface,
                    child: InkWell(
                      onTap: () => openReader(category.id),
                      child: Semantics(
                        button: true,
                        child: Container(
                          constraints:
                              const BoxConstraints(minHeight: Gaps.touch),
                          alignment: AlignmentDirectional.centerStart,
                          padding: const EdgeInsets.symmetric(
                              horizontal: Gaps.l, vertical: Gaps.s),
                          child: Text(category.title),
                        ),
                      ),
                    ),
                  ),
                ),
            if (isOpen) const SizedBox(height: Gaps.m),
          ],
        );
      });
}
