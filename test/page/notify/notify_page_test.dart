import 'dart:async';

import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/config/config.dart';
import 'package:gsy_github_app_flutter/common/localization/l10n/app_localizations.dart';
import 'package:gsy_github_app_flutter/common/repositories/data_result.dart';
import 'package:gsy_github_app_flutter/model/notification.dart' as model;
import 'package:gsy_github_app_flutter/page/notify/notify_page.dart';
import 'package:gsy_github_app_flutter/provider/app_state_provider.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:material_ui/material_ui.dart';

DataResult _page(String name, [int count = Config.PAGE_SIZE]) {
  return DataResult(
    List.generate(
      count,
      (i) => model.Notification.fromJson({
        'id': '$name-$i',
        'unread': true,
        'reason': 'subscribed',
        'updated_at': '2026-12-01T00:00:00Z',
        'repository': {'full_name': 'owner/$name'},
        'subject': {'type': 'Issue', 'title': '$name-$i'},
      }),
    ),
    true,
  );
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 5),
  );
}

class _Requests(final List<FutureOr<DataResult>> responses) {
  final calls = <(bool, bool, int)>[];

  Future<EasyRefresh> mount(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: NotifyPage(
          loadNotifications: (all, participating, page) async {
            calls.add((all, participating, page));
            return responses.removeAt(0);
          },
        ),
      ),
    );
    await _settle(tester);
    expect(calls, [(false, false, 1)]);
    return tester.widget<EasyRefresh>(find.byType(EasyRefresh));
  }
}

class _Recorder extends AppPulseState {
  final cues = <PulseCue>[];

  @override
  bool build() => true;

  @override
  void play(PulseCue cue) => cues.add(cue);
}

void main() {
  testWidgets('筛选真实变更只反馈一次，重选和分类切换时自动清理不会重播', (tester) async {
    final recorder = _Recorder();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appPulseStateProvider.overrideWith(() => recorder)],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NotifyPage(
            loadNotifications: (_, _, _) async => _page('demo', 1),
          ),
        ),
      ),
    );
    await _settle(tester);
    await tester.tap(find.text('All reasons'));
    await _settle(tester);
    expect(recorder.cues, isEmpty);

    final chip = find.widgetWithText(ChoiceChip, 'You watch this repo (1)');
    await tester.tap(chip);
    await tester.pump();
    await tester.pump(PulseCue.filter.duration ~/ 10);
    expect(tester.getRect(chip).width, greaterThan(tester.getSize(chip).width));
    await _settle(tester);
    await tester.tap(chip);
    await _settle(tester);
    expect(recorder.cues, [PulseCue.filter, PulseCue.clear]);

    final funnel = find.byIcon(Icons.filter_list);
    Future<void> pickRepo() async {
      await tester.tap(funnel);
      await _settle(tester);
      await tester.tap(find.widgetWithText(ListTile, 'owner/demo'));
      await tester.pump();
      await tester.pump(PulseCue.filter.duration ~/ 10);
    }

    await pickRepo();
    expect(
      tester.getRect(funnel).width,
      greaterThan(tester.getSize(funnel).width),
    );
    await _settle(tester);
    await pickRepo();
    await _settle(tester);
    expect(recorder.cues, [PulseCue.filter, PulseCue.clear, PulseCue.filter]);
    await tester.tap(find.byIcon(Icons.close));
    await _settle(tester);
    expect(recorder.cues.last, PulseCue.clear);
    await tester.tap(chip);
    await _settle(tester);
    recorder.cues.clear();
    await tester.tap(find.text('Part'));
    await _settle(tester);
    expect(recorder.cues, [PulseCue.filter]);
  });

  testWidgets('同页刷新能完成，空首页清空列表并锁定页脚，刷新后可以再翻页', (tester) async {
    final requests = _Requests([
      _page('old', 1),
      _page('empty', 0),
      _page('new'),
      _page('last', 1),
    ]);
    final refresh = await requests.mount(tester);
    final controller = refresh.controller!;
    expect(find.text('old-0'), findsOneWidget);

    await controller.callRefresh(duration: null);
    await _settle(tester);
    expect(requests.calls, [(false, false, 1), (false, false, 1)]);
    expect(find.text('old-0'), findsNothing);
    expect(controller.headerState?.mode, IndicatorMode.inactive);
    expect(controller.footerState?.result, IndicatorResult.noMore);
    expect(await refresh.onLoad!(), IndicatorResult.noMore);
    expect(requests.calls, hasLength(2));

    await controller.callRefresh(duration: null);
    await _settle(tester);
    expect(find.text('new-0'), findsOneWidget);
    expect(controller.footerState?.result, IndicatorResult.success);
    await controller.callLoad(duration: null);
    await _settle(tester);
    expect(requests.calls.last, (false, false, 2));
    expect(controller.footerState?.result, IndicatorResult.noMore);
    expect(find.text('You watch this repo (21)'), findsOneWidget);
  });

  testWidgets('未读第 2 页切到参与，从第 1 页开始并清除列表和本地筛选', (tester) async {
    final pending = Completer<DataResult>();
    final requests = _Requests([
      _page('unread'),
      _page('more', 13),
      pending.future,
      _page('all', 1),
    ]);
    final refresh = await requests.mount(tester);
    expect(await refresh.onLoad!(), IndicatorResult.noMore);
    await _settle(tester);
    expect(requests.calls.last, (false, false, 2));
    await tester.tap(find.text('You watch this repo (33)'));
    await _settle(tester);
    await tester.tap(find.text('All repos'));
    await _settle(tester);
    await tester.tap(find.text('owner/more'));
    await _settle(tester);
    expect(find.text('more-0'), findsOneWidget);

    await tester.tap(find.text('Part'));
    await _settle(tester);
    expect(requests.calls.last, (false, true, 1));
    expect(find.text('All repos'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text('more-0'), findsNothing);
    pending.complete(_page('part', 0));
    await _settle(tester);
    expect(refresh.controller!.footerState?.result, IndicatorResult.noMore);
    expect(find.byType(ChoiceChip), findsNothing);

    await tester.tap(find.text('All'));
    await _settle(tester);
    expect(requests.calls.last, (true, false, 1));
    expect(find.text('all-0'), findsOneWidget);
    expect(
      tester.widget<ChoiceChip>(find.byType(ChoiceChip).first).selected,
      isTrue,
    );
  });

  testWidgets('切换分类结束旧分页回调，迟到的分页和刷新均不能覆盖新列表', (tester) async {
    final oldLoad = Completer<DataResult>();
    final oldRefresh = Completer<DataResult>();
    final requests = _Requests([
      _page('unread'),
      oldLoad.future,
      oldRefresh.future,
      _page('latest', 1),
    ]);
    final refresh = await requests.mount(tester);
    final load = refresh.onLoad!();
    final duplicate = refresh.onLoad!();
    expect(requests.calls, hasLength(2));

    await tester.tap(find.text('Part'));
    await _settle(tester);
    expect(await load, IndicatorResult.none);
    expect(await duplicate, IndicatorResult.none);
    await tester.tap(find.text('Unread'));
    await _settle(tester);
    expect(find.text('latest-0'), findsOneWidget);
    oldLoad.complete(_page('late-load'));
    oldRefresh.complete(_page('late-refresh'));
    await _settle(tester);
    expect(find.text('latest-0'), findsOneWidget);
    expect(find.text('You watch this repo (1)'), findsOneWidget);
    expect(refresh.controller!.footerState?.result, IndicatorResult.noMore);
    expect(requests.calls, [
      (false, false, 1),
      (false, false, 2),
      (false, true, 1),
      (false, false, 1),
    ]);
  });

  testWidgets('连续刷新同一分类，旧响应先到也不能结束新请求或放行分页', (tester) async {
    final first = Completer<DataResult>();
    final second = Completer<DataResult>();
    final requests = _Requests([_page('old'), first.future, second.future]);
    final refresh = await requests.mount(tester);
    final previous = refresh.onRefresh!();
    final latest = refresh.onRefresh!();
    expect(await previous, IndicatorResult.none);
    first.complete(_page('stale'));
    await _settle(tester);
    expect(find.text('old-0'), findsOneWidget);
    final loading = refresh.onLoad!();
    expect(requests.calls.map((call) => call.$3), [1, 1, 1]);
    second.complete(_page('latest', 1));
    expect(await latest, IndicatorResult.success);
    expect(await loading, IndicatorResult.success);
    await _settle(tester);
    expect(find.text('latest-0'), findsOneWidget);
    expect(refresh.controller!.footerState?.result, IndicatorResult.noMore);
  });

  testWidgets('分页和刷新失败保留已有进度，重试不跳页，末页不重复请求', (tester) async {
    final failedPage = Completer<DataResult>();
    final error = Completer<DataResult>();
    final requests = _Requests([
      _page('old'),
      failedPage.future,
      _page('next'),
      error.future,
      _page('end', 0),
    ]);
    final refresh = await requests.mount(tester);
    final controller = refresh.controller!;
    await controller.callLoad(duration: null);
    for (var i = 0; i < 50 && requests.calls.length == 1; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(controller.footerState?.mode, IndicatorMode.processing);
    final loading = refresh.onLoad!();
    failedPage.complete(DataResult(null, false));
    expect(await loading, IndicatorResult.fail);
    // EasyRefresh 回到 inactive 时会清除 fail，需在处理完成时检查结果。
    expect(controller.footerState?.result, IndicatorResult.fail);
    await _settle(tester);
    expect(controller.footerState?.mode, IndicatorMode.inactive);
    expect(await refresh.onLoad!(), IndicatorResult.success);
    await _settle(tester);
    final failed = refresh.onRefresh!();
    error.completeError(const FormatException());
    expect(await failed, IndicatorResult.fail);
    expect(find.text('You watch this repo (40)'), findsOneWidget);
    expect(await refresh.onLoad!(), IndicatorResult.noMore);
    expect(await refresh.onLoad!(), IndicatorResult.noMore);
    expect(requests.calls.map((call) => call.$3), [1, 2, 2, 1, 3]);
  });

  testWidgets('切换分类失败保持空列表，退出页面结束请求并忽略迟到响应', (tester) async {
    final pending = Completer<DataResult>();
    final requests = _Requests([
      _page('unread'),
      DataResult(null, false),
      pending.future,
    ]);
    final refresh = await requests.mount(tester);
    await tester.tap(find.text('Part'));
    await _settle(tester);
    expect(find.text('unread-0'), findsNothing);
    expect(refresh.controller!.footerState?.result, IndicatorResult.fail);

    final retry = refresh.onLoad!();
    expect(requests.calls.last, (false, true, 1));
    await tester.pumpWidget(const SizedBox.shrink());
    expect(await retry, IndicatorResult.none);
    pending.complete(_page('part'));
    await _settle(tester);
    expect(tester.takeException(), isNull);
  });
}
