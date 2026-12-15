import 'package:material_ui/material_ui.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_style.dart';
import 'package:gsy_github_app_flutter/common/utils/common_utils.dart';
import 'package:gsy_github_app_flutter/common/utils/navigator_utils.dart';
import 'package:gsy_github_app_flutter/model/repository.dart';
import 'package:gsy_github_app_flutter/model/repository_ql.dart';
import 'package:gsy_github_app_flutter/widget/gsy_card_item.dart';
import 'package:gsy_github_app_flutter/widget/gsy_icon_text.dart';
import 'package:gsy_github_app_flutter/widget/gsy_user_icon_widget.dart';

/// 仓库Item
/// Created by guoshuyu
/// Date: 2018-07-16
class ReposItem extends StatelessWidget {
  final ReposViewModel reposViewModel;

  final VoidCallback? onPressed;

  const new(this.reposViewModel, {super.key, this.onPressed});

  ///仓库item的底部状态，比如star数量等
  ///
  /// P2 §2 修复（2026-09-03）：`textWidth` 之前用 `MediaQuery.sizeOf(context).width`
  /// 硬算，导致双栏 master 列（~500dp）下 SizedBox 硬宽（按 1440dp 屏宽算得
  /// 268/447）> 父 Expanded 分到的宽（约 90dp），出现 "OVERFLOWED BY 141/243
  /// PIXELS" 红黄斜条纹。改为通过 build 里的 LayoutBuilder 拿真实卡片可用
  /// 宽 [availableWidth] 参与计算，父约束多宽就限多宽，ellipsis 语义保持不变。
  _getBottomItem(
      BuildContext context, double availableWidth, IconData icon, String? text,
      {int flex = 3}) {
    return Expanded(
      flex: flex,
      child: Center(
        child: GSYIConText(
          icon,
          text,
          GSYConstant.smallSubText,
          GSYColors.subTextColor,
          15.0,
          padding: 5.0,
          textWidth: flex == 4
              ? (availableWidth - 100) / 3
              : (availableWidth - 100) / 5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      // 卡片可用宽以父容器 finite 约束为准；若父给的是 infinite（例如放到
      // 未加 Expanded 的 Row 里），退回到屏幕宽度作为兜底，保持与旧行为兼容。
      final double availableWidth = constraints.maxWidth.isFinite
          ? constraints.maxWidth
          : MediaQuery.sizeOf(context).width;
      return GSYCardItem(
          child: TextButton(
              onPressed: onPressed,
              child: Padding(
                padding: const EdgeInsets.only(
                    left: 0.0, top: 10.0, right: 10.0, bottom: 10.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        ///头像
                        GSYUserIconWidget(
                            padding: const EdgeInsets.only(
                                top: 0.0, right: 5.0, left: 0.0),
                            width: 40.0,
                            height: 40.0,
                            minTapTargetSize: null,
                            image: reposViewModel.ownerPic,
                            onPressed: () {
                              NavigatorUtils.goPerson(
                                  context, reposViewModel.ownerName);
                            }),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              ///仓库名
                              Text(reposViewModel.repositoryName ?? "",
                                  style: GSYConstant.normalTextBold),

                              ///用户名
                              GSYIConText(
                                GSYICons.REPOS_ITEM_USER,
                                reposViewModel.ownerName,
                                GSYConstant.smallSubLightText,
                                GSYColors.subLightTextColor,
                                10.0,
                                padding: 3.0,
                              ),
                            ],
                          ),
                        ),

                        ///仓库语言
                        Text(reposViewModel.repositoryType!,
                            style: GSYConstant.smallSubText),
                      ],
                    ),
                    Container(

                        ///仓库描述
                        margin: const EdgeInsets.only(top: 6.0, bottom: 2.0),
                        alignment: Alignment.topLeft,

                        ///仓库描述
                        child: Text(
                          reposViewModel.repositoryDes!,
                          style: GSYConstant.smallSubText,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        )),
                    const Padding(padding: EdgeInsets.all(10.0)),

                    ///仓库状态数值
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _getBottomItem(context, availableWidth,
                            GSYICons.REPOS_ITEM_STAR,
                            reposViewModel.repositoryStar),
                        const SizedBox(
                          width: 5,
                        ),
                        _getBottomItem(context, availableWidth,
                            GSYICons.REPOS_ITEM_FORK,
                            reposViewModel.repositoryFork),
                        const SizedBox(
                          width: 5,
                        ),
                        _getBottomItem(context, availableWidth,
                            GSYICons.REPOS_ITEM_ISSUE,
                            reposViewModel.repositoryWatch,
                            flex: 4),
                      ],
                    ),
                  ],
                ),
              )));
    });
  }
}

class ReposViewModel {
  String? ownerName;
  String? ownerPic;
  String? repositoryName;
  String? repositoryStar;
  String? repositoryFork;
  String? repositoryWatch;
  String? hideWatchIcon;
  String? repositoryType = "";
  String? repositoryDes;

  new();

  new fromMap(Repository data) {
    ownerName = data.owner!.login;
    ownerPic = data.owner!.avatar_url;
    repositoryName = data.name;
    repositoryStar = data.watchersCount.toString();
    repositoryFork = data.forksCount.toString();
    repositoryWatch = data.openIssuesCount.toString();
    repositoryType = data.language ?? '---';
    repositoryDes = data.description ?? '---';
  }

  new fromQL(RepositoryQL data) {
    ownerName = data.ownerName;
    ownerPic = data.ownerAvatarUrl;
    repositoryName = data.reposName;
    repositoryStar = data.starCount.toString();
    repositoryFork = data.forkCount.toString();
    repositoryWatch = data.watcherCount.toString();
    repositoryType = data.language ?? '---';
    repositoryDes =
        CommonUtils.removeTextTag(data.shortDescriptionHTML) ?? '---';
  }

  new fromTrendMap(model) {
    ownerName = model.name;
    if (model.contributors.length > 0) {
      ownerPic = model.contributors[0];
    } else {
      ownerPic = "";
    }
    repositoryName = model.reposName;
    repositoryStar = model.starCount;
    repositoryFork = model.forkCount;
    repositoryWatch = model.meta;
    repositoryType = model.language;
    repositoryDes = CommonUtils.removeTextTag(model.description);
  }
}
