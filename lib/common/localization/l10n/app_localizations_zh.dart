// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get welcomeMessage => 'Welcome To Flutter';

  @override
  String get app_name => 'GSYGithubApp';

  @override
  String get app_ok => '确定';

  @override
  String get app_cancel => '取消';

  @override
  String get app_empty => '目前什么也没有哟';

  @override
  String get app_licenses => '协议';

  @override
  String get app_close => '关闭';

  @override
  String get app_version => '版本';

  @override
  String get app_back_tip => '确定要退出应用？';

  @override
  String get app_not_new_version => '当前没有新版本';

  @override
  String get app_version_title => '版本更新';

  @override
  String get nothing_now => '目前什么都没有。';

  @override
  String get loading_text => '努力加载中···';

  @override
  String get option_web => '浏览器打开';

  @override
  String get option_copy => '复制链接';

  @override
  String get option_share => '分享';

  @override
  String get option_web_launcher_error => 'url异常';

  @override
  String get option_share_title => '分享自GSYGitHubFlutter： ';

  @override
  String get option_share_copy_success => '已经复制到粘贴板';

  @override
  String get login_text => '账号登录';

  @override
  String get oauth_text => '安全登陆';

  @override
  String get oauth_browser => '使用浏览器登录';

  @override
  String get oauth_google_hint =>
      '如果 GitHub 显示“使用 Google 继续”，可选择该选项。未显示时，请使用其他 GitHub 登录方式。';

  @override
  String get oauth_browser_failed => '无法打开登录页，请检查浏览器后重试。';

  @override
  String get oauth_callback_failed => '无法验证 GitHub 登录结果，请重试。';

  @override
  String get login_out => '退出登录';

  @override
  String get login_deprecated => '密码登陆API将在2020年11月13日被Github移除';

  @override
  String get token_login_text => 'Token 登录';

  @override
  String get token_login_hint => '粘贴 Personal Access Token';

  @override
  String get token_login_empty => '请先输入 Personal Access Token';

  @override
  String get login_failed => '登录失败，请检查网络或 Token 是否有效';

  @override
  String get login_failed_auth => 'Token 无效或已失效，请重新生成';

  @override
  String get login_failed_network => '网络异常，请检查网络后重试';

  @override
  String get login_failed_unknown => '登录失败，请稍后重试';

  @override
  String get home_reply => '问题反馈';

  @override
  String get home_change_language => '语言切换';

  @override
  String get home_vibration => '震动反馈';

  @override
  String get home_pulse => '音效与动效';

  @override
  String get home_pulse_prompt_title => '开启音效与动效？';

  @override
  String get home_pulse_prompt_body =>
      '日常浏览只有轻微动效。手动刷新、全部已读、保存图片、加星和发送等操作会有轻声提示，失败时也会提醒。可随时在首页侧边栏调整。';

  @override
  String get photo_download => '下载图片';

  @override
  String get photo_download_complete => '图片已保存';

  @override
  String get photo_download_failed => '图片保存失败，请重试';

  @override
  String get home_pulse_keep_off => '保持关闭';

  @override
  String get home_pulse_enable => '开启';

  @override
  String get home_change_grey => '灰度模式';

  @override
  String get home_about => '关于';

  @override
  String get home_check_update => '检测更新';

  @override
  String get home_history => '阅读历史';

  @override
  String get home_user_info => '个人信息';

  @override
  String get home_change_theme => '切换主题';

  @override
  String get home_language_default => '默认';

  @override
  String get home_language_zh => '中文';

  @override
  String get home_language_en => 'English';

  @override
  String get home_language_ko => '한국어';

  @override
  String get home_language_ja => '日本語';

  @override
  String get switch_language => '切换语言';

  @override
  String get home_theme_default => '默认主题';

  @override
  String get home_theme_1 => '主题1';

  @override
  String get home_theme_2 => '主题2';

  @override
  String get home_theme_3 => '主题3';

  @override
  String get home_theme_4 => '主题4';

  @override
  String get home_theme_5 => '主题5';

  @override
  String get home_theme_6 => '主题6';

  @override
  String get login_username_hint_text => '请输入github用户名';

  @override
  String get login_password_hint_text => '请输入密码';

  @override
  String get login_success => '登录成功';

  @override
  String get network_error_401 => '未授权或授权登录失败';

  @override
  String get network_error_403 => '403权限错误';

  @override
  String get network_error_404 => '404错误';

  @override
  String get network_error_422 => '请求实体异常，请确保Github ClientId和账号密码正确';

  @override
  String get network_error_timeout => '请求超时';

  @override
  String get network_error_unknown => '其他异常';

  @override
  String get network_error => '网络错误';

  @override
  String get github_refused =>
      'Github Api 出现异常[Connection refused]，建议换个网络环境或者稍后再试';

  @override
  String get load_more_not => '没有更多数据';

  @override
  String get load_more_text => '正在加载更多';

  @override
  String get time_just_now => '刚刚';

  @override
  String time_seconds_ago(int count) {
    return '$count 秒前';
  }

  @override
  String time_minutes_ago(int count) {
    return '$count 分钟前';
  }

  @override
  String time_hours_ago(int count) {
    return '$count 小时前';
  }

  @override
  String time_days_ago(int count) {
    return '$count 天前';
  }

  @override
  String get home_dynamic => '动态';

  @override
  String get home_trend => '趋势';

  @override
  String get home_my => '我的';

  @override
  String get trend_user_title => '用户趋势';

  @override
  String get trend_user_select_country => '选择国家';

  @override
  String trend_user_auto(String country) {
    return '跟随界面语言（$country）';
  }

  @override
  String trend_user_country(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'CN': '中国',
      'US': '美国',
      'JP': '日本',
      'KR': '韩国',
      'GB': '英国',
      'IN': '印度',
      'DE': '德国',
      'FR': '法国',
      'CA': '加拿大',
      'AU': '澳大利亚',
      'BR': '巴西',
      'SG': '新加坡',
      'other': '$code',
    });
    return '$_temp0';
  }

  @override
  String get trend_user_retry => '加载失败，点击重试';

  @override
  String get trend_day => '今日';

  @override
  String get trend_week => '本周';

  @override
  String get trend_month => '本月';

  @override
  String get trend_all => '全部';

  @override
  String get trend_all_languages => '所有语言';

  @override
  String get user_tab_repos => '仓库';

  @override
  String get user_tab_fans => '粉丝';

  @override
  String get user_tab_focus => '关注';

  @override
  String get user_tab_star => '星标';

  @override
  String get user_tab_honor => '荣耀';

  @override
  String get user_dynamic_group => '组织成员';

  @override
  String get user_dynamic_title => '个人动态';

  @override
  String event_group_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条动态',
    );
    return '$_temp0';
  }

  @override
  String event_group_expand_more(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '展开剩余 $count 条',
    );
    return '$_temp0';
  }

  @override
  String get event_group_collapse => '收起';

  @override
  String get user_focus => '已关注';

  @override
  String get user_un_focus => '关注';

  @override
  String get user_focus_no_support => '不支持关注';

  @override
  String get user_create_at => '创建于：';

  @override
  String get user_orgs_title => '所在组织';

  @override
  String get user_pinned_title => '置顶仓库';

  @override
  String get user_status_busy_label => '忙碌中';

  @override
  String get user_sponsors_title => '赞助者';

  @override
  String user_sponsors_count(int count) {
    return '共 $count 位';
  }

  @override
  String user_contributions_count(int count) {
    return '共 $count 次贡献';
  }

  @override
  String get user_contributions_none => '无贡献';

  @override
  String get repos_tab_readme => '详情';

  @override
  String get repos_tab_info => '动态';

  @override
  String get repos_tab_file => '文件';

  @override
  String get repos_tab_issue => 'ISSUE';

  @override
  String get repos_tab_activity => '动态';

  @override
  String get repos_tab_commits => '提交';

  @override
  String get repos_tab_issue_all => '所有';

  @override
  String get repos_tab_issue_open => '打开';

  @override
  String get repos_tab_issue_closed => '关闭';

  @override
  String get repos_tab_discussion => '讨论';

  @override
  String get discussion_list_disabled => '该仓库未启用讨论功能';

  @override
  String get discussion_create => '新建讨论';

  @override
  String get discussion_body_tip => '请输入讨论正文（支持 Markdown）';

  @override
  String get discussion_category => '选择讨论分类';

  @override
  String get discussion_create_failed => '新建讨论失败，请稍后重试';

  @override
  String get discussion_create_no_category => '该仓库暂无可用的讨论分类';

  @override
  String get discussion_create_success => '讨论已创建';

  @override
  String get discussion_reply => '回复讨论';

  @override
  String get discussion_reply_hint => '写下你的回复（支持 Markdown）';

  @override
  String get discussion_reply_failed => '回复失败，请稍后重试';

  @override
  String get discussion_answered_badge => '已解答';

  @override
  String get discussion_author_ghost => '已注销';

  @override
  String get discussion_load_failed => '加载 Discussion 失败';

  @override
  String get discussion_not_found => '找不到该 Discussion';

  @override
  String get discussion_retry => '重试';

  @override
  String get discussion_empty_body => '该 Discussion 正文为空';

  @override
  String get discussion_skeleton_notice =>
      '评论、投票、标记回答等交互能力将在后续子任务里补齐（roadmap §3.1）。';

  @override
  String discussion_comments_count(int count) {
    return '$count 条评论';
  }

  @override
  String get repos_issue_filter => '筛选';

  @override
  String get repos_issue_filter_title => '筛选与排序';

  @override
  String get repos_issue_filter_sort => '排序方式';

  @override
  String get repos_issue_filter_sort_created => '创建时间';

  @override
  String get repos_issue_filter_sort_updated => '更新时间';

  @override
  String get repos_issue_filter_sort_comments => '评论数';

  @override
  String get repos_issue_filter_direction => '顺序';

  @override
  String get repos_issue_filter_direction_asc => '升序';

  @override
  String get repos_issue_filter_direction_desc => '降序';

  @override
  String get repos_issue_filter_labels => '标签';

  @override
  String get repos_issue_filter_labels_loading => '加载中…';

  @override
  String get repos_issue_filter_labels_empty => '该仓库暂无标签';

  @override
  String get repos_issue_filter_apply => '应用';

  @override
  String get repos_issue_filter_clear => '清除';

  @override
  String get repos_option_release => '版本';

  @override
  String get repos_option_branch => '分支';

  @override
  String get repos_fork_at => 'Fork于 ';

  @override
  String get repos_create_at => '创建于 ';

  @override
  String get repos_last_commit => '最后提交于 ';

  @override
  String get repos_all_issue_count => '所有Issue数：';

  @override
  String get repos_open_issue_count => '开启Issue数：';

  @override
  String get repos_close_issue_count => '关闭Issue数：';

  @override
  String get repos_issue_search => '搜索';

  @override
  String get repos_no_support_issue => '该项目未开启Issue';

  @override
  String get issue_reply => '回复';

  @override
  String get issue_edit => '编辑';

  @override
  String get issue_open => '打开';

  @override
  String get issue_close => '关闭';

  @override
  String get issue_lock => '锁定';

  @override
  String get issue_unlock => '解锁';

  @override
  String get issue_reply_issue => '回复Issue';

  @override
  String get issue_commit_issue => '提交Issue';

  @override
  String get issue_edit_issue => '编译Issue';

  @override
  String get issue_edit_issue_commit => '编译回复';

  @override
  String get issue_edit_issue_edit_commit => '编辑';

  @override
  String get issue_edit_issue_delete_commit => '删除';

  @override
  String get issue_edit_issue_copy_commit => '复制';

  @override
  String get issue_edit_issue_content_not_be_null => '内容不能为空';

  @override
  String get issue_edit_issue_title_not_be_null => '标题不能为空';

  @override
  String get issue_edit_issue_title_tip => '请输入标题';

  @override
  String get issue_edit_issue_content_tip => '请输入内容';

  @override
  String get notify_title => '通知';

  @override
  String get notify_tab_all => '所有';

  @override
  String get notify_tab_part => '参与';

  @override
  String get notify_tab_unread => '未读';

  @override
  String get notify_unread => '未读';

  @override
  String get notify_readed => '已读';

  @override
  String get notify_status => '状态';

  @override
  String get notify_type => '类型';

  @override
  String notify_unsupported_type(String type) {
    return '暂不支持的通知类型：$type，已用浏览器打开';
  }

  @override
  String get notify_archive => '归档';

  @override
  String get notify_subscribe => '订阅';

  @override
  String get notify_unsubscribe => '取消订阅';

  @override
  String get notify_read_failed => '标记已读失败，请稍后重试';

  @override
  String get notify_archive_failed => '归档失败，请稍后重试';

  @override
  String get notify_subscribe_failed => '订阅操作失败，请稍后重试';

  @override
  String get notify_subscribe_success => '已订阅该通知';

  @override
  String get notify_unsubscribe_success => '已取消订阅';

  @override
  String get notify_archive_success => '已归档';

  @override
  String get notify_reason => '原因';

  @override
  String get notify_reason_approval_requested => '请求审批部署';

  @override
  String get notify_reason_assign => '分配给你';

  @override
  String get notify_reason_author => '你创建的';

  @override
  String get notify_reason_ci_activity => 'Actions 运行完成';

  @override
  String get notify_reason_comment => '你评论过';

  @override
  String get notify_reason_invitation => '接受协作邀请';

  @override
  String get notify_reason_manual => '你订阅了';

  @override
  String get notify_reason_member_feature_requested => '成员申请功能';

  @override
  String get notify_reason_mention => '@提及你';

  @override
  String get notify_reason_review_requested => '请求你审阅';

  @override
  String get notify_reason_security_advisory_credit => '安全公告致谢';

  @override
  String get notify_reason_security_alert => '安全告警';

  @override
  String get notify_reason_state_change => '你改变了状态';

  @override
  String get notify_reason_subscribed => '你关注仓库';

  @override
  String get notify_reason_team_mention => '@提及你的团队';

  @override
  String get notify_filter_repo => '按仓库筛选';

  @override
  String get notify_filter_repo_all => '所有仓库';

  @override
  String get notify_filter_repo_empty_hint => '该仓库暂无通知';

  @override
  String get notify_filter_reason => '按原因筛选';

  @override
  String get notify_filter_reason_all => '全部原因';

  @override
  String get notify_filter_reason_empty_hint => '该原因下暂无通知';

  @override
  String get search_title => '搜索';

  @override
  String get search_tab_repos => '仓库';

  @override
  String get search_tab_user => '用户';

  @override
  String get search_tab_issue => 'Issue';

  @override
  String get search_tab_code => '代码';

  @override
  String get release_tab_release => '版本';

  @override
  String get release_tab_tag => '标记';

  @override
  String get user_profile_name => '名字';

  @override
  String get user_profile_email => '邮箱';

  @override
  String get user_profile_link => '链接';

  @override
  String get user_profile_org => '公司';

  @override
  String get user_profile_location => '位置';

  @override
  String get user_profile_info => '简介';

  @override
  String get search_type => '类型';

  @override
  String get search_sort => '排序';

  @override
  String get search_language => '语言';

  @override
  String get search_filter_type_best_match => '最佳匹配';

  @override
  String get search_filter_type_stars => '星标数';

  @override
  String get search_filter_type_forks => 'Fork 数';

  @override
  String get search_filter_type_updated => '最近更新';

  @override
  String get search_sort_desc => '从高到低';

  @override
  String get search_sort_asc => '从低到高';

  @override
  String get search_history_title => '搜索历史';

  @override
  String get search_history_empty_hint => '输入关键字开始搜索';

  @override
  String get search_history_clear => '清空';

  @override
  String get search_history_clear_confirm => '确认清空搜索历史？';

  @override
  String get feed_back_tip => '您的反馈会作为公共Issue提交到Github，您确定要继续吗？';

  @override
  String get issue_badge_bot => '机器人';

  @override
  String get issue_badge_edited => '已编辑';

  @override
  String get issue_comment_minimized => '该评论已被折叠';

  @override
  String get issue_reactions_add_tooltip => '添加表情回应';

  @override
  String get issue_reaction_failed => '表情回应失败';

  @override
  String get issue_reaction_remove_failed => '取消表情回应失败';

  @override
  String get issue_assoc_owner => '所有者';

  @override
  String get issue_assoc_member => '成员';

  @override
  String get issue_assoc_collaborator => '协作者';

  @override
  String get issue_assoc_contributor => '贡献者';

  @override
  String get issue_assoc_first_time_contributor => '首次贡献者';

  @override
  String get issue_assoc_first_timer => '首次参与者';

  @override
  String get issue_assoc_mannequin => '占位账号';

  @override
  String issue_timeline_labeled(String actor, String label) {
    return '$actor 添加了标签 $label';
  }

  @override
  String issue_timeline_unlabeled(String actor, String label) {
    return '$actor 移除了标签 $label';
  }

  @override
  String issue_timeline_assigned(String actor, String assignee) {
    return '$actor 指派给 $assignee';
  }

  @override
  String issue_timeline_unassigned(String actor, String assignee) {
    return '$actor 取消指派 $assignee';
  }

  @override
  String issue_timeline_milestoned(String actor, String milestone) {
    return '$actor 添加到里程碑 $milestone';
  }

  @override
  String issue_timeline_demilestoned(String actor, String milestone) {
    return '$actor 从里程碑 $milestone 移除';
  }

  @override
  String issue_timeline_renamed(String actor, String from, String to) {
    return '$actor 将标题从 $from 修改为 $to';
  }

  @override
  String issue_timeline_closed(String actor) {
    return '$actor 关闭了此 issue';
  }

  @override
  String issue_timeline_reopened(String actor) {
    return '$actor 重新打开了此 issue';
  }

  @override
  String issue_timeline_locked(String actor) {
    return '$actor 锁定了讨论';
  }

  @override
  String issue_timeline_unlocked(String actor) {
    return '$actor 解锁了讨论';
  }

  @override
  String issue_timeline_pinned(String actor) {
    return '$actor 置顶了此 issue';
  }

  @override
  String issue_timeline_unpinned(String actor) {
    return '$actor 取消置顶';
  }

  @override
  String issue_timeline_merged(String actor) {
    return '$actor 合并了此变更';
  }

  @override
  String issue_timeline_referenced(String actor) {
    return '$actor 引用了此 issue';
  }

  @override
  String issue_timeline_cross_referenced(String actor) {
    return '$actor 在其它 issue 中引用了此 issue';
  }

  @override
  String issue_timeline_mentioned(String actor) {
    return '$actor 被提及';
  }

  @override
  String issue_timeline_subscribed(String actor) {
    return '$actor 订阅了此 issue';
  }

  @override
  String issue_timeline_unsubscribed(String actor) {
    return '$actor 取消订阅';
  }

  @override
  String issue_timeline_generic(String actor, String event) {
    return '$actor $event';
  }

  @override
  String get pr_state_merged => '已合并';

  @override
  String get pr_state_draft => '草稿';

  @override
  String get pr_review_requested => '请求评审：';

  @override
  String pr_files_changed(int count) {
    return '$count 个文件变动';
  }

  @override
  String pr_commits(int count) {
    return '$count 次提交';
  }

  @override
  String pr_timeline_reviewed_approved(String actor) {
    return '$actor 通过了此次变更';
  }

  @override
  String pr_timeline_reviewed_changes_requested(String actor) {
    return '$actor 请求修改';
  }

  @override
  String pr_timeline_reviewed_commented(String actor) {
    return '$actor 提交了评审意见';
  }

  @override
  String pr_timeline_reviewed_dismissed(String actor) {
    return '$actor 撤销了一次评审';
  }

  @override
  String pr_timeline_review_requested(String actor, String reviewer) {
    return '$actor 请求 $reviewer 评审';
  }

  @override
  String pr_timeline_review_request_removed(String actor, String reviewer) {
    return '$actor 取消了对 $reviewer 的评审请求';
  }

  @override
  String pr_timeline_ready_for_review(String actor) {
    return '$actor 将此 PR 标记为可评审';
  }

  @override
  String pr_timeline_convert_to_draft(String actor) {
    return '$actor 将此 PR 转为草稿';
  }

  @override
  String pr_timeline_head_ref_force_pushed(String actor) {
    return '$actor 对源分支执行了强制推送';
  }

  @override
  String pr_timeline_base_ref_force_pushed(String actor) {
    return '$actor 对目标分支执行了强制推送';
  }

  @override
  String pr_timeline_head_ref_deleted(String actor) {
    return '$actor 删除了源分支';
  }

  @override
  String pr_timeline_head_ref_restored(String actor) {
    return '$actor 恢复了源分支';
  }

  @override
  String pr_timeline_base_ref_changed(String actor) {
    return '$actor 修改了目标分支';
  }

  @override
  String pr_timeline_auto_merge_enabled(String actor) {
    return '$actor 启用了自动合并';
  }

  @override
  String pr_timeline_auto_merge_disabled(String actor) {
    return '$actor 关闭了自动合并';
  }

  @override
  String pr_timeline_committed(String actor, String shortSha, String message) {
    return '$actor 提交了 $shortSha — $message';
  }

  @override
  String pr_timeline_committed_no_message(String actor, String shortSha) {
    return '$actor 提交了 $shortSha';
  }

  @override
  String pr_timeline_copilot_work_started(String actor) {
    return '$actor 开始处理此 PR';
  }

  @override
  String pr_timeline_copilot_work_finished(String actor) {
    return '$actor 完成了对此 PR 的处理';
  }

  @override
  String pr_timeline_added_to_merge_queue(String actor) {
    return '$actor 将此 PR 加入合并队列';
  }

  @override
  String pr_timeline_removed_from_merge_queue(String actor) {
    return '$actor 将此 PR 移出合并队列';
  }

  @override
  String issue_timeline_added_to_project(String actor) {
    return '$actor 将其加入项目';
  }

  @override
  String issue_timeline_project_status_changed(String actor) {
    return '$actor 变更了项目状态';
  }

  @override
  String issue_timeline_issue_type_added(String actor) {
    return '$actor 设置了 Issue 类型';
  }

  @override
  String event_dynamic_commit_comment(String repo) {
    return '在 $repo 提交了 commit 评论';
  }

  @override
  String event_dynamic_create_repository(String repo) {
    return '创建了仓库 $repo';
  }

  @override
  String event_dynamic_create_ref(String refType, String ref, String repo) {
    return '在 $repo 创建 $refType $ref';
  }

  @override
  String event_dynamic_delete_ref(String refType, String ref, String repo) {
    return '在 $repo 删除 $refType $ref';
  }

  @override
  String event_dynamic_fork_full(String fromRepo, String forker) {
    return '将 $fromRepo fork 到 $forker/$fromRepo';
  }

  @override
  String event_dynamic_fork_repo(String repo) {
    return 'fork 了 $repo';
  }

  @override
  String get event_dynamic_fork_generic => 'fork 了一个仓库';

  @override
  String event_dynamic_gollum(String actor) {
    return '$actor 编辑了 wiki';
  }

  @override
  String event_dynamic_installation(String action) {
    return '$action 一个 GitHub App';
  }

  @override
  String event_dynamic_installation_repos(String action) {
    return '$action 一个 installation 的仓库';
  }

  @override
  String event_dynamic_issue_comment(
    String action,
    String number,
    String repo,
  ) {
    return '在 $repo 的 issue #$number $action 评论';
  }

  @override
  String event_dynamic_issue(String action, String number, String repo) {
    return '在 $repo $action issue #$number';
  }

  @override
  String event_dynamic_marketplace(String action) {
    return '$action marketplace 订阅';
  }

  @override
  String event_dynamic_member(String action, String repo) {
    return '$action $repo 的成员';
  }

  @override
  String event_dynamic_org_block(String action) {
    return '$action 一个用户';
  }

  @override
  String event_dynamic_project_card(String action) {
    return '$action 一张项目卡片';
  }

  @override
  String event_dynamic_project_column(String action) {
    return '$action 一个项目栏';
  }

  @override
  String event_dynamic_project(String action) {
    return '$action 一个项目';
  }

  @override
  String event_dynamic_public(String repo) {
    return '将 $repo 设为公开';
  }

  @override
  String event_dynamic_pull_request(String action, String repo) {
    return '在 $repo $action PR';
  }

  @override
  String event_dynamic_pull_request_review(String action, String repo) {
    return '在 $repo $action PR review';
  }

  @override
  String event_dynamic_pull_request_review_comment(String action, String repo) {
    return '在 $repo $action PR review 评论';
  }

  @override
  String event_dynamic_push(String ref, String repo) {
    return '推送到 $repo 的 $ref';
  }

  @override
  String event_dynamic_release(String action, String tag, String repo) {
    return '在 $repo $action release $tag';
  }

  @override
  String event_dynamic_discussion(String action, String repo) {
    return '在 $repo $action 讨论';
  }

  @override
  String event_dynamic_discussion_comment(String action, String repo) {
    return '在 $repo $action 讨论评论';
  }

  @override
  String event_dynamic_pull_request_review_thread(String action, String repo) {
    return '在 $repo $action PR 评审讨论串';
  }

  @override
  String get discussion_comments_empty => '暂无评论';

  @override
  String get discussion_comments_load_more => '加载更多评论';

  @override
  String get discussion_comments_loading_more => '正在加载更多评论...';

  @override
  String get discussion_comments_no_more => '没有更多评论了';

  @override
  String get discussion_comments_load_more_failed => '加载更多评论失败，点击重试';

  @override
  String get discussion_comment_answer_badge => '回答';

  @override
  String discussion_comment_replies_count(int count) {
    return '$count 条回复';
  }

  @override
  String get discussion_reaction_add => '添加反应';

  @override
  String get discussion_reaction_login_required => '请先登录 GitHub 账号后再对讨论发起反应';

  @override
  String discussion_reaction_failed(String error) {
    return '反应操作失败，已回滚：$error';
  }

  @override
  String discussion_reaction_a11y(String emoji, int count) {
    return '$emoji 反应，共 $count 人';
  }

  @override
  String get reaction_thumbs_up => '赞';

  @override
  String get reaction_thumbs_down => '踩';

  @override
  String get reaction_laugh => '笑';

  @override
  String get reaction_hooray => '庆祝';

  @override
  String get reaction_confused => '困惑';

  @override
  String get reaction_heart => '喜欢';

  @override
  String get reaction_rocket => '火箭';

  @override
  String get reaction_eyes => '关注';

  @override
  String get discussion_answered_by_author_badge => '作者自答';

  @override
  String get discussion_comment_bot_badge => 'Bot';

  @override
  String get discussion_comment_deleted_body => '该评论已被删除';

  @override
  String get discussion_release_footer_title => '关联的 Release';

  @override
  String event_dynamic_sponsorship(String action) {
    return '$action 一个赞助';
  }

  @override
  String event_dynamic_watch(String action, String repo) {
    return '$action $repo';
  }

  @override
  String event_dynamic_watch_started(String repo) {
    return '关注了 $repo';
  }

  @override
  String event_dynamic_push_head(String sha) {
    return 'head: $sha';
  }

  @override
  String get event_dynamic_push_commit_fallback => 'Commit';

  @override
  String get event_action_started => '开始关注';

  @override
  String get event_action_opened => '打开';

  @override
  String get event_action_edited => '编辑';

  @override
  String get event_action_closed => '关闭';

  @override
  String get event_action_reopened => '重新打开';

  @override
  String get event_action_assigned => '指派';

  @override
  String get event_action_unassigned => '取消指派';

  @override
  String get event_action_labeled => '打标签';

  @override
  String get event_action_unlabeled => '移除标签';

  @override
  String get event_action_created => '创建';

  @override
  String get event_action_deleted => '删除';

  @override
  String get event_action_review_requested => '请求评审';

  @override
  String get event_action_review_request_removed => '撤销评审请求';

  @override
  String get event_action_synchronize => '更新';

  @override
  String get event_action_ready_for_review => '标记为可评审';

  @override
  String get event_action_dismissed => '驳回';

  @override
  String get event_action_submitted => '提交';

  @override
  String get event_action_published => '发布';

  @override
  String get event_action_prereleased => '发布预览版';

  @override
  String get event_action_released => '正式发布';

  @override
  String get event_action_added => '添加';

  @override
  String get event_action_removed => '移除';

  @override
  String get event_action_suspend => '暂停';

  @override
  String get event_action_unsuspend => '恢复';

  @override
  String get event_action_new_permissions_accepted => '接受新权限';

  @override
  String get event_action_purchased => '购买';

  @override
  String get event_action_cancelled => '取消';

  @override
  String get event_action_pending_change => '变更待处理';

  @override
  String get event_action_pending_change_cancelled => '取消待处理变更';

  @override
  String get event_action_changed => '变更';

  @override
  String get event_action_moved => '移动';

  @override
  String get event_action_blocked => '封禁';

  @override
  String get event_action_unblocked => '解封';

  @override
  String get event_action_merged => '合并';

  @override
  String get event_action_auto_merge_enabled => '启用自动合并';

  @override
  String get event_action_auto_merge_disabled => '关闭自动合并';

  @override
  String get event_action_converted_to_draft => '转为草稿';

  @override
  String get event_action_locked => '锁定';

  @override
  String get event_action_unlocked => '解锁';

  @override
  String get event_action_pinned => '置顶';

  @override
  String get event_action_unpinned => '取消置顶';

  @override
  String get event_action_transferred => '转移';

  @override
  String get event_action_milestoned => '设置里程碑';

  @override
  String get event_action_demilestoned => '移除里程碑';

  @override
  String get event_action_answered => '标记回答';

  @override
  String get event_action_unanswered => '取消回答标记';

  @override
  String get event_action_category_changed => '变更分类';

  @override
  String get event_action_resolved => '标记已解决';

  @override
  String get event_action_unresolved => '撤销已解决';

  @override
  String get event_action_marked_as_duplicate => '标记为重复';

  @override
  String get event_action_unmarked_as_duplicate => '取消重复标记';

  @override
  String get event_action_enqueued => '加入合并队列';

  @override
  String get event_action_dequeued => '移出合并队列';

  @override
  String get event_action_deployed => '已部署';

  @override
  String get event_action_deployment_status => '部署状态变化';

  @override
  String get event_action_updated => '更新';

  @override
  String get event_action_withdrawn => '撤回';

  @override
  String get event_action_performed => '执行';

  @override
  String get event_advisory_severity_critical => '严重';

  @override
  String get event_advisory_severity_high => '高危';

  @override
  String get event_advisory_severity_moderate => '中危';

  @override
  String get event_advisory_severity_low => '低危';

  @override
  String get event_advisory_severity_unknown => '未知级别';

  @override
  String event_dynamic_security_advisory(
    String action,
    String ghsaId,
    String severity,
  ) {
    return '$action了安全公告 $ghsaId（$severity）';
  }

  @override
  String event_dynamic_security_advisory_no_id(String action, String severity) {
    return '$action了一条安全公告（$severity）';
  }

  @override
  String get option_pr_files => '变更文件';

  @override
  String pr_files_title(int number) {
    return 'PR #$number 变更文件';
  }

  @override
  String pr_files_review_comments_count(int count) {
    return '$count 条评审评论';
  }

  @override
  String pr_files_review_line(int line) {
    return '第 $line 行';
  }

  @override
  String get pr_files_review_outdated => '该评论已过时';

  @override
  String get pr_files_review_thread_resolved => '已解决';

  @override
  String get pr_files_review_thread_unresolved => '未解决';

  @override
  String get two_pane_detail_empty_title => '选择左侧任意项';

  @override
  String get two_pane_detail_empty_hint => '选中的详情将在此处展开';

  @override
  String get home_force_full_screen_detail_title => '强制全屏详情';

  @override
  String get home_force_full_screen_detail_subtitle =>
      '开启后详情始终全屏显示。关闭后，空间足够的折叠内屏和大屏会并排显示列表与详情。';
}
