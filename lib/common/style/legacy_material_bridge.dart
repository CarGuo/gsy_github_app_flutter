// Talker 5.x 的 Scaffold 只能向同一套组件库注册消息。
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy show ScaffoldMessenger;
import 'package:material_ui/material_ui.dart';

/// 8.2.0：为 Markdown 和 Talker 保留 SDK 主题、本地化和消息提示。
/// 挂在 Navigator 外，兼顾 Talker 自行打开的子路由。两者迁完后整体移除。
Widget buildLegacyMaterialBridge(BuildContext context, Widget? child) {
  // ignore: deprecated_member_use
  return MaterialUiCompatibilityBridge(
    child: legacy.ScaffoldMessenger(child: child!),
  );
}
