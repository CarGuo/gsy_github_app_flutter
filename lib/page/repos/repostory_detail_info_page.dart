import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:gsy_github_app_flutter/common/localization/extension.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_style.dart';
import 'package:gsy_github_app_flutter/common/utils/common_utils.dart';
import 'package:gsy_github_app_flutter/common/utils/event_utils.dart';
import 'package:gsy_github_app_flutter/common/utils/navigator_utils.dart';
import 'package:gsy_github_app_flutter/model/event.dart';
import 'package:gsy_github_app_flutter/model/repo_commit.dart';
import 'package:gsy_github_app_flutter/model/repository_ql.dart';
import 'package:gsy_github_app_flutter/page/repos/provider/repos_detail_provider.dart';
import 'package:gsy_github_app_flutter/widget/gsy_event_group_item.dart';
import 'package:gsy_github_app_flutter/widget/gsy_event_item.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:gsy_github_app_flutter/widget/gsy_icon_text.dart';
import 'package:gsy_github_app_flutter/widget/pull/nested/gsy_nested_pull_load_widget.dart';
import 'package:gsy_github_app_flutter/widget/pull/nested/gsy_sliver_header_delegate.dart';
import 'package:gsy_github_app_flutter/widget/pull/nested/nested_refresh.dart';
import 'package:gsy_github_app_flutter/widget/state/gsy_list_state.dart';
import 'package:gsy_github_app_flutter/widget/gsy_select_item_widget.dart';
import 'package:gsy_github_app_flutter/page/repos/widget/repos_header_item.dart';
import 'package:provider/provider.dart';

/// 仓库详情动态信息页面
/// Created by guoshuyu
/// Date: 2018-07-18
class ReposDetailInfoPage extends StatefulWidget {
  const new({super.key});

  @override
  ReposDetailInfoPageState createState() => ReposDetailInfoPageState();
}

///页面 KeepAlive ，同时支持 动画Ticker
class ReposDetailInfoPageState extends State<ReposDetailInfoPage>
    with
        AutomaticKeepAliveClientMixin<ReposDetailInfoPage>,
        GSYListState<ReposDetailInfoPage>,
        TickerProviderStateMixin {
  ///滑动监听
  final ScrollController scrollController = ScrollController();

  final _starPulse = GlobalKey<GSYPulseState>();
  final _watchPulse = GlobalKey<GSYPulseState>();

  ///当前显示tab
  int selectIndex = 0;

  ///初始化 header 默认大小，后面动态调整
  double headerSize = 270;

  /// NestedScrollView 的刷新状态 GlobalKey ，方便主动刷新使用
  final GlobalKey<NestedScrollViewRefreshIndicatorState> refreshIKey =
      GlobalKey<NestedScrollViewRefreshIndicatorState>();

  ///动画控制器
  AnimationController? animationController;

  @override
  showRefreshLoading() {
    Future.delayed(const Duration(seconds: 0), () {
      refreshIKey.currentState!.show().then((e) {});
      return true;
    });
  }

  ///渲染时间Item或者提交Item
  _renderEventItem(int index, List<dynamic> data, EventGroupIndex groupIndex) {
    var provider = context.read<ReposDetailProvider>();
    var item = data[index];
    if (selectIndex == 1 && item is RepoCommit) {
      ///提交
      return GSYEventItem(
        EventViewModel.fromCommitMap(item),
        onPressed: () {
          RepoCommit model = data[index];
          NavigatorUtils.goPushDetailPage(
            context,
            provider.userName,
            provider.reposName,
            model.sha,
            false,
          );
        },
        needImage: false,
      );
    } else if (selectIndex == 0 && item is Event) {
      /// 仓库 Activity tab 里同一个协作者往往会连续推很多事件（例如同一次
      /// push 引出的多条 PushEvent / IssueCommentEvent 等）。走
      /// [EventGroupIndex.of] 判断当前 index 是不是某个 span 的 head，
      /// 是的话就渲染 [GSYEventGroupItem]；被 head 吞掉的后续 index 返回
      /// [SizedBox.shrink]。这样 [_getListCount] 语义不变，加载更多兼容。
      // 索引由父列表构建一次，避免对同长度刷新复用旧事件。
      final span = groupIndex.headSpanAt(index);
      if (span != null) {
        return GSYEventGroupItem(
          span,
          key: ValueKey<String>('repo_group_${span.stableKey}'),
        );
      }
      if (groupIndex.isConsumed(index)) {
        return const SizedBox.shrink();
      }
      return GSYEventItem(
        EventViewModel.fromEventMap(context, data[index]),
        onPressed: () {
          EventUtils.ActionUtils(
            context,
            data[index],
            "${provider.userName}/${provider.reposName}",
          );
        },
      );
    } else {
      return const SizedBox();
    }
  }

  ///获取列表
  _getDataLogic() async {
    var provider = context.read<ReposDetailProvider>();
    if (selectIndex == 1) {
      return await provider.getReposCommitsRequest(
        page: page,
        needDb: page <= 1,
      );
    }
    return await provider.getRepositoryEventRequest(
      page: page,
      needDb: page <= 1,
    );
  }

  ///获取详情
  _getReposDetail() {
    context.read<ReposDetailProvider>().getRepositoryDetailRequest(
      _getBottomWidget,
    );
  }

  ///绘制底部状态
  List<Widget> _getBottomWidget(ReposDetailProvider provider) {
    ///根据网络返回数据，返回底部状态数据
    List<Widget> bottomWidget = (provider.bottomModel == null)
        ? []
        : <Widget>[
            // 8.2.5：只对用户发起的加星请求反馈结果，拉取状态和刷新均静音。
            GSYPulse(
              highlightResult: true,
              key: _starPulse,
              child: _renderBottomItem(
                provider.bottomModel!.starText,
                provider.bottomModel!.starIcon,
                () async {
                  final adding = provider.repository?.isStared == false;
                  final result = await CommonUtils.runWithLoading(
                    context,
                    () => provider.doRepositoryStarRequest(),
                  );
                  if (!mounted) return;
                  if (result == null || !result.result) {
                    _starPulse.currentState?.play(PulseCue.failure);
                    return;
                  }
                  _starPulse.currentState?.play(adding ? PulseCue.star : PulseCue.unstar);
                  showRefreshLoading();
                },
              ),
            ),

            // 8.2.3：关注和取消关注共用切换反馈，刷新重新拉取状态时不重播。
            GSYPulse(
              key: _watchPulse,
              child: _renderBottomItem(
                provider.bottomModel!.watchText,
                provider.bottomModel!.watchIcon,
                () async {
                  final result = await CommonUtils.runWithLoading(
                    context,
                    () => provider.doRepositoryWatchRequest(),
                  );
                  if (result != null && result.result) {
                    if (!mounted) return;
                    _watchPulse.currentState?.play(PulseCue.watch);
                    showRefreshLoading();
                  }
                },
              ),
            ),

            ///fork
            _renderBottomItem("fork", GSYICons.REPOS_ITEM_FORK, () async {
              final result = await CommonUtils.runWithLoading(
                context,
                () => provider.createForkRequest(),
              );
              if (result != null && result.result) {
                if (!mounted) return;
                showRefreshLoading();
              }
            }),
          ];
    return bottomWidget;
  }

  ///绘制底部状态 item
  _renderBottomItem(text, icon, onPressed) {
    return TextButton(
      onPressed: onPressed,
      child: GSYIConText(
        icon,
        text,
        GSYConstant.smallText,
        GSYColors.primaryValue,
        15.0,
        padding: 5.0,
        mainAxisAlignment: MainAxisAlignment.center,
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;

  @override
  requestRefresh() async {
    _getReposDetail();
    return await _getDataLogic();
  }

  @override
  requestLoadMore() async {
    return await _getDataLogic();
  }

  @override
  bool get isRefreshFirst => true;

  @override
  bool get needHeader => false;

  @override
  void initState() {
    super.initState();
    animationController = AnimationController(vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    ///展示 select
    context.select<ReposDetailProvider, RepositoryQL?>((p) => p.repository);

    // 2026-09-28：与本次渲染的数据快照共享索引，itemBuilder 不做全表扫描。
    final data = List<dynamic>.of(pullLoadWidgetControl.dataList);
    final groupIndex = EventGroupIndex.of(data);
    return GSYNestedPullLoadWidget(
      pullLoadWidgetControl,
      (BuildContext context, int index) =>
          _renderEventItem(index, data, groupIndex),
      handleRefresh,
      onLoadMore,
      refreshKey: refreshIKey,
      scrollController: scrollController,
      headerSliverBuilder: (context, innerBoxIsScrolled) {
        return _sliverBuilder(
          context,
          innerBoxIsScrolled,
          context.read<ReposDetailProvider>(),
        );
      },
    );
  }

  ///绘制内置Header，支持部分停靠支持
  List<Widget> _sliverBuilder(
    BuildContext context,
    bool innerBoxIsScrolled,
    ReposDetailProvider provider,
  ) {
    return <Widget>[
      ///头部信息
      SliverPersistentHeader(
        delegate: GSYSliverHeaderDelegate(
          maxHeight: headerSize,
          minHeight: headerSize,
          vSyncs: this,
          snapConfig: FloatingHeaderSnapConfiguration(
            curve: Curves.bounceInOut,
            duration: const Duration(milliseconds: 10),
          ),
          child: OverflowBox(
            maxHeight: 1000,
            child: ReposHeaderItem(
              ReposHeaderViewModel.fromHttpMap(
                provider.userName,
                provider.reposName,
                provider.repository,
              ),
              layoutListener: (size) {
                setState(() {
                  headerSize = size.height;
                });
              },
            ),
          ),
        ),
      ),

      ///动态放大缩小的tab控件
      SliverPersistentHeader(
        pinned: true,

        /// SliverPersistentHeaderDelegate 的实现
        delegate: GSYSliverHeaderDelegate(
          maxHeight: 60,
          minHeight: 60,
          changeSize: true,
          vSyncs: this,
          snapConfig: FloatingHeaderSnapConfiguration(
            curve: Curves.bounceInOut,
            duration: const Duration(milliseconds: 10),
          ),
          builder:
              (
                BuildContext context,
                double shrinkOffset,
                bool overlapsContent,
              ) {
                ///根据数值计算偏差
                var lr = 10 - shrinkOffset / 60 * 10;
                var radius = Radius.circular(4 - shrinkOffset / 60 * 4);
                return SizedBox.expand(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 10, left: lr, right: lr),
                    child: GSYSelectItemWidget(
                      [
                        context.l10n.repos_tab_activity,
                        context.l10n.repos_tab_commits,
                      ],
                      (index) {
                        ///切换时先滑动
                        scrollController
                            .animateTo(
                              0,
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.bounceInOut,
                            )
                            .then((_) {
                              selectIndex = index;
                              clearData();
                              showRefreshLoading();
                            });
                      },
                      margin: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(radius),
                      ),
                    ),
                  ),
                );
              },
        ),
      ),
    ];
  }
}
