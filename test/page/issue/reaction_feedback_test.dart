import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/localization/l10n/app_localizations.dart';
import 'package:gsy_github_app_flutter/model/reactions.dart';
import 'package:gsy_github_app_flutter/page/issue/widget/issue_item.dart';
import 'package:gsy_github_app_flutter/page/issue/widget/reactions_bar.dart';
import 'package:gsy_github_app_flutter/provider/app_state_provider.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:material_ui/material_ui.dart';

class _Recorder extends AppPulseState {
  final cues = <PulseCue>[];

  @override
  bool build() => true;

  @override
  void play(PulseCue cue) => cues.add(cue);
}

void main() {
  testWidgets('添加表情只在确认后反馈到新表情，删除后反馈到同一行的添加按钮', (tester) async {
    final recorder = _Recorder();
    final reactions = ValueNotifier(const Reactions(totalCount: 1, rocket: 1));
    addTearDown(reactions.dispose);
    late ValueChanged<PulseCue> confirm;
    final actions = <(String, bool)>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appPulseStateProvider.overrideWith(() => recorder)],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ValueListenableBuilder(
              valueListenable: reactions,
              builder: (context, value, _) => ReactionsBar(
                reactions: value,
                onToggle: (content, add, feedback) {
                  actions.add((content, add));
                  confirm = feedback;
                  reactions.value = value.increment(content, add ? 1 : -1);
                },
              ),
            ),
          ),
        ),
      ),
    );
    final add = find.text('+');
    final rocket = find.text('🚀');
    final heart = find.text('❤️');
    await tester.tap(add);
    await tester.pumpAndSettle();
    await tester.tap(find.text('heart'));
    await tester.pumpAndSettle();
    expect(actions, [('heart', true)]);
    expect(recorder.cues, isEmpty);
    final heartWidth = tester.getRect(heart).width;
    final rocketWidth = tester.getRect(rocket).width;
    final addWidth = tester.getRect(add).width;
    confirm(PulseCue.reaction);
    await tester.pump();
    await tester.pump(PulseCue.reaction.duration ~/ 10);
    expect(tester.getRect(heart).width, greaterThan(heartWidth));
    expect(tester.getRect(rocket).width, rocketWidth);
    expect(tester.getRect(add).width, addWidth);
    await tester.pumpAndSettle();

    // 快速响应在乐观 UI 重建前即到达，不能把反馈给即将消失的旧表情。
    await tester.tap(heart);
    expect(actions.last, ('heart', false));
    expect(recorder.cues, [PulseCue.reaction]);
    confirm(PulseCue.toggle);
    await tester.pump();
    expect(heart, findsNothing);
    await tester.pump();
    await tester.pump(PulseCue.toggle.duration ~/ 10);
    expect(tester.getRect(add).width, greaterThan(addWidth));
    expect(tester.getRect(rocket).width, rocketWidth);
    await tester.pumpAndSettle();
    expect(recorder.cues, [PulseCue.reaction, PulseCue.toggle]);

    // 同一路径的回滚不应触发，移除整行后旧请求也不能反馈到其他评论。
    await tester.tap(rocket);
    await tester.pump();
    reactions.value = const Reactions(totalCount: 1, rocket: 1);
    await tester.pumpAndSettle();
    expect(rocket, findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    confirm(PulseCue.toggle);
    expect(recorder.cues, [PulseCue.reaction, PulseCue.toggle]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('编辑菜单关闭后只反馈到原评论时间，不带动正文', (tester) async {
    const url = 'https://example.invalid/issue-author.png';
    final avatar = await tester.runAsync(() => createTestImage());
    PaintingBinding.instance.imageCache.putIfAbsent(
      const NetworkImage(url),
      () =>
          OneFrameImageStreamCompleter(Future.value(ImageInfo(image: avatar!))),
    );
    final recorder = _Recorder();
    late ValueChanged<PulseCue> confirm;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appPulseStateProvider.overrideWith(() => recorder)],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: IssueItem(
              IssueItemViewModel()
                ..issueComment = 'example comment'
                ..actionUserPic = url
                ..actionUser = 'user',
              hideBottom: true,
              onCommentPressed: (play) => confirm = play,
            ),
          ),
        ),
      ),
    );
    final time = find.text('---');
    final body = find.text('example comment');
    await tester.tap(body);
    await tester.pumpAndSettle();
    expect(recorder.cues, isEmpty);
    final beforeTime = tester.getRect(time);
    final beforeBody = tester.getRect(body);
    confirm(PulseCue.success);
    await tester.pump();
    await tester.pump(PulseCue.success.duration ~/ 5);
    expect(tester.getRect(time), isNot(beforeTime));
    expect(tester.getRect(body), beforeBody);
    expect(recorder.cues, [PulseCue.success]);
    await tester.pumpAndSettle();
    expect(tester.getRect(time), beforeTime);
  });
}
