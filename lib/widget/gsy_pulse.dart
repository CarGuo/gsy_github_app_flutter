import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gsy_github_app_flutter/common/feedback/pulse_player.dart';
import 'package:gsy_github_app_flutter/provider/app_state_provider.dart';

export 'package:gsy_github_app_flutter/common/feedback/pulse_cue.dart';

/// 8.2.3：进入场景时才触发，拖动期间的重复布局不能重播。
/// 异步操作可在成功回调里调用 [GSYPulseState.play]。
class GSYPulse extends StatefulWidget {
  const new({
    super.key,
    this.cue,
    this.playOnMount = false,
    this.highlightResult = false,
    required this.child,
  }) : builder = null;

  /// 8.2.4：控件通过自己的回调播放一组声音和动作。列表无需为每项保存
  /// GlobalKey，异步结束时已移除的控件也不会再播放。
  const new control({
    super.key,
    this.highlightResult = false,
    required this.builder,
  }) : child = null,
       cue = null,
       playOnMount = false;

  static AppPulseState? _controller(BuildContext context) {
    if (!context.mounted) return null;
    final container = context
        .findAncestorWidgetOfExactType<UncontrolledProviderScope>()
        ?.container;
    if (container == null || !container.read(appPulseStateProvider)) {
      return null;
    }
    return container.read(appPulseStateProvider.notifier);
  }

  static bool enabled(BuildContext context) => _controller(context) != null;

  static void prepareRefresh(
    BuildContext context, {
    required bool withOutcomes,
  }) {
    _controller(context)?.prepareRefresh(withOutcomes: withOutcomes);
  }

  /// 已有页面转场或状态动画的操作共用此入口。仅响应事件，不订阅全局更新。
  static void play(
    BuildContext context,
    PulseCue cue, {
    GSYPulseState? target,
  }) {
    final controller = _controller(context);
    if (controller == null) return;
    controller.play(cue);
    if (target != null && target.mounted) target._animate(cue);
  }

  final PulseCue? cue;
  final bool playOnMount;

  /// 只为需要强调结果的控件预留绘制层。
  final bool highlightResult;
  final Widget? child;
  final Widget Function(ValueChanged<PulseCue> play)? builder;

  @override
  GSYPulseState createState() => GSYPulseState();
}

class GSYPulseState extends State<GSYPulse>
    with SingleTickerProviderStateMixin {
  AnimationController? _animation;
  PulseCue? _active;

  @override
  void initState() {
    super.initState();
    if (widget.playOnMount && widget.cue != null) play(widget.cue!);
  }

  @override
  void didUpdateWidget(GSYPulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cue != oldWidget.cue && widget.cue != null) play(widget.cue!);
  }

  void play(PulseCue cue) {
    if (mounted) GSYPulse.play(context, cue, target: this);
  }

  void _animate(PulseCue cue) {
    // playOnMount 可能在 initState 中触发，这里只读，不建立依赖。
    final media = context.getInheritedWidgetOfExactType<MediaQuery>();
    if (media?.data.disableAnimations ?? false) return;
    _active = cue;
    // 只有第一次触发时才创建 ticker，关闭时和未操作的列表项不分配。
    if (_animation == null) {
      setState(() => _animation = AnimationController(vsync: this));
    }
    _animation!
      ..duration = cue.duration
      ..forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final animate =
        _animation != null && !MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _animation ?? const AlwaysStoppedAnimation(1.0),
      child: widget.child ?? widget.builder!(play),
      builder: (context, child) {
        final frame = animate
            ? _active!.sample(_animation!.value)
            : const PulseFrame();
        return Transform(
          transform: Matrix4.identity()
            ..translateByDouble(frame.dx, frame.dy, 0, 1)
            ..rotateZ(frame.radians)
            ..scaleByDouble(frame.scaleX, frame.scaleY, 1, 1),
          alignment: Alignment.center,
          transformHitTests: false,
          child: widget.highlightResult
              ? CustomPaint(
                  foregroundPainter:
                      animate &&
                          _animation!.isAnimating &&
                          (_active == PulseCue.star ||
                              _active == PulseCue.send ||
                              _active == PulseCue.download ||
                              _active == PulseCue.allRead ||
                              _active == PulseCue.newActivity)
                      ? _ConfirmationPainter(_active!, _animation!.value)
                      : null,
                  child: child,
                )
              : child,
        );
      },
    );
  }

  @override
  void dispose() {
    _animation?.dispose();
    super.dispose();
  }
}

/// 与控件共用同一段 Kit 时间线，无额外 ticker 或 overlay。
class _ConfirmationPainter extends CustomPainter {
  const new(this.cue, this.progress);

  final PulseCue cue;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || progress <= 0 || progress >= 1) return;
    final t = Curves.easeOut.transform(progress);
    final opacity = 1 - Curves.easeIn.transform(progress);
    final paint = Paint();
    if (cue == PulseCue.star || cue == PulseCue.newActivity) {
      // 星标在按钮左端。三个四角星从图标上缘向外散开。
      final activity = cue == PulseCue.newActivity;
      final origin = activity
          ? Offset(size.width - 30, 24)
          : Offset(size.width * .27, size.height * .4);
      paint.color = (activity ? const Color(0xff419dd7) : const Color(0xffe99b09))
          .withValues(alpha: opacity);
      for (final (delta, radius) in const [
        (Offset(-12, -7), 3.5),
        (Offset(0, -11), 5.0),
        (Offset(13, -6), 3.0),
      ]) {
        final center = origin + delta * t;
        final r = radius * Curves.easeOut.transform((progress * 5).clamp(0, 1));
        canvas.drawPath(
          (Path()
                ..moveTo(0, -r)
                ..quadraticBezierTo(r * .14, -r * .14, r, 0)
                ..quadraticBezierTo(r * .14, r * .14, 0, r)
                ..quadraticBezierTo(-r * .14, r * .14, -r, 0)
                ..quadraticBezierTo(-r * .14, -r * .14, 0, -r)
                ..close())
              .shift(center),
          paint,
        );
      }
      return;
    }

    // 服务端确认或文件落盘后才显示完成标记。
    if (size.shortestSide < 16) return;
    final center = Offset(size.width - 8, 8);
    final stroke = (progress * 2.4).clamp(0.0, 1.0);
    canvas.drawCircle(
      center,
      8 * Curves.easeOut.transform(stroke),
      paint..color = const Color(0xff16834a).withValues(alpha: opacity),
    );
    final start = center + const Offset(-4, 0);
    final mid = center + const Offset(-1, 3);
    final end = center + const Offset(4, -3);
    final tick = Path()..moveTo(start.dx, start.dy);
    if (stroke <= .4) {
      tick.relativeLineTo(3 * stroke / .4, 3 * stroke / .4);
    } else {
      final tip = Offset.lerp(mid, end, (stroke - .4) / .6)!;
      tick
        ..lineTo(mid.dx, mid.dy)
        ..lineTo(tip.dx, tip.dy);
    }
    canvas.drawPath(
      tick,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xffffffff).withValues(alpha: opacity),
    );
  }

  @override
  bool shouldRepaint(_ConfirmationPainter oldDelegate) =>
      oldDelegate.cue != cue || oldDelegate.progress != progress;
}
