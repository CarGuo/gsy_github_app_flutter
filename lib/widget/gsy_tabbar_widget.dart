import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_adaptive_shell.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_style.dart';
import 'package:gsy_github_app_flutter/common/telemetry/performance_telemetry.dart';
import 'package:gsy_github_app_flutter/provider/app_state_provider.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:gsy_github_app_flutter/widget/gsy_tabs.dart' as GSYTab;

///支持顶部和顶部的TabBar控件
///配合AutomaticKeepAliveClientMixin可以keep住
class GSYTabBarWidget extends ConsumerStatefulWidget {
  final TabType type;

  final bool resizeToAvoidBottomPadding;

  final List<Widget>? tabItems;

  final List<Widget>? tabViews;

  final Color? backgroundColor;

  final Color? indicatorColor;

  final Widget? title;

  final Widget? drawer;

  final Widget? floatingActionButton;

  final FloatingActionButtonLocation? floatingActionButtonLocation;

  final Widget? bottomBar;

  final List<Widget>? footerButtons;

  final ValueChanged<int>? onPageChanged;
  final ValueChanged<int>? onDoublePress;
  final ValueChanged<int>? onSinglePress;

  /// medium / expanded 尺寸下 side rail 使用的入口。
  /// 为 null 时不启用 rail，仍走原有 BottomNavigationBar 逻辑。
  /// 长度必须与 [tabItems] 一致；索引与 tab / PageView 一一对应。
  ///
  /// 类型是**框架无关**的 [GSYAdaptiveDestination]，具体如何渲染成 rail 交由
  /// [GSYAdaptiveNavigation] 注入的 delegate 决定。这样上层调用点不感知
  /// Material NavigationRail / Cupertino / 第三方 adaptive 库的差异。
  final List<GSYAdaptiveDestination>? railDestinations;

  /// 只在**shell 顶层 host**（HomePage 那个 tabbar）传 true。
  ///
  /// 语义：这个 tabbar **切 tab 时**（`_navigationTapClick` /
  /// `_navigationPageChanged`）以及 **dispose 时**（[dispose]），把 detail
  /// 内嵌 Navigator 栈清空，用于：
  /// - **切 tab 语义收敛**：Trend 打开仓库 A → 切 Dynamic tab 时右列不应残留
  ///   A 仓库详情（跨 master tab 语义错位）。
  /// - **logout / relogin 防御**：dispose 时清一次，防 `GlobalKey<NavigatorState>`
  ///   reparent 到新树时残留 detail 页栈。
  ///
  /// **默认 false** — 因为 [GSYTabBarWidget] 也被用在 detail 页内部（例如
  /// [RepositoryDetailPage] 的 Info/README/Issue/Files tab）。这类内嵌 tabbar：
  /// - dispose 事故：State 会因 `ValueKey(hasDiscussionsEnabled)` 变化被销毁重建；
  ///   如果 dispose 里无条件 popDetailToRoot，就会把宿主 detail 页自己从右列栈
  ///   里弹掉（真实事故：详情页首次到货 provider 更新触发 tab 数 4→5 → key 变 →
  ///   State dispose → detail 页闪现即消失）。
  /// - **tap / pageChange 事故（2026-09-04）**：expanded 双栏下打开仓库详情后，
  ///   用户 tap 内嵌 tab bar 上任一 tab 会走到 `_navigationTapClick` →
  ///   `popDetailToRoot()` → 把宿主 `RepositoryDetailPage` 自己从
  ///   `detailNavigatorKey` 栈里弹掉，右列回到 empty state。dispose 路径当初
  ///   已收敛，但 tap / pageChange 两条路径漏了对称门控。修法：三个路径统一
  ///   用同一个 flag 门控，flag=false 的内嵌 tabbar 完全不触碰 detail 栈。
  ///
  /// 详见 [debug-repos-detail-self-pop.md](file:///d:/workspace/project/gsy_github_app_flutter/debug-repos-detail-self-pop.md)
  /// 记录的两轮事故复盘与 root cause。
  final bool clearDetailStackOnDispose;

  const new({
    super.key,
    this.type = TabType.top,
    this.tabItems,
    this.tabViews,
    this.backgroundColor,
    this.indicatorColor,
    this.title,
    this.drawer,
    this.bottomBar,
    this.onDoublePress,
    this.onSinglePress,
    this.floatingActionButtonLocation,
    this.floatingActionButton,
    this.resizeToAvoidBottomPadding = true,
    this.footerButtons,
    this.onPageChanged,
    this.railDestinations,
    this.clearDetailStackOnDispose = false,
  });

  @override
  ConsumerState<GSYTabBarWidget> createState() => _GSYTabBarState();
}

class _GSYTabBarState extends ConsumerState<GSYTabBarWidget>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final PageController _pageController = PageController();
  final _pagesKey = GlobalKey();

  TabController? _tabController;

  int _index = 0;

  /// 8.2.4：按实际挂载的布局迁移。偏好切换并不会触发 didChangeMetrics。
  bool? _lastTwoPane;
  bool _deferredDetail = false;

  /// route-topology v0.2.2：detail Navigator 侧的 shellDetail 观察者。
  ///
  /// **每个 tabbar State 持独立实例**：Flutter [NavigatorState.initState]
  /// 通过 assert 约束"一个 NavigatorObserver 一次只能绑一个 Navigator"，
  /// 因此不能与 [MaterialApp.navigatorObservers] 里的 root observer 共用；
  /// 也不能每次 build 里 `new`（observers list identity 变化会触发 Navigator
  /// 走 detach/attach 分支）。放 State 字段里，生命周期与 detail Navigator
  /// GlobalKey 对齐。
  final NavigatorObserver _detailShellDetailObserver =
      GSYAdaptiveNavigation.instance.createShellDetailObserver();
  // 2026-10-23: each actual Navigator has its own performance observer.
  final NavigatorObserver _detailPerformanceObserver =
      GsyPerformanceTelemetry.instance.navigation.createDetailObserver(
    isPlaceholder: (route) => route is GSYTwoPaneDetailPlaceholderRoute,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController =
        TabController(vsync: this, length: widget.tabItems!.length);
  }

  ///整个页面dispose时，记得把控制器也dispose掉，释放内存
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // 说明（reviewer N4，2026-09-02 → 修订 2026-09-03）：
    // 这里的初衷是防御 logout/relogin 快速切换场景下 GlobalKey reparent
    // 到新树时可能残留的 detail 栈；但 [GSYTabBarWidget] **不仅**被用作
    // shell 顶层 host（HomePage），也被 [RepositoryDetailPage] 用作 detail
    // 内嵌 tabbar，且后者会因 `ValueKey<bool>(hasDiscussionsEnabled)` 在
    // provider 首次到货时被销毁重建。如果这里无条件 popDetailToRoot，
    // 就会把宿主 detail 页自己弹出栈 —— 表现为"tap 动态里的仓库 → 详情闪现
    // 后立即被自己弹回"。事故复盘见
    // [debug-repos-detail-self-pop.md](file:///d:/workspace/project/gsy_github_app_flutter/debug-repos-detail-self-pop.md)。
    //
    // 修复：只有显式声明 [GSYTabBarWidget.clearDetailStackOnDispose]==true
    // 的顶层 host 才在 dispose 时清 detail 栈。detail 内嵌的 tabbar 默认
    // false，dispose 只做本地资源释放。
    if (widget.clearDetailStackOnDispose) {
      GSYAdaptiveNavigation.instance.cancelDeferredLayout(_resumeLayout);
      GSYAdaptiveNavigation.instance.popDetailToRoot();
      GsyPerformanceTelemetry.instance.navigation.resetHome();
    }
    // 2026-10-24 / FPR-106: PageView borrows this State-owned controller;
    // it only disposes controllers that PageView itself creates.
    _pageController.dispose();
    _tabController!.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    // 旋转 / 折叠屏 posture 切换后 PageView viewport 宽度变了，
    // 旧的 pixel offset 不再对应当前 _index，会出现"tab 选中第 1 页但内容停在第 0 页 90%"这种错位。
    // 在下一帧按 page 索引重新对齐，让 PageController 用最新 viewport 自行换算 offset。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_pageController.hasClients) return;
      _pageController.jumpToPage(_index);
    });
  }

  void _resumeLayout() {
    if (mounted) setState(() {});
  }

  void _syncDetailLayout(bool twoPane) {
    if (!widget.clearDetailStackOnDispose) return;
    final previous = _lastTwoPane;
    _lastTwoPane = twoPane;
    if (previous == null || (previous == twoPane && !_deferredDetail)) return;
    // 收起内屏时根层可能还显示弹窗或预览。等首页重新可见再恢复详情，
    // 避免把详情盖在弹窗上。期间再次展开则直接恢复到新挂载的右栏。
    _deferredDetail = !twoPane &&
        GSYAdaptiveNavigation.instance.hasShellDetail &&
        ModalRoute.isCurrentOf(context) == false;
    if (_deferredDetail) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _lastTwoPane != twoPane) return;
      GSYAdaptiveNavigation.instance
          .migrateShellDetailStack(toTwoPane: twoPane);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.clearDetailStackOnDispose) {
      GsyPerformanceTelemetry.instance.navigation.selectHomeTab(_index);
    }
  }

  // 8.2.4：底栏、顶栏与侧栏都由选中项触发 Kit，点按与横滑不重复反馈。
  void _selectTab(int index) {
    setState(() => _index = index);
    _tabController!.animateTo(index);
  }

  final _drawerPulse = GlobalKey<GSYPulseState>();

  bool _drawerOpen = false;

  void _drawerChanged(bool opened) {
    if (_drawerOpen == opened) return;
    _drawerOpen = opened;
    if (!opened) return;
    // 8.2.4：首次点菜单时 Drawer 子树可能尚未挂载，等它加入树再播放。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _drawerOpen) _drawerPulse.currentState?.play(PulseCue.drawer);
    });
  }

  Widget? get _drawer => widget.drawer == null
      ? null
      : GSYPulse(key: _drawerPulse, child: widget.drawer!);

  List<Widget> _pulseTabs() => [
    for (final (i, tab) in widget.tabItems!.indexed)
      GSYPulse(cue: _index == i ? PulseCue.tab : null, child: tab),
  ];

  _navigationPageChanged(index) {
    if (_index == index) {
      return;
    }
    _selectTab(index);
    // M2 修复（reviewer 2026-09-02）：切 master tab 时把 detail 内嵌栈弹到根，
    // 避免"Trend 打开仓库 A → 切 Dynamic tab，右列仍显示 A 仓库详情"这种
    // 跨 tab 语义错位。popDetailToRoot 在单栏下（detailNavigatorKey 未挂载）
    // 是 no-op，因此 compact / medium 路径不受影响。
    //
    // 门控订正（reviewer 2026-09-04，配合本次自 pop 事故）：dispose 路径已经
    // 在 08d73be 收敛到 [clearDetailStackOnDispose]，但 tap/pageChange 两条
    // 路径当时漏了对称门控。事故复盘：expanded 双栏下打开仓库详情后，用户
    // tap 内嵌 tab bar 会走到这里 → 无条件 popDetailToRoot() → 把宿主
    // RepositoryDetailPage 自己从 detailNavigatorKey 栈里弹掉，右列回到
    // empty state。修法与 dispose 路径完全对称：只有显式声明为 shell 顶层
    // host（[clearDetailStackOnDispose]==true）的 tabbar 才在切 tab 时清栈；
    // detail 内嵌 tabbar 默认 false，只做 PageView 页面切换，不触碰 detail 栈。
    if (widget.clearDetailStackOnDispose) {
      GSYAdaptiveNavigation.instance.popDetailToRoot();
      GsyPerformanceTelemetry.instance.navigation.selectHomeTab(index);
    }
    widget.onPageChanged?.call(index);
  }

  _navigationTapClick(index) {
    if (_index == index) {
      return;
    }
    _selectTab(index);
    // M2 修复（reviewer 2026-09-02）：与 _navigationPageChanged 对称，
    // 覆盖"用户 tap rail / 底部 tab"这条路径的 detail 清栈。
    // 顺序订正（reviewer 2026-09-03）：把 popDetailToRoot 放到
    // `widget.onPageChanged?.call` 之前，与 _navigationPageChanged 的
    // 「先清栈 → 再通知 host」顺序保持一致。若 host 在 onPageChanged
    // 里调 openDetail 派新的详情页，两条路径都应看到"栈已被清空"的
    // 快照，避免"tap 路径 push 立即被清、PageView 路径 push 保留"的
    // 行为漂移。
    // 更正（reviewer N1，2026-09-02）：`jumpToPage` **会**经 ScrollUpdateNotification
    // 触发 PageView.onPageChanged → _navigationPageChanged，但那一次调用会被
    // `if (_index == index) return;` 前置守卫拦下（tap 分支已先行更新 _index），
    // 因此本 tap 路径的 popDetailToRoot 只在这里生效一次，无二次触发。
    // 同样在单栏下是 no-op。
    //
    // 门控订正（reviewer 2026-09-04）：见 [_navigationPageChanged] 同名说明。
    // detail 内嵌 tabbar（默认 [clearDetailStackOnDispose]==false）tap 切
    // Info/README/Issue/Files 不再触发 popDetailToRoot，避免把宿主自己弹掉。
    if (widget.clearDetailStackOnDispose) {
      GSYAdaptiveNavigation.instance.popDetailToRoot();
      GsyPerformanceTelemetry.instance.navigation.selectHomeTab(index);
    }
    widget.onPageChanged?.call(index);

    ///不想要动画
    // 用 jumpToPage 让 PageController 按当前 viewport 宽度自行换算 offset，
    // 避免手算 MediaQuery.width * index 在横屏 / 分屏 / 折叠屏下算错。
    // 再包一层 addPostFrameCallback，保证在当前帧 layout 稳定后再跳，
    // 否则连续点 tab 时可能撞上旧的 viewportDimension。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_pageController.hasClients) return;
      _pageController.jumpToPage(index);
    });
    widget.onSinglePress?.call(index);
  }

  _navigationDoubleTapClick(index) {
    // 备注（reviewer N3，2026-09-02）：同 tab 双击（回顶手势）走 _navigationTapClick
    // 的 `if (_index == index) return;` 分支，**不会** popDetailToRoot——
    // 这是刻意选择：回顶是"master 内部滚动"语义，不该顺手关掉右列 detail。
    // 若未来"双击回顶"复合为"回顶 + 关 detail"，需在此处显式补一次
    // popDetailToRoot 或独立分派，不要指望 tap 分支兜住。
    _navigationTapClick(index);
    widget.onDoublePress?.call(index);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.type == TabType.top) {
      ///顶部tab bar
      return Scaffold(
        backgroundColor: GSYColors.mainBackgroundColor,
        resizeToAvoidBottomInset: widget.resizeToAvoidBottomPadding,
        floatingActionButton: widget.floatingActionButton == null
            ? null
            : SafeArea(child: widget.floatingActionButton!),
        floatingActionButtonLocation: widget.floatingActionButtonLocation,
        persistentFooterButtons: widget.footerButtons,
        appBar: AppBar(
          backgroundColor: Theme.of(context).primaryColor,
          title: widget.title,
          bottom: TabBar(
              controller: _tabController,
              tabs: _pulseTabs(),
              isScrollable: true,
              indicatorColor: widget.indicatorColor,
              onTap: _navigationTapClick),
        ),
        body: PageView(
          controller: _pageController,
          onPageChanged: _navigationPageChanged,
          children: widget.tabViews!,
        ),
        bottomNavigationBar: widget.bottomBar,
      );
    }

    final adaptiveNav = GSYAdaptiveNavigation.instance;
    final destinations = widget.railDestinations;
    final adaptive = destinations != null &&
        destinations.length == widget.tabItems!.length;
    final useRail = adaptive && adaptiveNav.shouldUseRail(context);
    if (adaptive) {
      // 全屏路由覆盖首页时，Riverpod 暂停了随 TickerMode 变化的 watch。
      // 详情可能就在这时需要迁回内屏，独立监听这一个偏好。
      ref.listen(appForceFullScreenDetailStateProvider, (_, _) => setState(() {}));
    }
    final wantsDetail = adaptive &&
        !ref.read(appForceFullScreenDetailStateProvider) &&
        adaptiveNav.canShowTwoPane(context);
    final pending = widget.clearDetailStackOnDispose &&
        _lastTwoPane != null && wantsDetail != _lastTwoPane &&
        adaptiveNav.deferWhileDetailCovered(_resumeLayout);
    final showDetail = pending ? _lastTwoPane! : wantsDetail;
    _syncDetailLayout(showDetail);

    // 8.2.4：分栏与 Rail 分开决策。中等宽度的内屏把导航放在底部，
    // 让列表与详情沿折痕排列。开关只调整详情，保留左侧 PageView。
    final pages = PageView(
      key: _pagesKey,
      controller: _pageController,
      onPageChanged: _navigationPageChanged,
      children: widget.tabViews!,
    );
    final detail = showDetail
        ? ClipRect(
            child: _PerformanceDetailScope(
              observer: _detailPerformanceObserver,
              child: Navigator(
                key: adaptiveNav.detailNavigatorKey,
                observers: [
                  _detailShellDetailObserver,
                  _detailPerformanceObserver,
                ],
                onGenerateRoute: (settings) =>
                    GSYTwoPaneDetailPlaceholderRoute(settings: settings),
              ),
            ),
          )
        : null;
    // 右栏仍在编辑时，把原 Navigator 临时铺满外屏，避免销毁输入框。
    if (pending && detail != null) {
      return Stack(
        fit: StackFit.expand,
        children: [Offstage(child: pages), detail],
      );
    }
    final content = adaptiveNav.delegate.buildPanes(context, pages, detail);

    return Scaffold(
      drawer: _drawer,
      onDrawerChanged: _drawerChanged,
      appBar: AppBar(
        backgroundColor: Theme.of(context).primaryColor,
        title: widget.title,
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: useRail
            ? Row(
                children: [
                  adaptiveNav.buildRail(
                    context: context,
                    destinations: destinations,
                    selectedIndex: _index,
                    onSelected: _navigationTapClick,
                    indicatorColor: widget.indicatorColor,
                    backgroundColor: Theme.of(context).primaryColor,
                  ),
                  const VerticalDivider(width: 1, thickness: 1),
                  Expanded(child: content),
                ],
              )
            : content,
      ),
      bottomNavigationBar: useRail
          ? null
          : Material(
              color: Theme.of(context).primaryColor,
              // 有实体铰链时，底栏留在列表侧，避免中间按钮被遮挡。
              child: DisplayFeatureSubScreen(
                child: SafeArea(
                  child: GSYTab.TabBar(
                    controller: _tabController,
                    tabs: _pulseTabs(),
                    indicatorColor: widget.indicatorColor,
                    onDoubleTap: _navigationDoubleTapClick,
                    onTap: _navigationTapClick,
                  ),
                ),
              ),
            ),
    );
  }
}

/// 2026-10-23: detaching a pane is a layout lifecycle event, not a route pop.
/// Clear its scene when the adaptive shell removes this Navigator, including
/// force-fullscreen preference changes that do not emit didChangeMetrics.
class _PerformanceDetailScope extends StatefulWidget {
  const new({required this.observer, required this.child});
  final NavigatorObserver observer;
  final Widget child;

  @override
  State<_PerformanceDetailScope> createState() =>
      _PerformanceDetailScopeState();
}

class _PerformanceDetailScopeState extends State<_PerformanceDetailScope> {
  @override
  Widget build(BuildContext context) => widget.child;

  @override
  void dispose() {
    GsyPerformanceTelemetry.instance.navigation.detailDetached(widget.observer);
    super.dispose();
  }
}

enum TabType { top, bottom }
