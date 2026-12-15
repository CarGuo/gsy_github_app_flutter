import 'package:flutter/widgets.dart';
import 'package:gsy_github_app_flutter/common/repositories/issue_timeline_pager.dart';
import 'package:gsy_github_app_flutter/widget/state/gsy_list_state.dart';

/// 8.2.1：仅时间线需要跨页排序和去重。其它列表仍沿用各自的翻页约定。
mixin IssueTimelineListState<T extends StatefulWidget> on GSYListState<T> {
  @override
  Future<void> onLoadMore() async {
    // 缓存与网络替换首屏期间不接受旧列表的触底事件。
    if (isLoading || !pullLoadWidgetControl.needLoadMore.value) return;
    await super.onLoadMore();
  }

  @override
  void resolveDataResult(dynamic res) {
    if (!isShow) return;
    if (isLoadMoring && res?.result != true) {
      // 基类在请求前递增页码。失败时保留触底重试入口，不把失败当成末页。
      page--;
      return;
    }
    if (res?.result == true) {
      IssueTimelinePager.orderRows(pullLoadWidgetControl.dataList);
    }
    // 下一页按响应原始条数判定，不能按去重后展示的条数判定。
    super.resolveDataResult(res);
  }
}
