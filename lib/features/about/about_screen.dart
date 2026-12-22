import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/routes/app_routes.dart';
import '../../core/text/local_text.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/constants/api_constants.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/kufi_logo.dart';

const String appStoreId = '6451125110';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  static const String _facebook = 'https://www.facebook.com/alheekmahlib';

  String _version = '';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _version = info.version);
    } catch (e) {
      log('No package info: $e', name: 'AboutScreen');
    }
  }

  Future<void> _share(BuildContext row) async {
    // موضع اللوحة على iPad / Popover anchor on iPad
    final box = row.findRenderObject()! as RenderBox;
    await SharePlus.instance.share(ShareParams(
      text: '${'aboutText'.tr}\n${ApiConstants.downloadAppUrl}',
      sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
    ));
  }

  Future<void> _openFacebook() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (await launchUrl(Uri.parse(_facebook))) return;
    } catch (e) {
      log('Cannot open link: $e', name: 'AboutScreen');
    }
    messenger.showSnackBar(SnackBar(content: Text('linkFailed'.tr)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('aboutApp'.tr)),
        body: ContentWidth(
          child: ListView(
            padding: EdgeInsets.fromLTRB(Gaps.xl, Gaps.xl, Gaps.xl,
                Gaps.xl + MediaQuery.viewPaddingOf(context).bottom),
            children: [
              const Center(
                child: SizedBox(width: 220, child: KufiLogo(progress: 1)),
              ),
              const SizedBox(height: Gaps.xl),
              Text('aboutTitle'.tr, style: context.texts.titleLarge),
              const SizedBox(height: Gaps.xs),
              Text(
                'aboutText'.tr,
                style: context.texts.bodyLarge!
                    .copyWith(color: context.colors.muted),
              ),
              const SizedBox(height: Gaps.l),
              Builder(
                builder: (row) => ListRow(
                  title: Text('shareApp'.tr),
                  chevron: true,
                  onTap: () => _share(row),
                ),
              ),
              ListRow(
                title: Text('rateApp'.tr),
                chevron: true,
                onTap: () => InAppReview.instance
                    .openStoreListing(appStoreId: appStoreId),
              ),
              ListRow(
                title: Text('ourApps'.tr),
                chevron: true,
                onTap: () => Get.toNamed(AppRoutes.ourApps),
              ),
              ListRow(
                title: Text('facebook'.tr),
                chevron: true,
                onTap: _openFacebook,
              ),
              ListRow(
                title: Text('licenses'.tr),
                chevron: true,
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'aboutTitle'.tr,
                  applicationVersion: localDigits(_version),
                ),
              ),
              const SizedBox(height: Gaps.xl),
              Text(
                [
                  'libraryName'.tr,
                  if (_version.isNotEmpty)
                    'versionNumber'
                        .trParams({'version': localDigits(_version)}),
                ].join('\n'),
                textAlign: TextAlign.center,
                style: context.texts.bodySmall,
              ),
            ],
          ),
        ),
      );
}
