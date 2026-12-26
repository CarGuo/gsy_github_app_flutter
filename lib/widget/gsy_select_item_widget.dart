import 'package:material_ui/material_ui.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_style.dart';
import 'package:gsy_github_app_flutter/widget/gsy_card_item.dart';

/// 详情issue列表头部，PreferredSizeWidget
/// Created by guoshuyu
/// Date: 2018-07-19

typedef SelectItemChanged<int> = void Function(int value);

class GSYSelectItemWidget extends StatefulWidget
    implements PreferredSizeWidget {
  final List<String> itemNames;

  final SelectItemChanged? selectItemChanged;

  final RoundedRectangleBorder? shape;

  final double elevation;

  final double height;

  final EdgeInsets margin;

  const new(
    this.itemNames,
    this.selectItemChanged, {
    super.key,
    this.elevation = 5.0,
    this.height = 70.0,
    this.shape,
    this.margin = const EdgeInsets.all(10.0),
  });

  @override
  _GSYSelectItemWidgetState createState() => _GSYSelectItemWidgetState();

  @override
  Size get preferredSize {
    return Size.fromHeight(height);
  }
}

class _GSYSelectItemWidgetState extends State<GSYSelectItemWidget> {
  int selectIndex = 0;

  // 8.2.4：Kit 驱动选中项；不再在 build 中翻转键，避免重建重播或双重缩放。
  Widget _renderItem(String name, int index) {
    final selected = selectIndex == index;
    return Expanded(
      child: GSYPulse(
        cue: selected ? PulseCue.filter : null,
        child: RawMaterialButton(
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          constraints: const BoxConstraints(minWidth: 0.0, minHeight: 0.0),
          padding: const EdgeInsets.all(10.0),
          onPressed: () {
            if (selected) return;
            setState(() => selectIndex = index);
            widget.selectItemChanged?.call(index);
          },
          child: Text(
            name,
            style: selected
                ? GSYConstant.middleTextWhite
                : GSYConstant.middleSubLightText,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  _renderList() {
    List<Widget> list = [];
    for (int i = 0; i < widget.itemNames.length; i++) {
      if (i == widget.itemNames.length - 1) {
        list.add(_renderItem(widget.itemNames[i], i));
      } else {
        list.add(_renderItem(widget.itemNames[i], i));
        list.add(
          Container(
            width: 1.0,
            height: 25.0,
            color: GSYColors.subLightTextColor,
          ),
        );
      }
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return GSYCardItem(
      elevation: widget.elevation,
      margin: widget.margin,
      color: Theme.of(context).primaryColor,
      shape:
          widget.shape ??
          const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(4.0)),
          ),
      child: Row(children: _renderList()),
    );
  }
}
