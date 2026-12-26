import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/localization/l10n/app_localizations.dart';
import 'package:gsy_github_app_flutter/common/repositories/data_result.dart';
import 'package:gsy_github_app_flutter/model/repository_ql.dart';
import 'package:gsy_github_app_flutter/page/repos/provider/repos_detail_provider.dart';
import 'package:gsy_github_app_flutter/page/repos/provider/repos_network_provider.dart';
import 'package:gsy_github_app_flutter/page/repos/repostory_detail_info_page.dart';
import 'package:gsy_github_app_flutter/provider/app_state_provider.dart';
import 'package:gsy_github_app_flutter/widget/gsy_bottom_action_bar.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _OfflineNetwork extends Fake implements ReposNetWorkProvider {
  bool starred = false;
  bool watching = false;
  final requests = <bool>[];
  final watchRequests = <bool>[];
  late Completer<DataResult> pending;

  @override
  Future<DataResult> getRepositoryDetailRequest(
    String userName,
    String reposName,
    String branch, {
    needDb = true,
  }) async => DataResult(
    RepositoryQL(
      isStared: starred,
      isSubscription: watching ? 'SUBSCRIBED' : 'UNSUBSCRIBED',
    ),
    true,
  );

  @override
  Future<DataResult> getRepositoryEventRequest(
    String userName,
    String reposName, {
    page = 0,
    needDb = false,
  }) async => DataResult([], true);

  @override
  Future<DataResult> doRepositoryStarRequest(
    String userName,
    String reposName,
    star,
  ) async {
    requests.add(star);
    pending = Completer<DataResult>();
    final result = await pending.future;
    if (result.result) starred = !star;
    return result;
  }

  @override
  Future<DataResult> doRepositoryWatchRequest(
    String userName,
    String reposName,
    watch,
  ) async {
    watchRequests.add(watch);
    pending = Completer<DataResult>();
    final result = await pending.future;
    if (result.result) watching = !watch;
    return result;
  }
}

class _PulseRecorder extends AppPulseState {
  final cues = <PulseCue>[];

  @override
  bool build() => true;

  @override
  void play(PulseCue cue) => cues.add(cue);
}

// 保留信息页的 requestRefresh → getReposStatus → _getBottomWidget 链路。
// 仅挂载详情页的底栏，避免无关的头像网络请求和下拉动画。
class _FooterHost extends ReposDetailInfoPage {
  @override
  ReposDetailInfoPageState createState() => _FooterHostState();
}

class _FooterHostState extends ReposDetailInfoPageState {
  @override
  void showRefreshLoading() => scheduleMicrotask(handleRefresh);

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final buttons = context.watch<ReposDetailProvider>().footerButtons;
    return Scaffold(
      bottomNavigationBar: GSYBottomAppBar(rowContents: buttons ?? const []),
    );
  }
}

void main() {
  late _OfflineNetwork network;
  late _PulseRecorder recorder;

  Future<void> mountFooter(WidgetTester tester) async {
    network = _OfflineNetwork();
    recorder = _PulseRecorder();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appPulseStateProvider.overrideWith(() => recorder)],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ChangeNotifierProvider(
            create: (_) =>
                ReposDetailProvider(userName: 'test', reposName: 'offline')
                  ..network = network,
            child: _FooterHost(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(recorder.cues, isEmpty);
  }

  Matrix4 buttonMotion(WidgetTester tester, String label) {
    final pulse = find.ancestor(
      of: find.text(label),
      matching: find.byType(GSYPulse),
    );
    final transform = find.descendant(
      of: pulse,
      matching: find.byType(Transform),
    );
    return tester.widget<Transform>(transform.first).transform;
  }

  testWidgets('加星失败时只轻摇一次，重试成功上抬，取消成功回弹，请求中和关闭反馈时静音', (tester) async {
    await mountFooter(tester);

    await tester.tap(find.text('Star'));
    await tester.pump();
    expect(network.requests, [false]);
    expect(recorder.cues, isEmpty);
    network.pending.complete(DataResult(null, false));
    await tester.pump();
    await tester.pump(PulseCue.failure.duration ~/ 10);
    expect(buttonMotion(tester, 'Star').entry(0, 3), lessThan(0));
    expect(buttonMotion(tester, 'Watch').isIdentity(), isTrue);
    await tester.pumpAndSettle();
    expect(buttonMotion(tester, 'Star').isIdentity(), isTrue);
    expect(recorder.cues, [PulseCue.failure]);
    recorder.cues.clear();

    await tester.tap(find.text('Star'));
    await tester.pump();
    expect(network.requests, [false, false]);
    expect(recorder.cues, isEmpty);
    network.pending.complete(DataResult(null, true));
    await tester.pump();
    await tester.pump(PulseCue.star.duration ~/ 10);
    final unstar = find.text('UnStar');
    expect(buttonMotion(tester, 'UnStar').entry(1, 3), lessThan(0));
    final starFeedback = tester.widget<Transform>(find.descendant(
      of: find.ancestor(of: unstar, matching: find.byType(GSYPulse)),
      matching: find.byType(Transform),
    ).first);
    expect(starFeedback.child, isA<CustomPaint>());
    expect(find.byWidget(starFeedback.child!), paints..path()..path()..path());
    expect(buttonMotion(tester, 'Watch').isIdentity(), isTrue);
    await tester.pumpAndSettle();
    expect(buttonMotion(tester, 'UnStar').isIdentity(), isTrue);
    expect(tester.getRect(unstar).width, tester.getSize(unstar).width);
    expect(recorder.cues, [PulseCue.star]);

    await tester.tap(unstar);
    await tester.pump();
    expect(network.requests, [false, false, true]);
    expect(recorder.cues, [PulseCue.star]);
    network.pending.complete(DataResult(null, true));
    await tester.pump();
    await tester.pump(PulseCue.unstar.duration ~/ 10);
    expect(buttonMotion(tester, 'Star').entry(1, 3), greaterThan(0));
    await tester.pumpAndSettle();
    expect(find.text('Star'), findsOneWidget);
    expect(buttonMotion(tester, 'Star').isIdentity(), isTrue);
    expect(recorder.cues, [PulseCue.star, PulseCue.unstar]);
    expect(recorder.cues.where((cue) => cue.hasAudio), [PulseCue.star]);

    recorder.change(false, save: false);
    await tester.pump();
    await tester.tap(find.text('Star'));
    await tester.pump();
    expect(network.requests, [false, false, true, false]);
    network.pending.complete(DataResult(null, true));
    await tester.pump();
    await tester.pump(PulseCue.star.duration ~/ 10);
    expect(buttonMotion(tester, 'UnStar').isIdentity(), isTrue);
    expect(tester.getRect(unstar).width, tester.getSize(unstar).width);
    await tester.pumpAndSettle();
    expect(recorder.cues, [PulseCue.star, PulseCue.unstar]);
  });

  testWidgets('关注与取消关注各反馈一次，失败和关闭开关后不触发', (tester) async {
    await mountFooter(tester);
    await tester.tap(find.text('Watch'));
    await tester.pump();
    expect(network.watchRequests, [false]);
    expect(recorder.cues, isEmpty);
    network.pending.complete(DataResult(null, false));
    await tester.pumpAndSettle();
    expect(recorder.cues, isEmpty);

    await tester.tap(find.text('Watch'));
    await tester.pump();
    network.pending.complete(DataResult(null, true));
    await tester.pump();
    await tester.pump(PulseCue.watch.duration ~/ 10);
    final unwatch = find.text('UnWatch');
    final rotation = buttonMotion(tester, 'UnWatch');
    expect(rotation.entry(1, 0), greaterThan(0));
    expect(rotation.entry(0, 1), -rotation.entry(1, 0));
    expect(buttonMotion(tester, 'Star').isIdentity(), isTrue);
    await tester.pumpAndSettle();
    expect(buttonMotion(tester, 'UnWatch').isIdentity(), isTrue);
    expect(tester.getRect(unwatch).width, tester.getSize(unwatch).width);
    expect(recorder.cues, [PulseCue.watch]);

    await tester.tap(unwatch);
    await tester.pump();
    expect(network.watchRequests, [false, false, true]);
    expect(recorder.cues, [PulseCue.watch]);
    network.pending.complete(DataResult(null, true));
    await tester.pump();
    await tester.pump(PulseCue.watch.duration ~/ 10);
    expect(buttonMotion(tester, 'Watch').entry(1, 0), greaterThan(0));
    await tester.pumpAndSettle();
    expect(buttonMotion(tester, 'Watch').isIdentity(), isTrue);
    expect(recorder.cues, [PulseCue.watch, PulseCue.watch]);
    expect(network.requests, isEmpty);

    recorder.change(false, save: false);
    await tester.pump();
    await tester.tap(find.text('Watch'));
    await tester.pump();
    network.pending.complete(DataResult(null, true));
    await tester.pump();
    await tester.pump(PulseCue.watch.duration ~/ 10);
    expect(buttonMotion(tester, 'UnWatch').isIdentity(), isTrue);
    await tester.pumpAndSettle();
    expect(unwatch, findsOneWidget);
    expect(recorder.cues, [PulseCue.watch, PulseCue.watch]);
  });
}
