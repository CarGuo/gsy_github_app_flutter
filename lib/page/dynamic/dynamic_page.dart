import 'package:material_ui/material_ui.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:gsy_github_app_flutter/common/logger.dart';
import 'package:gsy_github_app_flutter/page/dynamic/dynamic_bloc.dart';
import 'package:gsy_github_app_flutter/model/event.dart';
import 'package:gsy_github_app_flutter/redux/gsy_state.dart';
import 'package:gsy_github_app_flutter/common/utils/event_utils.dart';
import 'package:gsy_github_app_flutter/widget/gsy_event_group_item.dart';
import 'package:gsy_github_app_flutter/widget/gsy_event_item.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:gsy_github_app_flutter/widget/pull/gsy_pull_new_load_widget.dart';
import 'package:redux/redux.dart';

/// 主页动态tab页
/// Created by guoshuyu
/// Date: 2018-07-16
class DynamicPage extends StatefulWidget {
  const new({super.key});

  @override
  DynamicPageState createState() => DynamicPageState();
}

class DynamicPageState extends State<DynamicPage>
    with AutomaticKeepAliveClientMixin<DynamicPage>, WidgetsBindingObserver {
  final DynamicBloc dynamicBloc = DynamicBloc();

  ///控制列表滚动和监听
  final ScrollController scrollController = ScrollController();

  final GlobalKey<RefreshIndicatorState> refreshIndicatorKey =
      GlobalKey<RefreshIndicatorState>();

  bool _ignoring = true;

  /// 模拟IOS下拉显示刷新
  showRefreshLoading() {
    ///直接触发下拉
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted || !scrollController.hasClients) return;
      scrollController
          .animateTo(-141,
              duration: const Duration(milliseconds: 600), curve: Curves.linear)
          .then((_) {
        /*setState(() {
          _ignoring = false;
        });*/
      });
    });
  }

  scrollToTop() {
    if (scrollController.offset <= 0) {
      scrollController
          .animateTo(0,
              duration: const Duration(milliseconds: 600), curve: Curves.linear)
          .then((_) {
        showRefreshLoading();
      });
    } else {
      scrollController.animateTo(0,
          duration: const Duration(milliseconds: 600), curve: Curves.linear);
    }
  }

  ///下拉刷新数据
  Future<PulseCue> requestRefresh() async {
    try {
      final result = await dynamicBloc.requestRefresh(_getStore().state.userInfo?.login);
      return switch (result) {
        FeedRefresh.newActivity => PulseCue.newActivity,
        FeedRefresh.unchanged => PulseCue.refresh,
        FeedRefresh.failed => PulseCue.failure,
      };
    } catch (error) {
      printLog(error);
      return PulseCue.failure;
    } finally {
      if (mounted && _ignoring) setState(() => _ignoring = false);
    }
  }

  ///上拉更多请求数据
  Future<void> requestLoadMore() async {
    return await dynamicBloc.requestLoadMore(_getStore().state.userInfo?.login);
  }

  _renderEventItem(Event e) {
    EventViewModel eventViewModel = EventViewModel.fromEventMap(context, e);
    return GSYEventItem(
      eventViewModel,
      onPressed: () {
        EventUtils.ActionUtils(context, e, "");
      },
    );
  }

  /// 按连续同一 actor 折叠事件后的列表渲染。
  /// - 每次 build 都基于当前 dataList 取分组索引；ChangeNotifier 触发 rebuild
  ///   时（下拉刷新 / load more）会自然对齐分组结果。
  /// - group.length >= 2 时 headIndex 渲染 [GSYEventGroupItem]，被吞掉的后续 index
  ///   返回 [SizedBox.shrink]，避免动 [_getListCount] 的语义。
  /// - 走 [EventGroupIndex.of] 而不是每次 itemBuilder 都调 [buildEventGroupSpans]，
  ///   避免长列表下的 O(N²) 退化，见 [EventGroupIndex] 类注释。
  Widget _renderItemWithGroup(
      int index, EventGroupIndex groupIndex, List<dynamic> dataList) {
    final span = groupIndex.headSpanAt(index);
    if (span != null) {
      return GSYEventGroupItem(
        span,
        key: ValueKey<String>('group_${span.stableKey}'),
      );
    }
    if (groupIndex.isConsumed(index)) {
      return const SizedBox.shrink();
    }
    return _renderEventItem(dataList[index] as Event);
  }

  Store<GSYState> _getStore() {
    return StoreProvider.of(context);
  }

  @override
  void initState() {
    super.initState();

    ///监听生命周期，主要判断页面 resumed 的时候触发刷新
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    ///请求更新
    if (dynamicBloc.getDataLength() == 0) {
      dynamicBloc.changeNeedHeaderStatus(false);

      ///先读数据库
      dynamicBloc
          .requestRefresh(_getStore().state.userInfo?.login, doNextFlag: false)
          .then((_) {
        showRefreshLoading();
      });
    }
    super.didChangeDependencies();
  }

  void cancelRefreshFeedback() =>
      dynamicBloc.pullLoadWidgetControl.cancelRefreshFeedback();

  ///监听生命周期，主要判断页面 resumed 的时候触发刷新
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      cancelRefreshFeedback();
    } else {
      if (dynamicBloc.getDataLength() != 0) {
        showRefreshLoading();
      }
    }
  }

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    dynamicBloc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // See AutomaticKeepAliveClientMixin.
    // 2026-09-28：数据通知刷新分组，索引属于这次列表构建；滚动建行不重扫。
    final content = ListenableBuilder(
      listenable: dynamicBloc.pullLoadWidgetControl,
      builder: (context, _) {
        final data = List<dynamic>.of(dynamicBloc.dataList);
        final groupIndex = EventGroupIndex.of(data);
        return GSYPullLoadWidget(
          dynamicBloc.pullLoadWidgetControl,
          (context, index) => _renderItemWithGroup(index, groupIndex, data),
          requestRefresh,
          requestLoadMore,
          refreshKey: refreshIndicatorKey,
          scrollController: scrollController,
          userIos: true,
          onManualRefresh: requestRefresh,
        );
      },
    );
    return IgnorePointer(
      ignoring: _ignoring,
      child: content,
    );
  }
}
