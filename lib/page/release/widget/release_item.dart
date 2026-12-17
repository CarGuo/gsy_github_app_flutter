import 'package:material_ui/material_ui.dart';
import 'package:gsy_github_app_flutter/common/localization/extension.dart';
import 'package:gsy_github_app_flutter/model/release.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_style.dart';
import 'package:gsy_github_app_flutter/common/utils/common_utils.dart';
import 'package:gsy_github_app_flutter/widget/gsy_card_item.dart';

/// 版本TagItem
/// Created by guoshuyu
/// Date: 2018-07-30

class ReleaseItem extends StatelessWidget {
  final ReleaseItemViewModel releaseItemViewModel;

  final GestureTapCallback? onPressed;
  final GestureLongPressCallback? onLongPress;

  const new(this.releaseItemViewModel, {super.key, this.onPressed, this.onLongPress});

  @override
  Widget build(BuildContext context) {
    return GSYCardItem(
      child: InkWell(
        onTap: onPressed,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.only(left: 10.0, top: 15.0, right: 10.0, bottom: 15.0),
          child: Row(
            children: <Widget>[
              Expanded(child: Text(releaseItemViewModel.actionTitle!, style: GSYConstant.smallTextBold)),
              Text(
                CommonUtils.getNewsTimeStr(
                    releaseItemViewModel.publishedAt, context.l10n),
                style: GSYConstant.smallSubText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ReleaseItemViewModel {
  DateTime? publishedAt;
  String? actionTitle;
  String? actionMode;
  String? actionTarget;
  String? actionTargetHtml;
  String? body;

  new();

  new fromMap(Release map) {
    publishedAt = map.publishedAt;
    actionTitle = map.name ?? map.tagName;
    actionTarget = map.targetCommitish;
    actionTargetHtml = map.bodyHtml;
    body = map.body ?? "";
  }
}
