import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:gsy_github_app_flutter/common/localization/extension.dart';
import 'package:gsy_github_app_flutter/common/logger.dart';
import 'package:gsy_github_app_flutter/common/repositories/data_result.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_adaptive_shell.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_style.dart';
import 'package:gsy_github_app_flutter/common/utils/navigator_utils.dart';
import 'package:gsy_github_app_flutter/page/repos/provider/repos_detail_provider.dart';
import 'package:gsy_github_app_flutter/widget/pull/nested/gsy_nested_pull_load_widget.dart';
import 'package:gsy_github_app_flutter/widget/pull/nested/gsy_sliver_header_delegate.dart';
import 'package:gsy_github_app_flutter/widget/pull/nested/nested_refresh.dart';
import 'package:gsy_github_app_flutter/widget/state/gsy_list_state.dart';
import 'package:gsy_github_app_flutter/page/search/widget/gsy_search_input_widget.dart';
import 'package:gsy_github_app_flutter/page/issue/widget/issue_item.dart';
import 'package:gsy_github_app_flutter/widget/gsy_select_item_widget.dart';
import 'package:provider/provider.dart';

/// 2026-10-24 / FPR-119: refresh and pagination belong to the submitted
/// repository/filter intent, including the cache result's later network next.
@immutable
class RepositoryIssueRequest {
  new({
    required this.userName,
    required this.reposName,
    required this.searchText,
    required this.state,
    required this.sort,
    required this.direction,
    required Iterable<String> labels,
    required this.page,
  }) : labels = List<String>.unmodifiable(labels);

  final String userName;
  final String reposName;
  final String? searchText;
  final String? state;
  final String sort;
  final String direction;
  final List<String> labels;
  final int page;

  RepositoryIssueRequest forPage(int page) => RepositoryIssueRequest(
    userName: userName,
    reposName: reposName,
    searchText: searchText,
    state: state,
    sort: sort,
    direction: direction,
    labels: labels,
    page: page,
  );
}

/// 仓库详情issue列表
/// Created by guoshuyu
/// Date: 2018-07-19
class RepositoryDetailIssuePage extends StatefulWidget {
  const new({super.key});

  @override
  RepositoryDetailIssuePageState createState() =>
      RepositoryDetailIssuePageState();
}

///页面 KeepAlive ，同时支持 动画Ticker
class RepositoryDetailIssuePageState extends State<RepositoryDetailIssuePage>
    with
        AutomaticKeepAliveClientMixin<RepositoryDetailIssuePage>,
        GSYListState<RepositoryDetailIssuePage>,
        SingleTickerProviderStateMixin {
  /// NestedScrollView 的刷新状态 GlobalKey ，方便主动刷新使用
  final GlobalKey<NestedScrollViewRefreshIndicatorState> refreshIKey =
      GlobalKey<NestedScrollViewRefreshIndicatorState>();

  ///搜索 issue 文本
  String? searchText;

  ///过滤 issue 状态
  String? issueState;

  ///显示 issue 状态 tag index
  int? selectIndex;

  ///GitHub REST /repos/:o/:r/issues 支持 sort=created|updated|comments
  ///默认 created（与官方一致），仅通过筛选 dialog 调整
  String _sort = 'created';

  ///GitHub REST 排序方向 asc|desc，默认 desc
  String _direction = 'desc';

  ///多选 label 名（AND 匹配），空 set 等价于不加 label 过滤
  final Set<String> _selectedLabels = <String>{};

  ///滑动控制器
  final ScrollController scrollController = ScrollController();

  RepositoryIssueRequest? _submittedRequest;
  ReposDetailProvider? _submittedProvider;
  int _requestGeneration = 0;
  Completer<void>? _refreshCompletion;
  Object? _programmaticRefresh;

  @override
  void initState() {
    super.initState();
    // The initial frame supplies the nested indicator/provider. Data loading
    // below starts explicitly; the indicator animation never schedules I/O.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showRefreshLoading();
    });
  }

  @override
  showRefreshLoading() {
    if (!mounted) return;
    final provider = context.read<ReposDetailProvider>();
    unawaited(_beginRefresh(_snapshot(provider), provider));
    final indicator = refreshIKey.currentState;
    if (indicator == null) return;
    final presentation = Object();
    _programmaticRefresh = presentation;
    unawaited(
      indicator.show().whenComplete(() {
        if (identical(_programmaticRefresh, presentation)) {
          _programmaticRefresh = null;
        }
      }),
    );
  }

  ///绘制issue item
  _renderIssueItem(index, ReposDetailProvider provider) {
    IssueItemViewModel issueItemViewModel = IssueItemViewModel.fromMap(
      pullLoadWidgetControl.dataList[index],
    );
    return IssueItem(
      issueItemViewModel,
      onPressed: () {
        NavigatorUtils.goIssueDetail(
          context,
          provider.userName,
          provider.reposName,
          issueItemViewModel.number,
        );
      },
    );
  }

  ///切换显示状态
  _resolveSelectIndex() {
    switch (selectIndex) {
      case 0:
        issueState = null;
        break;
      case 1:
        issueState = 'open';
        break;
      case 2:
        issueState = "closed";
        break;
    }

    // 2026-10-24 / FPR-119: a new selection starts now, even while an older
    // refresh/spinner is pending. Scroll animation is presentation only.
    showRefreshLoading();
    if (scrollController.hasClients) {
      unawaited(
        scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 100),
          curve: Curves.bounceIn,
        ),
      );
    }
  }

  RepositoryIssueRequest _snapshot(ReposDetailProvider provider) =>
      RepositoryIssueRequest(
        userName: provider.userName,
        reposName: provider.reposName,
        searchText: searchText,
        state: issueState,
        sort: _sort,
        direction: _direction,
        labels: _selectedLabels,
        page: 1,
      );

  Future<DataResult?> _getDataLogic(
    RepositoryIssueRequest request,
    ReposDetailProvider provider,
  ) async {
    final query = request.searchText;
    if (query == null || query.trim().isEmpty) {
      return await provider.getRepositoryIssueRequest(
        request.state,
        sort: request.sort,
        direction: request.direction,
        labels: request.labels.isEmpty ? null : request.labels.join(','),
        page: request.page,
        needDb: request.page == 1,
      );
    }
    // Preserve the existing search API: query + state, rather than silently
    // adding list-only sort/label semantics to issue search.
    return await provider.searchRepositoryRequest(
      query,
      request.state,
      page: request.page,
    );
  }

  bool _ownsRequest(int generation) =>
      mounted && generation == _requestGeneration;

  Future<void> _beginRefresh(
    RepositoryIssueRequest request,
    ReposDetailProvider provider,
  ) {
    final generation = ++_requestGeneration;
    _submittedRequest = request;
    _submittedProvider = provider;
    page = 1;
    isLoading = true;
    isRefreshing = true;
    isLoadMoring = false;
    // One indicator session follows the newest intent. An old All response
    // may neither publish into Open nor keep Open's spinner waiting for All.
    final completion = _refreshCompletion ??= Completer<void>();
    setState(() {
      pullLoadWidgetControl.dataList.clear();
      pullLoadWidgetControl.needLoadMore.value = false;
    });
    unawaited(_runRefresh(request, provider, generation, completion));
    return completion.future;
  }

  Future<void> _runRefresh(
    RepositoryIssueRequest request,
    ReposDetailProvider provider,
    int generation,
    Completer<void> completion,
  ) async {
    try {
      final result = await _getDataLogic(request, provider);
      if (!_ownsRequest(generation)) return;
      resolveRefreshResult(result);
      resolveDataResult(result);
      final next = result?.next;
      if (next != null) {
        final DataResult? updated = await next();
        if (!_ownsRequest(generation)) return;
        resolveRefreshResult(updated);
        resolveDataResult(updated);
      }
    } catch (error, stack) {
      printError('Repository issue refresh failed', error, stack);
    } finally {
      if (_ownsRequest(generation)) {
        isLoading = false;
        isRefreshing = false;
        _refreshCompletion = null;
        if (!completion.isCompleted) completion.complete();
      }
    }
  }

  @override
  bool get wantKeepAlive => true;

  @override
  bool get needHeader => false;

  @override
  bool get isRefreshFirst => false;

  @override
  Future<void> handleRefresh() {
    // show() may call back after a fast result has already completed. It only
    // acknowledges that programmatic presentation, never duplicates the I/O.
    if (_programmaticRefresh != null) {
      return _refreshCompletion?.future ?? Future<void>.value();
    }
    final provider = context.read<ReposDetailProvider>();
    return _beginRefresh(_snapshot(provider), provider);
  }

  @override
  Future<void> onLoadMore() async {
    final request = _submittedRequest;
    final provider = _submittedProvider;
    if (request == null ||
        provider == null ||
        isLoading ||
        !pullLoadWidgetControl.needLoadMore.value) {
      return;
    }
    final generation = _requestGeneration;
    final nextPage = request.forPage(page + 1);
    isLoading = true;
    isLoadMoring = true;
    try {
      final result = await _getDataLogic(nextPage, provider);
      if (!_ownsRequest(generation)) return;
      if (result != null && result.result) {
        setState(() {
          pullLoadWidgetControl.dataList.addAll(result.data as List);
          page = nextPage.page;
        });
      }
      resolveDataResult(result);
    } catch (error, stack) {
      printError('Repository issue pagination failed', error, stack);
    } finally {
      if (_ownsRequest(generation)) {
        isLoading = false;
        isLoadMoring = false;
      }
    }
  }

  @override
  void dispose() {
    _requestGeneration++;
    _programmaticRefresh = null;
    final completion = _refreshCompletion;
    _refreshCompletion = null;
    if (completion != null && !completion.isCompleted) completion.complete();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // See AutomaticKeepAliveClientMixin.
    var provider = context.watch<ReposDetailProvider>();
    return Scaffold(
      backgroundColor: GSYColors.mainBackgroundColor,
      appBar: AppBar(
        leading: Container(),
        flexibleSpace: (provider.repository?.hasIssuesEnabled == false)
            ? Container()
            : GSYSearchInputWidget(onSubmitted: (value) {
                searchText = value;
                _resolveSelectIndex();
              }, onSubmitPressed: () {
                _resolveSelectIndex();
              }),
        elevation: 0.0,
        backgroundColor: GSYColors.mainBackgroundColor,
      ),
      body: (provider.repository?.hasIssuesEnabled == false)
          ? Container(
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  TextButton(
                    onPressed: () {},
                    child: const Image(
                        image: AssetImage(GSYICons.DEFAULT_USER_ICON),
                        width: 70.0,
                        height: 70.0),
                  ),
                  Text(context.l10n.repos_no_support_issue,
                      style: GSYConstant.normalText),
                ],
              ),
            )

          ///支持嵌套滚动
          : GSYNestedPullLoadWidget(
              pullLoadWidgetControl,
              (BuildContext context, int index) =>
                  _renderIssueItem(index, provider),
              handleRefresh,
              onLoadMore,
              refreshKey: refreshIKey,
              scrollController: scrollController,
              headerSliverBuilder: (context, innerBoxIsScrolled) {
                return _sliverBuilder(context, innerBoxIsScrolled);
              },
            ),
    );
  }

  ///绘制内置Header，支持部分停靠支持
  List<Widget> _sliverBuilder(BuildContext context, bool innerBoxIsScrolled) {
    double height = 60;
    return <Widget>[
      ///头部信息显示
      SliverPersistentHeader(
        pinned: true,

        /// SliverPersistentHeaderDelegate 的实现
        delegate: GSYSliverHeaderDelegate(
            maxHeight: height,
            minHeight: height,
            changeSize: true,
            vSyncs: this,
            snapConfig: FloatingHeaderSnapConfiguration(
              curve: Curves.bounceInOut,
              duration: const Duration(milliseconds: 10),
            ),
            builder: (BuildContext context, double shrinkOffset,
                bool overlapsContent) {
              ///根据数值计算偏差
              // 顶部左右外 padding 从 10 收缩到 0，让整个 bar 顶满宽度
              var lr = 10 - shrinkOffset / height * 10;
              // 圆角半径与选择器同步：max 4 → min 0，避免"卡片圆角/filter 圆形"割裂
              var radius = Radius.circular(4 - shrinkOffset / height * 4);
              // 选择器和 filter 中间的间隙也随动，防止收缩到底时留出突兀空隙
              var gap = 8 - shrinkOffset / height * 8;
              final sharedShape = RoundedRectangleBorder(
                borderRadius: BorderRadius.all(radius),
              );
              return SizedBox.expand(
                child: Padding(
                  padding:
                      EdgeInsets.only(top: lr, bottom: 10, left: lr, right: lr),
                  // 父级 SizedBox.expand 已给出有界高度，直接靠 stretch 让 filter
                  // 与选择器共享同一 Row 高度即可，无需再套 IntrinsicHeight。
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: GSYSelectItemWidget(
                          [
                            context.l10n.repos_tab_issue_all,
                            context.l10n.repos_tab_issue_open,
                            context.l10n.repos_tab_issue_closed,
                          ],
                          (selectIndex) {
                            this.selectIndex = selectIndex;
                            _resolveSelectIndex();
                          },
                          margin: const EdgeInsets.all(0.0),
                          shape: sharedShape,
                        ),
                      ),
                      SizedBox(width: gap),
                      _buildFilterButton(context, sharedShape),
                    ],
                  ),
                ),
              );
            }),
      ),
    ];
  }

  ///筛选按钮
  ///
  /// 与左侧 [GSYSelectItemWidget] 共用同一份 [shape]、同颜色（primaryColor）、
  /// 同 elevation(5.0)、同高度（依靠外层 Row 拉伸），滑动时圆角同步从 4 → 0，
  /// 让"选择器 + filter"看起来是**一个整体 bar 的两段**，而不是"扁卡片 + 悬浮圆钮"。
  /// 有活跃筛选时右上叠一颗小红点作为轻量指示。
  Widget _buildFilterButton(
      BuildContext context, RoundedRectangleBorder shape) {
    final hasActiveFilter = _sort != 'created' ||
        _direction != 'desc' ||
        _selectedLabels.isNotEmpty;
    return Material(
      color: Theme.of(context).primaryColor,
      shape: shape,
      elevation: 5.0,
      child: Tooltip(
        message: context.l10n.repos_issue_filter,
        child: InkWell(
          customBorder: shape,
          onTap: _openFilterSheet,
          child: Padding(
            // 只留水平 padding，垂直方向由外层 Row(stretch) 拉伸对齐
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Align(
              alignment: Alignment.center,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.filter_list,
                      color: GSYColors.white, size: 22),
                  if (hasActiveFilter)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.redAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  ///弹出筛选与排序面板，让用户配置 sort / direction / labels 三维筛选。
  ///面板本身用 StatefulBuilder 承载临时选择，Apply 后一次性写回外层 state
  ///并触发一次刷新；Clear 快捷回到默认。
  ///labels 通过 Consumer 订阅 provider，异步加载完成后自动 rebuild chips。
  void _openFilterSheet() {
    final provider = context.read<ReposDetailProvider>();
    // 触发一次懒加载 labels（不阻塞打开，dialog 内部按缓存渲染）
    provider.getRepositoryLabels();

    String tempSort = _sort;
    String tempDirection = _direction;
    final Set<String> tempLabels = Set<String>.from(_selectedLabels);

    // P2 §2 分档 bottom sheet：issue filter 本质就是 modal bottom sheet，两档
    // 都保持底部抽屉观感。仅需要用 `useRootNavigator: !expanded` 让 expanded
    // 分档下 sheet 只盖右侧 pane（不覆盖左列主页），而不是把它升格成 detail
    // 页 —— 这与 showAdaptiveGSYDialog 里"永远是 dialog"的规约同源。
    final expanded =
        GSYAdaptiveNavigation.instance.canShowTwoPane(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: !expanded,
      backgroundColor: GSYColors.mainBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      routeSettings: const RouteSettings(name: 'dialog-issue-filter'),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.6,
              minChildSize: 0.35,
              maxChildSize: 0.9,
              expand: false,
              builder: (_, scrollCtl) {
                return SingleChildScrollView(
                  controller: scrollCtl,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              context.l10n.repos_issue_filter_title,
                              style: GSYConstant.largeText,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setSheetState(() {
                                tempSort = 'created';
                                tempDirection = 'desc';
                                tempLabels.clear();
                              });
                            },
                            child: Text(context.l10n.repos_issue_filter_clear),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _sectionLabel(context.l10n.repos_issue_filter_sort),
                      _sortRow(setSheetState, tempSort, (v) => tempSort = v),
                      const SizedBox(height: 12),
                      _sectionLabel(context.l10n.repos_issue_filter_direction),
                      _directionRow(setSheetState, tempDirection,
                          (v) => tempDirection = v),
                      const SizedBox(height: 12),
                      _sectionLabel(context.l10n.repos_issue_filter_labels),
                      // provider 在 ReposDetailPage 路由内，sheet 通过 root
                      // Navigator overlay 打开时拿不到 InheritedWidget。
                      // 这里直接 AnimatedBuilder 订阅 ChangeNotifier。
                      AnimatedBuilder(
                        animation: provider,
                        builder: (_, __) =>
                            _labelChips(provider, setSheetState, tempLabels),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onPressed: () {
                            _sort = tempSort;
                            _direction = tempDirection;
                            _selectedLabels
                              ..clear()
                              ..addAll(tempLabels);
                            Navigator.of(sheetContext).pop();
                            showRefreshLoading();
                          },
                          child: Text(context.l10n.repos_issue_filter_apply),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text, style: GSYConstant.middleTextBold),
    );
  }

  Widget _sortRow(
      StateSetter setSheetState, String current, ValueChanged<String> onPick) {
    final options = <String, String>{
      'created': context.l10n.repos_issue_filter_sort_created,
      'updated': context.l10n.repos_issue_filter_sort_updated,
      'comments': context.l10n.repos_issue_filter_sort_comments,
    };
    return Wrap(
      spacing: 8,
      children: options.entries
          .map((e) => ChoiceChip(
                label: Text(e.value),
                selected: current == e.key,
                onSelected: (_) {
                  setSheetState(() => onPick(e.key));
                },
              ))
          .toList(),
    );
  }

  Widget _directionRow(
      StateSetter setSheetState, String current, ValueChanged<String> onPick) {
    final options = <String, String>{
      'desc': context.l10n.repos_issue_filter_direction_desc,
      'asc': context.l10n.repos_issue_filter_direction_asc,
    };
    return Wrap(
      spacing: 8,
      children: options.entries
          .map((e) => ChoiceChip(
                label: Text(e.value),
                selected: current == e.key,
                onSelected: (_) {
                  setSheetState(() => onPick(e.key));
                },
              ))
          .toList(),
    );
  }

  Widget _labelChips(ReposDetailProvider provider, StateSetter setSheetState,
      Set<String> tempLabels) {
    final labels = provider.labelsCache;
    if (labels == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 8),
            Text(context.l10n.repos_issue_filter_labels_loading),
          ],
        ),
      );
    }
    if (labels.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(context.l10n.repos_issue_filter_labels_empty),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: labels
          .map((name) => FilterChip(
                label: Text(name),
                selected: tempLabels.contains(name),
                onSelected: (selected) {
                  setSheetState(() {
                    if (selected) {
                      tempLabels.add(name);
                    } else {
                      tempLabels.remove(name);
                    }
                  });
                },
              ))
          .toList(),
    );
  }
}
