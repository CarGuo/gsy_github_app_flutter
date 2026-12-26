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
  final preparations = <bool>[];

  @override
  bool build() => true;

  @override
  void prepareRefresh({required bool withOutcomes}) =>
      preparations.add(withOutcomes);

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

  Future<void> mount({Future<PulseCue> Function()? manual}) async {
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
              onManualRefresh: manual,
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
    expect(h.recorder.preparations, isEmpty);

    final drag = await h.pullPastTrigger();
    expect(h.recorder.preparations, [false]);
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
    expect(h.recorder.preparations, [false]);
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
    expect(h.recorder.preparations, isEmpty);
  });

  for (final cue in [
    PulseCue.newActivity,
    PulseCue.refresh,
    PulseCue.failure,
  ]) {
    testWidgets('动态页等待结果，只播放一次 ${cue.name}，自动刷新静音', (tester) async {
      final h = _PullHarness(tester);
      final reply = Completer<PulseCue>();
      var calls = 0;
      await h.mount(
        manual: () {
          calls++;
          return reply.future;
        },
      );
      final drag = await h.pullPastTrigger();
      expect(h.recorder.preparations, [true]);
      await drag.up();
      await h.waitForRefresh();
      expect(calls, 1);
      expect(h.requests, isEmpty);
      await tester.pump(const Duration(seconds: 1));
      expect(h.recorder.cues, [PulseCue.armed]);
      reply.complete(cue);
      // 8.2.5：先处理刷新结果，再绘制动效首帧。画板没有请求下一帧时，
      // 直接 pump 可能只处理回调，使半程采样落在动画起点。
      await tester.idle();
      await tester.pump();
      await tester.pump(cue.duration ~/ 2);
      expect(h.recorder.cues, [PulseCue.armed, cue]);
      final row = find.ancestor(
        of: find.text('0'),
        matching: find.byType(GSYPulse),
      );
      final transform = tester.widget<Transform>(
        find.descendant(of: row, matching: find.byType(Transform)).first,
      );
      if (cue == PulseCue.newActivity) {
        expect(transform.transform.getTranslation().y, lessThan(0));
      } else if (cue == PulseCue.failure) {
        expect(transform.transform.getTranslation().x, isNot(0));
      }
      await tester.pumpAndSettle();
      await h.simulatePull();
      await h.finishRefresh();
      expect(calls, 1);
      expect(h.recorder.cues.where((c) => c.hasAudio), [cue]);
      expect(h.recorder.preparations, [true]);
    });
  }

  testWidgets('手指越线后立即切走，即使刷新回调尚未开始也不能补播', (tester) async {
    final h = _PullHarness(tester);
    final reply = Completer<PulseCue>();
    await h.mount(manual: () => reply.future);
    final drag = await h.pullPastTrigger();
    await drag.up();
    expect(h.control.isLoading, isFalse);
    h.control.cancelRefreshFeedback();
    await h.waitForRefresh();
    reply.complete(PulseCue.newActivity);
    await tester.pumpAndSettle();
    expect(h.recorder.cues.where((c) => c.hasAudio), isEmpty);
  });

  testWidgets('保活页切走后不补播上次动态，下次手动刷新仍正常反馈', (tester) async {
    final h = _PullHarness(tester);
    var reply = Completer<PulseCue>();
    await h.mount(manual: () => reply.future);
    for (final leave in [true, false]) {
      reply = Completer<PulseCue>();
      final drag = await h.pullPastTrigger();
      await drag.up();
      await h.waitForRefresh();
      if (leave) h.control.cancelRefreshFeedback();
      reply.complete(PulseCue.newActivity);
      await tester.pumpAndSettle();
      expect(
        h.recorder.cues.where((c) => c.hasAudio),
        leave ? isEmpty : [PulseCue.newActivity],
      );
    }
  });

  testWidgets('结果返回前开关变化不会补播，关闭开关也不会漏出声音', (tester) async {
    final h = _PullHarness(tester);
    var reply = Completer<PulseCue>();
    await h.mount(manual: () => reply.future);
    for (final enable in [false, true]) {
      await h.setPulse(enable);
      reply = Completer<PulseCue>();
      final drag = await h.pullPastTrigger();
      await drag.up();
      await h.waitForRefresh();
      await h.setPulse(!enable);
      reply.complete(PulseCue.newActivity);
      await tester.pumpAndSettle();
    }
    expect(h.recorder.cues.where((c) => c.hasAudio), isEmpty);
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
    expect(h.recorder.preparations, isEmpty);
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
