import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/config/config.dart';
import 'package:gsy_github_app_flutter/common/local/local_storage.dart';
import 'package:gsy_github_app_flutter/common/localization/l10n/app_localizations.dart';
import 'package:gsy_github_app_flutter/common/repositories/user_repository.dart';
import 'package:gsy_github_app_flutter/page/home/widget/pulse_prompt.dart';
import 'package:gsy_github_app_flutter/provider/app_state_provider.dart';
import 'package:gsy_github_app_flutter/redux/gsy_state.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:material_ui/material_ui.dart';
import 'package:redux/redux.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Recorder extends AppPulseState {
  final cues = <PulseCue>[];

  @override
  void play(PulseCue cue) => cues.add(cue);
}

void main() {
  late _Recorder recorder;
  late bool readyForUpdate;
  late AppLocalizations l10n;

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> enterHome(WidgetTester tester) async {
    recorder = _Recorder();
    late WidgetRef ref;
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [appPulseStateProvider.overrideWith(() => recorder)],
        child: MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Consumer(
            builder: (context, widgetRef, _) {
              ref = widgetRef;
              return const Scaffold();
            },
          ),
        ),
      ),
    );
    // 模拟重启时用新的 provider 容器恢复真实偏好，保留上一次的本地存储。
    final store = Store<GSYState>(appReducer, initialState: GSYState());
    await UserRepository.initUserInfo(store, ref);
    final context = tester.element(find.byType(Scaffold));
    l10n = AppLocalizations.of(context)!;
    readyForUpdate = false;
    showPulsePromptIfNeeded(context).then((_) => readyForUpdate = true);
    await tester.pumpAndSettle();
  }

  for (final enable in [true, false]) {
    testWidgets('首次选择 ${enable ? "开启" : "保持关闭"} 后记住偏好，重启不再提示或试听', (
      tester,
    ) async {
      await enterHome(tester);
      expect(find.text(l10n.home_pulse_prompt_title), findsOneWidget);
      expect(find.text(l10n.home_pulse_prompt_body), findsOneWidget);
      expect(tester.container().read(appPulseStateProvider), isFalse);
      expect(await LocalStorage.get(Config.PULSE_ENABLE), isNull);
      expect(recorder.cues, isEmpty);
      expect(readyForUpdate, isFalse);

      await tester.tap(
        find.text(enable ? l10n.home_pulse_enable : l10n.home_pulse_keep_off),
      );
      await tester.pump();
      expect(readyForUpdate, isFalse, reason: '退出动画期间不要叠加更新弹窗');
      await tester.pumpAndSettle();
      expect(readyForUpdate, isTrue);
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        recorder.cues,
        enable ? [PulseCue.refresh, PulseCue.enable] : isEmpty,
      );
      expect(
        recorder.cues.where((cue) => cue.hasAudio),
        enable ? [PulseCue.refresh] : isEmpty,
      );
      expect(tester.container().read(appPulseStateProvider), enable);
      expect(await LocalStorage.get(Config.PULSE_ENABLE), enable.toString());

      await enterHome(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(readyForUpdate, isTrue);
      expect(tester.container().read(appPulseStateProvider), enable);
      expect(recorder.cues, isEmpty);
    });
  }

  testWidgets('开启后离开弹窗依然可以播放，重复设置和恢复偏好不会重播试听', (tester) async {
    await enterHome(tester);
    await tester.tap(find.text(l10n.home_pulse_enable));
    await tester.pumpAndSettle();
    recorder.change(true);
    recorder.change(true, save: false);
    await tester.pump(const Duration(seconds: 1));
    GSYPulse.play(tester.element(find.byType(Scaffold)), PulseCue.star);
    expect(recorder.cues.where((cue) => cue.hasAudio), [
      PulseCue.refresh,
      PulseCue.star,
    ]);
  });

  testWidgets('返回键退出不写偏好，仍保持静音，下次进入时允许重新选择', (tester) async {
    await enterHome(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(await LocalStorage.get(Config.PULSE_ENABLE), isNull);
    expect(tester.container().read(appPulseStateProvider), isFalse);
    expect(recorder.cues, isEmpty);
    await enterHome(tester);
    expect(find.text(l10n.home_pulse_prompt_title), findsOneWidget);
  });
}
