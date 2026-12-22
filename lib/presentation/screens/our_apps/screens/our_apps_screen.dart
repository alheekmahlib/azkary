part of '../our_apps.dart';

/// تطبيقات مكتبة الحكمة / Al Heekmah Library's apps
class OurApps extends GetView<OurAppsController> {
  const OurApps({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('ourApps'.tr)),
        body: ContentWidth(
          child: Obx(() {
            if (controller.isLoading.value) {
              return const Center(child: LoadingSquares());
            }
            if (controller.errorMessage.value.isNotEmpty) {
              return MessageView(
                title: 'loadFailed'.tr,
                hint: 'checkConnection'.tr,
                action: 'retry'.tr,
                onAction: controller.fetchApps,
              );
            }
            if (controller.apps.isEmpty) {
              return MessageView(title: 'noApps'.tr);
            }
            return ListView.separated(
              padding: EdgeInsets.fromLTRB(Gaps.xl, Gaps.m, Gaps.xl,
                  Gaps.xl + MediaQuery.viewPaddingOf(context).bottom),
              itemCount: controller.apps.length,
              separatorBuilder: (_, __) => const SizedBox(height: Gaps.m),
              itemBuilder: (_, i) => _AppCard(
                app: controller.apps[i],
                onLaunch: controller.launchApp,
              ),
            );
          }),
        ),
      );
}
