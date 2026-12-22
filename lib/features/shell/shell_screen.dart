import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/legacy_theme.dart';
import '../../core/widgets/kufi_logo.dart';
import '../../presentation/screens/home/home.dart';
import '../library/library_screen.dart';
import '../settings/settings_screen.dart';
import 'shell_controller.dart';

/// هيكل التطبيق: التبويبات وكل منها يحفظ موضعه
/// App shell: tabs that each keep their place
class ShellScreen extends GetView<ShellController> {
  const ShellScreen({super.key});

  static const double _railWidth = 720;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= _railWidth;
    final items = [
      (Icons.wb_twilight_outlined, Icons.wb_twilight, 'tabToday'.tr),
      (Icons.menu_book_outlined, Icons.menu_book, 'tabLibrary'.tr),
      (Icons.tune_outlined, Icons.tune, 'tabSettings'.tr),
    ];
    return Obx(() {
      final tab = controller.tab.value;
      final pages = IndexedStack(
        index: tab,
        children: const [_TodayTab(), LibraryScreen(), SettingsScreen()],
      );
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
                    NavigationRail(
                      selectedIndex: tab,
                      onDestinationSelected: controller.select,
                      labelType: NavigationRailLabelType.all,
                      destinations: [
                        for (final (icon, selected, label) in items)
                          NavigationRailDestination(
                            icon: Icon(icon),
                            selectedIcon: Icon(selected),
                            label: Text(label),
                          ),
                      ],
                    ),
                    Expanded(child: pages),
                  ],
                )
              : pages,
          bottomNavigationBar: isWide
              ? null
              : NavigationBar(
                  selectedIndex: tab,
                  onDestinationSelected: controller.select,
                  destinations: [
                    for (final (icon, selected, label) in items)
                      NavigationDestination(
                        icon: Icon(icon),
                        selectedIcon: Icon(selected),
                        label: label,
                      ),
                  ],
                ),
        ),
      );
    });
  }
}

/// محتوى «اليوم» الحالي حتى تُبنى شاشته في المرحلة 4
/// The current Today content until its screen is built in phase 4
class _TodayTab extends StatelessWidget {
  const _TodayTab();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: Gaps.m, vertical: Gaps.xs),
                child: Row(
                  children: [
                    const SizedBox(width: Gaps.touch),
                    const Expanded(
                      child: Center(
                        child:
                            SizedBox(width: 60, child: KufiLogo(progress: 1)),
                      ),
                    ),
                    IconButton(
                      tooltip: 'notifications'.tr,
                      color: context.colors.text,
                      onPressed: () => Get.toNamed(AppRoutes.notifications),
                      icon: const Icon(Icons.notifications_none),
                    ),
                  ],
                ),
              ),
              Expanded(child: LegacyTheme(child: MainScreen())),
            ],
          ),
        ),
      );
}
