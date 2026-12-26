import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/config/config.dart';
import 'package:gsy_github_app_flutter/common/repositories/data_result.dart';
import 'package:gsy_github_app_flutter/model/event.dart';
import 'package:gsy_github_app_flutter/page/dynamic/dynamic_bloc.dart';

/// B/1 单测：验证 [DynamicBloc.loadMoreData] 的分页去重契约。
///
/// 背景（roadmap §2.5）：GitHub `/users/{user}/received_events` 是流式列表，
/// 两次分页请求之间新事件持续涌入，第 N 页尾部与第 N+1 页头部会出现同一 `event.id`。
/// 旧实现直接 `pullLoadWidgetControl.addList(res.data)`，导致同一张卡片在上拉后
/// 重复出现，用户视角是"分页边界丢事件 / 抖动"。
///
/// 修复后 [DynamicBloc.loadMoreData] 应满足以下契约：
/// 1. **无重叠**：incoming 全部新 id → 全部 append，顺序保留
/// 2. **头尾重叠**：incoming 里已存在于 existing 的 id 被丢弃，其余保留原顺序 append
/// 3. **全重叠**：incoming 全是已存在的 id → dataList 长度不变
/// 4. **null id**：id 为 null 的事件不参与去重，一律 append（保守，不吞事件）
/// 5. **null res / null res.data**：不崩，dataList 保持不变
/// 6. **existing 优先**：同一 id 的新旧对象共存时，保留 existing 对象引用不变
Event _mkEvent(String? id, {String type = 'PushEvent'}) {
  return Event.fromJson({
    'id': id,
    'type': type,
    'actor': null,
    'repo': null,
    'org': null,
    'payload': null,
    'public': true,
    'created_at': null,
  });
}

DataResult _mkRes(List<Event> data) => DataResult(data, true);

void main() {
  group('手动刷新以网络结果为准', () {
    test('缓存和上一屏不同也不提前提示，新首条仅第一次出现触发', () async {
      final bloc = DynamicBloc(
        fetch: (_, {page = 1, needDb = false}) async {
          final cached = _mkRes([_mkEvent('3')]);
          cached.next = () async => _mkRes([_mkEvent('3'), _mkEvent('2')]);
          return cached;
        },
      );
      addTearDown(bloc.dispose);
      bloc.refreshData(_mkRes([_mkEvent('2')]));
      expect(await bloc.requestRefresh('owner'), FeedRefresh.newActivity);
      expect(await bloc.requestRefresh('owner'), FeedRefresh.unchanged);
    });

    test('缓存命中后网络失败保留旧列表，不误报新动态', () async {
      final bloc = DynamicBloc(
        fetch: (_, {page = 1, needDb = false}) async =>
            _mkRes([_mkEvent('cached')])
              ..next = () async => DataResult(null, false),
      );
      addTearDown(bloc.dispose);
      bloc.refreshData(_mkRes([_mkEvent('visible')]));
      expect(await bloc.requestRefresh('owner'), FeedRefresh.failed);
      expect(bloc.dataList.first.id, 'visible');
    });

    test('同一批重排、旧事件、缺少 ID 和空结果不报新动态', () async {
      final current = _mkEvent('first')..createdAt = DateTime.utc(2026, 3);
      for (final incoming in [
        [_mkEvent('second'), current],
        [_mkEvent('old')..createdAt = DateTime.utc(2026, 1)],
        [_mkEvent(null)],
        <Event>[],
      ]) {
        final bloc = DynamicBloc(
          fetch: (_, {page = 1, needDb = false}) async => _mkRes(incoming),
        );
        addTearDown(bloc.dispose);
        bloc.refreshData(_mkRes([current, _mkEvent('second')]));
        expect(await bloc.requestRefresh('owner'), FeedRefresh.unchanged);
      }
    });

    test('首次缓存建立基准，空列表后恢复的首条和同屏事件均不重复提示', () async {
      final pages = [
        [_mkEvent('A'), _mkEvent('B')],
        [_mkEvent('A')],
        <Event>[],
        [_mkEvent('A')],
        [_mkEvent('B')],
        [_mkEvent('C')],
      ].iterator;
      final bloc = DynamicBloc(
        fetch: (_, {page = 1, needDb = false}) async {
          pages.moveNext();
          return _mkRes(pages.current);
        },
      );
      addTearDown(bloc.dispose);
      expect(
        await bloc.requestRefresh('owner', doNextFlag: false),
        FeedRefresh.unchanged,
      );
      expect(await bloc.requestRefresh('owner'), FeedRefresh.unchanged);
      expect(await bloc.requestRefresh('owner'), FeedRefresh.unchanged);
      expect(bloc.dataList, isEmpty);
      expect(await bloc.requestRefresh('owner'), FeedRefresh.unchanged);
      expect(await bloc.requestRefresh('owner'), FeedRefresh.unchanged);
      expect(await bloc.requestRefresh('owner'), FeedRefresh.newActivity);
    });

    test('首条回退后不重播已提示的事件，也不把中间时间的事件当成新动态', () async {
      Event at(String id, int day) =>
          _mkEvent(id)..createdAt = DateTime.utc(2026, 3, day);
      var head = at('A', 3);
      final bloc = DynamicBloc(
        fetch: (_, {page = 1, needDb = false}) async => _mkRes([head]),
      );
      addTearDown(bloc.dispose);
      expect(await bloc.requestRefresh('owner'), FeedRefresh.newActivity);
      head = at('B', 1);
      expect(await bloc.requestRefresh('owner'), FeedRefresh.unchanged);
      head = at('C', 2);
      expect(await bloc.requestRefresh('owner'), FeedRefresh.unchanged);
      head = at('A', 3);
      expect(await bloc.requestRefresh('owner'), FeedRefresh.unchanged);
      head = at('D', 3);
      expect(await bloc.requestRefresh('owner'), FeedRefresh.newActivity);
    });

    test('换账号后用自己的缓存作基准，旧账号的 ID 和时间不影响首次手动刷新', () async {
      final bloc = DynamicBloc(
        fetch: (user, {page = 1, needDb = false}) async {
          if (user == 'first') {
            return _mkRes([_mkEvent('A')..createdAt = DateTime.utc(2026, 3)]);
          }
          return _mkRes([_mkEvent('B')..createdAt = DateTime.utc(2026, 1)])
            ..next = () async =>
                _mkRes([_mkEvent('A')..createdAt = DateTime.utc(2026, 2)]);
        },
      );
      addTearDown(bloc.dispose);
      await bloc.requestRefresh('first');
      expect(
        await bloc.requestRefresh('second', doNextFlag: false),
        FeedRefresh.unchanged,
      );
      expect(await bloc.requestRefresh('second'), FeedRefresh.newActivity);
      expect(await bloc.requestRefresh('second'), FeedRefresh.unchanged);
    });

    test('换账号后，旧刷新和旧分页晚到也不能覆盖当前账号的列表或提示基准', () async {
      final latePage = Completer<DataResult>();
      var firstLoad = true;
      final bloc = DynamicBloc(
        fetch: (user, {page = 1, needDb = false}) async {
          if (firstLoad) {
            return _mkRes(
              List.generate(Config.PAGE_SIZE, (i) => _mkEvent('$i')),
            );
          }
          if (user == 'first') return latePage.future;
          return _mkRes([_mkEvent('second')]);
        },
      );
      addTearDown(bloc.dispose);
      await bloc.requestRefresh('first', doNextFlag: false);
      firstLoad = false;
      final pendingRefresh = bloc.requestRefresh('first');
      final pendingMore = bloc.requestLoadMore('first');
      final switching = bloc.requestRefresh('second', doNextFlag: false);
      final queuedMore = bloc.requestLoadMore('first');
      await switching;
      latePage.complete(_mkRes([_mkEvent('first')]));
      await pendingRefresh;
      await pendingMore;
      await queuedMore;
      expect(bloc.dataList.single.id, 'second');
      expect(await bloc.requestRefresh('second'), FeedRefresh.unchanged);
    });

    test('首次加载失败后触底不能跳过第一页', () async {
      final pages = <int>[];
      final bloc = DynamicBloc(
        fetch: (_, {page = 1, needDb = false}) async {
          pages.add(page);
          return DataResult(null, false);
        },
      );
      addTearDown(bloc.dispose);
      expect(
        await bloc.requestRefresh('owner', doNextFlag: false),
        FeedRefresh.failed,
      );
      expect(await bloc.requestRefresh('owner'), FeedRefresh.failed);
      expect(bloc.pullLoadWidgetControl.needLoadMore, isFalse);
      await bloc.requestLoadMore('owner');
      expect(pages, [1, 1]);
    });

    test('刷新失败保留已加载的页码，翻页失败重试原页，成功刷新再从第二页加载', () async {
      final pages = <int>[];
      var fail = false;
      final bloc = DynamicBloc(
        fetch: (_, {page = 1, needDb = false}) async {
          pages.add(page);
          if (fail) return DataResult(null, false);
          return _mkRes(
            List.generate(Config.PAGE_SIZE, (i) => _mkEvent('$page-$i')),
          );
        },
      );
      addTearDown(bloc.dispose);
      await bloc.requestRefresh('owner');
      await bloc.requestLoadMore('owner');
      fail = true;
      expect(await bloc.requestRefresh('owner'), FeedRefresh.failed);
      await bloc.requestLoadMore('owner');
      expect(bloc.pullLoadWidgetControl.needLoadMore, isTrue);
      expect(bloc.getDataLength(), Config.PAGE_SIZE * 2);
      fail = false;
      await bloc.requestLoadMore('owner');
      expect(bloc.getDataLength(), Config.PAGE_SIZE * 3);
      await bloc.requestRefresh('owner');
      await bloc.requestLoadMore('owner');
      expect(pages, [1, 2, 1, 3, 3, 1, 2]);
    });
  });

  group('DynamicBloc.loadMoreData 去重契约', () {
    test('无重叠：incoming 全部新 id 应全部 append', () {
      final bloc = DynamicBloc();
      bloc.refreshData(_mkRes([_mkEvent('1'), _mkEvent('2'), _mkEvent('3')]));
      bloc.loadMoreData(_mkRes([_mkEvent('4'), _mkEvent('5'), _mkEvent('6')]));
      final list = bloc.dataList as List;
      expect(list.length, 6);
      expect(list.map((e) => (e as Event).id).toList(), [
        '1',
        '2',
        '3',
        '4',
        '5',
        '6',
      ]);
    });

    test('头尾重叠：incoming 里已存在的 id 被丢弃，新 id 保留原顺序 append', () {
      final bloc = DynamicBloc();
      // page 1: 1,2,3
      bloc.refreshData(_mkRes([_mkEvent('1'), _mkEvent('2'), _mkEvent('3')]));
      // page 2: 3,4,5 —— 3 与 page1 尾部重叠
      bloc.loadMoreData(_mkRes([_mkEvent('3'), _mkEvent('4'), _mkEvent('5')]));
      final list = bloc.dataList as List;
      expect(list.length, 5, reason: '重复的 3 应被丢弃');
      expect(list.map((e) => (e as Event).id).toList(), [
        '1',
        '2',
        '3',
        '4',
        '5',
      ]);
    });

    test('全重叠：incoming 全部已存在 → dataList 长度不变', () {
      final bloc = DynamicBloc();
      bloc.refreshData(_mkRes([_mkEvent('1'), _mkEvent('2'), _mkEvent('3')]));
      bloc.loadMoreData(_mkRes([_mkEvent('1'), _mkEvent('2'), _mkEvent('3')]));
      final list = bloc.dataList as List;
      expect(list.length, 3);
      expect(list.map((e) => (e as Event).id).toList(), ['1', '2', '3']);
    });

    test('null id 的事件不参与去重，保守 append', () {
      final bloc = DynamicBloc();
      bloc.refreshData(_mkRes([_mkEvent('1'), _mkEvent(null)]));
      bloc.loadMoreData(_mkRes([_mkEvent(null), _mkEvent('2')]));
      final list = bloc.dataList as List;
      expect(list.length, 4, reason: 'null id 不应被识别成"重复"从而丢事件');
      expect(list.map((e) => (e as Event).id).toList(), ['1', null, null, '2']);
    });

    test('null res / null res.data / 空 data：不崩，dataList 不变', () {
      final bloc = DynamicBloc();
      bloc.refreshData(_mkRes([_mkEvent('1'), _mkEvent('2')]));
      bloc.loadMoreData(null);
      bloc.loadMoreData(DataResult(null, true));
      bloc.loadMoreData(_mkRes([]));
      final list = bloc.dataList as List;
      expect(list.length, 2);
      expect(list.map((e) => (e as Event).id).toList(), ['1', '2']);
    });

    test('existing 优先：同 id 的新对象不覆盖 existing 引用', () {
      final bloc = DynamicBloc();
      final oldE = _mkEvent('1', type: 'PushEvent');
      bloc.refreshData(_mkRes([oldE]));
      final newE = _mkEvent('1', type: 'ForkEvent');
      bloc.loadMoreData(_mkRes([newE, _mkEvent('2')]));
      final list = bloc.dataList as List;
      expect(list.length, 2);
      expect(
        identical(list[0], oldE),
        isTrue,
        reason: 'existing 对象引用应保留，避免 UI 卡片瞬时位移',
      );
      expect(
        (list[0] as Event).type,
        'PushEvent',
        reason: '不被 incoming 的同 id 新对象覆盖',
      );
      expect((list[1] as Event).id, '2');
    });

    test('三页连续 loadMore：每页尾部与下一页头部各重叠 1 条，合并后无重复', () {
      final bloc = DynamicBloc();
      // page 1: 1,2,3,4,5
      bloc.refreshData(
        _mkRes([
          _mkEvent('1'),
          _mkEvent('2'),
          _mkEvent('3'),
          _mkEvent('4'),
          _mkEvent('5'),
        ]),
      );
      // page 2: 5,6,7,8,9 —— 5 与 page1 重叠
      bloc.loadMoreData(
        _mkRes([
          _mkEvent('5'),
          _mkEvent('6'),
          _mkEvent('7'),
          _mkEvent('8'),
          _mkEvent('9'),
        ]),
      );
      // page 3: 9,10,11 —— 9 与 page2 重叠
      bloc.loadMoreData(
        _mkRes([_mkEvent('9'), _mkEvent('10'), _mkEvent('11')]),
      );
      final list = bloc.dataList as List;
      expect(list.length, 11, reason: '5+4+2=11，两处边界重叠各丢 1 条');
      expect(list.map((e) => (e as Event).id).toList(), [
        '1',
        '2',
        '3',
        '4',
        '5',
        '6',
        '7',
        '8',
        '9',
        '10',
        '11',
      ]);
    });
  });
}
