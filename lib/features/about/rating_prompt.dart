import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:rate_my_app/rate_my_app.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import 'about_screen.dart';

/// يطلب التقييم بعد أيام من الاستعمال، ولا يلح
/// Asks for a rating after days of use, without insisting
abstract final class RatingPrompt {
  static final RateMyApp _rate = RateMyApp(
    preferencesPrefix: 'rateMyApp_',
    minDays: 5,
    minLaunches: 7,
    remindDays: 15,
    remindLaunches: 20,
    googlePlayIdentifier: 'com.alheekmah.azkaryapp',
    appStoreIdentifier: appStoreId,
  );

  static Future<void> showWhenDue() async {
    try {
      await _rate.init();
      final context = Get.context;
      if (!_rate.shouldOpenDialog || context == null || !context.mounted) {
        return;
      }
      final answer = await showModalBottomSheet<RateMyAppEventType>(
        context: context,
        isScrollControlled: true,
        builder: (_) => const _RatingSheet(),
      );
      if (answer == RateMyAppEventType.rateButtonPressed) {
        await _rate.launchStore();
      }
      // إغلاق اللوحة تأجيل لا رفض / Dismissing means later, not no
      await _rate.callEvent(answer ?? RateMyAppEventType.laterButtonPressed);
    } catch (e) {
      log('Rating prompt failed: $e', name: 'RatingPrompt');
    }
  }
}

class _RatingSheet extends StatelessWidget {
  const _RatingSheet();

  @override
  Widget build(BuildContext context) {
    void answer(RateMyAppEventType type) => Navigator.pop(context, type);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(
            Gaps.xl, Gaps.m, Gaps.m, Gaps.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SheetHeader('rateTitle'.tr),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: Gaps.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('rateHint'.tr),
                  const SizedBox(height: Gaps.l),
                  FilledButton(
                    onPressed: () =>
                        answer(RateMyAppEventType.rateButtonPressed),
                    child: Text('rateApp'.tr),
                  ),
                  const SizedBox(height: Gaps.xs),
                  TextButton(
                    onPressed: () =>
                        answer(RateMyAppEventType.laterButtonPressed),
                    child: Text('later'.tr),
                  ),
                  TextButton(
                    onPressed: () => answer(RateMyAppEventType.noButtonPressed),
                    child: Text('rateNever'.tr),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
