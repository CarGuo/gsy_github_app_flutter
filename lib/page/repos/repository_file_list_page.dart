import 'package:easy_refresh/easy_refresh.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gsy_github_app_flutter/common/localization/extension.dart';
import 'package:gsy_github_app_flutter/common/logger.dart';
import 'package:gsy_github_app_flutter/common/repositories/data_result.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_adaptive_shell.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_responsive.dart';
import 'package:gsy_github_app_flutter/common/toast.dart';
import 'package:gsy_github_app_flutter/model/file_model.dart';
import 'package:gsy_github_app_flutter/page/photoview_page.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_style.dart';
import 'package:gsy_github_app_flutter/common/utils/common_utils.dart';
import 'package:gsy_github_app_flutter/common/utils/navigator_utils.dart';
import 'package:gsy_github_app_flutter/page/repos/provider/repos_detail_provider.dart';
import 'package:gsy_github_app_flutter/widget/gsy_card_item.dart';
import 'package:provider/provider.dart';
import 'package:signals/signals_flutter.dart';

/// 仓库文件列表
/// Created by guoshuyu
/// on 2018/7/20.

class RepositoryDetailFileListPage extends StatefulWidget {
  const new({super.key});

  @override
  RepositoryDetailFileListPageState createState() =>
      RepositoryDetailFileListPageState();
}

class RepositoryDetailFileListPageState
    extends State<RepositoryDetailFileListPage>
    with
        AutomaticKeepAliveClientMixin<RepositoryDetailFileListPage>,
        SignalsMixin {
  ///使用 signal 例子，整个页面没用 setState
  late var dataList = createListSignal<FileModel>([]);
  late var headerList = createListSignal<String>(["."]);

  final EasyRefreshController controller = EasyRefreshController();

  bool _isLoading = false;

  String path = '';

  String? searchText;
  String? issueState;

  ///渲染文件item
  _renderEventItem(index) {
    var item = dataList.value[index];
    FileItemViewModel fileItemViewModel = FileItemViewModel.fromMap(item);
    IconData iconData = (fileItemViewModel.type == "file")
        ? GSYICons.REPOS_ITEM_FILE
        : GSYICons.REPOS_ITEM_DIR;
    Widget? trailing = (fileItemViewModel.type == "file")
        ? null
        : const Icon(GSYICons.REPOS_ITEM_NEXT, size: 12.0);
    return GSYCardItem(
      margin:
          const EdgeInsets.only(left: 10.0, top: 5.0, right: 10.0, bottom: 5.0),
      child: ListTile(
        title: Text(fileItemViewModel.name!, style: GSYConstant.smallSubText),
        leading: Icon(
          iconData,
          size: 16.0,
        ),
        onTap: () {
          _resolveItemClick(fileItemViewModel);
        },
        trailing: trailing,
      ),
    );
  }

  ///渲染头部列表
  ///
  /// P0-2（ADR-0005 §"演进/wrapListChild"）：面包屑属于水平滚动的 breadcrumb bar，
  /// 与列表 item 不同不能走 wrapListChild（breadcrumb 需要横滚，item 是竖排卡片）；
  /// 改成 medium / expanded 断点下用 [Center] + [ConstrainedBox] 限到
  /// [GSYBreakpoints.cardMaxWidth]，与列表卡片视觉宽度一致，避免"卡片 720dp / 面包屑
  /// 拉满 1600dp"的错位视觉。
  _renderHeader() {
    final Widget bar = Container(
      margin: const EdgeInsets.only(left: 3.0, right: 3.0),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemBuilder: (context, index) {
          return RawMaterialButton(
            constraints: const BoxConstraints(minWidth: 0.0, minHeight: 0.0),
            padding: const EdgeInsets.all(4.0),
            onPressed: () {
              _resolveHeaderClick(index);
            },
            child:
                Text("${headerList[index]} > ", style: GSYConstant.smallText),
          );
        },
        itemCount: headerList.length,
      ),
    );
    if (context.isCompactWindow) {
      return bar;
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: GSYBreakpoints.cardMaxWidth),
        child: bar,
      ),
    );
  }

  ///头部列表点击
  _resolveHeaderClick(index) {
    if (_isLoading) {
      showToast(context.l10n.loading_text);
      return;
    }
    if (headerList.isNotEmpty && index != -1 && headerList[index] != ".") {
      List<String> newHeaderList = headerList.sublist(0, index + 1);
      String path = newHeaderList.sublist(1, newHeaderList.length).join("/");
      this.path = path;
      headerList.value = newHeaderList;
      showRefreshLoading();
    } else {
      path = "";
      headerList.value = ["."];
      showRefreshLoading();
    }
  }

  ///item文件列表点击
  _resolveItemClick(FileItemViewModel fileItemViewModel) {
    var provider = context.read<ReposDetailProvider>();
    if (fileItemViewModel.type == "dir") {
      if (_isLoading) {
        showToast(context.l10n.loading_text);
        return;
      }

      headerList.add(fileItemViewModel.name!);
      String path = headerList.sublist(1, headerList.length).join("/");
      this.path = path;
      showRefreshLoading();
    } else {
      String path =
          "${headerList.sublist(1, headerList.length).join("/")}/${fileItemViewModel.name!}";
      if (CommonUtils.isImageEnd(fileItemViewModel.name)) {
        // 2026-10-24 / FPR-118: Contents supplies the binary download_url.
        // Reconstructing it from html_url adds GitHub's web redirect chain.
        final downloadUrl = fileItemViewModel.downloadUrl;
        final uri = downloadUrl == null ? null : Uri.tryParse(downloadUrl);
        if (fileItemViewModel.type != 'file' ||
            downloadUrl == null ||
            uri == null ||
            !(uri.isScheme('https') || uri.isScheme('http')) ||
            uri.host.isEmpty) {
          showToast(context.l10n.option_web_launcher_error);
          return;
        }
        NavigatorUtils.gotoPhotoViewResourcePage(
          context,
          PhotoViewPageArguments(
            imageUrl: downloadUrl,
            canonicalUrl: fileItemViewModel.htmlUrl,
          ),
        );
      } else {
        String? lang;
        var typeIndex = fileItemViewModel.name!.lastIndexOf(".");
        if (typeIndex != -1) {
          lang = fileItemViewModel.name!.substring(typeIndex + 1);
        }
        NavigatorUtils.gotoCodeDetailPlatform(
          context,
          title: fileItemViewModel.name,
          reposName: provider.reposName,
          userName: provider.userName,
          path: path,
          lang: lang,
          branch: context.read<ReposDetailProvider>().currentBranch,
        );
      }
    }
  }

  Future<DataResult> _getDataLogic(String? searchString) async {
    return await context
        .read<ReposDetailProvider>()
        .getReposFileDirRequest(path: path);
  }

  /// 模拟IOS下拉显示刷新
  showRefreshLoading() {
    ///直接触发下拉
    Future.delayed(const Duration(seconds: 0), () {
      controller.callRefresh();
      return true;
    });
  }

  /// 切换分支等场景需要清空当前面包屑与路径，回到根目录再刷新，避免
  /// 旧分支的路径在新分支上 404。
  void resetToRoot() {
    path = '';
    headerList.value = ["."];
    showRefreshLoading();
  }

  @override
  bool get wantKeepAlive => true;

  requestRefresh() async {
    _isLoading = true;
    var res = await _getDataLogic(searchText);
    try {
      if (res.result) {
        var data = res.data;
        if (data != null) {
          dataList.value = data as List<FileModel>;
        }
      }
      if (res.next != null) {
        var data = await res.next?.call();
        if (data != null) {
          dataList.value = data as List<FileModel>;
        }
      }
    } catch (e) {
      printLog(e);
    }
    _isLoading = false;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // See AutomaticKeepAliveClientMixin.
    var provider = context.watch<ReposDetailProvider>();
    return Scaffold(
      backgroundColor: GSYColors.mainBackgroundColor,
      appBar: AppBar(
        flexibleSpace: _renderHeader(),
        backgroundColor: GSYColors.mainBackgroundColor,
        leading: Container(),
        elevation: 0.0,
      ),
      body: PopScope(
        canPop: provider.currentIndex != 3 || headerList.length == 1,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop == false) {
            _resolveHeaderClick(headerList.length - 2);
          }
        },
        child: EasyRefresh(
          controller: controller,
          header: const MaterialHeader(),
          refreshOnStart: true,
          onRefresh: requestRefresh,
          child: ListView.builder(
            /// P0-2（ADR-0005 §"演进/wrapListChild"）：File tab 直连 [ListView.builder]，
            /// 未走 GSYPullLoadWidget/GSYNestedPullLoadWidget 收口，所以在 item 出口
            /// 显式接入 wrapListChild，与共享组件的自适应约束保持同一口径。
            /// ADR-0005 §"消费方约束"里对本页作为直连消费点做了显式豁免登记。
            itemBuilder: (_, int index) => GSYAdaptiveNavigation.instance
                .wrapListChild(context: context, child: _renderEventItem(index)),
            itemCount: dataList.length,
          ),
        ),
      ),
    );
  }
}

class FileItemViewModel {
  String? type;
  String? name;
  String? htmlUrl;
  String? downloadUrl;

  new();

  new fromMap(FileModel map) {
    name = map.name;
    type = map.type;
    htmlUrl = map.htmlUrl;
    downloadUrl = map.downloadUrl;
  }
}
