import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/provider/app_state_provider.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';

class _Recorder extends AppPulseState {
  final played = <PulseCue>[];

  @override
  bool build() => true;

  @override
  void play(PulseCue cue) => played.add(cue);
}

void main() {
  testWidgets('编辑弹窗只在打开时反馈，减少动态效果时不启动动画', (tester) async {
    final recorder = _Recorder();
    final scope = appPulseStateProvider.overrideWith(() => recorder);
    final target = GlobalKey<GSYPulseState>();
    Widget mount(bool reduce) => ProviderScope(
      overrides: [scope],
      child: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: Center(
          child: GSYPulse(
            key: target,
            playOnMount: true,
            cue: PulseCue.open,
            child: const SizedBox.square(dimension: 100),
          ),
        ),
      ),
    );

    await tester.pumpWidget(mount(true));
    await tester.pumpWidget(mount(true));
    expect(recorder.played, [PulseCue.open]);
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(mount(false));
    final box = find.byType(SizedBox);
    expect(tester.getRect(box).width, 100);

    final state = target.currentState!;
    GSYPulse.play(state.context, PulseCue.reaction, target: state);
    await tester.pump();
    await tester.pump(PulseCue.reaction.duration ~/ 10);
    expect(tester.getRect(box).width, greaterThan(100));
    await tester.pumpAndSettle();
    expect(tester.getRect(box).width, 100);
    expect(recorder.played, [PulseCue.open, PulseCue.reaction]);
  });

  testWidgets('确认加星画星点，发送画勾，静音操作和减弱动效不留下标记', (tester) async {
    final recorder = _Recorder();
    final scope = appPulseStateProvider.overrideWith(() => recorder);
    late ValueChanged<PulseCue> play;
    Widget mount(bool reduce) => ProviderScope(
      overrides: [scope],
      child: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: Center(
          child: GSYPulse.control(
            highlightResult: true,
            builder: (callback) {
              play = callback;
              return const SizedBox(width: 64, height: 44);
            },
          ),
        ),
      ),
    );
    final target = find.byType(CustomPaint);
    CustomPainter? painter() =>
        tester.widget<CustomPaint>(target).foregroundPainter;
    await tester.pumpWidget(mount(false));
    expect(painter(), isNull);
    for (final cue in [PulseCue.star, PulseCue.unstar, PulseCue.send]) {
      play(cue);
      await tester.pump();
      await tester.pump(cue.duration ~/ 2);
      if (cue == PulseCue.star) {
        expect(
          target,
          paints
            ..path()
            ..path()
            ..path(),
        );
      } else if (cue == PulseCue.send) {
        expect(
          target,
          paints
            ..circle(radius: 8)
            ..path(),
        );
      } else {
        expect(painter(), isNull);
      }
      await tester.pumpAndSettle();
      expect(painter(), isNull);
    }
    await tester.pumpWidget(mount(true));
    play(PulseCue.send);
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    expect(painter(), isNull);
    expect(recorder.played.where((cue) => cue.hasAudio), [
      PulseCue.star,
      PulseCue.send,
      PulseCue.send,
    ]);
  });

  testWidgets('连续点按控件时从头播放新动作，复位后关闭反馈和已卸载回调均不重播', (tester) async {
    final recorder = _Recorder();
    var cue = PulseCue.clear;
    late ValueChanged<PulseCue> play;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appPulseStateProvider.overrideWith(() => recorder)],
        child: MediaQuery(
          data: const MediaQueryData(),
          child: Center(
            child: GSYPulse.control(
              builder: (onPlay) {
                play = onPlay;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onPlay(cue),
                  child: const SizedBox.square(dimension: 64),
                );
              },
            ),
          ),
        ),
      ),
    );
    final button = find.byType(GestureDetector);
    Transform transform() => tester.widget<Transform>(find.byType(Transform));
    expect(recorder.played, isEmpty);
    expect(transform().transform.isIdentity(), isTrue);

    await tester.tap(button);
    await tester.pump();
    await tester.pump(cue.duration ~/ 10);
    expect(transform().transform.entry(0, 3), lessThan(0));
    expect(transform().transformHitTests, isFalse);

    cue = PulseCue.share;
    await tester.tap(button);
    await tester.pump();
    expect(transform().transform.isIdentity(), isTrue);
    await tester.pump(cue.duration ~/ 10);
    expect(transform().transform.entry(0, 3), 0);
    expect(transform().transform.entry(1, 3), lessThan(0));
    await tester.pumpAndSettle();
    expect(transform().transform.isIdentity(), isTrue);
    expect(recorder.played, [PulseCue.clear, PulseCue.share]);

    recorder.change(false, save: false);
    await tester.tap(button);
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    expect(recorder.played, [PulseCue.clear, PulseCue.share]);
    recorder.change(true, save: false);
    await tester.pumpWidget(const SizedBox.shrink());
    play(PulseCue.send);
    await tester.pump();
    expect(recorder.played, [PulseCue.clear, PulseCue.share]);
  });
}
