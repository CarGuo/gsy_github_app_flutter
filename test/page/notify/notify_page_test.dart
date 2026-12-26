import 'dart:async';

import 'package:dio/dio.dart';
import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/config/config.dart';
import 'package:gsy_github_app_flutter/common/localization/l10n/app_localizations.dart';
import 'package:gsy_github_app_flutter/common/net/api.dart';
import 'package:gsy_github_app_flutter/common/net/code.dart';
import 'package:gsy_github_app_flutter/common/net/result_data.dart';
import 'package:gsy_github_app_flutter/common/repositories/data_result.dart';
import 'package:gsy_github_app_flutter/common/repositories/user_repository.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_style.dart';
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

  Future<EasyRefresh> mount(
    WidgetTester tester, {
    Future<MarkAllReadResult> Function()? markAllRead,
    _Recorder? recorder,
  }) async {
    final app = MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: NotifyPage(
        markAllRead: markAllRead,
        loadNotifications: (all, participating, page) async {
          calls.add((all, participating, page));
          return responses.removeAt(0);
        },
      ),
    );
    await tester.pumpWidget(
      recorder == null
          ? app
          : ProviderScope(
              overrides: [appPulseStateProvider.overrideWith(() => recorder)],
              child: app,
            ),
    );
    await _settle(tester);
    expect(calls, [(false, false, 1)]);
    return tester.widget<EasyRefresh>(find.byType(EasyRefresh));
  }
}

class _NotifyClient(final int status, {final Object? body})
    extends Fake
    implements HttpManager {
  @override
  Future<ResultData?> netFetch(
    url,
    params,
    Map<String, dynamic>? header,
    Options? option, {
    noTip = false,
  }) async {
    if (option == null) return ResultData(body, true, status);
    expect(option.method, 'PUT');
    final accepted = option.validateStatus!(status);
    // 与 ResponseInterceptors 一样，成功码统一为 200。
    return ResultData(null, accepted, accepted ? Code.SUCCESS : status);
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
  test('未读复查只接受真实空数组，空响应体和错误类型不能确认全部已读', () async {
    Future<DataResult> load(Object? body) =>
        UserRepository.getNotifyRequest(
          false,
          false,
          1,
          client: _NotifyClient(200, body: body),
        );
    for (final body in [null, '', <String, dynamic>{}]) {
      final result = await load(body);
      expect(result.result, isFalse);
      expect(result.data, isNull);
    }
    final empty = await load(<dynamic>[]);
    expect(empty.result, isTrue);
    expect(empty.data, isA<List<model.Notification>>());
    expect(empty.data, isEmpty);
  });

  test('全部已读在响应码归一化前区分 205 完成、202 受理和失败', () async {
    for (final (status, expected) in [
      (205, MarkAllReadResult.confirmed),
      (202, MarkAllReadResult.pending),
      (403, MarkAllReadResult.failed),
    ]) {
      final result = await UserRepository.setAllNotificationAsReadRequest(
        client: _NotifyClient(status),
      );
      expect(result, expected);
    }
  });

  for (final success in [true, false]) {
    testWidgets('全部已读${success ? "成功" : "失败"}时只回应一次，图标随结果运动并复位', (
      tester,
    ) async {
      final recorder = _Recorder();
      final pending = Completer<MarkAllReadResult>();
      var submissions = 0;
      final requests = _Requests([_page('unread', 1), DataResult(null, false)]);
      await requests.mount(
        tester,
        recorder: recorder,
        markAllRead: () {
          submissions++;
          return pending.future;
        },
      );
      final inbox = find.byIcon(GSYICons.NOTIFY_ALL_READ);
      final button = tester.widget<IconButton>(
        find.ancestor(of: inbox, matching: find.byType(IconButton)),
      );
      bool resting() {
        final pulse = find.ancestor(of: inbox, matching: find.byType(GSYPulse));
        final transform = find.descendant(
          of: pulse,
          matching: find.byType(Transform),
        );
        return tester.widget<Transform>(transform.first).transform.isIdentity();
      }

      await tester.tap(inbox);
      button.onPressed!();
      await tester.pump();
      expect(submissions, 1);
      expect(recorder.cues, isEmpty);
      expect(resting(), isTrue);
      pending.complete(
        success ? MarkAllReadResult.confirmed : MarkAllReadResult.failed,
      );
      await tester.pump();
      await tester.pump();
      final cue = success ? PulseCue.allRead : PulseCue.failure;
      await tester.pump(cue.duration ~/ 6);
      expect(resting(), isFalse);
      await _settle(tester);
      expect(resting(), isTrue);
      // 成功后的列表重载故意失败，不能把同一次操作播成两声。
      expect(requests.calls, hasLength(success ? 2 : 1));
      expect(recorder.cues, [cue]);
      expect(find.text('unread-0'), findsOneWidget);
    });
  }

  testWidgets('已确认的未读在重载失败或旧数据回流时不重播，同一线程再更新可以反馈', (tester) async {
    final recorder = _Recorder();
    final updated = _page('thread', 1);
    (updated.data as List<model.Notification>).single.updateAt = DateTime.utc(
      2026,
      12,
      2,
    );
    final requests = _Requests([
      _page('thread', 1),
      DataResult(null, false),
      _page('thread', 1),
      updated,
      _page('empty', 0),
    ]);
    await requests.mount(
      tester,
      recorder: recorder,
      markAllRead: () async => MarkAllReadResult.confirmed,
    );
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byIcon(GSYICons.NOTIFY_ALL_READ));
      await _settle(tester);
      expect(recorder.cues, [PulseCue.allRead, if (i == 3) PulseCue.allRead]);
    }
    expect(requests.calls, hasLength(5));
  });

  testWidgets('202 受理后等待未读列表确认清空，重载失败或仍有未读保持安静', (tester) async {
    final recorder = _Recorder();
    final pending = Completer<DataResult>();
    final requests = _Requests([
      _page('thread', 1),
      DataResult(null, false),
      _page('thread', 1),
      pending.future,
    ]);
    await requests.mount(
      tester,
      recorder: recorder,
      markAllRead: () async => MarkAllReadResult.pending,
    );
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byIcon(GSYICons.NOTIFY_ALL_READ));
      await _settle(tester);
      expect(recorder.cues, isEmpty);
    }
    expect(requests.calls, hasLength(4));
    pending.complete(_page('empty', 0));
    await _settle(tester);
    expect(recorder.cues, [PulseCue.allRead]);
  });

  testWidgets('202 受理后切换分类，其他分类空列表与迟到的旧响应均不能触发成功', (tester) async {
    final recorder = _Recorder();
    final pending = Completer<DataResult>();
    final requests = _Requests([
      _page('thread', 1),
      pending.future,
      _page('part', 1),
      _page('empty', 0),
    ]);
    await requests.mount(
      tester,
      recorder: recorder,
      markAllRead: () async => MarkAllReadResult.pending,
    );
    await tester.tap(find.byIcon(GSYICons.NOTIFY_ALL_READ));
    await _settle(tester);
    expect(recorder.cues, isEmpty);
    await tester.tap(find.text('Part'));
    await _settle(tester);
    expect(recorder.cues, [PulseCue.filter]);
    pending.complete(_page('empty', 0));
    await _settle(tester);
    expect(find.text('part-0'), findsOneWidget);
    await tester.tap(find.byIcon(GSYICons.NOTIFY_ALL_READ));
    await _settle(tester);
    expect(requests.calls.last, (false, true, 1));
    expect(requests.calls, hasLength(4));
    expect(recorder.cues, [PulseCue.filter]);
  });

  testWidgets('列表没有未读时标记成功保持安静', (tester) async {
    final recorder = _Recorder();
    final readPage = _page('read', 1);
    (readPage.data as List<model.Notification>).single.unread = false;
    final requests = _Requests([
      readPage,
      _page('empty', 0),
      _page('empty', 0),
    ]);
    await requests.mount(
      tester,
      recorder: recorder,
      markAllRead: () async => MarkAllReadResult.confirmed,
    );
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byIcon(GSYICons.NOTIFY_ALL_READ));
      await _settle(tester);
      expect(recorder.cues, isEmpty);
    }
    expect(requests.calls, hasLength(3));
  });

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
