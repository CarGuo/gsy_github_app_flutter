import 'package:material_ui/material_ui.dart';
import 'package:gsy_github_app_flutter/common/localization/extension.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_style.dart';
import 'package:gsy_github_app_flutter/common/toast.dart';
import 'package:gsy_github_app_flutter/common/utils/common_utils.dart';
import 'package:gsy_github_app_flutter/common/utils/navigator_utils.dart';
import 'package:gsy_github_app_flutter/model/repository_ql.dart';
import 'package:gsy_github_app_flutter/page/discussion/discussion_list_page.dart';
import 'package:gsy_github_app_flutter/page/repos/repository_detail_issue_list_page.dart';
import 'package:gsy_github_app_flutter/page/repos/repository_detail_readme_page.dart';
import 'package:gsy_github_app_flutter/page/repos/repository_file_list_page.dart';
import 'package:gsy_github_app_flutter/page/repos/repostory_detail_info_page.dart';
import 'package:gsy_github_app_flutter/page/repos/provider/repos_detail_provider.dart';
import 'package:gsy_github_app_flutter/page/repos/provider/repos_network_provider.dart';
import 'package:gsy_github_app_flutter/widget/gsy_bottom_action_bar.dart';
import 'package:gsy_github_app_flutter/widget/gsy_common_option_widget.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:gsy_github_app_flutter/widget/gsy_tabbar_widget.dart';
import 'package:gsy_github_app_flutter/widget/gsy_title_bar.dart';
import 'package:provider/provider.dart';

/// 仓库详情
/// Created by guoshuyu
/// Date: 2018-07-18
class RepositoryDetailPage extends StatefulWidget {
  ///用户名
  final String userName;

  ///仓库名
  final String reposName;

  final String? initialBranch;
  final ValueChanged<String>? onBranchSelected;

  const new(this.userName, this.reposName,
      {super.key, this.initialBranch, this.onBranchSelected});

  // 8.2.4：详情跨屏重建会释放原 Provider。每次打开仓库只保留该路由
  // 手动选中的分支，同名仓库的其他页面继续跟随自己的默认分支。
  static WidgetBuilder routeBuilder(String owner, String repo) {
    String? selected;
    return (_) => RepositoryDetailPage(owner, repo,
        initialBranch: selected, onBranchSelected: (name) => selected = name);
  }

  @override
  _RepositoryDetailPageState createState() => _RepositoryDetailPageState();
}

class _RepositoryDetailPageState extends State<RepositoryDetailPage>
    with SingleTickerProviderStateMixin {
  /// 文件列表页的 GlobalKey ，可用于当前控件控制文件也行为
  GlobalKey<RepositoryDetailFileListPageState> fileListKey =
      GlobalKey<RepositoryDetailFileListPageState>();

  /// 详情信息页的 GlobalKey ，可用于当前控件控制文件也行为
  GlobalKey<ReposDetailInfoPageState> infoListKey =
      GlobalKey<ReposDetailInfoPageState>();

  /// readme 页面的 GlobalKey ，可用于当前控件控制文件也行为
  GlobalKey<RepositoryDetailReadmePageState> readmeKey =
      GlobalKey<RepositoryDetailReadmePageState>();

  /// issue 列表页的 GlobalKey ，可用于当前控件控制文件也行为
  GlobalKey<RepositoryDetailIssuePageState> issueListKey =
      GlobalKey<RepositoryDetailIssuePageState>();

  /// discussion 列表页的 GlobalKey，用于顶层 FAB 分派新建 discussion 动作。
  /// 顶层 FAB 只有一个（避免与 issue FAB 视觉重叠成大黑圆），根据当前 tab
  /// 命中的 index 通过这个 key 调 `startCreateDiscussion()`。
  GlobalKey<DiscussionListPageState> discussionListKey =
      GlobalKey<DiscussionListPageState>();

  ///动画控制器，用于底部发布 issue 按键动画
  late AnimationController animationController;

  ///仓库的详情数据实体
  late ReposDetailProvider reposDetailProvider;

  /// 上一次 build 计算出的 showDiscussion。用于检测 4→5 tab 翻转：翻转时
  /// [GSYTabBarWidget] 被 ValueKey 重建并回到第 0 页，但 provider.currentIndex
  /// 仍是翻转前的值（且不会触发 onPageChanged），导致 [_buildFab] 按过期 index
  /// 在错误的 tab 上显示 FAB。翻转时把它归零与新 TabController 对齐。
  bool? _lastShowDiscussion;

  ///渲染 Tab 的 Item
  ///
  /// [showDiscussion] 为 true 时在 issue tab 之后插入 discussion tab。
  /// 与 [_buildTabViews] 保持完全一致的顺序，避免"文案/内容错位"。
  _renderTabItem({required bool showDiscussion}) {
    var itemList = [
      context.l10n.repos_tab_info,
      context.l10n.repos_tab_readme,
      context.l10n.repos_tab_issue,
      if (showDiscussion) context.l10n.repos_tab_discussion,
      context.l10n.repos_tab_file,
    ];
    renderItem(String item, int i) {
      return Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            item,
            style: GSYConstant.smallTextWhite,
            maxLines: 1,
          ));
    }

    List<Widget> list = [];
    for (int i = 0; i < itemList.length; i++) {
      list.add(renderItem(itemList[i], i));
    }
    return list;
  }

  ///渲染 Tab 对应的视图。
  ///
  /// 顺序：Info → Readme → Issue → (Discussion 条件) → File
  /// 必须与 [_renderTabItem] 的顺序完全一致，否则会出现"点 issue tab 却看到 file"
  List<Widget> _buildTabViews({required bool showDiscussion}) {
    return [
      ReposDetailInfoPage(key: infoListKey),
      RepositoryDetailReadmePage(key: readmeKey),
      RepositoryDetailIssuePage(key: issueListKey),
      if (showDiscussion) DiscussionListPage(key: discussionListKey),
      RepositoryDetailFileListPage(key: fileListKey),
    ];
  }

  ///title 显示更多弹出item
  _getMoreOtherItem(RepositoryQL? repository) {
    return [
      ///Release Page
      GSYOptionModel(
          context.l10n.repos_option_release, context.l10n.repos_option_release,
          (model) {
        String releaseUrl = "";
        String tagUrl = "";
        if (infoListKey.currentState == null) {
          releaseUrl = GSYConstant.app_default_share_url;
          tagUrl = GSYConstant.app_default_share_url;
        } else {
          releaseUrl = repository == null
              ? GSYConstant.app_default_share_url
              : "${repository.htmlUrl!}/releases";
          tagUrl = repository == null
              ? GSYConstant.app_default_share_url
              : "${repository.htmlUrl!}/tags";
        }
        NavigatorUtils.goReleasePage(
            context, widget.userName, widget.reposName, releaseUrl, tagUrl);
      }),

      ///Branch Page
      GSYOptionModel(
          context.l10n.repos_option_branch, context.l10n.repos_option_branch,
          (model) {
        if (reposDetailProvider.branchList == null ||
            reposDetailProvider.branchList!.isEmpty) {
          return;
        }
        final branches = reposDetailProvider.branchList!;
        final branchNames = branches
            .map((b) => b.name)
            .where((n) => n != null && n.isNotEmpty)
            .cast<String>()
            .toList();
        CommonUtils.showCommitOptionDialog(context, branchNames, (value) {
          final branch = branchNames[value];
          widget.onBranchSelected?.call(branch);
          reposDetailProvider.selectBranch(branch);
          if (infoListKey.currentState != null &&
              infoListKey.currentState!.mounted) {
            infoListKey.currentState!.showRefreshLoading();
          }
          if (fileListKey.currentState != null &&
              fileListKey.currentState!.mounted) {
            fileListKey.currentState!.resetToRoot();
          }
          if (readmeKey.currentState != null &&
              readmeKey.currentState!.mounted) {
            readmeKey.currentState!.refreshReadme();
          }
          if (issueListKey.currentState != null &&
              issueListKey.currentState!.mounted) {
            issueListKey.currentState!.showRefreshLoading();
          }
        }, cue: PulseCue.branch);
      }),
    ];
  }

  ///创建 issue
  _createIssue(ReposDetailProvider provider, ValueChanged<PulseCue> play) {
    String title = "";
    String content = "";
    final submit = GlobalKey<GSYPulseState>();
    CommonUtils.showEditDialog(context, context.l10n.issue_edit_issue,
        (titleValue) {
      title = titleValue;
    }, (contentValue) {
      content = contentValue;
    }, () async {
      if (title.trim().isEmpty) {
        showToast(context.l10n.issue_edit_issue_title_not_be_null);
        return;
      }
      if (content.trim().isEmpty) {
        showToast(context.l10n.issue_edit_issue_content_not_be_null);
        return;
      }
      final result = await CommonUtils.runWithLoading(
        context,
        () => provider
            .createIssueRequest({"title": title, "body": content}),
      );
      if (!mounted) return;
      if (result == null || !result.result) {
        submit.currentState?.play(PulseCue.failure);
        return;
      }
      if (issueListKey.currentState != null &&
          issueListKey.currentState!.mounted) {
        issueListKey.currentState!.showRefreshLoading();
      }
      Navigator.pop(context);
      play(PulseCue.send);
    },
        submitPulseKey: submit,
        needTitle: true,
        titleController: TextEditingController(),
        valueController: TextEditingController());
  }

  /// Tab 索引常量（与 [_renderTabItem] / [_buildTabViews] 里的顺序保持一致）。
  /// 顺序：`Info(0) → Readme(1) → Issue(2) → (Discussion(3)) → File(3 或 4)`。
  /// discussion tab 的 index 依赖 `showDiscussion`——当且仅当 showDiscussion=true
  /// 时才存在于第 3 位。这里只声明本文件当前分派逻辑真正读到的两个 index，避免
  /// 冗余常量触发 `unused_field` 静态告警。
  static const int _kIssueTabIndex = 2;
  static const int _kDiscussionTabIndex = 3;

  /// 根据当前 tab 与仓库能力决定 FAB 的行为，并把外观（`primaryColor + Icons.add`）
  /// 和入场动画保留原状。返回 null 时 [Scaffold] 不渲染 FAB。
  Widget? _buildFab(
      BuildContext context, ReposDetailProvider provider, bool showDiscussion) {
    final int index = provider.currentIndex;
    final bool isIssueTab = index == _kIssueTabIndex;
    final bool isDiscussionTab =
        showDiscussion && index == _kDiscussionTabIndex;
    if (!isIssueTab && !isDiscussionTab) {
      // Info / Readme / File tab 不再显示 FAB（原实现全 tab 常驻一个 issue FAB
      // 是"能力在 issue tab 之外没用武之地"的祖传行为，本轮顺手收敛）
      return null;
    }
    return ScaleTransition(
      scale: CurvedAnimation(
          parent: animationController, curve: Curves.decelerate),
      child: GSYPulse.control(highlightResult: true, builder: (play) => FloatingActionButton(
        onPressed: () {
          if (isDiscussionTab) {
            // 通过 GlobalKey 触发 DiscussionListPage 内部的创建流程。
            // discussion tab 只在 `hasDiscussionsEnabled == true` 时才装配，
            // 所以这里不再重复判 enabled；currentState 可能为 null（还没首帧）——
            // 用 ?. 安全调，null 时静默返回，用户再点即可。
            discussionListKey.currentState?.startCreateDiscussion(play);
            return;
          }
          // issue tab
          if (provider.repository?.hasIssuesEnabled == false) {
            showToast(context.l10n.repos_no_support_issue);
            return;
          }
          _createIssue(provider, play);
        },
        backgroundColor: Theme.of(context).primaryColor,
        tooltip: isDiscussionTab
            ? context.l10n.discussion_create
            : context.l10n.issue_edit_issue,
        child: const Icon(Icons.add),
      )),
    );
  }

  @override
  void initState() {
    super.initState();

    ///仓库的详情数据实体
    reposDetailProvider = ReposDetailProvider(
        userName: widget.userName, reposName: widget.reposName);

    if (widget.initialBranch case final branch?) {
      reposDetailProvider.selectBranch(branch);
    }
    reposDetailProvider.getBranchList();

    ///悬浮按键动画控制器
    animationController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    animationController.forward();
  }

  @override
  Widget build(BuildContext context) {
    ///跨 tab 共享状态
    ///这是只是为了展示 Provider 状态管理的 Demo，所以在应用里使用了多种不同的状态管理框架
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ReposNetWorkProvider()),
        ChangeNotifierProxyProvider<ReposNetWorkProvider, ReposDetailProvider>(
          update: (context, network, previousMessages) =>
              previousMessages!..network = network,
          create: (BuildContext context) => reposDetailProvider,
        ),
      ],
      child: Consumer<ReposDetailProvider>(
          builder: (BuildContext context, provider, Widget? child) {
        Widget widgetContent = (provider.repository != null &&
                provider.repository!.htmlUrl != null)
            ? GSYCommonOptionWidget(
                url: provider.repository?.htmlUrl,
                otherList: _getMoreOtherItem(provider.repository))
            : Container();

        ///绘制顶部 tab 控件
        //
        // Discussions tab 仅在 provider 加载到 hasDiscussionsEnabled == true 时才显示。
        // 首次进入 → provider.repository 为 null → showDiscussion=false → tab 数与旧版一致；
        // provider 加载完毕后触发 Consumer 重建，若目标仓库开启了 discussions 会自动多出该 tab。
        // 参见 fixture 契约（roadmap §3.1）：CarGuo 全部仓库 false，666ghj/BettaFish true。
        final showDiscussion = provider.repository?.hasDiscussionsEnabled == true;
        // 4→5 tab 翻转检测：showDiscussion 变化时 GSYTabBarWidget 会被 ValueKey
        // 重建并回到第 0 页，但 provider.currentIndex 仍是翻转前的值（且不会触发
        // onPageChanged），_buildFab 会按过期 index 在错误的 tab 上显示 FAB
        // （reviewer 2026-09-09）。翻转时把它归零，与新 TabController 的初始页对齐。
        // 用 post-frame 避免在 build 里直接 notifyListeners。
        if (_lastShowDiscussion != null &&
            _lastShowDiscussion != showDiscussion &&
            provider.currentIndex != 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) provider.currentIndex = 0;
          });
        }
        _lastShowDiscussion = showDiscussion;
        return GSYTabBarWidget(
          // ValueKey(showDiscussion)：`GSYTabBarWidget` 内部 `_tabController`
          // 只在 `initState` 根据 `tabItems.length` 创建，没有 `didUpdateWidget`
          // 覆写。首次进入时 `provider.repository==null` → 4 tabs，加载完毕后
          // Consumer 触发 rebuild → 若目标仓库启用 discussions 则变为 5 tabs，
          // 此时 `TabController.length(4) != tabs(5)` 会命中 Flutter 断言。
          // 加 key 让 4→5 切换整个 widget 重建 → 新的 `_GSYTabBarState` +
          // 新的 controller，规避跨模块改 [gsy_tabbar_widget.dart]。
          // 副作用：切换瞬间其它 tab 的 State 会被丢弃，但这只在 repository
          // 首次到货那一次发生（此前 tab 内容也才刚渲染），代价可接受。
          key: ValueKey<bool>(showDiscussion),
          type: TabType.top,
          tabItems: _renderTabItem(showDiscussion: showDiscussion),
          resizeToAvoidBottomPadding: false,
          //footerButtons: model.footerButtons,
          tabViews: _buildTabViews(showDiscussion: showDiscussion),
          backgroundColor: GSYColors.primarySwatch,
          indicatorColor: GSYColors.white,
          title: GSYTitleBar(
            widget.reposName,
            rightWidget: widgetContent,
          ),
          onPageChanged: (index) {
            reposDetailProvider.currentIndex = index;
          },

          ///悬浮按键，增加出现动画。
          ///
          /// 根据当前 tab 命中的 index 决定行为与是否显示：
          /// - `Issue tab`（`kIssueTabIndex`）：新建 issue（保留原有行为，
          ///   仓库不启用 issue 时 toast 拦下）
          /// - `Discussion tab`（`kDiscussionTabIndex`，仅在 showDiscussion==true 时存在）：
          ///   通过 [discussionListKey] 触发 `startCreateDiscussion`
          /// - 其他 tab（Info / Readme / File）：不显示 FAB。
          ///
          /// 历史坑：旧实现在所有 tab 都常驻一个 issue FAB，同时 [DiscussionListPage]
          /// 内部也挂了一个新建 discussion FAB。两个 FAB 都用 `endDocked +
          /// primaryColor + Icons.add`，切到 discussion tab 时视觉上重叠成一个
          /// 大黑圆（对应用户截图的 bug）。现在统一到父页一个 FAB 分派。
          floatingActionButton: _buildFab(context, provider, showDiscussion),

          ///悬浮按键位置
          floatingActionButtonLocation: FloatingActionButtonLocation.endDocked,

          ///底部bar，增加对悬浮按键的缺省容器处理
          bottomBar: GSYBottomAppBar(
              color: GSYColors.white,
              fabLocation: FloatingActionButtonLocation.endDocked,
              shape: const CircularNotchedRectangle(),
              rowContents: (provider.footerButtons == null)
                  ? [
                      SizedBox.fromSize(
                        size: const Size(0, 0),
                      )
                    ]
                  : provider.footerButtons!.isEmpty == true
                      ? [
                          SizedBox.fromSize(
                            size: const Size(0, 0),
                          )
                        ]
                      : provider.footerButtons),
        );
      }),
    );
  }
}

///底部状态实体
class BottomStatusModel {
  final String watchText;
  final String starText;
  final IconData watchIcon;
  final IconData starIcon;

  new(
      this.watchText, this.starText, this.watchIcon, this.starIcon);
}
