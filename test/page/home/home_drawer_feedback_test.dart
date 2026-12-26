import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/localization/l10n/app_localizations.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_adaptive_shell.dart';
import 'package:gsy_github_app_flutter/model/user.dart';
import 'package:gsy_github_app_flutter/page/home/widget/home_drawer.dart';
import 'package:gsy_github_app_flutter/provider/app_state_provider.dart';
import 'package:gsy_github_app_flutter/redux/gsy_state.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:material_ui/material_ui.dart';
import 'package:redux/redux.dart';
import 'package:gsy_github_app_flutter/widget/gsy_tabbar_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Recorder extends AppPulseState {
  final cues = <PulseCue>[];

  @override
  void play(PulseCue cue) => cues.add(cue);
}

void main() {
  testWidgets('通过 AppBar 打开侧栏，初次挂载和关闭后重开各反馈一次', (tester) async {
    final recorder = _Recorder();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appPulseStateProvider.overrideWith(() => recorder)],
        child: const MaterialApp(
          home: GSYTabBarWidget(
            type: TabType.bottom,
            drawer: Drawer(child: Text('drawer')),
            tabItems: [Text('feed'), Text('trend')],
            tabViews: [SizedBox.shrink(), SizedBox.shrink()],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    tester
        .container()
        .read(appPulseStateProvider.notifier)
        .change(true, save: false);
    expect(recorder.cues, isEmpty);
    for (var n = 1; n <= 2; n++) {
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      expect(find.text('drawer'), findsOneWidget);
      expect(recorder.cues, List.filled(n, PulseCue.drawer));
      Navigator.pop(tester.element(find.text('drawer')));
      await tester.pumpAndSettle();
      expect(find.text('drawer'), findsNothing);
    }
  });

  testWidgets('抽屉只对主动操作的开关反馈，恢复设置、关闭音效和静音期间不播放', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final nav = GSYAdaptiveNavigation.instance;
    final original = nav.forceFullScreenDetail;
    addTearDown(() => nav.setForceFullScreenDetail(original));
    const url = 'https://example.invalid/drawer.png';
    final avatar = await tester.runAsync(() => createTestImage());
    PaintingBinding.instance.imageCache.putIfAbsent(
      const NetworkImage(url),
      () =>
          OneFrameImageStreamCompleter(Future.value(ImageInfo(image: avatar!))),
    );
    final recorder = _Recorder();
    final user = User.empty()..avatar_url = url;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appPulseStateProvider.overrideWith(() => recorder)],
        child: StoreProvider<GSYState>(
          store: Store(appReducer, initialState: GSYState(userInfo: user)),
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('en'),
            home: Scaffold(body: HomeDrawer()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(tester.element(find.byType(HomeDrawer)))!;
    Future<void> tap(String name, {PulseCue? expected}) async {
      final label = find.text(name);
      await tester.ensureVisible(label);
      await tester.pumpAndSettle();
      final count = recorder.cues.length;
      await tester.tap(label);
      await tester.pump();
      if (expected != null) {
        await tester.pump(expected.duration ~/ 10);
        expect(
          tester.getRect(label).width,
          greaterThan(tester.getSize(label).width),
        );
      }
      await tester.pumpAndSettle();
      expect(recorder.cues.skip(count), [
        if (expected == PulseCue.enable) PulseCue.refresh,
        if (expected != null) expected,
      ]);
    }

    recorder.change(true, save: false);
    await tester.pumpAndSettle();
    expect(recorder.cues, isEmpty);
    await tap(l10n.home_vibration, expected: PulseCue.toggle);
    await tap(
      l10n.home_force_full_screen_detail_title,
      expected: PulseCue.toggle,
    );
    await tap(l10n.home_change_grey, expected: PulseCue.toggle);
    await tap(l10n.home_pulse);
    await tap(l10n.home_vibration);
    await tap(l10n.home_pulse, expected: PulseCue.enable);
  });
}
