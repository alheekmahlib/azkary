import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/tab_icon.dart';
import '../library/library_screen.dart';
import '../settings/settings_screen.dart';
import '../today/today_screen.dart';
import '../wird/wird_screen.dart';
import 'shell_controller.dart';

/// هيكل التطبيق: التبويبات وكل منها يحفظ موضعه
/// App shell: tabs that each keep their place
class ShellScreen extends GetView<ShellController> {
  const ShellScreen({super.key});

  static const double _railWidth = 720;

  static const List<(TabIcon, String)> _tabs = [
    (TabIcon.today, 'tabToday'),
    (TabIcon.library, 'tabLibrary'),
    (TabIcon.wird, 'tabWird'),
    (TabIcon.settings, 'tabSettings'),
  ];

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= _railWidth;
    return Obx(() {
      final tab = controller.tab.value;
      final pages = IndexedStack(
        index: tab,
        children: const [
          TodayScreen(),
          LibraryScreen(),
          WirdScreen(),
          SettingsScreen(),
        ],
      );
      final items = [
        for (final (i, (icon, label)) in _tabs.indexed)
          _TabItem(
            icon: icon,
            label: label.tr,
            selected: i == tab,
            onTap: () => controller.select(i),
          ),
      ];
      return PopScope(
        // الرجوع من أي تبويب يعود إلى «اليوم» قبل الخروج
        // Back from any tab returns to Today before leaving the app
        canPop: tab == ShellController.today,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) controller.select(ShellController.today);
        },
        child: Scaffold(
          body: isWide
              ? Row(
                  children: [
                    ColoredBox(
                      color: context.colors.surface,
                      child: SafeArea(
                        child: SizedBox(
                          width: 96,
                          child: SingleChildScrollView(
                            child: Column(
                              children: [
                                const SizedBox(height: Gaps.m),
                                ...items,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(child: pages),
                  ],
                )
              : pages,
          bottomNavigationBar: isWide
              ? null
              : ColoredBox(
                  color: context.colors.surface,
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                          Gaps.s, Gaps.xs, Gaps.s, Gaps.xs),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final item in items) Expanded(child: item),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      );
    });
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final TabIcon icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? context.colors.accent : context.colors.muted;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TabIconView(icon, color: color),
              const SizedBox(height: 2),
              // النص لا يكبر بلا حد حتى تبقى التبويبات الأربعة في سطر
              // Capped so the four tabs stay on one line
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.3,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (selected
                          ? context.texts.labelLarge!
                              .copyWith(fontSize: 13, height: 20 / 13)
                          : context.texts.bodySmall!)
                      .copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
