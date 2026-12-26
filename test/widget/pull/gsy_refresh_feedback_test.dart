import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/localization/l10n/app_localizations.dart';
import 'package:gsy_github_app_flutter/provider/app_state_provider.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:gsy_github_app_flutter/widget/pull/gsy_pull_new_load_widget.dart';
import 'package:gsy_github_app_flutter/widget/pull/gsy_rive_pull_animation.dart';
import 'package:material_ui/material_ui.dart';

class _PulseRecorder extends AppPulseState {
  final cues = <PulseCue>[];

  @override
  bool build() => true;

  @override
  void play(PulseCue cue) => cues.add(cue);
}

// 这里验证手势、刷新回调与 Pulse 触发次数。画板渲染由真机冒烟验证。
class _PullHarness(final WidgetTester tester) {
  final recorder = _PulseRecorder();
  final scroll = ScrollController();
  final control = GSYPullLoadWidgetControl()
    ..needHeader = false
    ..needLoadMore = false
    ..dataList = List.generate(30, (i) => i);
  final requests = <Completer<void>>[];
  final indicator = find.byType(GSYRivePullAnimation);

  Future<void> mount() async {
    addTearDown(scroll.dispose);
    addTearDown(control.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appPulseStateProvider.overrideWith(() => recorder),
          appVibrationStateProvider.overrideWithValue(false),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: GSYPullLoadWidget(
              control,
              (_, index) => SizedBox(height: 60, child: Text('$index')),
              () {
                final pending = Completer<void>();
                requests.add(pending);
                return pending.future;
              },
              null,
              scrollController: scroll,
              userIos: true,
            ),
          ),
        ),
      ),
    );
  }

  // 刷新过程中星空会持续重绘，按真实的回调开始条件等待。
  Future<void> waitForRefresh() async {
    for (var i = 0; i < 30 && !control.isLoading; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(control.isLoading, isTrue);
    expect(tester.widget<GSYRivePullAnimation>(indicator).playAuto, isTrue);
  }

  Future<void> setPulse(bool enabled) async {
    tester
        .container()
        .read(appPulseStateProvider.notifier)
        .change(enabled, save: false);
    await tester.pump();
  }

  Future<void> finishRefresh() async {
    requests.last.complete();
    await tester.pumpAndSettle();
    expect(indicator, findsNothing);
  }

  Future<void> simulatePull() async {
    final animation = scroll.animateTo(
      -141,
      duration: const Duration(milliseconds: 600),
      curve: Curves.linear,
    );
    await waitForRefresh();
    await animation;
  }

  Future<TestGesture> beginPull() async {
    final gesture = await tester.startGesture(
      tester.getRect(find.byType(CustomScrollView)).topCenter +
          const Offset(0, 60),
    );
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 50));
    await tester.pump();
    expect(scroll.offset, inExclusiveRange(-iosRefreshHeight, 0));
    expect(indicator, findsOneWidget);
    return gesture;
  }

  Future<TestGesture> pullPastTrigger() async {
    final drag = await beginPull();
    await drag.moveBy(const Offset(0, 320));
    await tester.pump();
    expect(
      tester.widget<GSYRivePullAnimation>(indicator).pulledExtent,
      greaterThan(iosRefreshHeight),
    );
    return drag;
  }
}

void main() {
  testWidgets('动态页首次模拟下拉及手动刷新后的恢复下拉静音，手动越线有光晕，仅松手刷新响一次', (tester) async {
    final h = _PullHarness(tester);
    await h.mount();
    await h.simulatePull();
    expect(h.requests, hasLength(1));
    await h.finishRefresh();
    expect(h.recorder.cues, isEmpty);

    final drag = await h.pullPastTrigger();
    expect(h.recorder.cues, [PulseCue.armed]);
    expect(h.recorder.cues.where((cue) => cue.hasAudio), isEmpty);
    await drag.moveBy(const Offset(0, 20));
    await tester.pump();
    expect(h.requests, hasLength(1));
    expect(h.recorder.cues, [PulseCue.armed]);
    await drag.up();
    await h.waitForRefresh();
    expect(h.requests, hasLength(2));
    expect(h.recorder.cues, [PulseCue.armed, PulseCue.refresh]);
    expect(h.recorder.cues.where((cue) => cue.hasAudio), [PulseCue.refresh]);
    await h.setPulse(false);
    await h.setPulse(true);
    await h.finishRefresh();
    expect(h.recorder.cues, [PulseCue.armed, PulseCue.refresh]);

    await h.simulatePull();
    expect(h.requests, hasLength(3));
    await h.finishRefresh();
    expect(h.recorder.cues, [PulseCue.armed, PulseCue.refresh]);
  });

  testWidgets('静音期间手动下拉仍刷新，打开开关也不会补播', (tester) async {
    final h = _PullHarness(tester);
    await h.mount();
    await h.setPulse(false);
    final drag = await h.pullPastTrigger();
    await drag.up();
    await h.waitForRefresh();
    expect(h.requests, hasLength(1));
    await h.setPulse(true);
    await h.finishRefresh();
    expect(h.recorder.cues, isEmpty);
  });

  testWidgets('短拖松开后不刷新也不播放反馈', (tester) async {
    final h = _PullHarness(tester);
    await h.mount();
    final drag = await h.beginPull();
    await drag.up();
    await tester.pumpAndSettle();
    expect(h.indicator, findsNothing);
    expect(h.requests, isEmpty);
    expect(h.recorder.cues, isEmpty);
  });

  testWidgets('手动越线后同一帧立即松手保留反馈', (tester) async {
    final h = _PullHarness(tester);
    await h.mount();
    final drag = await h.beginPull();
    await drag.moveBy(const Offset(0, 320));
    await drag.up();
    await h.waitForRefresh();
    expect(h.requests, hasLength(1));
    await h.finishRefresh();
    expect(h.recorder.cues, [PulseCue.armed, PulseCue.refresh]);
  });

  testWidgets('恢复前台的模拟下拉接管短拖回弹时保持静音', (tester) async {
    final h = _PullHarness(tester);
    await h.mount();
    final drag = await h.beginPull();
    await drag.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(h.scroll.offset, inExclusiveRange(-iosRefreshHeight, 0));
    await h.simulatePull();
    expect(h.requests, hasLength(1));
    await h.finishRefresh();
    expect(h.recorder.cues, isEmpty);
  });
}
