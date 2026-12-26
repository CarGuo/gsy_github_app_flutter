import 'package:material_ui/material_ui.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gsy_github_app_flutter/common/config/config.dart';
import 'package:gsy_github_app_flutter/common/localization/extension.dart';
import 'package:gsy_github_app_flutter/common/repositories/issue_repository.dart';
import 'package:gsy_github_app_flutter/common/repositories/repos_repository.dart';
import 'package:gsy_github_app_flutter/common/local/local_storage.dart';
import 'package:gsy_github_app_flutter/model/common_list_datatype.dart';
import 'package:gsy_github_app_flutter/model/user.dart';
import 'package:gsy_github_app_flutter/provider/app_state_provider.dart';
import 'package:gsy_github_app_flutter/redux/gsy_state.dart';
import 'package:gsy_github_app_flutter/redux/login_redux.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_style.dart';
import 'package:gsy_github_app_flutter/common/utils/common_utils.dart';
import 'package:gsy_github_app_flutter/common/utils/navigator_utils.dart';
import 'package:gsy_github_app_flutter/widget/gsy_flex_button.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// 主页drawer
/// Created by guoshuyu
/// Date: 2018-07-18
class HomeDrawer extends StatelessWidget {
  const new({super.key});

  showAboutDialog(BuildContext context, String? versionName) {
    versionName ??= "Null";
    NavigatorUtils.showGSYDialog(
      context: context,
      builder: (BuildContext context) => AboutDialog(
        applicationName: context.l10n.app_name,
        applicationVersion: "${context.l10n.app_version}: ${versionName ?? ""}",
        applicationIcon: const Image(
          image: AssetImage(GSYICons.DEFAULT_USER_ICON),
          width: 50.0,
          height: 50.0,
        ),
        applicationLegalese: "http://github.com/CarGuo",
      ),
    );
  }

  showThemeDialog(BuildContext context, WidgetRef ref) {
    StringList list = [
      context.l10n.home_theme_default,
      context.l10n.home_theme_1,
      context.l10n.home_theme_2,
      context.l10n.home_theme_3,
      context.l10n.home_theme_4,
      context.l10n.home_theme_5,
      context.l10n.home_theme_6,
    ];
    CommonUtils.showCommitOptionDialog(context, list, (index) {
      ref.read(appThemeStateProvider.notifier).pushTheme(index.toString());
      LocalStorage.save(Config.THEME_COLOR, index.toString());
    }, colorList: CommonUtils.getThemeListColor());
  }

  Widget _menuAction(
    String text,
    VoidCallback onTap, {
    VoidCallback? onLongPress,
    PulseCue cue = PulseCue.open,
  }) => GSYPulse.control(
    builder: (play) => ListTile(
      title: Text(text, style: GSYConstant.normalText),
      onLongPress: onLongPress,
      onTap: () {
        play(cue);
        onTap();
      },
    ),
  );

  // 8.2.4：只在用户拨动开关时反馈。恢复偏好、重建抽屉不触发试听。
  Widget _switchTile({
    required bool value,
    required String title,
    required ValueChanged<bool> onChanged,
    String? subtitle,
    PulseCue cue = PulseCue.toggle,
  }) {
    return GSYPulse.control(
      builder: (play) => SwitchListTile(
        value: value,
        title: Text(title, style: GSYConstant.normalText),
        subtitle: subtitle == null
            ? null
            : Text(subtitle, style: GSYConstant.smallSubText),
        onChanged: (next) {
          if (next == value) return;
          onChanged(next);
          play(cue);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      child: Consumer(
        builder: (BuildContext context, WidgetRef ref, Widget? child) {
          var themeData = ref.watch(appThemeStateProvider);
          var vibrationEnable = ref.watch(appVibrationStateProvider);
          return StoreBuilder<GSYState>(
            builder: (context, store) {
              User user = store.state.userInfo!;
              return Drawer(
                ///侧边栏按钮Drawer
                child: Container(
                  ///默认背景
                  color: themeData.primaryColor,
                  child: SingleChildScrollView(
                    ///item 背景
                    child: Container(
                      constraints: BoxConstraints(
                        minHeight: MediaQuery.sizeOf(context).height,
                      ),
                      child: Material(
                        color: GSYColors.white,
                        child: Column(
                          children: <Widget>[
                            UserAccountsDrawerHeader(
                              //Material内置控件
                              accountName: Text(
                                user.login ?? "---",
                                style: GSYConstant.largeTextWhite,
                              ),
                              accountEmail: Text(
                                user.email ?? user.name ?? "---",
                                style: GSYConstant.normalTextLight,
                              ),
                              //用户名
                              //用户邮箱
                              currentAccountPicture: GestureDetector(
                                //用户头像
                                onTap: () {},
                                child: CircleAvatar(
                                  //圆形图标控件
                                  backgroundImage: NetworkImage(
                                    user.avatar_url ??
                                        GSYICons.DEFAULT_REMOTE_PIC,
                                  ),
                                ),
                              ),
                              decoration: BoxDecoration(
                                //用一个BoxDecoration装饰器提供背景图片
                                color: themeData.primaryColor,
                              ),
                            ),
                            ListTile(
                              title: Text(
                                context.l10n.home_reply,
                                style: GSYConstant.normalText,
                              ),
                              onTap: () {
                                String content = "";
                                CommonUtils.showEditDialog(
                                  context,
                                  context.l10n.home_reply,
                                  (title) {},
                                  (res) {
                                    content = res;
                                  },
                                  () async {
                                    if (content.isEmpty) {
                                      return;
                                    }
                                    final result =
                                        await CommonUtils.runWithLoading(
                                          context,
                                          () =>
                                              IssueRepository.createIssueRequest(
                                                "CarGuo",
                                                "gsy_github_app_flutter",
                                                {
                                                  "title":
                                                      context.l10n.home_reply,
                                                  "body": content,
                                                },
                                              ),
                                        );
                                    if (result != null && result.result) {
                                      if (!context.mounted) return;
                                      Navigator.pop(context);
                                    }
                                  },
                                  titleController: TextEditingController(),
                                  valueController: TextEditingController(),
                                  needTitle: false,
                                  hintText: context.l10n.feed_back_tip,
                                );
                              },
                            ),
                            ListTile(
                              title: Text(
                                context.l10n.home_history,
                                style: GSYConstant.normalText,
                              ),
                              onTap: () {
                                NavigatorUtils.gotoCommonList(
                                  context,
                                  context.l10n.home_history,
                                  "repositoryql",
                                  CommonListDataType.history,
                                  userName: "",
                                  reposName: "",
                                );
                              },
                            ),
                            ListTile(
                              title: Hero(
                                tag: "home_user_info",
                                child: Material(
                                  color: Colors.transparent,
                                  child: Text(
                                    context.l10n.home_user_info,
                                    style: GSYConstant.normalTextBold,
                                  ),
                                ),
                              ),
                              onTap: () {
                                NavigatorUtils.gotoUserProfileInfo(context);
                              },
                            ),
                            _menuAction(
                              context.l10n.home_change_theme,
                              () => showThemeDialog(context, ref),
                            ),
                            _menuAction(
                              context.l10n.home_change_language,
                              () => CommonUtils.showLanguageDialog(ref),
                            ),
                            _switchTile(
                              value: vibrationEnable,
                              title: context.l10n.home_vibration,
                              onChanged: (value) => ref
                                  .read(appVibrationStateProvider.notifier)
                                  .changeVibration(value),
                            ),
                            Consumer(
                              builder: (context, ref, _) {
                                final enabled = ref.watch(
                                  appPulseStateProvider,
                                );
                                return _switchTile(
                                  value: enabled,
                                  title: context.l10n.home_pulse,
                                  cue: PulseCue.enable,
                                  onChanged: (value) => ref
                                      .read(appPulseStateProvider.notifier)
                                      .change(value),
                                );
                              },
                            ),
                            // P2 §2 Master-Detail：把"大屏是否强制走全屏 detail"
                            // 作为用户级偏好。开关翻转直接
                            // 调 provider.change() → 内部同步 SharedPreferences +
                            // GSYAdaptiveNavigation.setForceFullScreenDetail，
                            // 下一次 openDetail 立刻按新值决策，不需要重启。
                            //
                            // 单独 watch 一个 provider 而不是塞进外层 Consumer 是
                            // 刻意的：与 vibrationEnable 在同一 provider tree 里
                            // 单独 build，避免主题变更时把开关 rebuild 得跟着抖。
                            Consumer(
                              builder: (context, ref, _) {
                                final forceFull = ref.watch(
                                  appForceFullScreenDetailStateProvider,
                                );
                                return _switchTile(
                                  value: forceFull,
                                  title: context
                                      .l10n
                                      .home_force_full_screen_detail_title,
                                  subtitle: context
                                      .l10n
                                      .home_force_full_screen_detail_subtitle,
                                  onChanged: (value) => ref
                                      .read(
                                        appForceFullScreenDetailStateProvider
                                            .notifier,
                                      )
                                      .change(value),
                                );
                              },
                            ),
                            GSYPulse.control(
                              builder: (play) => ListTile(
                                title: Text(
                                  context.l10n.home_change_grey,
                                  style: GSYConstant.normalText,
                                ),
                                onTap: () {
                                  ref
                                      .read(appGrepStateProvider.notifier)
                                      .changeGrey();
                                  play(PulseCue.toggle);
                                },
                              ),
                            ),
                            _menuAction(
                              context.l10n.home_check_update,
                              () =>
                                  ReposRepository.getNewsVersion(context, true),
                              cue: PulseCue.search,
                            ),
                            _menuAction(
                              context.l10n.home_about,
                              () async {
                                final value = await PackageInfo.fromPlatform();
                                if (!context.mounted) return;
                                showAboutDialog(context, value.version);
                              },
                              onLongPress: () =>
                                  NavigatorUtils.goDebugDataPage(context),
                            ),
                            ListTile(
                              title: GSYFlexButton(
                                text: context.l10n.login_out,
                                color: Colors.redAccent,
                                textColor: GSYColors.textWhite,
                                onPress: () {
                                  store.dispatch(LogoutAction(context));
                                },
                              ),
                              onTap: () {},
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
