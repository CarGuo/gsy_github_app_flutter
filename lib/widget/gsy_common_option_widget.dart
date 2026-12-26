import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gsy_github_app_flutter/common/localization/extension.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_style.dart';
import 'package:gsy_github_app_flutter/common/utils/common_utils.dart';
import 'package:share_plus/share_plus.dart';

/// Created by guoshuyu
/// Date: 2018-07-26
class GSYCommonOptionWidget extends StatelessWidget {
  final List<GSYOptionModel>? otherList;

  final String? url;

  const new({super.key, this.otherList, String? url})
    : url = (url == null) ? GSYConstant.app_default_share_url : url;

  _renderHeaderPopItem(List<GSYOptionModel> list) {
    return PopupMenuButton<GSYOptionModel>(
      child: const Icon(GSYICons.MORE),
      onSelected: (model) {
        model.selected(model);
      },
      itemBuilder: (BuildContext context) {
        return _renderHeaderPopItemChild(list);
      },
    );
  }

  _renderHeaderPopItemChild(List<GSYOptionModel> data) {
    List<PopupMenuEntry<GSYOptionModel>> list = [];
    for (GSYOptionModel item in data) {
      list.add(
        PopupMenuItem<GSYOptionModel>(value: item, child: Text(item.name)),
      );
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return GSYPulse.control(
      builder: (play) {
        List<GSYOptionModel> constList = [
          GSYOptionModel(context.l10n.option_web, context.l10n.option_web, (
            model,
          ) {
            play(PulseCue.open);
            CommonUtils.launchOutURL(url, context);
          }),
          GSYOptionModel(context.l10n.option_copy, context.l10n.option_copy, (
            model,
          ) {
            CommonUtils.copy(url ?? "", context, feedback: play);
          }),
          GSYOptionModel(context.l10n.option_share, context.l10n.option_share, (
            model,
          ) {
            play(PulseCue.share);
            SharePlus.instance.share(
              ShareParams(text: context.l10n.option_share_title + (url ?? "")),
            );
          }),
        ];
        var list = [...constList, ...?otherList];
        return _renderHeaderPopItem(list);
      },
    );
  }
}

class GSYOptionModel {
  final String name;
  final String value;
  final PopupMenuItemSelected<GSYOptionModel> selected;

  new(this.name, this.value, this.selected);
}
