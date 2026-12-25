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
  testWidgets('编辑弹窗只在打开时反馈，减少动态效果时保留声音且不启动动画', (tester) async {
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
}
