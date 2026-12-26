import 'dart:math';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/motion.dart';
import '../../core/widgets/app_widgets.dart';
import 'counter_panel.dart';
import 'reader_controller.dart';
import 'reader_screen.dart';
import 'reader_share.dart';

/// بطاقات فوق بعضها: اللمس يعدّ، والمكتملة ترتفع فتظهر التي تحتها
/// Cards on a pile: a tap counts, and a finished one lifts off the next
class StackView extends StatefulWidget {
  const StackView(this.c, {super.key});

  final ReaderController c;

  static const Duration liftDuration = Duration(milliseconds: 320);

  @override
  State<StackView> createState() => _StackViewState();
}

class _StackViewState extends State<StackView>
    with SingleTickerProviderStateMixin {
  /// ما يظهر من كل بطاقة خلفية، وكم تضيق / How much each card behind shows
  static const double _peek = 8;
  static const double _inset = 10;
  static const int _behind = 2;

  /// بُعد البطاقة المتحركة: 0 في مكانها، و1 خارج الشاشة
  /// How far the moving card is: 0 in place, 1 off the screen
  late final AnimationController _away =
      AnimationController(vsync: this, duration: StackView.liftDuration)
        ..addStatusListener(_onStatus);

  late int _shown = widget.c.session.index;

  /// تحفظ موضع التمرير والبطاقة تتحرك / Keep each card's scroll as it moves
  late final List<GlobalKey> _keys = [
    for (final _ in widget.c.session.items) GlobalKey(),
  ];

  /// البطاقة المتحركة والتي تحتها، أو null في السكون
  /// The moving card and the one under it; null at rest
  ({int moving, int under})? _move;

  /// بالإصبع إلى الجانب، وبعد العدّ إلى أعلى
  /// Sideways under a finger, upwards after counting
  bool _isDragged = false;

  @override
  void didUpdateWidget(StackView old) {
    super.didUpdateWidget(old);
    final index = widget.c.session.index;
    if (index == _shown) return;
    final from = _shown;
    _shown = index;
    // انتقل العدّ والإصبع على الشاشة، فلا يُكمل السحب
    // Counting moved on under a finger, so that drag is over
    _isFingerDown = false;
    if (reduceMotion) {
      _rest();
      return;
    }
    final isForward = widget.c.movedForward;
    _rest();
    _away.value = isForward ? 0 : 1;
    _move =
        isForward ? (moving: from, under: index) : (moving: index, under: from);
    isForward ? _away.animateTo(1) : _away.animateBack(0);
  }

  @override
  void dispose() {
    _away.dispose();
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    if (!status.isAnimating && _move != null && !_isFingerDown) {
      setState(_rest);
    }
  }

  void _rest() {
    _move = null;
    _isDragged = false;
    _away.value = 0;
  }

  // السحب إلى الجانب يتنقل دون عدّ / Dragging sideways moves without counting

  bool _isFingerDown = false;
  double _dragged = 0;

  /// التالي في العربية إلى اليسار، فيُسحب إلى اليمين
  /// In Arabic the next card is on the left, so the drag goes right
  double get _forwardSign =>
      Directionality.of(context) == TextDirection.rtl ? 1 : -1;

  void _onDragStart(DragStartDetails _) {
    _rest();
    _isFingerDown = true;
    _dragged = 0;
  }

  void _onDragUpdate(DragUpdateDetails details, double width) {
    if (!_isFingerDown) return;
    _dragged += details.delta.dx * _forwardSign;
    final next = _shown + (_dragged > 0 ? 1 : -1);
    setState(() {
      if (next < 0 || next >= widget.c.session.items.length) {
        _rest();
        return;
      }
      _isDragged = true;
      final part = (_dragged.abs() / width).clamp(0.0, 1.0);
      if (_dragged > 0) {
        _move = (moving: _shown, under: next);
        _away.value = part;
      } else {
        _move = (moving: next, under: _shown);
        _away.value = 1 - part;
      }
    });
  }

  void _onDragEnd(double width, double velocity) {
    if (!_isFingerDown) return;
    _isFingerDown = false;
    final move = _move;
    if (move == null) return;
    final isForward = _dragged > 0;
    final speed = velocity * _forwardSign * (isForward ? 1 : -1);
    final commits =
        speed > 300 || (speed > -300 && _dragged.abs() > width * .25);
    if (commits) {
      _shown = isForward ? move.under : move.moving;
      widget.c.goTo(_shown);
    }
    final target = commits == isForward ? 1.0 : 0.0;
    if (reduceMotion || _away.value == target) {
      setState(_rest);
    } else if (target == 1) {
      _away.animateTo(1, curve: Curves.easeOut);
    } else {
      _away.animateBack(0, curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final move = _move;
          final under = _card(move?.under ?? _shown);
          final moving = move == null ? null : _card(move.moving);
          final bottom = max(Gaps.m, MediaQuery.viewPaddingOf(context).bottom);
          return GestureDetector(
            onHorizontalDragStart: _onDragStart,
            onHorizontalDragUpdate: (d) => _onDragUpdate(d, box.maxWidth),
            onHorizontalDragEnd: (d) =>
                _onDragEnd(box.maxWidth, d.primaryVelocity ?? 0),
            onHorizontalDragCancel: () => _onDragEnd(box.maxWidth, 0),
            child: ClipRect(
              child: ContentWidth(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(Gaps.l, 0, Gaps.l, bottom),
                  child: AnimatedBuilder(
                    animation: _away,
                    builder: (context, _) => _pile(context, under, moving),
                  ),
                ),
              ),
            ),
          );
        },
      );

  Widget _pile(BuildContext context, Widget under, Widget? moving) {
    final index = _move?.under ?? _shown;
    final last = widget.c.session.items.length - 1;
    // في السكون لا بطاقة فوق، فالظاهرة في الصدارة
    // At rest nothing is above, so the shown card is in front
    final away = moving == null
        ? 1.0
        : _isDragged
            ? _away.value
            : Curves.easeInOut.transform(_away.value);
    final depth = 1 - away;
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = min(_behind, last - index); i > 0; i--)
          _blank(context, min(i + depth, _behind.toDouble())),
        LayoutBuilder(
          builder: (_, card) => Transform.translate(
            offset: Offset(0, _peek * depth),
            child: Transform.scale(
              scale: 1 - 2 * _inset * depth / max(1, card.maxWidth),
              alignment: Alignment.bottomCenter,
              child: under,
            ),
          ),
        ),
        if (moving != null)
          IgnorePointer(
            child: ExcludeSemantics(
              child: FractionalTranslation(
                translation: _isDragged
                    ? Offset(_forwardSign * away * 1.1, 0)
                    : Offset(0, -away * 1.05),
                child: moving,
              ),
            ),
          ),
      ],
    );
  }

  Widget _card(int index) => Padding(
        padding: const EdgeInsets.only(bottom: _peek * _behind),
        child: _DhikrStackCard(
          key: _keys[index],
          c: widget.c,
          index: index,
        ),
      );

  /// حافة بطاقة تنتظر دورها / The edge of a card waiting its turn
  Widget _blank(BuildContext context, double depth) => Positioned(
        left: _inset * depth,
        right: _inset * depth,
        // لا يظهر منها إلا أسفلها / Only its bottom edge ever shows
        top: Gaps.touch,
        bottom: _peek * (_behind - depth),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Color.lerp(
                context.colors.surface, context.colors.track, .25 * depth),
            border: Border.all(color: context.colors.track),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      );
}

class _DhikrStackCard extends StatelessWidget {
  const _DhikrStackCard({super.key, required this.c, required this.index});

  final ReaderController c;
  final int index;

  @override
  Widget build(BuildContext context) {
    final item = c.session.items[index];
    final hasInfo = item.source != null || item.virtue != null;
    return Material(
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: context.colors.line),
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('card-$index'),
        excludeFromSemantics: true,
        onTap: c.tap,
        child: LayoutBuilder(
          builder: (context, box) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Gaps.s, 6, Gaps.s, 0),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'undo'.tr,
                      onPressed: c.session.canUndo ? c.undo : null,
                      icon: const Icon(Icons.undo),
                    ),
                    const Spacer(),
                    if (hasInfo)
                      IconButton(
                        tooltip: 'virtueAndSource'.tr,
                        onPressed: () => showInfoSheet(context, item),
                        icon: const Icon(Icons.info_outline),
                      ),
                    FavoriteButton(item),
                    ShareButton(item),
                  ],
                ),
              ),
              Expanded(child: DhikrPage(item)),
              CounterFace(
                item: item,
                count: c.session.countAt(index),
                height: min(152.0, max(112.0, box.maxHeight * .24)),
                onTap: c.tap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
