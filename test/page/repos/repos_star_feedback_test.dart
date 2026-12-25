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

  testWidgets('仅加星成功触发一次反馈，首次加载、请求中、失败和取消加星均静音', (tester) async {
    await mountFooter(tester);

    await tester.tap(find.text('Star'));
    await tester.pump();
    expect(network.requests, [false]);
    expect(recorder.cues, isEmpty);
    network.pending.complete(DataResult(null, false));
    await tester.pumpAndSettle();
    expect(recorder.cues, isEmpty);

    await tester.tap(find.text('Star'));
    await tester.pump();
    expect(network.requests, [false, false]);
    expect(recorder.cues, isEmpty);
    network.pending.complete(DataResult(null, true));
    await tester.pump();
    await tester.pump(PulseCue.star.duration ~/ 10);
    final unstar = find.text('UnStar');
    expect(
      tester.getRect(unstar).width,
      greaterThan(tester.getSize(unstar).width),
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(unstar).width, tester.getSize(unstar).width);
    expect(recorder.cues, [PulseCue.star]);

    await tester.tap(unstar);
    await tester.pump();
    expect(network.requests, [false, false, true]);
    network.pending.complete(DataResult(null, true));
    await tester.pumpAndSettle();
    expect(find.text('Star'), findsOneWidget);
    expect(recorder.cues, [PulseCue.star]);

    recorder.change(false, save: false);
    await tester.pump();
    await tester.tap(find.text('Star'));
    await tester.pump();
    expect(network.requests, [false, false, true, false]);
    network.pending.complete(DataResult(null, true));
    await tester.pump();
    await tester.pump(PulseCue.star.duration ~/ 10);
    expect(tester.getRect(unstar).width, tester.getSize(unstar).width);
    await tester.pumpAndSettle();
    expect(recorder.cues, [PulseCue.star]);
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
    await tester.pump(PulseCue.toggle.duration ~/ 10);
    final unwatch = find.text('UnWatch');
    expect(
      tester.getRect(unwatch).width,
      greaterThan(tester.getSize(unwatch).width),
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(unwatch).width, tester.getSize(unwatch).width);
    expect(recorder.cues, [PulseCue.toggle]);

    await tester.tap(unwatch);
    await tester.pump();
    expect(network.watchRequests, [false, false, true]);
    network.pending.complete(DataResult(null, true));
    await tester.pumpAndSettle();
    expect(recorder.cues, [PulseCue.toggle, PulseCue.toggle]);
    expect(network.requests, isEmpty);

    recorder.change(false, save: false);
    await tester.pump();
    await tester.tap(find.text('Watch'));
    await tester.pump();
    network.pending.complete(DataResult(null, true));
    await tester.pumpAndSettle();
    expect(unwatch, findsOneWidget);
    expect(recorder.cues, [PulseCue.toggle, PulseCue.toggle]);
  });
}
