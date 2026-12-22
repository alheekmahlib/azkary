import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/text/local_text.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/storage/settings_repository.dart';
import '../../presentation/controllers/appearance_controller.dart';
import '../../presentation/controllers/azkary_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const Map<String, String> _languages = {
    'ar': 'العربية',
    'en': 'English',
    'es': 'Español',
  };

  @override
  Widget build(BuildContext context) {
    final app = AzkaryController.instance;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ContentWidth(
          child: ListView(
            key: const PageStorageKey('settings'),
            padding: const EdgeInsets.all(Gaps.xl).copyWith(top: Gaps.l),
            children: [
              Semantics(
                header: true,
                child:
                    Text('tabSettings'.tr, style: context.texts.headlineMedium),
              ),
              SectionLabel('appearance'.tr),
              const _AppearanceChoices(),
              SectionLabel('reading'.tr),
              Obx(() => ListRow(
                    title: Text('textSize'.tr),
                    trailing: TextSizeStepper(
                      value: app.fontSizeAzkar.value,
                      label: localDigits(app.fontSizeAzkar.value.round()),
                      onChanged: app.saveAzkarFontSize,
                    ),
                  )),
              const _HapticsRow(),
              SectionLabel('theApp'.tr),
              Obx(() => ListRow(
                    title: Text('language'.tr),
                    trailing: Text(
                      _languages[app.initialLang.value?.languageCode] ?? '',
                      style: context.texts.bodySmall,
                    ),
                    onTap: () => _showLanguages(context),
                  )),
              _link('sendFeedback', AppRoutes.feedback),
              _link('ourApps', AppRoutes.ourApps),
              _link('aboutApp', AppRoutes.about),
            ],
          ),
        ),
      ),
    );
  }

  Widget _link(String key, String route) =>
      ListRow(title: Text(key.tr), onTap: () => Get.toNamed(route));

  Future<void> _showLanguages(BuildContext context) =>
      showModalBottomSheet<void>(
        context: context,
        builder: (sheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
                Gaps.xl, Gaps.m, Gaps.m, Gaps.l),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SheetHeader('language'.tr),
                for (final MapEntry(key: code, value: name)
                    in _languages.entries)
                  ChoiceRow(
                    label: name,
                    selected: Get.locale?.languageCode == code,
                    onTap: () {
                      Navigator.pop(sheet);
                      AzkaryController.instance.changeLocale(code);
                    },
                  ),
              ],
            ),
          ),
        ),
      );
}

class _AppearanceChoices extends StatelessWidget {
  const _AppearanceChoices();

  @override
  Widget build(BuildContext context) => Obx(() {
        final controller = AppearanceController.instance;
        const labels = {
          AppearanceMode.auto: 'appearanceAuto',
          AppearanceMode.system: 'appearanceSystem',
          AppearanceMode.day: 'appearanceDay',
          AppearanceMode.night: 'appearanceNight',
        };
        return Column(
          children: [
            for (final MapEntry(key: mode, value: label) in labels.entries)
              ChoiceRow(
                label: label.tr,
                detail: mode == AppearanceMode.auto
                    ? 'appearanceAutoHint'.tr
                    : null,
                selected: controller.mode.value == mode,
                onTap: () => controller.setMode(mode),
              ),
          ],
        );
      });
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
    final colors = context.colors;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: ListRow(
        onTap: onTap,
        title: Row(
          children: [
            Container(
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
            ),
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

class _HapticsRow extends StatefulWidget {
  const _HapticsRow();

  @override
  State<_HapticsRow> createState() => _HapticsRowState();
}

class _HapticsRowState extends State<_HapticsRow> {
  final SettingsRepository _settings = Get.find<SettingsRepository>();

  void _set(bool value) => setState(() => _settings.setHaptics(value));

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: ListRow(
          title: Text('haptics'.tr),
          trailing: Switch(value: _settings.haptics, onChanged: _set),
          onTap: () => _set(!_settings.haptics),
        ),
      );
}
