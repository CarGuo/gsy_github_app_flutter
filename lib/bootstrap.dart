import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gsy_github_app_flutter/app.dart';
import 'package:gsy_github_app_flutter/common/logger.dart';
import 'package:gsy_github_app_flutter/common/telemetry/performance_telemetry.dart';
import 'package:gsy_github_app_flutter/env/config_wrapper.dart';
import 'package:gsy_github_app_flutter/env/env_config.dart';
import 'package:gsy_github_app_flutter/page/error_page.dart';
import 'package:rive/rive.dart' as rive;

/// 8.2.0：两个入口共用初始化顺序，避免发布版遗漏 Rive 原生初始化。
void runGSYApp(Map<String, dynamic> config) {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      // 2026-10-23: telemetry activation cannot hold business startup hostage.
      GsyPerformanceTelemetry.instance.start();
      await rive.RiveNative.init();
      ErrorWidget.builder = (FlutterErrorDetails details) {
        Zone.current.handleUncaughtError(
          details.exception,
          details.stack ?? StackTrace.current,
        );

        ///此处仅为展示，正规的实现方式参考 _defaultErrorWidgetBuilder 通过自定义 RenderErrorBox 实现
        return ErrorPage("${details.exception}\n ${details.stack}", details);
      };
      runApp(
        ConfigWrapper(
          config: EnvConfig.fromJson(config),
          child: const FlutterReduxApp(),
        ),
      );

      ///屏幕刷新率和显示率不一致时的优化，必须挪动到 runApp 之后
      GestureBinding.instance.resamplingEnabled = true;
    },
    (Object obj, StackTrace stack) {
      printError('runZonedGuarded 顶层未捕获异常', obj, stack);
    },
  );
}
