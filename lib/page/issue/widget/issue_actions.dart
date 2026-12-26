import 'package:flutter_redux/flutter_redux.dart';
import 'package:gsy_github_app_flutter/common/localization/extension.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_style.dart';
import 'package:gsy_github_app_flutter/model/issue.dart';
import 'package:gsy_github_app_flutter/page/issue/widget/issue_header_item.dart';
import 'package:gsy_github_app_flutter/redux/gsy_state.dart';
import 'package:gsy_github_app_flutter/widget/gsy_flex_button.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:material_ui/material_ui.dart';

// 8.2.1 仓库管理员也只能编辑自己的内容。按 GitHub 用户 ID 判断，
// 避免误用仓库所有者、可变的登录名或两个空 ID 判断作者身份。
bool canEditIssueBody(IssueHeaderViewModel issue, int? viewerId) =>
    viewerId != null &&
    viewerId == issue.authorId &&
    issue.pullRequestRef == null &&
    issue.pullRequest == null;

bool canEditIssueComment(Issue comment, int? viewerId) =>
    viewerId != null && viewerId == comment.user?.id && comment.id != null;

class IssueFooterActions extends StatelessWidget {
  final IssueHeaderViewModel issue;
  final ValueChanged<ValueChanged<PulseCue>> onReply;
  final ValueChanged<ValueChanged<PulseCue>> onEdit;

  const new({
    super.key,
    required this.issue,
    required this.onReply,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return StoreConnector<GSYState, bool>(
      distinct: true,
      converter: (store) => canEditIssueBody(issue, store.state.userInfo?.id),
      builder: (context, canEdit) => Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          GSYPulse.control(
            highlightResult: true,
            builder: (play) => TextButton(
              onPressed: () => onReply(play),
              child: Text(context.l10n.issue_reply, style: GSYConstant.smallText),
            ),
          ),
          if (canEdit) ...[
            Container(
              width: 0.3,
              height: 30.0,
              color: GSYColors.subLightTextColor,
            ),
            GSYPulse.control(
              builder: (play) => TextButton(
                onPressed: () => onEdit(play),
                child: Text(context.l10n.issue_edit, style: GSYConstant.smallText),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class IssueCommentActions extends StatelessWidget {
  final Issue comment;
  final VoidCallback onEdit;
  final ValueChanged<ValueChanged<PulseCue>> onCopy;

  const new({
    super.key,
    required this.comment,
    required this.onEdit,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(Radius.circular(4.0)),
          color: GSYColors.white,
          border: Border.all(color: GSYColors.subTextColor, width: 0.3),
        ),
        margin: const EdgeInsets.all(10.0),
        child: StoreConnector<GSYState, bool>(
          distinct: true,
          converter: (store) =>
              canEditIssueComment(comment, store.state.userInfo?.id),
          builder: (context, canEdit) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (canEdit)
                GSYFlexButton(
                  color: GSYColors.white,
                  textColor: GSYColors.primaryDarkValue,
                  text: context.l10n.issue_edit_issue_edit_commit,
                  onPress: onEdit,
                ),
              GSYPulse.control(
                builder: (play) => GSYFlexButton(
                  color: GSYColors.white,
                  text: context.l10n.issue_edit_issue_copy_commit,
                  onPress: () => onCopy(play),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
