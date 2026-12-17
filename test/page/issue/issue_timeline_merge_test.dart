import 'package:flutter/widgets.dart';
import 'package:gsy_github_app_flutter/common/localization/l10n/app_localizations.dart';
import 'package:gsy_github_app_flutter/common/event/http_error_event.dart';
import 'package:gsy_github_app_flutter/common/event/index.dart';
import 'package:gsy_github_app_flutter/common/net/result_data.dart';
import 'package:gsy_github_app_flutter/page/issue/issue_timeline_list_state.dart';
import 'package:gsy_github_app_flutter/page/issue/widget/issue_item.dart';
import 'package:gsy_github_app_flutter/widget/state/gsy_list_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/repositories/data_result.dart';
import 'package:gsy_github_app_flutter/common/repositories/issue_timeline_pager.dart';
import 'package:gsy_github_app_flutter/model/issue.dart';
import 'package:gsy_github_app_flutter/model/issue_timeline_event.dart';

Map<String, dynamic> comment(int id, int hour, {bool legacy = false}) => {
  if (!legacy) 'event': 'commented',
  'id': id,
  'body': 'comment $id',
  'body_html': '<p>comment $id</p>',
  'created_at': DateTime.utc(2026, 7, 1, hour).toIso8601String(),
  'user': {'id': 17, 'login': 'reader'},
  'author_association': 'MEMBER',
  'reactions': {'+1': 2, 'total_count': 2},
};

Map<String, dynamic> event(String name, int? hour, {int? id}) => {
  'event': name,
  'id': ?id,
  if (hour != null)
    'created_at': DateTime.utc(2026, 7, 1, hour).toIso8601String(),
};

class Fixture {
  List<dynamic>? cache;
  int failureCode = 503;
  final requests = <(int, bool)>[];
  final responses = <(int, bool), List<dynamic>>{};
  late final pager = IssueTimelinePager(
    readCache: () async => cache,
    writeCache: (rows) async => cache = rows,
    fetch: (page, {required commentsOnly}) async {
      requests.add((page, commentsOnly));
      final data = responses[(page, commentsOnly)];
      return ResultData(data, data != null, data == null ? failureCode : 200);
    },
  );
}

List<Object> rows(DataResult response) {
  expect(response.result, isTrue);
  final list = response.data as List<Object>;
  IssueTimelinePager.orderRows(list);
  return list;
}

void main() {
  test('首页服务错误提示一次，成功切回评论或空列表时不误报', () async {
    final codes = <int?>[];
    final subscription = eventBus.on<HttpErrorEvent>().listen(
      (error) => codes.add(error.code),
    );
    addTearDown(subscription.cancel);
    final f = Fixture();
    expect((await f.pager.load(1)).result, isFalse);
    f.failureCode = 404;
    f.responses[(1, true)] = [];
    expect(rows(await f.pager.load(1)), isEmpty);
    f.responses[(1, false)] = [];
    expect(rows(await f.pager.load(1)), isEmpty);
    await Future<void>.delayed(Duration.zero);
    expect(codes, [503]);
  });

  test('缓存与网络两阶段都保留事件，评论不重复，网络替换旧首屏', () async {
    final f = Fixture();
    final initial = [
      comment(101, 10),
      comment(102, 12),
      event('labeled', 11, id: 1),
      event('closed', 13, id: 2),
    ];
    f.cache = initial;
    f.responses[(1, false)] = [...initial, comment(103, 14)];
    final cached = await f.pager.load(1);
    expect(rows(cached).whereType<IssueTimelineEvent>(), hasLength(2));
    expect(f.requests, isEmpty);
    final result = rows(await cached.next!());
    expect(result, hasLength(5));
    expect(result.whereType<Issue>().map((c) => c.id), [101, 102, 103]);
    expect(result.whereType<IssueTimelineEvent>().map((e) => e.event), [
      'labeled',
      'closed',
    ]);
    expect(
      result.map(
        (v) => v is Issue
            ? v.createdAt!.hour
            : (v as IssueTimelineEvent).createdAt!.hour,
      ),
      [10, 11, 12, 13, 14],
    );
    expect(f.cache, hasLength(5));
  });

  test('8.2.0 旧缓存升级后可读，评论仍保留编辑和 reaction 所需字段', () async {
    final f = Fixture()..cache = [comment(1, 1, legacy: true)];
    final cached = await f.pager.load(1);
    expect((rows(cached).single as Issue).body, 'comment 1');
    f.responses[(1, false)] = [comment(1, 1), event('pinned', 2)];
    final current = rows(await cached.next!());
    final c = current.first as Issue;
    expect(c.user?.id, 17);
    expect(c.bodyHtml, '<p>comment 1</p>');
    expect(c.authorAssociation, 'MEMBER');
    expect(c.reactions?.totalCount, 2);
    expect((current.last as IssueTimelineEvent).event, 'pinned');
  });

  test('多页按时间合并，重复合并幂等，保留同秒不同事件和无 ID 引用', () async {
    final f = Fixture();
    f.responses[(1, false)] = [
      event('closed', null, id: 2),
      comment(101, 10),
      event('cross-referenced', 11),
    ];
    f.responses[(2, false)] = [
      comment(101, 10),
      event('pinned', 11, id: 101),
      event('cross-referenced', 11),
      comment(102, 13),
    ];
    final all = rows(await f.pager.load(1))
      ..addAll(rows(await f.pager.load(2)));
    IssueTimelinePager.orderRows(all);
    expect(all, hasLength(6));
    expect(all.whereType<Issue>().map((e) => e.id), [101, 102]);
    expect(all.whereType<IssueTimelineEvent>().map((e) => e.event), [
      'cross-referenced',
      'pinned',
      'cross-referenced',
      'closed',
    ]);
    expect((all.last as IssueTimelineEvent).createdAt, isNull);
    final ordered = all.toList();
    IssueTimelinePager.orderRows(all);
    expect(all, ordered);
    expect(f.requests, [(1, false), (2, false)]);
  });

  test('没有评论也能显示事件，空页是成功结果，commit 无 event 也不会变成评论', () async {
    final f = Fixture();
    f.responses[(1, false)] = [
      event('pinned', 2),
      {'sha': 'abcdef1234', 'message': 'fix'},
    ];
    f.responses[(2, false)] = [];
    final result = rows(await f.pager.load(1));
    expect(result.whereType<IssueTimelineEvent>().map((e) => e.event), [
      'pinned',
      'committed',
    ]);
    expect(rows(await f.pager.load(2)), isEmpty);
    expect(f.requests, [(1, false), (2, false)]);
  });

  test('仅首页失败可切回评论接口，本轮分页沿用该来源，刷新重试时间线', () async {
    final f = Fixture();
    f.failureCode = 404;
    f.responses[(1, true)] = [comment(1, 1, legacy: true)];
    f.responses[(2, true)] = [];
    expect(rows(await f.pager.load(1)).single, isA<Issue>());
    expect(rows(await f.pager.load(2)), isEmpty);
    f.responses[(1, false)] = [];
    final cached = await f.pager.load(1);
    expect(rows(await cached.next!()), isEmpty);
    expect(f.requests, [(1, false), (1, true), (2, true), (1, false)]);
    expect(f.cache, isEmpty);
  });

  test('后续页失败不切换来源，不清缓存，不伪造空页', () async {
    final f = Fixture();
    f.responses[(1, false)] = [event('labeled', 2)];
    await f.pager.load(1);
    final failure = await f.pager.load(2);
    expect(failure.result, isFalse);
    expect(failure.data, isNull);
    expect(f.requests, [(1, false), (2, false)]);
    expect(f.cache, hasLength(1));
  });

  test('首屏服务异常保留混合缓存，不改用纯评论覆盖', () async {
    final f = Fixture()..cache = [event('pinned', 1)];
    final cached = await f.pager.load(1);
    expect(rows(cached).single, isA<IssueTimelineEvent>());
    final DataResult failure = await cached.next!();
    expect(failure.result, isFalse);
    expect(failure.code, 503);
    expect(f.requests, [(1, false)]);
    expect(f.cache!.single['event'], 'pinned');
  });

  test('缺少类型的事件不冒充评论，已注销的评论作者和缺失时间可安全展示', () async {
    final f = Fixture();
    f.responses[(1, false)] = [
      <String, dynamic>{'id': 1},
      <String, dynamic>{
        'event': 'commented',
        'id': 2,
        'body': 'ok',
        'user': null,
      },
    ];
    final result = rows(await f.pager.load(1));
    expect(result.first, isA<IssueTimelineEvent>());
    final model = IssueItemViewModel.fromMap(
      result.last as Issue,
      needTitle: false,
    );
    expect(model.actionUser, isNull);
    expect(model.actionTime(lookupAppLocalizations(const Locale('en'))), '---');
    expect(model.issueComment, 'ok');
  });

  testWidgets('实际列表第 2 页失败后可原页重试，成功再推进，空页停止', (tester) async {
    final f = Fixture();
    f.responses[(1, false)] = List.generate(20, (i) => comment(i, i));
    final key = GlobalKey<_ListState>();
    await tester.pumpWidget(_List(key: key, pager: f.pager));
    final state = key.currentState!;
    await state.refresh();
    expect(state.page, 1);
    await state.onLoadMore();
    expect(state.page, 1);
    expect(state.pullLoadWidgetControl.needLoadMore.value, isTrue);
    expect(state.dataList, hasLength(20));
    f.responses[(2, false)] = [
      comment(19, 19),
      event('pinned', 2),
      ...List.generate(18, (i) => comment(20 + i, 20 + i)),
    ];
    await state.onLoadMore();
    expect(state.page, 2);
    expect(state.dataList, hasLength(39));
    expect((state.dataList[3] as IssueTimelineEvent).event, 'pinned');
    expect(state.pullLoadWidgetControl.needLoadMore.value, isTrue);
    f.responses[(3, false)] = [];
    await state.onLoadMore();
    expect(state.pullLoadWidgetControl.needLoadMore.value, isFalse);
    await state.onLoadMore();
    expect(f.requests, [(1, false), (2, false), (2, false), (3, false)]);
  });
}

class _List extends StatefulWidget {
  final IssueTimelinePager pager;
  const new({super.key, required this.pager});
  @override
  State<_List> createState() => _ListState();
}

class _ListState extends State<_List>
    with
        AutomaticKeepAliveClientMixin<_List>,
        GSYListState<_List>,
        IssueTimelineListState<_List> {
  @override
  bool get isRefreshFirst => false;
  Future<void> refresh() => handleRefresh();
  @override
  requestRefresh() => widget.pager.load(1);
  @override
  requestLoadMore() => widget.pager.load(page);
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return const SizedBox.shrink();
  }
}
