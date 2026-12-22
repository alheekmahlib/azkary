import 'package:adhan/adhan.dart' show CalculationMethod, Madhab;
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/models/wird.dart';
import 'prayer_controller.dart';

/// مواقيت اليوم وما تُحسب به، ليطابقها المستخدم بمسجده
/// Today's times and their settings, to compare with the local mosque
class PrayerTimesScreen extends StatelessWidget {
  const PrayerTimesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('prayerTimes'.tr)),
        body: ContentWidth(
          child: Obx(() {
            final prayers = PrayerController.instance;
            final today = prayers.today;
            return ListView(
              padding: EdgeInsets.fromLTRB(Gaps.xl, Gaps.m, Gaps.xl,
                  Gaps.xl + MediaQuery.viewPaddingOf(context).bottom),
              children: [
                ListRow(
                  title: Text('city'.tr),
                  value: prayers.place.value?.title ?? 'chooseCity'.tr,
                  chevron: true,
                  onTap: () => Get.toNamed(AppRoutes.place),
                ),
                ListRow(
                  title: Text('method'.tr),
                  value: 'method_${prayers.method.name}'.tr,
                  chevron: true,
                  onTap: () => _chooseMethod(context),
                ),
                ListRow(
                  title: Text('asrTime'.tr),
                  value: 'madhab_${prayers.madhab.name}'.tr,
                  chevron: true,
                  onTap: () => _chooseMadhab(context),
                ),
                if (prayers.place.value != null) ...[
                  SectionLabel('timesToday'.tr),
                  if (today == null)
                    Text('timesUnavailable'.tr)
                  else ...[
                    for (final prayer in WirdTime.values)
                      if (today.of(prayer) case final time?)
                        ListRow(
                          title: Text(prayer.label),
                          value:
                              timeLabel(context, TimeOfDay.fromDateTime(time)),
                        ),
                    const SizedBox(height: Gaps.m),
                    Text('timesHint'.tr, style: context.texts.bodySmall),
                  ],
                ],
              ],
            );
          }),
        ),
      );

  Future<void> _chooseMethod(BuildContext context) =>
      _choose<CalculationMethod>(
        context,
        title: 'method'.tr,
        values: PrayerController.methods,
        current: PrayerController.instance.method,
        usual: PrayerController.instance.place.value?.method,
        label: (method) => 'method_${method.name}'.tr,
        onChosen: PrayerController.instance.setMethod,
      );

  Future<void> _chooseMadhab(BuildContext context) => _choose<Madhab>(
        context,
        title: 'asrTime'.tr,
        values: Madhab.values,
        current: PrayerController.instance.madhab,
        usual: PrayerController.instance.place.value?.madhab,
        label: (madhab) => 'madhab_${madhab.name}'.tr,
        onChosen: PrayerController.instance.setMadhab,
      );

  Future<void> _choose<T>(
    BuildContext context, {
    required String title,
    required List<T> values,
    required T current,
    required T? usual,
    required String Function(T value) label,
    required ValueChanged<T> onChosen,
  }) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (sheet) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .8),
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.fromSTEB(
                  Gaps.xl, Gaps.m, Gaps.m, Gaps.l),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SheetHeader(title),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: Gaps.m),
                    child: Column(
                      children: [
                        for (final value in values)
                          ChoiceRow(
                            label: label(value),
                            detail: value == usual ? 'usualInCountry'.tr : null,
                            selected: value == current,
                            onTap: () {
                              Navigator.pop(sheet);
                              onChosen(value);
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
