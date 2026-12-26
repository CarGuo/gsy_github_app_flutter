import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gsy_github_app_flutter/common/config/config.dart';
import 'package:gsy_github_app_flutter/common/local/local_storage.dart';
import 'package:gsy_github_app_flutter/common/localization/extension.dart';
import 'package:gsy_github_app_flutter/provider/app_state_provider.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:material_ui/material_ui.dart';

/// 8.2.3：只有偏好缺失才询问。明确关闭也要保留，返回键退出则不代替用户选择。
Future<void> showPulsePromptIfNeeded(BuildContext context) async {
  final saved = await LocalStorage.get(Config.PULSE_ENABLE);
  if (!context.mounted ||
      saved != null ||
      ModalRoute.isCurrentOf(context) == false) {
    return;
  }

  final enable = GlobalKey<GSYPulseState>();
  final route = DialogRoute<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(context.l10n.home_pulse_prompt_title),
      content: Text(context.l10n.home_pulse_prompt_body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.l10n.home_pulse_keep_off),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: GSYPulse(
            key: enable,
            child: Text(context.l10n.home_pulse_enable),
          ),
        ),
      ],
    ),
  );
  final enabled = await Navigator.of(context, rootNavigator: true).push(route);
  if (context.mounted && enabled != null) {
    ProviderScope.containerOf(
      context,
      listen: false,
    ).read(appPulseStateProvider.notifier).change(enabled);
    if (enabled) enable.currentState?.play(PulseCue.enable);
  }
  // 更新提示需等弹窗退出动画结束，不能只等 pop 返回选择结果。
  await route.completed;
}
