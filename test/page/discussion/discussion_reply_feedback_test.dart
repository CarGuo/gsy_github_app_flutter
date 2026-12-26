import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart' show QueryResult;
import 'package:gsy_github_app_flutter/common/localization/l10n/app_localizations.dart';
import 'package:gsy_github_app_flutter/page/discussion/discussion_detail_page.dart';
import 'package:gsy_github_app_flutter/provider/app_state_provider.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:material_ui/material_ui.dart';

class _Response extends Fake implements QueryResult {
  new(this.data);
  @override
  final Map<String, dynamic> data;
  @override
  bool get hasException => false;
}

class _Recorder extends AppPulseState {
  final sounds = <PulseCue>[];
  @override
  bool build() => true;
  @override
  void play(PulseCue cue) {
    if (cue.hasAudio) sounds.add(cue);
  }
}

void main() {
  testWidgets('讨论还有下一页时，回复成功后重拉保留确认勾并禁用重复提交', (tester) async {
    const avatarUrl = 'https://example.invalid/discussion-author.png';
    final avatar = await tester.runAsync(() => createTestImage());
    PaintingBinding.instance.imageCache.putIfAbsent(
      const NetworkImage(avatarUrl),
      () =>
          OneFrameImageStreamCompleter(Future.value(ImageInfo(image: avatar!))),
    );
    final recorder = _Recorder();
    final reload = Completer<QueryResult>();
    final result = Completer<QueryResult>();
    final discussion = _Response({
      'repository': {
        'discussion': {
          'id': 'D1',
          'title': 'Question',
          'author': {'avatarUrl': avatarUrl},
          'comments': {
            'totalCount': 31,
            'pageInfo': {'hasNextPage': true, 'endCursor': 'cursor'},
          },
        },
      },
    });
    var reads = 0;
    final requests = <String>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appPulseStateProvider.overrideWith(() => recorder)],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DiscussionDetailPage(
            'owner',
            'repo',
            1,
            getDiscussion: (_, _, _) =>
                ++reads == 1 ? Future.value(discussion) : reload.future,
            addComment: ({required discussionId, required body}) {
              requests.add('$discussionId/$body');
              return result.future;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final reply = find.widgetWithText(TextButton, 'Reply');
    final pulse = find.ancestor(of: reply, matching: find.byType(GSYPulse));
    final state = tester.state<GSYPulseState>(pulse);
    await tester.tap(reply);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'message');
    await tester.tap(find.text('ok'));
    await tester.pump();
    expect(requests, ['D1/message']);
    expect(recorder.sounds, isEmpty);
    result.complete(
      _Response({
        'addDiscussionComment': {
          'comment': {'id': 'C1'},
        },
      }),
    );
    await tester.pump();
    await tester.pump(PulseCue.send.duration ~/ 2);
    expect(reads, 2);
    expect(tester.state<GSYPulseState>(pulse), same(state));
    expect(tester.widget<TextButton>(reply).onPressed, isNull);
    final paint = find
        .descendant(of: pulse, matching: find.byType(CustomPaint))
        .first;
    expect(
      paint,
      paints
        ..circle()
        ..path(),
    );
    expect(recorder.sounds, [PulseCue.send]);
    await tester.pump(PulseCue.send.duration);
    expect(tester.widget<CustomPaint>(paint).foregroundPainter, isNull);
    reload.complete(discussion);
    await tester.pumpAndSettle();
    expect(tester.state<GSYPulseState>(pulse), same(state));
    expect(tester.widget<TextButton>(reply).onPressed, isNotNull);
    expect(recorder.sounds, [PulseCue.send]);
  });
}
