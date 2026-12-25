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
    required this.child,
  });

  /// 已有页面转场或状态动画的操作共用此入口。仅响应事件，不订阅全局更新。
  static void play(
    BuildContext context,
    PulseCue cue, {
    GSYPulseState? target,
  }) {
    if (!context.mounted) return;
    final scope = context
        .findAncestorWidgetOfExactType<UncontrolledProviderScope>();
    final container = scope?.container;
    if (container == null || !container.read(appPulseStateProvider)) return;
    container.read(appPulseStateProvider.notifier).play(cue);
    if (target != null && target.mounted) target._animate(cue);
  }

  final PulseCue? cue;
  final bool playOnMount;
  final Widget child;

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

  void play(PulseCue cue) => GSYPulse.play(context, cue, target: this);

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
      child: widget.child,
      builder: (context, child) => Transform.scale(
        scale: animate ? _active!.scale(_animation!.value) : 1,
        child: child,
      ),
    );
  }

  @override
  void dispose() {
    _animation?.dispose();
    super.dispose();
  }
}
