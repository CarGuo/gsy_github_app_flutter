import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:gsy_github_app_flutter/common/localization/extension.dart';
import 'package:gsy_github_app_flutter/common/logger.dart';
import 'package:gsy_github_app_flutter/common/repositories/data_result.dart';
import 'package:gsy_github_app_flutter/common/repositories/search_history_repository.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_responsive.dart';
import 'package:gsy_github_app_flutter/common/utils/common_utils.dart';
import 'package:gsy_github_app_flutter/common/utils/navigator_utils.dart';
import 'package:gsy_github_app_flutter/model/code_search_item.dart';
import 'package:gsy_github_app_flutter/model/issue.dart';
import 'package:gsy_github_app_flutter/model/repository.dart';
import 'package:gsy_github_app_flutter/model/user.dart';
import 'package:gsy_github_app_flutter/page/issue/widget/issue_item.dart';
import 'package:gsy_github_app_flutter/page/search/search_bloc.dart';
import 'package:gsy_github_app_flutter/page/search/widget/code_search_item_widget.dart';
import 'package:gsy_github_app_flutter/widget/state/gsy_list_state.dart';
import 'package:gsy_github_app_flutter/widget/pull/gsy_pull_load_widget.dart';
import 'package:gsy_github_app_flutter/page/search/widget/gsy_search_drawer.dart';
import 'package:gsy_github_app_flutter/page/search/widget/gsy_search_input_widget.dart';
import 'package:gsy_github_app_flutter/widget/gsy_select_item_widget.dart';
import 'package:gsy_github_app_flutter/page/repos/widget/repos_item.dart';
import 'package:gsy_github_app_flutter/page/user/widget/user_item.dart';

/// 搜索页面
/// Created by guoshuyu
/// on 2018/7/24.
class SearchPage extends StatefulWidget {
  final Offset centerPosition;

  const new(this.centerPosition, {super.key});

  @override
  _SearchPageState createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage>
    with
        AutomaticKeepAliveClientMixin<SearchPage>,
        GSYListState<SearchPage>,
        SingleTickerProviderStateMixin {
  final _searchPulse = GlobalKey<GSYPulseState>();
  final SearchBLoC searchBLoC = SearchBLoC();

  SearchRequest? _submittedRequest;
  int _requestGeneration = 0;
  Completer<void>? _refreshCompletion;
  Object? _programmaticRefresh;

  late AnimationController controller;
  Animation? animation;
  bool endAnima = false;

  /// 搜索历史（本地持久化）
  ///
  /// 仅在数据列表为空 & 搜索框为空时以 chip 形式展示，
  /// 避免遮挡有效搜索结果。
  List<String> _history = const [];

  ///绘制item
  ///
  /// Model guards remain a rendering boundary; request generations below own
  /// response attribution and prevent old queries/types from entering the list.
  _renderItem(index) {
    var data = pullLoadWidgetControl.dataList[index];
    if (searchBLoC.selectIndex == 0) {
      if (data is! Repository) return const SizedBox.shrink();
      ReposViewModel reposViewModel = ReposViewModel.fromMap(data);
      return ReposItem(reposViewModel, onPressed: () {
        NavigatorUtils.goReposDetail(
            context, reposViewModel.ownerName, reposViewModel.repositoryName);
      });
    } else if (searchBLoC.selectIndex == 1) {
      if (data is! User) return const SizedBox.shrink();
      return UserItem(UserItemViewModel.fromMap(data), onPressed: () {
        NavigatorUtils.goPerson(
            context, UserItemViewModel.fromMap(data).userName);
      });
    } else if (searchBLoC.selectIndex == 2) {
      // Issue 搜索跨仓库，无法像仓库详情页那样传固定的 owner/repo，
      // 需要从每条 issue 的 repository_url 里 split 出 owner/repo。
      if (data is! Issue) return const SizedBox.shrink();
      final issue = data;
      final vm = IssueItemViewModel.fromMap(issue);
      final fullName = CommonUtils.getFullName(issue.repoUrl);
      return IssueItem(
        vm,
        onPressed: () {
          if (fullName.isEmpty) return;
          final parts = fullName.split('/');
          if (parts.length != 2) return;
          NavigatorUtils.goIssueDetail(
              context, parts[0], parts[1], vm.number);
        },
      );
    } else if (searchBLoC.selectIndex == 3) {
      // Code 搜索：GSY 定位是只读客户端，代码文件用内嵌 WebView 打开
      // html_url 展示，符合官方 GitHub App 的做法。
      if (data is! CodeSearchItem) return const SizedBox.shrink();
      final code = data;
      return CodeSearchItemWidget(
        code,
        onPressed: () {
          if (code.htmlUrl.isEmpty) return;
          CommonUtils.launchWebView(context, code.name, code.htmlUrl);
        },
      );
    }
  }

  /// 2026-10 FPR-112: submit starts the request itself. RefreshIndicator.show
  /// coalesces while refreshing, so it cannot own delivery of a new intent.
  _resolveSelectIndex() {
    final request = searchBLoC.snapshot(1);
    unawaited(_beginRefresh(request));
    if (request.query.trim().isEmpty) return;
    final indicator = refreshIndicatorKey.currentState;
    if (indicator == null) return;
    final presentation = Object();
    _programmaticRefresh = presentation;
    unawaited(indicator.show().whenComplete(() {
      if (identical(_programmaticRefresh, presentation)) {
        _programmaticRefresh = null;
      }
    }));
  }

  bool _ownsRequest(int generation) =>
      mounted && generation == _requestGeneration;

  Future<void> _beginRefresh(SearchRequest request) {
    final generation = ++_requestGeneration;
    _submittedRequest = request;
    page = 1;
    isLoading = true;
    isRefreshing = true;
    isLoadMoring = false;
    // All superseded refreshes share the indicator session. Only the latest
    // request may finish it; a slow old request cannot keep the spinner alive.
    final completion = _refreshCompletion ??= Completer<void>();
    setState(() {
      pullLoadWidgetControl.dataList.clear();
      pullLoadWidgetControl.needLoadMore.value = false;
    });
    unawaited(_runRefresh(request, generation, completion));
    return completion.future;
  }

  Future<void> _runRefresh(
    SearchRequest request,
    int generation,
    Completer<void> completion,
  ) async {
    try {
      final result = await searchBLoC.getDataLogic(request);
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
      printError('Search refresh failed', error, stack);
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
    // Programmatic show may call back after a fast response already finished.
    // Acknowledge that presentation instead of issuing a duplicate request.
    if (_programmaticRefresh != null) {
      return _refreshCompletion?.future ?? Future<void>.value();
    }
    return _beginRefresh(searchBLoC.snapshot(1));
  }

  @override
  Future<void> onLoadMore() async {
    final submitted = _submittedRequest;
    if (submitted == null || isLoading ||
        !pullLoadWidgetControl.needLoadMore.value) {
      return;
    }
    final generation = _requestGeneration;
    final request = submitted.forPage(page + 1);
    isLoading = true;
    isLoadMoring = true;
    try {
      final result = await searchBLoC.getDataLogic(request);
      if (!_ownsRequest(generation)) return;
      if (result != null && result.result) {
        setState(() {
          pullLoadWidgetControl.dataList.addAll(result.data as List);
          page = request.page;
        });
      }
      resolveDataResult(result);
    } catch (error, stack) {
      printError('Search pagination failed', error, stack);
    } finally {
      if (_ownsRequest(generation)) {
        isLoading = false;
        isLoadMoring = false;
      }
    }
  }

  _search([PulseCue cue = PulseCue.search]) {
    if (searchBLoC.textEditingController.text.trim().isNotEmpty) {
      _searchPulse.currentState?.play(cue);
    }
    _resolveSelectIndex();
    // History persistence stays in SearchBLoC; this existing delayed reload is
    // independent of request ownership and checks mounted in _loadHistory.
    Future.delayed(const Duration(milliseconds: 500), _loadHistory);
  }

  Future<void> _loadHistory() async {
    final list = await SearchHistoryRepository.load();
    if (!mounted) return;
    setState(() {
      _history = list;
    });
  }

  void _onHistoryTap(String query) {
    searchBLoC.textEditingController.text = query;
    searchBLoC.textEditingController.selection =
        TextSelection.collapsed(offset: query.length);
    _search(PulseCue.history);
  }

  Future<void> _onHistoryClear() async {
    // P2 §2 dialog 分档：搜索历史清空确认，永远是 dialog。
    // expanded 分档下 `useRootNavigator: false`（由 showAdaptiveGSYDialog 内
    // 部处理）让 AlertDialog 只盖当前 pane。因需要传回 bool 结果，用
    // showAdaptiveGSYDialog<bool>，pop(true/false) 会通过底层 route.completer
    // 返回。
    final confirmed = await NavigatorUtils.showAdaptiveGSYDialog<bool>(
      context: context,
      routeName: 'dialog-search-history-clear',
      builder: (ctx) => AlertDialog(
        content: Text(ctx.l10n.search_history_clear_confirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(ctx.l10n.app_cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(ctx.l10n.search_history_clear),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await SearchHistoryRepository.clear();
    if (!mounted) return;
    setState(() {
      _history = const [];
    });
    _searchPulse.currentState?.play(PulseCue.clear);
  }

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    animation = CurvedAnimation(
      parent: controller,
      curve: Curves.easeInCubic,
    )..addListener(() {
        setState(() {});
      });

    Future.delayed(const Duration(seconds: 0), () {
      controller.forward().then((_) {
        setState(() {
          endAnima = true;
        });
      });
    });

    _loadHistory();
  }

  @override
  void dispose() {
    _requestGeneration++;
    final completion = _refreshCompletion;
    _refreshCompletion = null;
    if (completion != null && !completion.isCompleted) completion.complete();
    searchBLoC.dispose();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // See AutomaticKeepAliveClientMixin.
    final isCompact = context.isCompactWindow;
    final scaffold = _buildScaffold(context, isCompact: isCompact);
    if (!isCompact) {
      // route-topology.md §3.1 分档 1：medium / expanded 下 Search 落在右列
      // detailNavigator 或全屏 push（forceFullScreenDetail 时），此时用宽屏
      // 对角线远大于 `MediaQuery.height`，若继续走 [CRAnimation] 的
      // `minR = height - 8` 会露出弧外底色（截图里的那道弧）。这里显式弱化
      // 为无入场装饰的 Scaffold，配合 CupertinoPageRoute 自身的从右侧滑入
      // 转场，与 M3 large-screen 惯例一致；也顺带避免 endAnima 底色在大屏
      // 露出（大屏不再走 controller.forward → endAnima 永远 false）。
      return scaffold;
    }
    // 断点跨越（expanded → compact）迁移重放时，CRAnimation 的圆心
    // widget.centerPosition 仍为 expanded 分档下的原点，且 endAnima 已经 true，
    // 若继续套 ClipPath 会用 compact 分档的 height 半径 + expanded 分档的圆心，
    // 出现"月牙形"渲染残缺。判定 controller 已完成时直接跳过 clip 装配，
    // 只保留 endAnima 底色，语义上"入场动画早跑完"，观感与直接进入一致。
    if (endAnima || controller.isCompleted) {
      return Container(
        color: Theme.of(context).primaryColor,
        child: scaffold,
      );
    }
    return Container(
      ///填充剩下半圆颜色（compact 分档 CRAnimation 独占）
      color: endAnima ? Theme.of(context).primaryColor : Colors.transparent,
      child: CRAnimation(
        minR: MediaQuery.sizeOf(context).height - 8,
        maxR: 0,
        offset: widget.centerPosition,
        animation: animation as Animation<double>?,
        child: scaffold,
      ),
    );
  }

  /// 抽出 Scaffold 骨架以便 compact / expanded 两条路径共用。
  ///
  /// [isCompact] 决定 back 按钮是否需要走 `controller.reverse()`：
  /// - compact：需要，弧形入场动画反向收回再 pop；
  /// - 非 compact：直接 `Navigator.maybePop`，因为大屏根本没走 CRAnimation，
  ///   反向 controller 只会在不可见的 clip 层空转，属于无效但无害的调用；
  ///   仍然显式跳过是为了 pop 观感立刻响应，避免用户"back 按下 → 卡 300ms"。
  Widget _buildScaffold(BuildContext context, {required bool isCompact}) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      ///右侧 Drawer
      onEndDrawerChanged: (opened) {
        if (opened) _searchPulse.currentState?.play(PulseCue.drawer);
      },
      endDrawer: GSYSearchDrawer(
        (String? type) {
          ///排序类型
          if (searchBLoC.type != type) {
            _searchPulse.currentState?.play(
              type == null || type.isEmpty ? PulseCue.clear : PulseCue.filter,
            );
          }
          searchBLoC.type = type;
          Navigator.pop(context);
          _resolveSelectIndex();
        },
        (String? sort) {
          ///排序状态
          if (searchBLoC.sort != sort) {
            _searchPulse.currentState?.play(
              sort == null || sort.isEmpty ? PulseCue.clear : PulseCue.filter,
            );
          }
          searchBLoC.sort = sort;
          Navigator.pop(context);
          _resolveSelectIndex();
        },
        (String? language) {
          ///过滤语言
          if (searchBLoC.language != language) {
            _searchPulse.currentState?.play(
              language == null || language.isEmpty ? PulseCue.clear : PulseCue.filter,
            );
          }
          searchBLoC.language = language;
          Navigator.pop(context);
          _resolveSelectIndex();
        },
        selectIndex: searchBLoC.selectIndex,
      ),
      appBar: AppBar(
          leading: IconButton(
            highlightColor: Colors.transparent,
            icon: const BackButtonIcon(),
            onPressed: () {
              if (!isCompact) {
                Navigator.maybePop(context);
                return;
              }
              setState(() {
                endAnima = false;
              });
              controller.reverse().then((_) {
                Navigator.maybePop(context);
              });
            },
          ),
          title: GSYPulse(
            key: _searchPulse,
            child: Text(context.l10n.search_title),
          ),
          bottom: SearchBottom(
              textEditingController: searchBLoC.textEditingController,
              onSubmitted: (_) {
                _search();
              },
              onSubmitPressed: () {
                _search();
              },
              selectItemChanged: (selectIndex) {
                searchBLoC.selectIndex = selectIndex;
                // Tab/filter changes submit the current complete form even
                // while another request is pending (also invalidates empty q).
                _resolveSelectIndex();
              })),
      body: Stack(
        children: [
          GSYPullLoadWidget(
            pullLoadWidgetControl,
            (BuildContext context, int index) => _renderItem(index),
            handleRefresh,
            onLoadMore,
            refreshKey: refreshIndicatorKey,
          ),
          // 输入框空 & 数据列表空 时才显示搜索历史面板。
          // 一开始就有搜索结果或用户已在输入 → 直接透传给 GSYPullLoadWidget。
          if (pullLoadWidgetControl.dataList.isEmpty &&
              (searchBLoC.searchText?.trim().isEmpty ?? true))
            Positioned.fill(
              child: IgnorePointer(
                ignoring: false,
                child: Container(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  child: _SearchHistoryPanel(
                    history: _history,
                    onTap: _onHistoryTap,
                    onClear: _onHistoryClear,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

///实现 PreferredSizeWidget 实现自定义 appbar bottom 控件
class SearchBottom extends StatelessWidget implements PreferredSizeWidget {
  final SelectItemChanged? onSubmitted;

  final SelectItemChanged? selectItemChanged;

  final VoidCallback? onSubmitPressed;
  final TextEditingController? textEditingController;

  const new(
      {super.key, this.onSubmitted,
      this.onSubmitPressed,
      this.selectItemChanged,
      this.textEditingController});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        GSYSearchInputWidget(
            controller: textEditingController,
            onSubmitted: onSubmitted,
            onSubmitPressed: onSubmitPressed),
        GSYSelectItemWidget(
          [
            context.l10n.search_tab_repos,
            context.l10n.search_tab_user,
            context.l10n.search_tab_issue,
            context.l10n.search_tab_code,
          ],
          selectItemChanged,
          elevation: 0.0,
          margin: const EdgeInsets.all(5.0),
        )
      ],
    );
  }

  @override
  Size get preferredSize {
    return const Size.fromHeight(100.0);
  }
}

class CRAnimation extends StatelessWidget {
  final Offset? offset;

  final double? minR;

  final double? maxR;

  final Widget child;

  final Animation<double>? animation;

  const new({super.key, 
    required this.child,
    required this.animation,
    this.offset,
    this.minR,
    this.maxR,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation!,
      builder: (_, __) {
        return ClipPath(
          clipper: AnimationClipper(
            value: animation!.value,
            minR: minR,
            maxR: maxR,
            offset: offset,
          ),
          child: child,
        );
      },
    );
  }
}

class AnimationClipper extends CustomClipper<Path> {
  final double? value;

  final double? minR;

  final double? maxR;

  final Offset? offset;

  new({
    this.value,
    this.offset,
    this.minR,
    this.maxR,
  });

  @override
  bool shouldReclip(oldClipper) => true;

  @override
  Path getClip(Size size) {
    var path = Path();
    var offset = this.offset ?? Offset(size.width / 2, size.height / 2);

    var maxRadius = minR ?? radiusSize(size, offset);

    var minRadius = maxR ?? 0;

    var radius = lerpDouble(minRadius, maxRadius, value!)!;
    var rect = Rect.fromCircle(
      radius: radius,
      center: offset,
    );

    path.addOval(rect);
    return path;
  }

  double radiusSize(Size size, Offset offset) {
    final height = max(offset.dy, size.height - offset.dy);
    final width = max(offset.dx, size.width - offset.dx);
    return sqrt(width * width + height * height);
  }
}

/// 搜索历史 chip 面板。
///
/// 无历史 → 提示"输入关键字开始搜索"，避免出现空白面板让用户以为坏了。
/// 有历史 → 顶部标题 + 右上"清空"按钮 + Wrap 排列 chip。
/// 只做纯展示与回调，不持有任何持久化逻辑，方便被 review。
class _SearchHistoryPanel extends StatelessWidget {
  final List<String> history;
  final ValueChanged<String> onTap;
  final VoidCallback onClear;

  const new({
    required this.history,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (history.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(
            l10n.search_history_empty_hint,
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.search_history_title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                TextButton(
                  onPressed: onClear,
                  child: Text(l10n.search_history_clear),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final q in history)
                  ActionChip(
                    label: Text(q),
                    onPressed: () => onTap(q),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

