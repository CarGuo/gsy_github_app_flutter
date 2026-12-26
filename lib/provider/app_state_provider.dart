import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gsy_github_app_flutter/common/config/config.dart';
import 'package:gsy_github_app_flutter/common/feedback/pulse_player.dart';
import 'package:gsy_github_app_flutter/common/local/local_storage.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_adaptive_shell.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_style.dart';
import 'package:gsy_github_app_flutter/common/utils/common_utils.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_state_provider.g.dart';

final globalContainer = ProviderContainer();

final appStateProvider = Provider<(bool, Locale, ThemeData)>((ref) {
  final var1 = ref.watch(appGrepStateProvider);
  final var2 = ref.watch(appLocalStateProvider);
  final var3 = ref.watch(appThemeStateProvider);
  return (var1, var2, var3);
});

@riverpod
class AppVibrationState extends _$AppVibrationState {
  @override
  bool build() {
    ref.keepAlive();
    return true;
  }

  void changeVibration(bool enable, {bool save = true}) {
    state = enable;
    if (save) {
      LocalStorage.save(Config.VIBRATION_ENABLE, enable.toString());
    }
  }
}

/// 8.2.3：默认静音。只在用户主动交互时创建播放器，恢复偏好不试听。
@Riverpod(keepAlive: true)
class AppPulseState extends _$AppPulseState {
  PulsePlayer? _player;

  @override
  bool build() {
    ref.onDispose(() {
      _player?.dispose();
      _player = null;
    });
    return false;
  }

  void change(bool enable, {bool save = true}) {
    // 8.2.6：仅在用户主动从关切到开时试听一次。首次弹窗和侧栏
    // 共用刷新提示音，控件本身的 enable 节点只负责动效。
    final preview = save && enable && !state;
    state = enable;
    if (!enable) _player?.stop();
    if (save) LocalStorage.save(Config.PULSE_ENABLE, enable.toString());
    if (preview) play(PulseCue.refresh);
  }

  void prepareRefresh({required bool withOutcomes}) {
    if (!state) return;
    (_player ??= PulsePlayer()).prepareRefresh(withOutcomes: withOutcomes);
  }

  void play(PulseCue cue) {
    // 8.2.4：只做动效的场景无需创建播放器和生命周期监听。
    if (state && cue.hasAudio) (_player ??= PulsePlayer()).play(cue);
  }
}

/// 大屏用户偏好：强制走全屏 detail（关闭 Master-Detail 双栏）。
///
/// - 存储：[Config.FORCE_FULL_SCREEN_DETAIL] 走 [LocalStorage]（SharedPreferences）
///   以 "true" / "false" 字符串保存，模式与 [AppVibrationState] 一致。
/// - 启动回填：`UserRepository.initUserInfo` 里读一次 SharedPreferences 并
///   调用 `change(..., save: false)` 塞到 provider；
/// - 镜像到 delegate：每次 `change()` 都同步调用
///   `GSYAdaptiveNavigation.instance.setForceFullScreenDetail(...)`，让
///   非 Riverpod 消费点（`event_utils.dart` / delegate 内部 canShowTwoPane）
///   也能读到最新值 —— 而不是让 delegate 反向依赖 Riverpod ref。
@riverpod
class AppForceFullScreenDetailState extends _$AppForceFullScreenDetailState {
  @override
  bool build() {
    ref.keepAlive();
    return false;
  }

  void change(bool enable, {bool save = true}) {
    state = enable;
    GSYAdaptiveNavigation.instance.setForceFullScreenDetail(enable);
    if (save) {
      LocalStorage.save(
          Config.FORCE_FULL_SCREEN_DETAIL, enable.toString());
    }
  }
}

ColorFilter greyscale = const ColorFilter.matrix(<double>[
  0.2126,
  0.7152,
  0.0722,
  0,
  0,
  0.2126,
  0.7152,
  0.0722,
  0,
  0,
  0.2126,
  0.7152,
  0.0722,
  0,
  0,
  0,
  0,
  0,
  1,
  0,
]);

/// 控制 App 灰度效果
@riverpod
class AppGrepState extends _$AppGrepState {
  @override
  bool build() => false;

  void changeGrey() {
    state = !state;
  }
}

/// 控制 App 语言
@riverpod
class AppLocalState extends _$AppLocalState {
  @override
  Locale build() {
    return WidgetsBinding.instance.platformDispatcher.locale;
  }

  _getLocale(int? index) {
    switch (index) {
      case 1:
        return const Locale('zh', 'CH');
      case 2:
        return const Locale('en', 'US');
      case 3:
        return const Locale('ko', 'KR');
      case 4:
        return const Locale('ja', 'JP');
      default:
        return WidgetsBinding.instance.platformDispatcher.locale;
    }
  }

  void changeLocale(String? index) {
    int? localeIndex = (index != null && index.isNotEmpty)
        ? int.parse(index)
        : null;
    state = _getLocale(localeIndex);
  }
}

/// 控制 App 主题
@riverpod
class AppThemeState extends _$AppThemeState {
  @override
  ThemeData build() {
    return CommonUtils.getThemeData(GSYColors.primarySwatch);
  }

  void pushTheme(String? index) {
    int? localeIndex = (index != null && index.isNotEmpty)
        ? int.parse(index)
        : null;
    if (localeIndex != null) {
      List<Color> colors = CommonUtils.getThemeListColor();
      state = _getThemeData(colors[localeIndex]);
    }
  }

  ThemeData _getThemeData(Color color) {
    return ThemeData(
      useMaterial3: false,

      ///用来适配 Theme.of(context).primaryColorLight 和 primaryColorDark 的颜色变化，不设置可能会是默认蓝色
      primarySwatch: color as MaterialColor,

      /// Card 在 M3 下，会有 apply Overlay
      colorScheme: ColorScheme.fromSeed(
        seedColor: color,
        primary: color,

        brightness: Brightness.light,

        ///影响 card 的表色，因为 M3 下是  applySurfaceTint ，在 Material 里
        surfaceTint: Colors.transparent,
      ),

      /// 受到 iconThemeData.isConcrete 的印象，需要全参数才不会进入 fallback
      iconTheme: const IconThemeData(
        size: 24.0,
        fill: 0.0,
        weight: 400.0,
        grade: 0.0,
        opticalSize: 48.0,
        color: Colors.white,
        opacity: 0.8,
      ),

      ///修改 FloatingActionButton的默认主题行为
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        foregroundColor: Colors.white,
        backgroundColor: color,
        shape: const CircleBorder(),
      ),
      appBarTheme: AppBarTheme(
        iconTheme: const IconThemeData(color: Colors.white, size: 24.0),
        backgroundColor: color,
        titleTextStyle: Typography.dense2021.titleLarge,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),

      // 如果需要去除对应的水波纹效果
      // splashFactory: NoSplash.splashFactory,
      // textButtonTheme: TextButtonThemeData(
      //   style: ButtonStyle(splashFactory: NoSplash.splashFactory),
      // ),
      // elevatedButtonTheme: ElevatedButtonThemeData(
      //   style: ButtonStyle(splashFactory: NoSplash.splashFactory),
      // ),
    );
  }
}
