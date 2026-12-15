import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:gsy_github_app_flutter/common/localization/extension.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_adaptive_shell.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_style.dart';

import 'package:gsy_github_app_flutter/widget/pull/gsy_pull_load_widget.dart';
import 'nested_refresh.dart';

///通用下上刷新控件
class GSYNestedPullLoadWidget extends StatefulWidget {
  ///item渲染
  final IndexedWidgetBuilder itemBuilder;

  ///加载更多回调
  final RefreshCallback? onLoadMore;

  ///下拉刷新回调
  final RefreshCallback? onRefresh;

  ///控制器，比如数据和一些配置
  final GSYPullLoadWidgetControl control;

  final Key? refreshKey;
  final NestedScrollViewHeaderSliversBuilder? headerSliverBuilder;

  final ScrollController? scrollController;

  const new(
      this.control, this.itemBuilder, this.onRefresh, this.onLoadMore,
      {super.key,
      this.refreshKey,
      this.headerSliverBuilder,
      this.scrollController});

  @override
  _GSYNestedPullLoadWidgetState createState() =>
      _GSYNestedPullLoadWidgetState();
}

class _GSYNestedPullLoadWidgetState extends State<GSYNestedPullLoadWidget> {
  // 由外层 LayoutBuilder 记录的当前可用高度，供空态铺满整屏；
  // 旋转 / 分屏 / 折叠屏 posture 切换时 LayoutBuilder 会重建，自动跟着更新。
  double _availableHeight = 0;

  @override
  void initState() {
    super.initState();
  }

  ///根据配置状态返回实际列表数量
  ///实际上这里可以根据你的需要做更多的处理
  ///比如多个头部，是否需要空页面，是否需要显示加载更多。
  _getListCount() {
    ///是否需要头部
    if (widget.control.needHeader) {
      ///如果需要头部，用Item 0 的 Widget 作为ListView的头部
      ///列表数量大于0时，因为头部和底部加载更多选项，需要对列表数据总数+2
      return (widget.control.dataList.isNotEmpty)
          ? widget.control.dataList.length + 2
          : widget.control.dataList.length + 1;
    } else {
      ///如果不需要头部，在没有数据时，固定返回数量1用于空页面呈现
      if (widget.control.dataList.isEmpty) {
        return 1;
      }

      ///如果有数据,因为部加载更多选项，需要对列表数据总数+1
      return (widget.control.dataList.isNotEmpty)
          ? widget.control.dataList.length + 1
          : widget.control.dataList.length;
    }
  }

  ///根据配置状态返回实际列表渲染Item
  _getItem(int index) {
    if (!widget.control.needHeader &&
        index == widget.control.dataList.length &&
        widget.control.dataList.isNotEmpty) {
      ///如果不需要头部，并且数据不为0，当index等于数据长度时，渲染加载更多Item（因为index是从0开始）
      return _buildProgressIndicator();
    } else if (widget.control.needHeader &&
        index == _getListCount() - 1 &&
        widget.control.dataList.isNotEmpty) {
      ///如果需要头部，并且数据不为0，当index等于实际渲染长度 - 1时，渲染加载更多Item（因为index是从0开始）
      return _buildProgressIndicator();
    } else if (!widget.control.needHeader && widget.control.dataList.isEmpty) {
      ///如果不需要头部，并且数据为0，渲染空页面
      return _buildEmpty();
    } else {
      ///回调外部正常渲染Item，如果这里有需要，可以直接返回相对位置的index
      ///
      /// P2 §1 契约扩展（ADR-0005 §"演进/wrapListChild"）：与
      /// [GSYPullLoadWidget._getItem] 保持同款收口，Info / Issue 两个 tab 走
      /// 嵌套滚动 shell 时也统一在这一层套 wrapListChild，让 medium / expanded
      /// 断点下 item 自动限宽到 [GSYBreakpoints.cardMaxWidth]。空态与
      /// progressIndicator 保持不包，避免 loading 被挤到 720dp 里再居中。
      return GSYAdaptiveNavigation.instance.wrapListChild(
        context: context,
        child: widget.itemBuilder(context, index),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 拿容器真实约束，避免直接读 MediaQuery.height 再硬减一个魔法常量：
        // 那种写法在小屏 / 横屏 / 分屏 / 折叠屏折叠态下都会算错。
        _availableHeight = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : MediaQuery.sizeOf(context).height;
        return NestedScrollViewRefreshIndicator(
          ///GlobalKey，用户外部获取RefreshIndicator的State，做显示刷新
          key: widget.refreshKey,

          ///下拉刷新触发，返回的是一个Future
          onRefresh: widget.onRefresh ?? () async {},
          child: NestedScrollView(
            ///滑动监听
            controller: widget.scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            headerSliverBuilder: widget.headerSliverBuilder!,
            body: NotificationListener(
              onNotification: (ScrollNotification p) {
                if (p.metrics.pixels >= p.metrics.maxScrollExtent) {
                  if (widget.control.needLoadMore.value) {
                    widget.onLoadMore?.call();
                  }
                }
                return false;
              },
              child: ListView.builder(
                itemBuilder: (_, index) {
                  return _getItem(index);
                },

                ///根据状态返回数量
                itemCount: _getListCount(),
              ),
            ),
          ),
        );
      },
    );
  }

  ///空页面
  Widget _buildEmpty() {
    return SizedBox(
      height: _availableHeight > 0
          ? _availableHeight
          : MediaQuery.sizeOf(context).height,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          TextButton(
            onPressed: () {},
            child: const Image(
                image: AssetImage(GSYICons.DEFAULT_USER_ICON),
                width: 70.0,
                height: 70.0),
          ),
          Text(context.l10n.app_empty, style: GSYConstant.normalText),
        ],
      ),
    );
  }

  ///上拉加载更多
  Widget _buildProgressIndicator() {
    ///是否需要显示上拉加载更多的loading
    Widget bottomWidget = (widget.control.needLoadMore.value)
        ? Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
            ///loading框
            SpinKitRotatingCircle(color: Theme.of(context).primaryColor),
            Container(
              width: 5.0,
            ),

            ///加载中文本
            Text(
              context.l10n.load_more_text,
              style: const TextStyle(
                color: Color(0xFF121917),
                fontSize: 14.0,
                fontWeight: FontWeight.bold,
              ),
            )
          ])

        /// 不需要加载
        : Container();
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Center(
        child: bottomWidget,
      ),
    );
  }
}
