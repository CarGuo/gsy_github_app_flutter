import 'package:gsy_github_app_flutter/common/config/config.dart';
import 'package:gsy_github_app_flutter/common/repositories/data_result.dart';
import 'package:gsy_github_app_flutter/common/repositories/event_repository.dart';
import 'package:gsy_github_app_flutter/model/event.dart';
import 'package:gsy_github_app_flutter/widget/pull/gsy_pull_new_load_widget.dart';

enum FeedRefresh { unchanged, newActivity, failed }

/// Created by guoshuyu
/// on 2019/3/23.
class DynamicBloc {
  // 8.2.5：空列表回弹也可能触底，首屏成功返回整页之前不能直接请求第二页。
  final GSYPullLoadWidgetControl pullLoadWidgetControl =
      GSYPullLoadWidgetControl()..needLoadMore = false;

  int _page = 1;

  new({this.fetch = EventRepository.getEventReceived});

  final Future<DataResult?> Function(String? userName, {int page, bool needDb})
  fetch;
  bool _disposed = false;
  String? _feedUser;
  final Set<String> _seenEventIds = {};
  DateTime? _newestEventTime;
  int _refreshGeneration = 0;

  // 8.2.5：只登记真正展示过的首屏，不能让中途读到的缓存抢先消耗新动态。
  // 按最近展示顺序保留两页容量的 ID，空页和旧页都不能回退最新时间。
  void _rememberFirstPage(Iterable<Event> events) {
    final time = events.firstOrNull?.createdAt;
    if (time != null &&
        (_newestEventTime == null || time.isAfter(_newestEventTime!))) {
      _newestEventTime = time;
    }
    for (final event in events.take(Config.PAGE_SIZE)) {
      final id = event.id;
      if (id == null || id.isEmpty) continue;
      _seenEventIds.remove(id);
      _seenEventIds.add(id);
      if (_seenEventIds.length > Config.PAGE_SIZE * 2) {
        _seenEventIds.remove(_seenEventIds.first);
      }
    }
  }

  Future<FeedRefresh> requestRefresh(
    String? userName, {
    bool doNextFlag = true,
  }) async {
    final generation = ++_refreshGeneration;
    var result = await fetch(userName, page: 1, needDb: true);
    if (_disposed || generation != _refreshGeneration) {
      return FeedRefresh.failed;
    }
    if (doNextFlag && result?.next != null) {
      result = await result!.next!();
    }
    if (_disposed ||
        generation != _refreshGeneration ||
        result == null ||
        !result.result ||
        result.data is! List) {
      return FeedRefresh.failed;
    }
    if (_feedUser != null && _feedUser != userName) {
      _seenEventIds.clear();
      _newestEventTime = null;
    }
    _feedUser = userName;
    final head = (result.data as List).whereType<Event>().firstOrNull;
    final newest = _newestEventTime;
    final fresh =
        doNextFlag &&
        head != null &&
        (head.id?.isNotEmpty ?? false) &&
        !_seenEventIds.contains(head.id) &&
        (newest == null || head.createdAt?.isBefore(newest) != true);
    _page = 1;
    changeLoadMoreStatus(getLoadMoreStatus(result));
    refreshData(result);
    return fresh ? FeedRefresh.newActivity : FeedRefresh.unchanged;
  }

  requestLoadMore(String? userName) async {
    if (!pullLoadWidgetControl.needLoadMore) return null;
    final feedUser = _feedUser;
    if (feedUser != null && feedUser != userName) return null;
    final generation = _refreshGeneration;
    final nextPage = _page + 1;
    final res = await fetch(userName, page: nextPage);
    // 8.2.5：请求失败时仍可重试原页，刷新成功后不能再接上旧列表的下一页。
    if (_disposed ||
        generation != _refreshGeneration ||
        feedUser != _feedUser ||
        nextPage != _page + 1 ||
        res == null ||
        !res.result ||
        res.data is! List) {
      return res;
    }
    _page = nextPage;
    changeLoadMoreStatus(getLoadMoreStatus(res));
    loadMoreData(res);
    return res;
  }

  getLoadMoreStatus(res) {
    return (res != null &&
        res.data != null &&
        res.data.length == Config.PAGE_SIZE);
  }

  ///列表数据长度
  int? getDataLength() {
    return pullLoadWidgetControl.dataList?.length;
  }

  ///修改加载更多
  changeLoadMoreStatus(bool needLoadMore) {
    pullLoadWidgetControl.needLoadMore = needLoadMore;
  }

  ///是否需要头部
  changeNeedHeaderStatus(bool needHeader) {
    pullLoadWidgetControl.needHeader = needHeader;
  }

  ///刷新列表数据
  void refreshData(DataResult? res) {
    final data = res?.data;
    if (data is! List) return;
    _rememberFirstPage(data.whereType<Event>());
    pullLoadWidgetControl.dataList = data;
  }

  ///加载更多数据
  ///
  /// GitHub `/users/{user}/received_events` 是流式列表，两次分页请求之间
  /// 新事件会持续涌入，导致第 N 页尾部与第 N+1 页头部出现 `event.id` 交集。
  /// 这里对新一页做 id 去重：已存在于当前 dataList 的事件跳过 append，
  /// 保留 existing（旧数据）位置不动，避免用户上拉后同一张卡片重复出现。
  loadMoreData(res) {
    if (res == null || res.data == null) {
      return;
    }
    final List<dynamic> current = pullLoadWidgetControl.dataList ?? const [];
    final Set<String> seen = <String>{};
    for (final item in current) {
      if (item is Event && item.id != null) {
        seen.add(item.id!);
      }
    }
    final List<Event> incoming = [];
    for (final item in res.data) {
      if (item is Event) {
        final String? id = item.id;
        if (id == null || !seen.contains(id)) {
          if (id != null) {
            seen.add(id);
          }
          incoming.add(item);
        }
      }
    }
    if (incoming.isNotEmpty) {
      pullLoadWidgetControl.addList(incoming);
    }
  }

  ///清理数据
  clearData() {
    pullLoadWidgetControl.dataList = [];
  }

  ///列表数据
  get dataList => pullLoadWidgetControl.dataList;

  void dispose() {
    _disposed = true;
    pullLoadWidgetControl.dispose();
  }
}
