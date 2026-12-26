import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:gsy_github_app_flutter/common/localization/extension.dart';
import 'package:gsy_github_app_flutter/common/repositories/issue_repository.dart';
import 'package:gsy_github_app_flutter/page/issue/issue_timeline_list_state.dart';
import 'package:gsy_github_app_flutter/common/toast.dart';
import 'package:gsy_github_app_flutter/model/issue.dart';
import 'package:gsy_github_app_flutter/model/issue_timeline_event.dart';
import 'package:gsy_github_app_flutter/model/pull_request.dart';
import 'package:gsy_github_app_flutter/model/reactions.dart';
import 'package:gsy_github_app_flutter/redux/gsy_state.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_style.dart';
import 'package:gsy_github_app_flutter/common/utils/common_utils.dart';
import 'package:gsy_github_app_flutter/common/utils/navigator_utils.dart';
import 'package:gsy_github_app_flutter/widget/gsy_common_option_widget.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:gsy_github_app_flutter/widget/state/gsy_list_state.dart';
import 'package:gsy_github_app_flutter/widget/pull/gsy_pull_load_widget.dart';
import 'package:gsy_github_app_flutter/widget/gsy_title_bar.dart';
import 'package:gsy_github_app_flutter/page/issue/widget/issue_actions.dart';
import 'package:gsy_github_app_flutter/page/issue/widget/issue_header_item.dart';
import 'package:gsy_github_app_flutter/page/issue/widget/issue_item.dart';
import 'package:gsy_github_app_flutter/page/issue/widget/issue_timeline_item.dart';

/// Issue 详情页面
/// Created by guoshuyu
/// on 2018/7/21.
///
/// 本次改造对齐 GitHub 官方能力：
/// - 头部：labels/assignees/milestone/author_association/bot/edited 展示，
///   以及 reactions 汇总条（可加/减）。
/// - 列表：合并 timeline 事件与 comments，按时间序展示 label 增减、assigned、
///   milestoned、renamed、referenced、closed、reopened、locked/unlocked 等。
/// - 评论：显示 author_association 徽章、bot、edited、minimized 折叠态，
///   以及 comment 级 reactions 汇总条（可加/减）。

class IssueDetailPage extends StatefulWidget {
  final String? userName;

  final String? reposName;

  final String issueNum;

  final bool needHomeIcon;

  const new(this.userName, this.reposName, this.issueNum,
      {super.key, this.needHomeIcon = false});

  @override
  _IssueDetailPageState createState() => _IssueDetailPageState();
}

class _IssueDetailPageState extends State<IssueDetailPage>
    with
        AutomaticKeepAliveClientMixin<IssueDetailPage>,
        GSYListState<IssueDetailPage>,
        IssueTimelineListState<IssueDetailPage> {
  int selectIndex = 0;

  ///头部信息数据是否加载成功，成功了就可以显示底部状态
  bool headerStatus = false;

  /// 当前正在进行 reaction 请求的 key 集合，防止用户快速连点同一 chip 造成
  /// 竞态（乐观 UI 与服务端错序、回滚基线互相覆盖）。key 语义：
  /// - `issue:<content>`
  /// - `comment:<commentId>:<content>`
  final Set<String> _reactionInFlight = {};

  String? htmlUrl;

  /// issue 的头部数据显示
  IssueHeaderViewModel issueHeaderViewModel = IssueHeaderViewModel();

  late final _timeline = IssueRepository.issueTimeline(
    widget.userName,
    widget.reposName,
    widget.issueNum,
  );

  ///绘制item
  _renderEventItem(index) {
    ///第一个绘制的是头部
    if (index == 0) {
      return IssueHeaderItem(
        issueHeaderViewModel,
        onPressed: () {},
        onReactionToggle: _onIssueReactionToggle,
      );
    }
    final data = pullLoadWidgetControl.dataList[index - 1];
    if (data is IssueTimelineEvent) {
      return IssueTimelineItem(data);
    }
    Issue issue = data as Issue;
    return IssueItem(
      IssueItemViewModel.fromMap(issue, needTitle: false),
      key: ValueKey(issue.id ?? issue),
      hideBottom: true,
      limitComment: false,
      onReactionToggle: (content, isAdd, feedback) =>
          _onCommentReactionToggle(issue, content, isAdd, feedback),
      onCommentPressed: (feedback) {
        // P2 §2 dialog 分档：点击评论可复制，作者还可编辑。
        // 永远是 dialog；expanded 分档下 `useRootNavigator: false`（由
        // showAdaptiveGSYDialog 内部处理）让 dialog 只盖当前 issue detail
        // pane，不覆盖左列主页。
        NavigatorUtils.showAdaptiveGSYDialog(
          context: context,
          routeName: 'dialog-issue-comment-actions',
          builder: (dialogContext) => IssueCommentActions(
            comment: issue,
            onEdit: () {
              Navigator.pop(dialogContext);
              _editComment(issue, feedback);
            },
            onCopy: (play) => CommonUtils.copy(
              issue.body, dialogContext, feedback: play,
            ),
          ),
        );
      },
    );
  }

  ///获取头部数据
  ///
  /// 除了拉 issue payload 本身之外，如果发现这个 issue 其实是 PR
  /// （`issue.pullRequest != null`），额外并发一次 /pulls/:n，把 merged /
  /// mergeable / draft / head / base / additions / deletions / commits /
  /// requestedReviewers 塞进 [IssueHeaderViewModel]。失败不阻塞主 header。
  _getHeaderInfo() {
    IssueRepository.getIssueInfoRequest(
            widget.userName, widget.reposName, widget.issueNum)
        .then((res) {
      if (res != null && res.result) {
        _resolveHeaderInfo(res);
        _maybeFetchPullRequest(res.data);
        return res.next?.call();
      }
      return Future.value(null);
    }).then((res) {
      if (res != null && res.result) {
        _resolveHeaderInfo(res);
        _maybeFetchPullRequest(res.data);
      }
    });
  }

  /// 若当前 issue 其实是 PR，则拉一次 pull detail 并合入 header viewModel。
  void _maybeFetchPullRequest(Issue? issue) {
    if (issue == null) return;
    if (issue.pullRequest == null) return;
    final number = issue.number;
    if (number == null) return;
    IssueRepository.getPullRequestDetailRequest(
      widget.userName ?? '',
      widget.reposName ?? '',
      number,
    ).then((res) {
      if (!mounted) return;
      if (res == null || res.result != true) return;
      setState(() {
        issueHeaderViewModel.pullRequest = res.data as PullRequest?;
      });
    });
  }

  ///数据转化显示
  _resolveHeaderInfo(res) {
    // header 请求在途时用户可能已退出页面；setState 前必须挡下，否则抛
    // "setState called after dispose"。两个 _getHeaderInfo 回调都汇聚到这里。
    if (!mounted) return;
    Issue? issue = res.data;
    setState(() {
      // 保留已加载的 PR 详情，避免二次拉 header 时被 fromMap 清掉
      final prevPullRequest = issueHeaderViewModel.pullRequest;
      issueHeaderViewModel = IssueHeaderViewModel.fromMap(issue!);
      issueHeaderViewModel.pullRequest = prevPullRequest;
      htmlUrl = issue.htmlUrl;
      headerStatus = true;
    });
  }

  /// setState 前必须校验 mounted，避免用户已离开页面后 setState 抛
  /// "setState called after dispose"。所有 reaction toggle 里的 setState 走这里
  void _safeSetState(VoidCallback fn) {
    if (!mounted) return;
    setState(fn);
  }

  // 8.2.3：已有表情可能在反查后转为新增，按实际成功的写请求反馈。
  // 初次加载、乐观更新、失败回滚和后续的服务端对齐都不触发。
  void _issueReactionSucceeded(PulseCue cue, ValueChanged<PulseCue> feedback) {
    if (!mounted) return;
    feedback(cue);
    _getHeaderInfo();
  }

  /// issue 头部 reaction 加/减
  ///
  /// 交互语义（对齐 GitHub 官方）：
  /// - `isAdd=true`（点击「+」入口选一个）→ POST /reactions（幂等 200/201）
  /// - `isAdd=false`（点已存在 chip）→ GET 反查当前用户的 reactionId，三态处理：
  ///   - 拿到 id → DELETE
  ///   - **服务端确认没有** → 说明当前用户没 react 过（chip 是别人加的），
  ///     **降级为 add** 实现 toggle 语义
  ///   - **反查请求失败**（网络抖动/限流等） → 回滚 UI + toast，**不降级**，
  ///     否则用户点"删除"会静默变成"再加一次"
  /// - 同一 `(target, content)` 加 in-flight 锁，防止快速连点造成竞态
  /// - 回滚一律走**反向 increment**（细粒度），不把整块 reactions 换回快照，
  ///   否则并发的其它 content chip 的乐观值会被这一路的回滚抹掉
  /// - 所有 setState 前先校验 mounted，避免离开页面后崩
  /// - 成功后 `_getHeaderInfo()` 拉一次头部对齐服务端
  Future<void> _onIssueReactionToggle(
      String content, bool isAdd, ValueChanged<PulseCue> feedback) async {
    final key = 'issue:$content';
    if (_reactionInFlight.contains(key)) return;
    _reactionInFlight.add(key);
    try {
      final addFailedText = context.l10n.issue_reaction_failed;
      final removeFailedText = context.l10n.issue_reaction_remove_failed;
      // 乐观 UI：加 delta；回滚时对同一 content 增量 -delta
      final int delta = isAdd ? 1 : -1;
      _safeSetState(() {
        final base = issueHeaderViewModel.reactions ?? Reactions.empty();
        issueHeaderViewModel.reactions = base.increment(content, delta);
      });
      if (isAdd) {
        final res = await IssueRepository.addIssueReactionRequest(
            widget.userName, widget.reposName, widget.issueNum, content);
        if (res == null || res.result != true) {
          _safeSetState(() {
            final now = issueHeaderViewModel.reactions ?? Reactions.empty();
            issueHeaderViewModel.reactions = now.increment(content, -delta);
          });
          if (mounted) showToast(addFailedText);
        } else {
          _issueReactionSucceeded(PulseCue.reaction, feedback);
        }
        return;
      }
      // remove 分支：需要当前用户 login 才能 GET 反查
      if (!mounted) return;
      final login =
          StoreProvider.of<GSYState>(context).state.userInfo?.login;
      if (login == null || login.isEmpty) {
        _safeSetState(() {
          final now = issueHeaderViewModel.reactions ?? Reactions.empty();
          issueHeaderViewModel.reactions = now.increment(content, -delta);
        });
        if (mounted) showToast(removeFailedText);
        return;
      }
      final findRes = await IssueRepository.findMyIssueReactionIdRequest(
          widget.userName, widget.reposName, widget.issueNum, content, login);
      if (findRes.result != true) {
        // 反查请求失败或分页可能遗漏：语义未知，不降级 add，回滚 UI + 报错
        _safeSetState(() {
          final now = issueHeaderViewModel.reactions ?? Reactions.empty();
          issueHeaderViewModel.reactions = now.increment(content, -delta);
        });
        if (mounted) showToast(removeFailedText);
        return;
      }
      final reactionId = findRes.data as int?;
      if (reactionId == null) {
        // 服务端确认当前用户没 react 过这条，降级为 add（toggle 语义）
        // 先撤销乐观扣减（-delta = +1），再加 +1，让 UI 呈现"添加了"
        _safeSetState(() {
          final now = issueHeaderViewModel.reactions ?? Reactions.empty();
          issueHeaderViewModel.reactions = now.increment(content, -delta + 1);
        });
        final res = await IssueRepository.addIssueReactionRequest(
            widget.userName, widget.reposName, widget.issueNum, content);
        if (res == null || res.result != true) {
          _safeSetState(() {
            final now = issueHeaderViewModel.reactions ?? Reactions.empty();
            // 撤销上一步的 +(-delta + 1) = 撤 +2，回到函数入口状态
            issueHeaderViewModel.reactions = now.increment(content, delta - 1);
          });
          if (mounted) showToast(addFailedText);
        } else {
          _issueReactionSucceeded(PulseCue.reaction, feedback);
        }
        return;
      }
      final res = await IssueRepository.deleteIssueReactionRequest(
          widget.userName, widget.reposName, widget.issueNum, reactionId);
      if (res == null || res.result != true) {
        _safeSetState(() {
          final now = issueHeaderViewModel.reactions ?? Reactions.empty();
          issueHeaderViewModel.reactions = now.increment(content, -delta);
        });
        if (mounted) showToast(removeFailedText);
      } else {
        _issueReactionSucceeded(PulseCue.toggle, feedback);
      }
    } finally {
      _reactionInFlight.remove(key);
    }
  }

  /// 单条评论的 reaction 加/减，语义同头部：
  /// - 点「+」入口 = add
  /// - 点已存在 chip = 尝试 remove；服务端确认没 react → 降级 add；反查失败 → 回滚
  /// - 回滚一律走反向 increment（细粒度），避免并发抹掉其它 content 的乐观值
  /// - 成功后异步拉一次单条 comment 详情，把 reactions 与服务端对齐，避免
  ///   乐观值和服务端权威值偏移（若对齐请求本身失败则保留本地值，下次刷新恢复）
  Future<void> _onCommentReactionToggle(
      Issue comment, String content, bool isAdd,
      ValueChanged<PulseCue> feedback) async {
    if (comment.id == null) return;
    final key = 'comment:${comment.id}:$content';
    if (_reactionInFlight.contains(key)) return;
    _reactionInFlight.add(key);
    try {
      final addFailedText = context.l10n.issue_reaction_failed;
      final removeFailedText = context.l10n.issue_reaction_remove_failed;
      final int delta = isAdd ? 1 : -1;
      _safeSetState(() {
        final base = comment.reactions ?? Reactions.empty();
        comment.reactions = base.increment(content, delta);
      });
      if (isAdd) {
        final res = await IssueRepository.addCommentReactionRequest(
            widget.userName, widget.reposName, comment.id, content);
        if (res == null || res.result != true) {
          _safeSetState(() {
            final now = comment.reactions ?? Reactions.empty();
            comment.reactions = now.increment(content, -delta);
          });
          if (mounted) showToast(addFailedText);
        } else {
          await _commentReactionSucceeded(comment, PulseCue.reaction, feedback);
        }
        return;
      }
      if (!mounted) return;
      final login =
          StoreProvider.of<GSYState>(context).state.userInfo?.login;
      if (login == null || login.isEmpty) {
        _safeSetState(() {
          final now = comment.reactions ?? Reactions.empty();
          comment.reactions = now.increment(content, -delta);
        });
        if (mounted) showToast(removeFailedText);
        return;
      }
      final findRes = await IssueRepository.findMyCommentReactionIdRequest(
          widget.userName, widget.reposName, comment.id, content, login);
      if (findRes.result != true) {
        _safeSetState(() {
          final now = comment.reactions ?? Reactions.empty();
          comment.reactions = now.increment(content, -delta);
        });
        if (mounted) showToast(removeFailedText);
        return;
      }
      final reactionId = findRes.data as int?;
      if (reactionId == null) {
        // 服务端确认当前用户没 react 过，降级为 add
        _safeSetState(() {
          final now = comment.reactions ?? Reactions.empty();
          comment.reactions = now.increment(content, -delta + 1);
        });
        final res = await IssueRepository.addCommentReactionRequest(
            widget.userName, widget.reposName, comment.id, content);
        if (res == null || res.result != true) {
          _safeSetState(() {
            final now = comment.reactions ?? Reactions.empty();
            comment.reactions = now.increment(content, delta - 1);
          });
          if (mounted) showToast(addFailedText);
        } else {
          await _commentReactionSucceeded(comment, PulseCue.reaction, feedback);
        }
        return;
      }
      final res = await IssueRepository.deleteCommentReactionRequest(
          widget.userName, widget.reposName, comment.id, reactionId);
      if (res == null || res.result != true) {
        _safeSetState(() {
          final now = comment.reactions ?? Reactions.empty();
          comment.reactions = now.increment(content, -delta);
        });
        if (mounted) showToast(removeFailedText);
      } else {
        await _commentReactionSucceeded(comment, PulseCue.toggle, feedback);
      }
    } finally {
      _reactionInFlight.remove(key);
    }
  }

  /// 单条 comment reaction 成功后与服务端对齐
  ///
  /// - 只对齐 reactions 字段，其它字段（body/updatedAt 等）保留本地值，
  ///   避免用户已经 hover/select 的状态被覆盖
  /// - 对齐请求本身失败静默保留本地乐观值，下次列表刷新自然恢复
  /// - `mounted` 校验前置，避免离开页面后 setState 抛
  Future<void> _commentReactionSucceeded(
      Issue comment, PulseCue cue, ValueChanged<PulseCue> feedback) async {
    if (mounted) feedback(cue);
    if (comment.id == null) return;
    final res = await IssueRepository.getIssueCommentDetailRequest(
        widget.userName, widget.reposName, comment.id);
    if (!mounted) return;
    if (res.result != true) return;
    final fresh = res.data;
    if (fresh is! Issue) return;
    _safeSetState(() {
      comment.reactions = fresh.reactions;
    });
  }

  int? get _viewerId =>
      StoreProvider.of<GSYState>(context, listen: false).state.userInfo?.id;

  void _editComment(Issue comment, ValueChanged<PulseCue> feedback) {
    if (!canEditIssueComment(comment, _viewerId)) return;
    String content = comment.body ?? '';
    CommonUtils.showEditDialog(
      context,
      context.l10n.issue_edit_issue_edit_commit,
      null,
      (contentValue) {
        content = contentValue;
      },
      () async {
        if (!mounted || !canEditIssueComment(comment, _viewerId)) return;
        if (content.trim().isEmpty) {
          showToast(context.l10n.issue_edit_issue_content_not_be_null);
          return;
        }
        final result = await CommonUtils.runWithLoading(context, () {
          return IssueRepository.editCommentRequest(
              widget.userName, widget.reposName, comment.id!,
              body: content);
        });
        if (result != null && result.result) {
          if (!mounted) return;
          showRefreshLoading();
          Navigator.pop(context);
          feedback(PulseCue.success);
        }
      },
      valueController: TextEditingController(text: content),
      needTitle: false,
      hintText: context.l10n.issue_edit_issue_content_tip,
    );
  }

  void _editIssue(ValueChanged<PulseCue> feedback) {
    if (!canEditIssueBody(issueHeaderViewModel, _viewerId)) return;
    String content = issueHeaderViewModel.issueBodyMarkdown;
    CommonUtils.showEditDialog(
      context,
      context.l10n.issue_edit,
      null,
      (contentValue) {
        content = contentValue;
      },
      () async {
        if (!mounted || !canEditIssueBody(issueHeaderViewModel, _viewerId)) {
          return;
        }
        // 2026-10 FPR-116: Issue bodies may be empty. Submit the original text
        // unchanged; comment/reply validation remains in their own edit paths.
        final result = await CommonUtils.runWithLoading(context, () {
          return IssueRepository.editIssueRequest(
              widget.userName, widget.reposName, widget.issueNum,
              body: content);
        });
        if (result != null && result.result) {
          if (!mounted) return;
          _getHeaderInfo();
          Navigator.pop(context);
          feedback(PulseCue.success);
        }
      },
      valueController: TextEditingController(text: content),
      needTitle: false,
      hintText: context.l10n.issue_edit_issue_content_tip,
    );
  }

  ///回复 issue
  void _replyIssue(ValueChanged<PulseCue> feedback) {
    //回复 Info
    String? content = "";
    final submit = GlobalKey<GSYPulseState>();
    CommonUtils.showEditDialog(
      context,
      context.l10n.issue_reply_issue,
      null,
      (replyContent) {
        content = replyContent;
      },
      () async {
        if (content == null || content?.trim().isEmpty == true) {
          showToast(context.l10n.issue_edit_issue_content_not_be_null);
          return;
        }
        final result = await CommonUtils.runWithLoading(
          context,
          () => IssueRepository.addIssueCommentRequest(
              widget.userName, widget.reposName, widget.issueNum, content),
        );
        if (!mounted) return;
        if (result == null || !result.result) {
          submit.currentState?.play(PulseCue.failure);
          return;
        }
        showRefreshLoading();
        Navigator.pop(context);
        feedback(PulseCue.send);
      },
      submitPulseKey: submit,
      needTitle: false,
      hintText: context.l10n.issue_edit_issue_content_tip,
    );
  }

  @override
  bool get wantKeepAlive => true;

  @override
  requestRefresh() {
    _getHeaderInfo();
    return _timeline.load(1);
  }

  @override
  requestLoadMore() => _timeline.load(page);

  @override
  bool get isRefreshFirst => true;

  @override
  bool get needHeader => true;

  @override
  Widget build(BuildContext context) {
    super.build(context); // See AutomaticKeepAliveClientMixin.
    // 只有已识别为 PR（issue payload 上带 pull_request 指针，或已经拉到 PR
    // 详情）时才把「变更文件」入口挂到 popup menu；普通 issue 不显示，避免
    // 打开一个必然空列表的页面。
    final bool isPull = issueHeaderViewModel.pullRequestRef != null ||
        issueHeaderViewModel.pullRequest != null;
    final int? prNumber = int.tryParse(widget.issueNum);
    final List<GSYOptionModel> otherOptions = [];
    if (isPull && prNumber != null) {
      otherOptions.add(GSYOptionModel(
        context.l10n.option_pr_files,
        context.l10n.option_pr_files,
        (model) {
          NavigatorUtils.goPullRequestFiles(
              context, widget.userName!, widget.reposName!, prNumber);
        },
      ));
    }
    Widget? widgetContent = (widget.needHomeIcon)
        ? null
        : GSYCommonOptionWidget(
            url: htmlUrl,
            otherList: otherOptions.isEmpty ? null : otherOptions,
          );
    return Scaffold(
      persistentFooterButtons: [
        if (headerStatus)
          IssueFooterActions(
            issue: issueHeaderViewModel,
            onReply: _replyIssue,
            onEdit: _editIssue,
          ),
      ],
      appBar: AppBar(
        title: GSYTitleBar(
          widget.reposName,
          rightWidget: widgetContent,
          needRightLocalIcon: widget.needHomeIcon,
          iconData: GSYICons.HOME,
          onRightIconPressed: (_) {
            NavigatorUtils.goReposDetail(
                context, widget.userName, widget.reposName);
          },
        ),
      ),
      body: GSYPullLoadWidget(
        pullLoadWidgetControl,
        (BuildContext context, int index) => _renderEventItem(index),
        handleRefresh,
        onLoadMore,
        refreshKey: refreshIndicatorKey,
      ),
    );
  }
}
