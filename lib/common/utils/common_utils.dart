import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gsy_github_app_flutter/common/config/config.dart';
import 'package:gsy_github_app_flutter/common/local/local_storage.dart';
import 'package:gsy_github_app_flutter/common/localization/extension.dart';
import 'package:gsy_github_app_flutter/common/logger.dart';
import 'package:gsy_github_app_flutter/common/net/address.dart';
import 'package:gsy_github_app_flutter/common/toast.dart';
import 'package:gsy_github_app_flutter/provider/app_state_provider.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_style.dart';
import 'package:gsy_github_app_flutter/common/utils/navigator_utils.dart';
import 'package:gsy_github_app_flutter/widget/gsy_flex_button.dart';
import 'package:gsy_github_app_flutter/page/issue/issue_edit_dIalog.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

/// 通用逻辑
/// Created by guoshuyu
/// Date: 2018-07-16

typedef StringList = List<String>;

class CommonUtils {
  static const double MILLIS_LIMIT = 1000.0;

  static const double SECONDS_LIMIT = 60 * MILLIS_LIMIT;

  static const double MINUTES_LIMIT = 60 * SECONDS_LIMIT;

  static const double HOURS_LIMIT = 24 * MINUTES_LIMIT;

  static const double DAYS_LIMIT = 30 * HOURS_LIMIT;

  static Locale? curLocale;

  static String getDateStr(DateTime? date) {
    if (date == null || date.toString() == "") {
      return "";
    } else if (date.toString().length < 10) {
      return date.toString();
    }
    return date.toString().substring(0, 10);
  }

  ///日期格式转换
  static String getNewsTimeStr(DateTime date) {
    int subTimes =
        DateTime.now().millisecondsSinceEpoch - date.millisecondsSinceEpoch;
    return switch (subTimes) {
      < MILLIS_LIMIT => (curLocale != null)
          ? (curLocale!.languageCode != "zh")
              ? "right now"
              : "刚刚"
          : "刚刚",
      < SECONDS_LIMIT => (subTimes / MILLIS_LIMIT).round().toString() +
          ((curLocale != null)
              ? (curLocale!.languageCode != "zh")
                  ? " seconds ago"
                  : " 秒前"
              : " 秒前"),
      < MINUTES_LIMIT => (subTimes / SECONDS_LIMIT).round().toString() +
          ((curLocale != null)
              ? (curLocale!.languageCode != "zh")
                  ? " min ago"
                  : " 分钟前"
              : " 分钟前"),
      < HOURS_LIMIT => (subTimes / MINUTES_LIMIT).round().toString() +
          ((curLocale != null)
              ? (curLocale!.languageCode != "zh")
                  ? " hours ago"
                  : " 小时前"
              : " 小时前"),
      < DAYS_LIMIT => (subTimes / HOURS_LIMIT).round().toString() +
          ((curLocale != null)
              ? (curLocale!.languageCode != "zh")
                  ? " days ago"
                  : " 天前"
              : " 天前"),
      _ => getDateStr(date)
    };
  }

  static getLocalPath() async {
    Directory? appDir;
    if (Platform.isIOS) {
      appDir = await getApplicationDocumentsDirectory();
    } else {
      appDir = await getExternalStorageDirectory();
    }

    var status = await Permission.storage.status;
    if (status != PermissionStatus.granted) {
      Map<Permission, PermissionStatus> statuses = await [
        Permission.storage,
      ].request();
      if (statuses[Permission.storage] != PermissionStatus.granted) {
        return null;
      }
    }
    String appDocPath = "${appDir!.path}/gsygithubappflutter";
    Directory appPath = Directory(appDocPath);
    await appPath.create(recursive: true);
    return appPath;
  }

  static getApplicationDocumentsPath() async {
    Directory appDir;
    if (Platform.isIOS) {
      appDir = await getApplicationDocumentsDirectory();
    } else {
      appDir = await getApplicationSupportDirectory();
    }
    String appDocPath = "${appDir.path}/gsygithubappflutter";
    Directory appPath = Directory(appDocPath);
    await appPath.create(recursive: true);
    return appPath.path;
  }

  static String? removeTextTag(String? description) {
    if (description != null) {
      String reg = "<g-emoji.*?>.+?</g-emoji>";
      RegExp tag = RegExp(reg);
      Iterable<Match> tags = tag.allMatches(description);
      for (Match m in tags) {
        String match = m
            .group(0)!
            .replaceAll(RegExp("<g-emoji.*?>"), "")
            .replaceAll(RegExp("</g-emoji>"), "");
        description = description!.replaceAll(RegExp(m.group(0)!), match);
      }
    }
    return description;
  }

  /*static saveImage(String url) async {
    Future<String> _findPath(String imageUrl) async {
      final file = await Cache.DefaultCacheManager().getSingleFile(url);
      if (file == null) {
        return null;
      }
      Directory localPath = await CommonUtils.getLocalPath();
      if (localPath == null) {
        return null;
      }
      final name = splitFileNameByPath(file.path);
      final result = await file.copy(localPath.path + name);
      return result.path;
    }

    return _findPath(url);
  }*/

  static splitFileNameByPath(String path) {
    return path.substring(path.lastIndexOf("/"));
  }

  static getFullName(String? repository_url) {
    if (repository_url != null &&
        repository_url.substring(repository_url.length - 1) == "/") {
      repository_url = repository_url.substring(0, repository_url.length - 1);
    }
    String fullName = '';
    if (repository_url != null) {
      StringList splicurl = repository_url.split("/");
      if (splicurl.length > 2) {
        fullName =
            "${splicurl[splicurl.length - 2]}/${splicurl[splicurl.length - 1]}";
      }
    }
    return fullName;
  }

  static getThemeData(Color color) {
    return ThemeData(
      useMaterial3: false,

      ///用来适配 Theme.of(context).primaryColorLight 和 primaryColorDark 的颜色变化，不设置可能会是默认蓝色
      primarySwatch: color as MaterialColor,

      /// Card 在 M3 下，会有 apply Overlay

      colorScheme: ColorScheme.fromSeed(
        seedColor: color,
        primary: color,

        brightness: Brightness.light,

        ///影响 card 的表色，因为 M3 下是  applySurfaceTint ，在 Material 里
        surfaceTint: Colors.transparent,
      ),

      /// 受到 iconThemeData.isConcrete 的印象，需要全参数才不会进入 fallback
      iconTheme: const IconThemeData(
        size: 24.0,
        fill: 0.0,
        weight: 400.0,
        grade: 0.0,
        opticalSize: 48.0,
        color: Colors.white,
        opacity: 0.8,
      ),

      ///修改 FloatingActionButton的默认主题行为
      floatingActionButtonTheme: FloatingActionButtonThemeData(
          foregroundColor: Colors.white,
          backgroundColor: color,
          shape: const CircleBorder()),
      appBarTheme: AppBarTheme(
        iconTheme: const IconThemeData(
          color: Colors.white,
          size: 24.0,
        ),
        backgroundColor: color,
        titleTextStyle: Typography.dense2021.titleLarge,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),

      // 如果需要去除对应的水波纹效果
      // splashFactory: NoSplash.splashFactory,
      // textButtonTheme: TextButtonThemeData(
      //   style: ButtonStyle(splashFactory: NoSplash.splashFactory),
      // ),
      // elevatedButtonTheme: ElevatedButtonThemeData(
      //   style: ButtonStyle(splashFactory: NoSplash.splashFactory),
      // ),
    );
  }

  static showLanguageDialog(WidgetRef ref) {
    StringList list = [
      ref.context.l10n.home_language_default,
      ref.context.l10n.home_language_zh,
      ref.context.l10n.home_language_en,
      ref.context.l10n.home_language_ko,
      ref.context.l10n.home_language_ja,
    ];
    CommonUtils.showCommitOptionDialog(ref.context, list, (index) {
      ref.read(appLocalStateProvider.notifier).changeLocale(index.toString());
      LocalStorage.save(Config.LOCALE, index.toString());
    }, height: 300.0);
  }

  ///获取设备信息
  static Future<String> getDeviceInfo() async {
    DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      return "";
    }
    IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
    return iosInfo.model;
  }

  static List<Color> getThemeListColor() {
    return [
      GSYColors.primarySwatch,
      Colors.brown,
      Colors.blue,
      Colors.teal,
      Colors.amber,
      Colors.blueGrey,
      Colors.deepOrange,
    ];
  }

  static const IMAGE_END = [".png", ".jpg", ".jpeg", ".gif", ".svg"];

  static isImageEnd(path) {
    bool image = false;
    for (String item in IMAGE_END) {
      if (path.indexOf(item) + item.length == path.length) {
        image = true;
      }
    }
    return image;
  }

  static copy(String? data, BuildContext context) {
    if (data != null) {
      Clipboard.setData(ClipboardData(text: data));
      showToast(context.l10n.option_share_copy_success);
    }
  }

  static gsyLaunchUrl(BuildContext context, String? url) {
    if (url == null && url!.isEmpty) return;
    Uri parseUrl = Uri.parse(url);
    bool isImage = isImageEnd(parseUrl.toString());
    if (parseUrl.toString().endsWith("?raw=true")) {
      isImage = isImageEnd(parseUrl.toString().replaceAll("?raw=true", ""));
    }
    if (isImage) {
      NavigatorUtils.gotoPhotoViewPage(context, url);
      return;
    }

    if (parseUrl.host == "github.com" && parseUrl.path.isNotEmpty) {
      StringList pathnames = parseUrl.path.split("/");
      switch (pathnames.length) {
        case == 2:
          //解析人
          String userName = pathnames[1];
          NavigatorUtils.goPerson(context, userName);
          break;
        case >= 3:
          //解析仓库
          if (pathnames.length == 3) {
            var [_, userName, repoName] = pathnames;
            NavigatorUtils.goReposDetail(context, userName, repoName);
          } else {
            launchWebView(context, "", url);
          }
          break;
      }
    } else if (url.startsWith("http")) {
      launchWebView(context, "", url);
    }
  }

  static void launchWebView(BuildContext context, String? title, String url) {
    if (url.startsWith("http")) {
      NavigatorUtils.goGSYWebView(context, url, title);
    } else {
      NavigatorUtils.goGSYWebView(
          context,
          Uri.dataFromString(url,
                  mimeType: 'text/html', encoding: Encoding.getByName("utf-8"))
              .toString(),
          title);
    }
  }

  static launchOutURL(String? url, BuildContext context) async {
    if (url != null && await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } else {
      showToast(
          // ignore: use_build_context_synchronously
          "${context.l10n.option_web_launcher_error}: ${url ?? ""}");
    }
  }

  static Future<void> showLoadingDialog(BuildContext context) {
    return NavigatorUtils.showGSYDialog(
        context: context,
        builder: (BuildContext context) {
          return Material(
              color: Colors.transparent,
              child: PopScope(
                canPop: false,
                child: Center(
                  child: Container(
                    width: 200.0,
                    height: 200.0,
                    padding: const EdgeInsets.all(4.0),
                    decoration: const BoxDecoration(
                      color: Colors.transparent,
                      //用一个BoxDecoration装饰器提供背景图片
                      borderRadius: BorderRadius.all(Radius.circular(4.0)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        const SpinKitCubeGrid(color: GSYColors.white),
                        Container(height: 10.0),
                        Text(context.l10n.loading_text,
                            style: GSYConstant.normalTextWhite),
                      ],
                    ),
                  ),
                ),
              ));
        });
  }

  /// 统一的「加载遮罩 + 异步任务」入口。
  ///
  /// 用法：`final res = await CommonUtils.runWithLoading(context, () => repo.xxx());`
  ///
  /// 解决的根本问题：历史代码到处是
  /// `showLoadingDialog(); repo.xxx().then((r){ Navigator.pop(context); ... })`。
  /// 一旦任务抛异常（断网 / 超时 / 平台通道错误等），关闭遮罩的 `pop` 永远执行
  /// 不到，而遮罩是 `PopScope(canPop:false)`（按返回键也关不掉），整个 app 被一个
  /// 转圈彻底卡死。把这套流程收敛到一处后，调用方在结构上就写不出「忘记关 loading」。
  ///
  /// 保证：
  /// - 任务无论成功、业务失败、还是抛异常，loading 都在 finally 里**无条件**关闭；
  /// - 异常被捕获并打印，不再静默穿透成永久转圈，同时回调 [onError] 让调用方提示；
  /// - 关闭一律用弹框前抓下的 **root navigator**。loading 经 [showLoadingDialog] →
  ///   `showDialog(useRootNavigator:true)` 挂在 root navigator 上；双栏 expanded 下
  ///   若用 `Navigator.pop(context)` 只够得到嵌套 detail navigator、会漏关 loading，
  ///   这里顺手修正。
  ///
  /// 返回任务结果；任务抛异常时返回 null（并已回调 [onError]）。
  static Future<T?> runWithLoading<T>(
    BuildContext context,
    Future<T> Function() work, {
    void Function(Object error, StackTrace stackTrace)? onError,
  }) async {
    final NavigatorState rootNav =
        Navigator.of(context, rootNavigator: true);
    // 不能 await showLoadingDialog：它返回 dialog 路由的 `popped` future，只有该
    // 对话框被 pop 时才 complete。若在此 await，后续 work() 与 finally 里的 pop 都不会
    // 执行，而 loading 又是 PopScope(canPop:false)，形成永久转圈的自死锁。这里只需触发
    // 显示，无需等待它完成；关闭统一交给下方 finally。
    showLoadingDialog(context);
    try {
      return await work();
    } catch (e, s) {
      printError('runWithLoading 任务异常', e, s);
      onError?.call(e, s);
      return null;
    } finally {
      if (rootNav.mounted) {
        rootNav.pop();
      }
    }
  }

  static Future<void> showEditDialog(
    BuildContext context,
    String dialogTitle,
    ValueChanged<String>? onTitleChanged,
    ValueChanged<String> onContentChanged,
    VoidCallback onPressed, {
    TextEditingController? titleController,
    TextEditingController? valueController,
    bool needTitle = true,
    String? hintText,
  }) {
    // P2 §2 dialog 分档：**永远是 dialog**，只在 expanded 分档下通过
    // `useRootNavigator: false` 让 dialog 落在 caller 最近的 Navigator subtree
    // 上（例如从 repo detail 页发起时 dialog 只盖右侧 pane）。IssueEditDialog
    // 自带标题栏和取消/确定按钮，无需再叠 AppBar。
    return NavigatorUtils.showAdaptiveGSYDialog(
        context: context,
        routeName: 'dialog-edit-form',
        builder: (BuildContext context) {
          return Center(
            child: IssueEditDialog(
              dialogTitle,
              onTitleChanged,
              onContentChanged,
              onPressed,
              titleController: titleController,
              valueController: valueController,
              needTitle: needTitle,
              hintText: hintText,
            ),
          );
        });
  }

  ///列表item dialog
  static Future<void> showCommitOptionDialog(
    BuildContext context,
    List<String?>? commitMaps,
    ValueChanged<int> onTap, {
    width = 250.0,
    height = 400.0,
    List<Color>? colorList,
  }) {
    return NavigatorUtils.showGSYDialog(
        context: context,
        builder: (BuildContext context) {
          return Center(
            child: Container(
              width: width,
              height: height,
              padding: const EdgeInsets.all(4.0),
              margin: const EdgeInsets.all(20.0),
              decoration: const BoxDecoration(
                color: GSYColors.white,
                //用一个BoxDecoration装饰器提供背景图片
                borderRadius: BorderRadius.all(Radius.circular(4.0)),
              ),
              child: ListView.builder(
                  itemCount: commitMaps?.length ?? 0,
                  itemBuilder: (context, index) {
                    return GSYFlexButton(
                      maxLines: 1,
                      mainAxisAlignment: MainAxisAlignment.start,
                      fontSize: 14.0,
                      color: colorList != null
                          ? colorList[index]
                          : Theme.of(context).primaryColor,
                      text: commitMaps![index],
                      textColor: GSYColors.white,
                      onPress: () {
                        Navigator.pop(context);
                        onTap(index);
                      },
                    );
                  }),
            ),
          );
        });
  }

  ///版本更新
  static Future<void> showUpdateDialog(
      BuildContext context, String contentMsg) {
    return NavigatorUtils.showGSYDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: Text(context.l10n.app_version_title),
            content: Text(contentMsg),
            actions: <Widget>[
              TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: Text(context.l10n.app_cancel)),
              TextButton(
                  onPressed: () {
                    launchUrl(Uri.parse(Address.updateUrl),
                        mode: LaunchMode.externalApplication);
                    Navigator.pop(context);
                  },
                  child: Text(context.l10n.app_ok)),
            ],
          );
        });
  }
}

String getRawBaseUrl(
    {required String userName,
    required String repoName,
    required String branch}) {
  return "https://raw.githubusercontent.com/$userName/$repoName/$branch/";
}
