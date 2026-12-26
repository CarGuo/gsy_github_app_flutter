// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get welcomeMessage => 'Welcome To Flutter';

  @override
  String get app_name => 'GSYGithubApp';

  @override
  String get app_ok => 'ok';

  @override
  String get app_cancel => 'cancel';

  @override
  String get app_empty => 'Empty(oﾟ▽ﾟ)o';

  @override
  String get app_licenses => 'licenses';

  @override
  String get app_close => 'close';

  @override
  String get app_version => 'version';

  @override
  String get app_back_tip => 'Exit？';

  @override
  String get app_not_new_version => 'No new version.';

  @override
  String get app_version_title => 'Update Version';

  @override
  String get nothing_now => 'Nothing';

  @override
  String get loading_text => 'Loading···';

  @override
  String get option_web => 'browser';

  @override
  String get option_copy => 'copy';

  @override
  String get option_share => 'share';

  @override
  String get option_web_launcher_error => 'url error';

  @override
  String get option_share_title => 'share form GSYGitHubFlutter： ';

  @override
  String get option_share_copy_success => 'Copy Success';

  @override
  String get login_text => 'Login';

  @override
  String get oauth_text => 'OAuth';

  @override
  String get oauth_browser => 'Sign in via browser';

  @override
  String get oauth_google_hint =>
      'On GitHub, choose “Continue with Google” if available. Otherwise, use another GitHub sign-in method.';

  @override
  String get oauth_browser_failed =>
      'Could not open the sign-in page. Check your browser and try again.';

  @override
  String get oauth_callback_failed =>
      'GitHub sign-in could not be verified. Please try again.';

  @override
  String get login_out => 'Logout';

  @override
  String get login_deprecated =>
      'The API via password authentication will remove on November 13, 2020 by Github';

  @override
  String get token_login_text => 'Token Login';

  @override
  String get token_login_hint => 'Paste your Personal Access Token';

  @override
  String get token_login_empty =>
      'Please enter your Personal Access Token first';

  @override
  String get login_failed =>
      'Login failed. Please check your network or token.';

  @override
  String get login_failed_auth =>
      'Token is invalid or expired. Please generate a new one.';

  @override
  String get login_failed_network =>
      'Network error. Please check your connection and try again.';

  @override
  String get login_failed_unknown => 'Login failed. Please try again later.';

  @override
  String get home_reply => 'Feedback';

  @override
  String get home_change_language => 'Language';

  @override
  String get home_vibration => 'Vibration';

  @override
  String get home_pulse => 'Sound and motion';

  @override
  String get home_pulse_prompt_title => 'Turn on sound and motion?';

  @override
  String get home_pulse_prompt_body =>
      'Browsing stays quiet. Hear soft cues for manual refreshes, marking all notifications as read, saving images, starring, sending, and failed actions. Change this anytime in the home sidebar.';

  @override
  String get photo_download => 'Download image';

  @override
  String get photo_download_complete => 'Image saved';

  @override
  String get photo_download_failed => 'Couldn’t save the image. Try again.';

  @override
  String get home_pulse_keep_off => 'Keep off';

  @override
  String get home_pulse_enable => 'Turn on';

  @override
  String get home_change_grey => 'Grey';

  @override
  String get home_about => 'About';

  @override
  String get home_check_update => 'Check Update';

  @override
  String get home_history => 'History';

  @override
  String get home_user_info => 'Profile';

  @override
  String get home_change_theme => 'Theme';

  @override
  String get home_language_default => 'Default';

  @override
  String get home_language_zh => '中文';

  @override
  String get home_language_en => 'English';

  @override
  String get home_language_ko => '한국어';

  @override
  String get home_language_ja => '日本語';

  @override
  String get switch_language => 'Select language';

  @override
  String get home_theme_default => 'Default';

  @override
  String get home_theme_1 => 'Theme 1';

  @override
  String get home_theme_2 => 'Theme 2';

  @override
  String get home_theme_3 => 'Theme 3';

  @override
  String get home_theme_4 => 'Theme 4';

  @override
  String get home_theme_5 => 'Theme 5';

  @override
  String get home_theme_6 => 'Theme 6';

  @override
  String get login_username_hint_text => 'Username';

  @override
  String get login_password_hint_text => 'Password';

  @override
  String get login_success => 'Login Success';

  @override
  String get network_error_401 => 'Http 401';

  @override
  String get network_error_403 => 'Http 403';

  @override
  String get network_error_404 => 'Http 404';

  @override
  String get network_error_422 =>
      'Request Body Error, Please check Github ClientId or Account/PW';

  @override
  String get network_error_timeout => 'Http timeout';

  @override
  String get network_error_unknown => 'Http unknown error';

  @override
  String get network_error => 'Network error';

  @override
  String get github_refused =>
      'Github Api error[OS Error: Connection refused]. Please switch networks or try again later';

  @override
  String get load_more_not => 'Nothing';

  @override
  String get load_more_text => 'Loading';

  @override
  String get time_just_now => 'right now';

  @override
  String time_seconds_ago(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seconds ago',
      one: '$count second ago',
    );
    return '$_temp0';
  }

  @override
  String time_minutes_ago(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes ago',
      one: '$count minute ago',
    );
    return '$_temp0';
  }

  @override
  String time_hours_ago(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours ago',
      one: '$count hour ago',
    );
    return '$_temp0';
  }

  @override
  String time_days_ago(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '$count day ago',
    );
    return '$_temp0';
  }

  @override
  String get home_dynamic => 'Feed';

  @override
  String get home_trend => 'Trending';

  @override
  String get home_my => 'Profile';

  @override
  String get trend_user_title => 'Trending users';

  @override
  String get trend_user_select_country => 'Choose country';

  @override
  String trend_user_auto(String country) {
    return 'App language ($country)';
  }

  @override
  String trend_user_country(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'CN': 'China',
      'US': 'United States',
      'JP': 'Japan',
      'KR': 'South Korea',
      'GB': 'United Kingdom',
      'IN': 'India',
      'DE': 'Germany',
      'FR': 'France',
      'CA': 'Canada',
      'AU': 'Australia',
      'BR': 'Brazil',
      'SG': 'Singapore',
      'other': '$code',
    });
    return '$_temp0';
  }

  @override
  String get trend_user_retry => 'Couldn’t load users. Tap to retry.';

  @override
  String get trend_day => 'today';

  @override
  String get trend_week => 'week';

  @override
  String get trend_month => 'month';

  @override
  String get trend_all => 'all';

  @override
  String get trend_all_languages => 'All languages';

  @override
  String get user_tab_repos => 'Repos';

  @override
  String get user_tab_fans => 'Followers';

  @override
  String get user_tab_focus => 'Following';

  @override
  String get user_tab_star => 'Starred';

  @override
  String get user_tab_honor => 'Stars';

  @override
  String get user_dynamic_group => 'Members';

  @override
  String get user_dynamic_title => 'Activity';

  @override
  String event_group_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count activities',
      one: '$count activity',
    );
    return '$_temp0';
  }

  @override
  String event_group_expand_more(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count more',
      one: 'Show $count more',
    );
    return '$_temp0';
  }

  @override
  String get event_group_collapse => 'Collapse';

  @override
  String get user_focus => 'Unfollow';

  @override
  String get user_un_focus => 'Follow';

  @override
  String get user_focus_no_support => 'You can’t follow organizations.';

  @override
  String get user_create_at => 'Joined ';

  @override
  String get user_orgs_title => 'Organization';

  @override
  String get user_pinned_title => 'Pinned';

  @override
  String get user_status_busy_label => 'Busy';

  @override
  String get user_sponsors_title => 'Sponsors';

  @override
  String user_sponsors_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sponsors',
      one: '$count sponsor',
    );
    return '$_temp0';
  }

  @override
  String user_contributions_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contributions',
      one: '$count contribution',
    );
    return '$_temp0';
  }

  @override
  String get user_contributions_none => 'No contributions';

  @override
  String get repos_tab_readme => 'README';

  @override
  String get repos_tab_info => 'Info';

  @override
  String get repos_tab_file => 'Files';

  @override
  String get repos_tab_issue => 'Issue';

  @override
  String get repos_tab_activity => 'Activity';

  @override
  String get repos_tab_commits => 'Commits';

  @override
  String get repos_tab_issue_all => 'All';

  @override
  String get repos_tab_issue_open => 'Open';

  @override
  String get repos_tab_issue_closed => 'Closed';

  @override
  String get repos_tab_discussion => 'Discussion';

  @override
  String get discussion_list_disabled =>
      'Discussions are not enabled for this repository.';

  @override
  String get discussion_create => 'New discussion';

  @override
  String get discussion_body_tip =>
      'Write your discussion body (Markdown supported)';

  @override
  String get discussion_category => 'Choose a category';

  @override
  String get discussion_create_failed =>
      'Failed to create discussion, please try again.';

  @override
  String get discussion_create_no_category =>
      'This repository has no discussion categories available.';

  @override
  String get discussion_create_success => 'Discussion created';

  @override
  String get discussion_reply => 'Reply';

  @override
  String get discussion_reply_hint => 'Write your reply (Markdown supported)';

  @override
  String get discussion_reply_failed =>
      'Failed to post reply, please try again.';

  @override
  String get discussion_answered_badge => 'Answered';

  @override
  String get discussion_author_ghost => 'ghost';

  @override
  String get discussion_load_failed => 'Failed to load discussion';

  @override
  String get discussion_not_found => 'Discussion not found';

  @override
  String get discussion_retry => 'Retry';

  @override
  String get discussion_empty_body => 'This discussion has no body';

  @override
  String get discussion_skeleton_notice =>
      'Comments, voting and mark-as-answer will be added in follow-up subtasks (roadmap §3.1).';

  @override
  String discussion_comments_count(int count) {
    return '$count comments';
  }

  @override
  String get repos_issue_filter => 'Filter';

  @override
  String get repos_issue_filter_title => 'Filter & Sort';

  @override
  String get repos_issue_filter_sort => 'Sort by';

  @override
  String get repos_issue_filter_sort_created => 'Newest';

  @override
  String get repos_issue_filter_sort_updated => 'Recently updated';

  @override
  String get repos_issue_filter_sort_comments => 'Most commented';

  @override
  String get repos_issue_filter_direction => 'Direction';

  @override
  String get repos_issue_filter_direction_asc => 'Ascending';

  @override
  String get repos_issue_filter_direction_desc => 'Descending';

  @override
  String get repos_issue_filter_labels => 'Labels';

  @override
  String get repos_issue_filter_labels_loading => 'Loading…';

  @override
  String get repos_issue_filter_labels_empty => 'No labels on this repository';

  @override
  String get repos_issue_filter_apply => 'Apply';

  @override
  String get repos_issue_filter_clear => 'Clear';

  @override
  String get repos_option_release => 'Release';

  @override
  String get repos_option_branch => 'Branch';

  @override
  String get repos_fork_at => 'Fork at ';

  @override
  String get repos_create_at => 'Create at ';

  @override
  String get repos_last_commit => 'Last commit at ';

  @override
  String get repos_all_issue_count => 'All Issue: ';

  @override
  String get repos_open_issue_count => 'Open Issue: ';

  @override
  String get repos_close_issue_count => 'Close Issue: ';

  @override
  String get repos_issue_search => 'Search';

  @override
  String get repos_no_support_issue => 'Not Support Issue';

  @override
  String get issue_reply => 'Reply';

  @override
  String get issue_edit => 'Edit';

  @override
  String get issue_open => 'Open';

  @override
  String get issue_close => 'Close';

  @override
  String get issue_lock => 'Lock';

  @override
  String get issue_unlock => 'Unlock';

  @override
  String get issue_reply_issue => 'Reply Issue';

  @override
  String get issue_commit_issue => 'Commit Issue';

  @override
  String get issue_edit_issue => 'Edit Issue';

  @override
  String get issue_edit_issue_commit => 'Edit Reply';

  @override
  String get issue_edit_issue_edit_commit => 'Edit';

  @override
  String get issue_edit_issue_delete_commit => 'Delete';

  @override
  String get issue_edit_issue_copy_commit => 'Copy';

  @override
  String get issue_edit_issue_content_not_be_null => 'Content cannot be empty';

  @override
  String get issue_edit_issue_title_not_be_null => 'Title cannot be empty';

  @override
  String get issue_edit_issue_title_tip => 'Please input title';

  @override
  String get issue_edit_issue_content_tip => 'Please input content';

  @override
  String get notify_title => 'Notify';

  @override
  String get notify_tab_all => 'All';

  @override
  String get notify_tab_part => 'Part';

  @override
  String get notify_tab_unread => 'Unread';

  @override
  String get notify_unread => 'Unread';

  @override
  String get notify_readed => 'Read';

  @override
  String get notify_status => 'Status';

  @override
  String get notify_type => 'Type';

  @override
  String notify_unsupported_type(String type) {
    return 'Unsupported notification type: $type, opened in browser';
  }

  @override
  String get notify_archive => 'Archive';

  @override
  String get notify_subscribe => 'Subscribe';

  @override
  String get notify_unsubscribe => 'Unsubscribe';

  @override
  String get notify_read_failed => 'Failed to mark as read, please try again';

  @override
  String get notify_archive_failed => 'Failed to archive, please try again';

  @override
  String get notify_subscribe_failed =>
      'Subscription action failed, please try again';

  @override
  String get notify_subscribe_success => 'Subscribed to this thread';

  @override
  String get notify_unsubscribe_success => 'Unsubscribed from this thread';

  @override
  String get notify_archive_success => 'Archived';

  @override
  String get notify_reason => 'Reason';

  @override
  String get notify_reason_approval_requested => 'Approval requested';

  @override
  String get notify_reason_assign => 'Assigned to you';

  @override
  String get notify_reason_author => 'You authored';

  @override
  String get notify_reason_ci_activity => 'Actions run finished';

  @override
  String get notify_reason_comment => 'You commented';

  @override
  String get notify_reason_invitation => 'Repo invitation accepted';

  @override
  String get notify_reason_manual => 'You subscribed';

  @override
  String get notify_reason_member_feature_requested =>
      'Member feature requested';

  @override
  String get notify_reason_mention => '@mentioned you';

  @override
  String get notify_reason_review_requested => 'Review requested';

  @override
  String get notify_reason_security_advisory_credit =>
      'Security advisory credit';

  @override
  String get notify_reason_security_alert => 'Security alert';

  @override
  String get notify_reason_state_change => 'You changed state';

  @override
  String get notify_reason_subscribed => 'You watch this repo';

  @override
  String get notify_reason_team_mention => 'Your team was mentioned';

  @override
  String get notify_filter_repo => 'Filter by repo';

  @override
  String get notify_filter_repo_all => 'All repos';

  @override
  String get notify_filter_repo_empty_hint => 'No notifications for this repo';

  @override
  String get notify_filter_reason => 'Filter by reason';

  @override
  String get notify_filter_reason_all => 'All reasons';

  @override
  String get notify_filter_reason_empty_hint =>
      'No notifications for this reason';

  @override
  String get search_title => 'Search';

  @override
  String get search_tab_repos => 'Repository';

  @override
  String get search_tab_user => 'User';

  @override
  String get search_tab_issue => 'Issue';

  @override
  String get search_tab_code => 'Code';

  @override
  String get release_tab_release => 'Release';

  @override
  String get release_tab_tag => 'Tag';

  @override
  String get user_profile_name => 'Name';

  @override
  String get user_profile_email => 'Email';

  @override
  String get user_profile_link => 'Link';

  @override
  String get user_profile_org => 'Company';

  @override
  String get user_profile_location => 'Location';

  @override
  String get user_profile_info => 'Info';

  @override
  String get search_type => 'Type';

  @override
  String get search_sort => 'Sort';

  @override
  String get search_language => 'Language';

  @override
  String get search_filter_type_best_match => 'Best match';

  @override
  String get search_filter_type_stars => 'Stars';

  @override
  String get search_filter_type_forks => 'Forks';

  @override
  String get search_filter_type_updated => 'Recently updated';

  @override
  String get search_sort_desc => 'Descending';

  @override
  String get search_sort_asc => 'Ascending';

  @override
  String get search_history_title => 'Search history';

  @override
  String get search_history_empty_hint => 'Type a keyword to start searching';

  @override
  String get search_history_clear => 'Clear';

  @override
  String get search_history_clear_confirm => 'Clear search history?';

  @override
  String get feed_back_tip =>
      'Your feedback will be sent to Github as a public issue';

  @override
  String get issue_badge_bot => 'bot';

  @override
  String get issue_badge_edited => 'edited';

  @override
  String get issue_comment_minimized => 'This comment has been minimized';

  @override
  String get issue_reactions_add_tooltip => 'Add reaction';

  @override
  String get issue_reaction_failed => 'Reaction failed';

  @override
  String get issue_reaction_remove_failed => 'Failed to remove reaction';

  @override
  String get issue_assoc_owner => 'Owner';

  @override
  String get issue_assoc_member => 'Member';

  @override
  String get issue_assoc_collaborator => 'Collaborator';

  @override
  String get issue_assoc_contributor => 'Contributor';

  @override
  String get issue_assoc_first_time_contributor => 'First-time contributor';

  @override
  String get issue_assoc_first_timer => 'First-timer';

  @override
  String get issue_assoc_mannequin => 'Mannequin';

  @override
  String issue_timeline_labeled(String actor, String label) {
    return '$actor added the label $label';
  }

  @override
  String issue_timeline_unlabeled(String actor, String label) {
    return '$actor removed the label $label';
  }

  @override
  String issue_timeline_assigned(String actor, String assignee) {
    return '$actor assigned $assignee';
  }

  @override
  String issue_timeline_unassigned(String actor, String assignee) {
    return '$actor unassigned $assignee';
  }

  @override
  String issue_timeline_milestoned(String actor, String milestone) {
    return '$actor added this to the $milestone milestone';
  }

  @override
  String issue_timeline_demilestoned(String actor, String milestone) {
    return '$actor removed this from the $milestone milestone';
  }

  @override
  String issue_timeline_renamed(String actor, String from, String to) {
    return '$actor changed the title from $from to $to';
  }

  @override
  String issue_timeline_closed(String actor) {
    return '$actor closed this';
  }

  @override
  String issue_timeline_reopened(String actor) {
    return '$actor reopened this';
  }

  @override
  String issue_timeline_locked(String actor) {
    return '$actor locked this conversation';
  }

  @override
  String issue_timeline_unlocked(String actor) {
    return '$actor unlocked this conversation';
  }

  @override
  String issue_timeline_pinned(String actor) {
    return '$actor pinned this';
  }

  @override
  String issue_timeline_unpinned(String actor) {
    return '$actor unpinned this';
  }

  @override
  String issue_timeline_merged(String actor) {
    return '$actor merged this';
  }

  @override
  String issue_timeline_referenced(String actor) {
    return '$actor referenced this';
  }

  @override
  String issue_timeline_cross_referenced(String actor) {
    return '$actor mentioned this from another issue';
  }

  @override
  String issue_timeline_mentioned(String actor) {
    return '$actor was mentioned';
  }

  @override
  String issue_timeline_subscribed(String actor) {
    return '$actor subscribed';
  }

  @override
  String issue_timeline_unsubscribed(String actor) {
    return '$actor unsubscribed';
  }

  @override
  String issue_timeline_generic(String actor, String event) {
    return '$actor $event';
  }

  @override
  String get pr_state_merged => 'merged';

  @override
  String get pr_state_draft => 'draft';

  @override
  String get pr_review_requested => 'Review requested:';

  @override
  String pr_files_changed(int count) {
    return '$count files changed';
  }

  @override
  String pr_commits(int count) {
    return '$count commits';
  }

  @override
  String pr_timeline_reviewed_approved(String actor) {
    return '$actor approved these changes';
  }

  @override
  String pr_timeline_reviewed_changes_requested(String actor) {
    return '$actor requested changes';
  }

  @override
  String pr_timeline_reviewed_commented(String actor) {
    return '$actor reviewed';
  }

  @override
  String pr_timeline_reviewed_dismissed(String actor) {
    return '$actor dismissed a review';
  }

  @override
  String pr_timeline_review_requested(String actor, String reviewer) {
    return '$actor requested a review from $reviewer';
  }

  @override
  String pr_timeline_review_request_removed(String actor, String reviewer) {
    return '$actor removed the review request from $reviewer';
  }

  @override
  String pr_timeline_ready_for_review(String actor) {
    return '$actor marked this pull request as ready for review';
  }

  @override
  String pr_timeline_convert_to_draft(String actor) {
    return '$actor marked this pull request as draft';
  }

  @override
  String pr_timeline_head_ref_force_pushed(String actor) {
    return '$actor force-pushed the head branch';
  }

  @override
  String pr_timeline_base_ref_force_pushed(String actor) {
    return '$actor force-pushed the base branch';
  }

  @override
  String pr_timeline_head_ref_deleted(String actor) {
    return '$actor deleted the head branch';
  }

  @override
  String pr_timeline_head_ref_restored(String actor) {
    return '$actor restored the head branch';
  }

  @override
  String pr_timeline_base_ref_changed(String actor) {
    return '$actor changed the base branch';
  }

  @override
  String pr_timeline_auto_merge_enabled(String actor) {
    return '$actor enabled auto-merge';
  }

  @override
  String pr_timeline_auto_merge_disabled(String actor) {
    return '$actor disabled auto-merge';
  }

  @override
  String pr_timeline_committed(String actor, String shortSha, String message) {
    return '$actor committed $shortSha — $message';
  }

  @override
  String pr_timeline_committed_no_message(String actor, String shortSha) {
    return '$actor committed $shortSha';
  }

  @override
  String pr_timeline_copilot_work_started(String actor) {
    return '$actor started working on this PR';
  }

  @override
  String pr_timeline_copilot_work_finished(String actor) {
    return '$actor finished working on this PR';
  }

  @override
  String pr_timeline_added_to_merge_queue(String actor) {
    return '$actor added this pull request to the merge queue';
  }

  @override
  String pr_timeline_removed_from_merge_queue(String actor) {
    return '$actor removed this pull request from the merge queue';
  }

  @override
  String issue_timeline_added_to_project(String actor) {
    return '$actor added this to a project';
  }

  @override
  String issue_timeline_project_status_changed(String actor) {
    return '$actor changed the project status';
  }

  @override
  String issue_timeline_issue_type_added(String actor) {
    return '$actor set the issue type';
  }

  @override
  String event_dynamic_commit_comment(String repo) {
    return 'Commit comment at $repo';
  }

  @override
  String event_dynamic_create_repository(String repo) {
    return 'Created repository $repo';
  }

  @override
  String event_dynamic_create_ref(String refType, String ref, String repo) {
    return 'Created $refType $ref at $repo';
  }

  @override
  String event_dynamic_delete_ref(String refType, String ref, String repo) {
    return 'Deleted $refType $ref at $repo';
  }

  @override
  String event_dynamic_fork_full(String fromRepo, String forker) {
    return 'Forked $fromRepo to $forker/$fromRepo';
  }

  @override
  String event_dynamic_fork_repo(String repo) {
    return 'Forked $repo';
  }

  @override
  String get event_dynamic_fork_generic => 'Forked a repository';

  @override
  String event_dynamic_gollum(String actor) {
    return '$actor edited a wiki page';
  }

  @override
  String event_dynamic_installation(String action) {
    return '$action a GitHub App';
  }

  @override
  String event_dynamic_installation_repos(String action) {
    return '$action repository from an installation';
  }

  @override
  String event_dynamic_issue_comment(
    String action,
    String number,
    String repo,
  ) {
    return '$action comment on issue #$number in $repo';
  }

  @override
  String event_dynamic_issue(String action, String number, String repo) {
    return '$action issue #$number in $repo';
  }

  @override
  String event_dynamic_marketplace(String action) {
    return '$action marketplace plan';
  }

  @override
  String event_dynamic_member(String action, String repo) {
    return '$action member to $repo';
  }

  @override
  String event_dynamic_org_block(String action) {
    return '$action a user';
  }

  @override
  String event_dynamic_project_card(String action) {
    return '$action a project card';
  }

  @override
  String event_dynamic_project_column(String action) {
    return '$action a project column';
  }

  @override
  String event_dynamic_project(String action) {
    return '$action a project';
  }

  @override
  String event_dynamic_public(String repo) {
    return 'Made $repo public';
  }

  @override
  String event_dynamic_pull_request(String action, String repo) {
    return '$action pull request in $repo';
  }

  @override
  String event_dynamic_pull_request_review(String action, String repo) {
    return '$action pull request review at $repo';
  }

  @override
  String event_dynamic_pull_request_review_comment(String action, String repo) {
    return '$action pull request review comment at $repo';
  }

  @override
  String event_dynamic_push(String ref, String repo) {
    return 'Pushed to $ref at $repo';
  }

  @override
  String event_dynamic_release(String action, String tag, String repo) {
    return '$action release $tag at $repo';
  }

  @override
  String event_dynamic_discussion(String action, String repo) {
    return '$action a discussion at $repo';
  }

  @override
  String event_dynamic_discussion_comment(String action, String repo) {
    return '$action a discussion comment at $repo';
  }

  @override
  String event_dynamic_pull_request_review_thread(String action, String repo) {
    return '$action a PR review thread at $repo';
  }

  @override
  String get discussion_comments_empty => 'No comments yet';

  @override
  String get discussion_comments_load_more => 'Load more comments';

  @override
  String get discussion_comments_loading_more => 'Loading more comments...';

  @override
  String get discussion_comments_no_more => 'No more comments';

  @override
  String get discussion_comments_load_more_failed =>
      'Failed to load more comments, tap to retry';

  @override
  String get discussion_comment_answer_badge => 'Answer';

  @override
  String discussion_comment_replies_count(int count) {
    return '$count replies';
  }

  @override
  String get discussion_reaction_add => 'Add reaction';

  @override
  String get discussion_reaction_login_required =>
      'Please sign in to GitHub before reacting to a discussion';

  @override
  String discussion_reaction_failed(String error) {
    return 'Reaction failed and was rolled back: $error';
  }

  @override
  String discussion_reaction_a11y(String emoji, int count) {
    return '$emoji reaction, $count in total';
  }

  @override
  String get reaction_thumbs_up => 'Thumbs up';

  @override
  String get reaction_thumbs_down => 'Thumbs down';

  @override
  String get reaction_laugh => 'Laugh';

  @override
  String get reaction_hooray => 'Hooray';

  @override
  String get reaction_confused => 'Confused';

  @override
  String get reaction_heart => 'Heart';

  @override
  String get reaction_rocket => 'Rocket';

  @override
  String get reaction_eyes => 'Eyes';

  @override
  String get discussion_answered_by_author_badge => 'Answered by author';

  @override
  String get discussion_comment_bot_badge => 'Bot';

  @override
  String get discussion_comment_deleted_body => 'This comment has been deleted';

  @override
  String get discussion_release_footer_title => 'Linked release';

  @override
  String event_dynamic_sponsorship(String action) {
    return '$action a sponsorship';
  }

  @override
  String event_dynamic_watch(String action, String repo) {
    return '$action $repo';
  }

  @override
  String event_dynamic_watch_started(String repo) {
    return 'Starred $repo';
  }

  @override
  String event_dynamic_push_head(String sha) {
    return 'head: $sha';
  }

  @override
  String get event_dynamic_push_commit_fallback => 'Commit';

  @override
  String get event_action_started => 'started';

  @override
  String get event_action_opened => 'opened';

  @override
  String get event_action_edited => 'edited';

  @override
  String get event_action_closed => 'closed';

  @override
  String get event_action_reopened => 'reopened';

  @override
  String get event_action_assigned => 'assigned';

  @override
  String get event_action_unassigned => 'unassigned';

  @override
  String get event_action_labeled => 'labeled';

  @override
  String get event_action_unlabeled => 'unlabeled';

  @override
  String get event_action_created => 'created';

  @override
  String get event_action_deleted => 'deleted';

  @override
  String get event_action_review_requested => 'requested review on';

  @override
  String get event_action_review_request_removed => 'removed review request on';

  @override
  String get event_action_synchronize => 'updated';

  @override
  String get event_action_ready_for_review => 'marked ready for review';

  @override
  String get event_action_dismissed => 'dismissed';

  @override
  String get event_action_submitted => 'submitted';

  @override
  String get event_action_published => 'published';

  @override
  String get event_action_prereleased => 'prereleased';

  @override
  String get event_action_released => 'released';

  @override
  String get event_action_added => 'added';

  @override
  String get event_action_removed => 'removed';

  @override
  String get event_action_suspend => 'suspended';

  @override
  String get event_action_unsuspend => 'unsuspended';

  @override
  String get event_action_new_permissions_accepted =>
      'accepted new permissions on';

  @override
  String get event_action_purchased => 'purchased';

  @override
  String get event_action_cancelled => 'cancelled';

  @override
  String get event_action_pending_change => 'pending change on';

  @override
  String get event_action_pending_change_cancelled =>
      'cancelled pending change on';

  @override
  String get event_action_changed => 'changed';

  @override
  String get event_action_moved => 'moved';

  @override
  String get event_action_blocked => 'blocked';

  @override
  String get event_action_unblocked => 'unblocked';

  @override
  String get event_action_merged => 'merged';

  @override
  String get event_action_auto_merge_enabled => 'enabled auto-merge';

  @override
  String get event_action_auto_merge_disabled => 'disabled auto-merge';

  @override
  String get event_action_converted_to_draft => 'converted to draft';

  @override
  String get event_action_locked => 'locked';

  @override
  String get event_action_unlocked => 'unlocked';

  @override
  String get event_action_pinned => 'pinned';

  @override
  String get event_action_unpinned => 'unpinned';

  @override
  String get event_action_transferred => 'transferred';

  @override
  String get event_action_milestoned => 'milestoned';

  @override
  String get event_action_demilestoned => 'demilestoned';

  @override
  String get event_action_answered => 'marked as answered';

  @override
  String get event_action_unanswered => 'removed answer mark';

  @override
  String get event_action_category_changed => 'changed category';

  @override
  String get event_action_resolved => 'resolved';

  @override
  String get event_action_unresolved => 'unresolved';

  @override
  String get event_action_marked_as_duplicate => 'marked as duplicate';

  @override
  String get event_action_unmarked_as_duplicate => 'unmarked as duplicate';

  @override
  String get event_action_enqueued => 'queued for merge';

  @override
  String get event_action_dequeued => 'dequeued from merge';

  @override
  String get event_action_deployed => 'deployed';

  @override
  String get event_action_deployment_status => 'deployment status changed';

  @override
  String get event_action_updated => 'updated';

  @override
  String get event_action_withdrawn => 'withdrew';

  @override
  String get event_action_performed => 'performed';

  @override
  String get event_advisory_severity_critical => 'critical';

  @override
  String get event_advisory_severity_high => 'high';

  @override
  String get event_advisory_severity_moderate => 'moderate';

  @override
  String get event_advisory_severity_low => 'low';

  @override
  String get event_advisory_severity_unknown => 'unknown severity';

  @override
  String event_dynamic_security_advisory(
    String action,
    String ghsaId,
    String severity,
  ) {
    return '$action security advisory $ghsaId ($severity)';
  }

  @override
  String event_dynamic_security_advisory_no_id(String action, String severity) {
    return '$action a security advisory ($severity)';
  }

  @override
  String get option_pr_files => 'Files changed';

  @override
  String pr_files_title(int number) {
    return 'PR #$number files changed';
  }

  @override
  String pr_files_review_comments_count(int count) {
    return '$count review comments';
  }

  @override
  String pr_files_review_line(int line) {
    return 'Line $line';
  }

  @override
  String get pr_files_review_outdated => 'This comment is outdated';

  @override
  String get pr_files_review_thread_resolved => 'Resolved';

  @override
  String get pr_files_review_thread_unresolved => 'Unresolved';

  @override
  String get two_pane_detail_empty_title => 'Pick something on the left';

  @override
  String get two_pane_detail_empty_hint =>
      'Detail for the selected item will appear here';

  @override
  String get home_force_full_screen_detail_title => 'Force full-screen detail';

  @override
  String get home_force_full_screen_detail_subtitle =>
      'Always open details full screen. Turn this off to see the list and details side by side on large screens and unfolded displays with enough space.';
}
