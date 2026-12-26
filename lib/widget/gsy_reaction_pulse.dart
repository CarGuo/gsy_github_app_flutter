import 'package:flutter/widgets.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';

/// 8.2.4：乐观更新会插入、移除或重排表情。按内容找到服务器确认后的
/// 控件，最后一个同类表情已消失时只反馈到本行的添加按钮。
class GSYReactionPulse extends StatefulWidget {
  const new({super.key, required this.builder});

  final Widget Function(GSYReactionPulseState targets) builder;

  @override
  GSYReactionPulseState createState() => GSYReactionPulseState();
}

class GSYReactionPulseState extends State<GSYReactionPulse> {
  final _keys = <String?, GlobalKey<GSYPulseState>>{};

  Widget bind(Widget child, {String? content}) => GSYPulse(
    key: _keys.putIfAbsent(content, GlobalKey<GSYPulseState>.new),
    child: child,
  );

  ValueChanged<PulseCue> feedback(String content) => (cue) async {
    // 快速回包可能早于乐观更新的布局，先让本行完成待处理的重建。
    final binding = WidgetsBinding.instance;
    if (binding.hasScheduledFrame) await binding.endOfFrame;
    if (!mounted) return;
    final target = _keys[content]?.currentState ?? _keys[null]?.currentState;
    target?.play(cue);
  };

  @override
  Widget build(BuildContext context) => widget.builder(this);
}
