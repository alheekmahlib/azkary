import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/text/local_text.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/kufi_logo.dart';
import '../../core/widgets/text_size_picker.dart';
import '../../core/widgets/time_sheet.dart';
import '../../data/models/wird.dart';
import '../../presentation/controllers/azkary_controller.dart';
import '../../presentation/controllers/reminder_controller.dart';
import '../../presentation/controllers/reminder_model.dart';

/// ثلاث خطوات عند أول تشغيل: الفكرة، ثم حجم النص، ثم التذكيرات
/// Three steps on first launch: the idea, text size, then reminders
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static const int _steps = 3;
  static const List<Wird> _reminded = [
    Wird.morning,
    Wird.evening,
    Wird.sleep,
  ];

  /// ما يختاره المستخدم قبل التفعيل / What the user picks before enabling
  final Map<String, TimeOfDay> _times = {...Reminder.suggested};

  int _step = 0;
  bool _busy = false;

  Future<void> _pickTime(Wird wird) async {
    final picked = await pickTime(context, _times[wird.id]!);
    if (picked != null) setState(() => _times[wird.id] = picked);
  }

  void _finish() => Navigator.of(context).pop();

  Future<void> _enableReminders() async {
    setState(() => _busy = true);
    final reminders = ReminderController.instance;
    // إن رُفض الإذن فلا إلحاح، وشاشة التذكيرات تشرح كيف يُسمح
    // If refused, don't insist; the reminders screen explains how to allow
    if (await reminders.requestPermission()) {
      for (final wird in _reminded) {
        final reminder = await reminders.ensureForWird(wird);
        await reminders.edit(reminder, time: _times[wird.id]);
        await reminders.enable(reminder);
      }
    }
    if (mounted) _finish();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _step == _steps - 1;
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step--);
      },
      child: Scaffold(
        body: SafeArea(
          child: ContentWidth(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Gaps.xl, 0, Gaps.xl, Gaps.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: Gaps.s),
                    child: Row(
                      children: [
                        Semantics(
                          label: 'welcomeStep'.trParams({
                            'current': localDigits(_step + 1),
                            'total': localDigits(_steps),
                          }),
                          child: Row(
                            children: [
                              for (var i = 0; i < _steps; i++)
                                Container(
                                  width: 12,
                                  height: 12,
                                  margin: const EdgeInsetsDirectional.only(
                                      end: Gaps.xs),
                                  color: i <= _step
                                      ? context.colors.accent
                                      : context.colors.track,
                                ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: context.colors.muted,
                            textStyle: context.texts.bodyLarge,
                          ),
                          onPressed: _finish,
                          child: Text('skip'.tr),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) => SingleChildScrollView(
                        key: ValueKey(_step),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: box.maxHeight),
                          child: Padding(
                            padding:
                                const EdgeInsets.symmetric(vertical: Gaps.l),
                            child: switch (_step) {
                              0 => const _Idea(),
                              1 => const _TextSize(),
                              _ => _Reminders(_reminded, _times, _pickTime),
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : isLast
                            ? _enableReminders
                            : () => setState(() => _step++),
                    child: Text((isLast ? 'enableReminders' : 'next').tr),
                  ),
                  if (isLast) ...[
                    const SizedBox(height: Gaps.xs),
                    TextButton(
                      onPressed: _busy ? null : _finish,
                      child: Text('later'.tr),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.visual,
    required this.title,
    required this.text,
    this.gap = Gaps.xxl,
  });

  final Widget visual;
  final String title;
  final String text;
  final double gap;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          visual,
          SizedBox(height: gap),
          Semantics(
            header: true,
            child: Text(title, style: context.texts.headlineMedium),
          ),
          const SizedBox(height: Gaps.s),
          Text(
            text,
            style:
                context.texts.bodyLarge!.copyWith(color: context.colors.muted),
          ),
        ],
      );
}

class _Idea extends StatelessWidget {
  const _Idea();

  @override
  Widget build(BuildContext context) => _Step(
        visual: const KufiLogo(progress: .36),
        gap: 48,
        title: 'welcomeIdea'.tr,
        text: 'welcomeIdeaHint'.tr,
      );
}

class _TextSize extends StatelessWidget {
  const _TextSize();

  @override
  Widget build(BuildContext context) => Obx(() => _Step(
        visual: TextSizePicker(
          // يبقى العنوان ظاهراً على الشاشات القصيرة / Keeps the title in view
          sampleHeight:
              (MediaQuery.sizeOf(context).height * .36).clamp(160.0, 300.0),
        ),
        title: 'welcomeSize'.tr,
        text: 'welcomeSizeHint'.trParams({
          'size': localDigits(
              AzkaryController.instance.fontSizeAzkar.value.round()),
        }),
      ));
}

class _Reminders extends StatelessWidget {
  const _Reminders(this.awrad, this.times, this.onPick);

  final List<Wird> awrad;
  final Map<String, TimeOfDay> times;
  final ValueChanged<Wird> onPick;

  @override
  Widget build(BuildContext context) => _Step(
        visual: Column(
          children: [
            for (final wird in awrad)
              ListRow(
                minHeight: 72,
                title: Text(wird.title),
                value: timeLabel(context, times[wird.id]!),
                chevron: true,
                onTap: () => onPick(wird),
              ),
          ],
        ),
        title: 'welcomeReminders'.tr,
        text: 'welcomeRemindersHint'.tr,
      );
}
