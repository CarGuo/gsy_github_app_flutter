// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get welcomeMessage => 'Flutterへようこそ';

  @override
  String get app_name => 'GSYGithubApp';

  @override
  String get app_ok => 'OK';

  @override
  String get app_cancel => 'キャンセル';

  @override
  String get app_empty => 'データなし(oﾟ▽ﾟ)o';

  @override
  String get app_licenses => 'ライセンス';

  @override
  String get app_close => '閉じる';

  @override
  String get app_version => 'バージョン';

  @override
  String get app_back_tip => '終了しますか？';

  @override
  String get app_not_new_version => '新しいバージョンはありません。';

  @override
  String get app_version_title => 'バージョン更新';

  @override
  String get nothing_now => '何もありません';

  @override
  String get loading_text => '読み込み中···';

  @override
  String get option_web => 'ブラウザ';

  @override
  String get option_copy => 'コピー';

  @override
  String get option_share => '共有';

  @override
  String get option_web_launcher_error => 'URLエラー';

  @override
  String get option_share_title => 'GSYGitHubFlutterからの共有： ';

  @override
  String get option_share_copy_success => 'コピー成功';

  @override
  String get login_text => 'ログイン';

  @override
  String get oauth_text => 'OAuth';

  @override
  String get oauth_browser => 'ブラウザでログイン';

  @override
  String get oauth_google_hint =>
      'GitHub に「Google で続行」が表示されたら選択します。表示されない場合は別の方法で GitHub にログインしてください。';

  @override
  String get oauth_browser_failed => 'ログインページを開けません。ブラウザを確認して再試行してください。';

  @override
  String get oauth_callback_failed => 'GitHub のログインを確認できませんでした。もう一度お試しください。';

  @override
  String get login_out => 'ログアウト';

  @override
  String get login_deprecated => 'パスワード認証APIは2020年11月13日にGithubによって削除されます';

  @override
  String get token_login_text => 'Token ログイン';

  @override
  String get token_login_hint => 'Personal Access Token を貼り付け';

  @override
  String get token_login_empty => '先に Personal Access Token を入力してください';

  @override
  String get login_failed => 'ログインに失敗しました。ネットワークまたは Token を確認してください。';

  @override
  String get login_failed_auth => 'Token が無効または失効しています。新しく発行してください。';

  @override
  String get login_failed_network => 'ネットワーク接続に問題があります。接続を確認してから再度お試しください。';

  @override
  String get login_failed_unknown => 'ログインに失敗しました。しばらくしてからもう一度お試しください。';

  @override
  String get home_reply => 'フィードバック';

  @override
  String get home_change_language => '言語';

  @override
  String get home_vibration => '振動フィードバック';

  @override
  String get home_pulse => '効果音とモーション';

  @override
  String get home_pulse_prompt_title => '効果音とモーションをオンにしますか？';

  @override
  String get home_pulse_prompt_body =>
      '閲覧中は音が鳴りません。手動更新、通知の一括既読、画像の保存、スターの追加、送信などの結果を控えめな音でお知らせします。操作に失敗したときも音が鳴ります。ホームのサイドバーでいつでも変更できます。';

  @override
  String get photo_download => '画像をダウンロード';

  @override
  String get photo_download_complete => '画像を保存しました';

  @override
  String get photo_download_failed => '画像を保存できませんでした。もう一度お試しください。';

  @override
  String get home_pulse_keep_off => 'オフのまま';

  @override
  String get home_pulse_enable => 'オンにする';

  @override
  String get home_change_grey => 'グレースケール';

  @override
  String get home_about => 'について';

  @override
  String get home_check_update => '更新確認';

  @override
  String get home_history => '履歴';

  @override
  String get home_user_info => 'プロフィール';

  @override
  String get home_change_theme => 'テーマ';

  @override
  String get home_language_default => 'デフォルト';

  @override
  String get home_language_zh => '中文';

  @override
  String get home_language_en => 'English';

  @override
  String get home_language_ko => '한국어';

  @override
  String get home_language_ja => '日本語';

  @override
  String get switch_language => '言語を選択';

  @override
  String get home_theme_default => 'デフォルト';

  @override
  String get home_theme_1 => 'テーマ1';

  @override
  String get home_theme_2 => 'テーマ2';

  @override
  String get home_theme_3 => 'テーマ3';

  @override
  String get home_theme_4 => 'テーマ4';

  @override
  String get home_theme_5 => 'テーマ5';

  @override
  String get home_theme_6 => 'テーマ6';

  @override
  String get login_username_hint_text => 'ユーザー名';

  @override
  String get login_password_hint_text => 'パスワード';

  @override
  String get login_success => 'ログイン成功';

  @override
  String get network_error_401 => 'Http 401';

  @override
  String get network_error_403 => 'Http 403';

  @override
  String get network_error_404 => 'Http 404';

  @override
  String get network_error_422 =>
      'リクエストボディエラー、Github ClientIdまたはアカウント/パスワードを確認してください';

  @override
  String get network_error_timeout => 'Http タイムアウト';

  @override
  String get network_error_unknown => 'Http 不明なエラー';

  @override
  String get network_error => 'ネットワークエラー';

  @override
  String get github_refused =>
      'Github APIエラー[OSエラー: 接続拒否]。ネットワークを切り替えるか、後でもう一度お試しください';

  @override
  String get load_more_not => 'これ以上ありません';

  @override
  String get load_more_text => '読み込み中';

  @override
  String get time_just_now => 'たった今';

  @override
  String time_seconds_ago(int count) {
    return '$count秒前';
  }

  @override
  String time_minutes_ago(int count) {
    return '$count分前';
  }

  @override
  String time_hours_ago(int count) {
    return '$count時間前';
  }

  @override
  String time_days_ago(int count) {
    return '$count日前';
  }

  @override
  String get home_dynamic => 'アクティビティ';

  @override
  String get home_trend => 'トレンド';

  @override
  String get home_my => 'マイ';

  @override
  String get trend_user_title => 'ユーザートレンド';

  @override
  String get trend_user_select_country => '国を選択';

  @override
  String trend_user_auto(String country) {
    return 'アプリの言語に合わせる（$country）';
  }

  @override
  String trend_user_country(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'CN': '中国',
      'US': 'アメリカ',
      'JP': '日本',
      'KR': '韓国',
      'GB': 'イギリス',
      'IN': 'インド',
      'DE': 'ドイツ',
      'FR': 'フランス',
      'CA': 'カナダ',
      'AU': 'オーストラリア',
      'BR': 'ブラジル',
      'SG': 'シンガポール',
      'other': '$code',
    });
    return '$_temp0';
  }

  @override
  String get trend_user_retry => '読み込めませんでした。タップして再試行';

  @override
  String get trend_day => '今日';

  @override
  String get trend_week => '週間';

  @override
  String get trend_month => '月間';

  @override
  String get trend_all => 'すべて';

  @override
  String get trend_all_languages => 'すべての言語';

  @override
  String get user_tab_repos => 'リポジトリ';

  @override
  String get user_tab_fans => 'フォロワー';

  @override
  String get user_tab_focus => 'フォロー';

  @override
  String get user_tab_star => 'スター';

  @override
  String get user_tab_honor => '栄誉';

  @override
  String get user_dynamic_group => 'メンバー';

  @override
  String get user_dynamic_title => 'アクティビティ';

  @override
  String event_group_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のアクティビティ',
    );
    return '$_temp0';
  }

  @override
  String event_group_expand_more(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '残り $count 件を表示',
    );
    return '$_temp0';
  }

  @override
  String get event_group_collapse => '折りたたむ';

  @override
  String get user_focus => 'フォロー中';

  @override
  String get user_un_focus => 'フォローする';

  @override
  String get user_focus_no_support => 'サポートされていません。';

  @override
  String get user_create_at => '作成日：';

  @override
  String get user_orgs_title => '組織';

  @override
  String get user_pinned_title => 'ピン留めリポジトリ';

  @override
  String get user_status_busy_label => '取り込み中';

  @override
  String get user_sponsors_title => 'スポンサー';

  @override
  String user_sponsors_count(int count) {
    return '$count 人';
  }

  @override
  String user_contributions_count(int count) {
    return '$count 件のコントリビューション';
  }

  @override
  String get user_contributions_none => 'コントリビューションなし';

  @override
  String get repos_tab_readme => 'README';

  @override
  String get repos_tab_info => '情報';

  @override
  String get repos_tab_file => 'ファイル';

  @override
  String get repos_tab_issue => 'Issue';

  @override
  String get repos_tab_activity => 'アクティビティ';

  @override
  String get repos_tab_commits => 'コミット';

  @override
  String get repos_tab_issue_all => 'すべて';

  @override
  String get repos_tab_issue_open => 'オープン';

  @override
  String get repos_tab_issue_closed => 'クローズ';

  @override
  String get repos_tab_discussion => 'ディスカッション';

  @override
  String get discussion_list_disabled => 'このリポジトリではディスカッションが有効になっていません。';

  @override
  String get discussion_create => 'ディスカッションを作成';

  @override
  String get discussion_body_tip => '本文を入力してください（Markdown 対応）';

  @override
  String get discussion_category => 'カテゴリーを選択';

  @override
  String get discussion_create_failed => 'ディスカッションの作成に失敗しました。もう一度お試しください。';

  @override
  String get discussion_create_no_category =>
      'このリポジトリには利用可能なディスカッションカテゴリーがありません。';

  @override
  String get discussion_create_success => 'ディスカッションを作成しました';

  @override
  String get discussion_reply => '返信';

  @override
  String get discussion_reply_hint => '返信を入力（Markdown 対応）';

  @override
  String get discussion_reply_failed => '返信の投稿に失敗しました。しばらくしてからもう一度お試しください。';

  @override
  String get discussion_answered_badge => '回答済み';

  @override
  String get discussion_author_ghost => 'ゴースト';

  @override
  String get discussion_load_failed => 'Discussion の読み込みに失敗しました';

  @override
  String get discussion_not_found => 'Discussion が見つかりません';

  @override
  String get discussion_retry => '再試行';

  @override
  String get discussion_empty_body => 'この Discussion に本文はありません';

  @override
  String get discussion_skeleton_notice =>
      'コメント / 投票 / 回答マークなどのインタラクションは後続のサブタスクで対応します（roadmap §3.1）。';

  @override
  String discussion_comments_count(int count) {
    return '$count 件のコメント';
  }

  @override
  String get repos_issue_filter => '絞り込み';

  @override
  String get repos_issue_filter_title => '絞り込みと並び順';

  @override
  String get repos_issue_filter_sort => '並び順';

  @override
  String get repos_issue_filter_sort_created => '作成日時';

  @override
  String get repos_issue_filter_sort_updated => '更新日時';

  @override
  String get repos_issue_filter_sort_comments => 'コメント数';

  @override
  String get repos_issue_filter_direction => '順序';

  @override
  String get repos_issue_filter_direction_asc => '昇順';

  @override
  String get repos_issue_filter_direction_desc => '降順';

  @override
  String get repos_issue_filter_labels => 'ラベル';

  @override
  String get repos_issue_filter_labels_loading => '読み込み中…';

  @override
  String get repos_issue_filter_labels_empty => 'このリポジトリにはラベルがありません';

  @override
  String get repos_issue_filter_apply => '適用';

  @override
  String get repos_issue_filter_clear => 'クリア';

  @override
  String get repos_option_release => 'リリース';

  @override
  String get repos_option_branch => 'ブランチ';

  @override
  String get repos_fork_at => 'フォーク日 ';

  @override
  String get repos_create_at => '作成日 ';

  @override
  String get repos_last_commit => '最終コミット日 ';

  @override
  String get repos_all_issue_count => '全Issue：';

  @override
  String get repos_open_issue_count => 'オープンIssue：';

  @override
  String get repos_close_issue_count => 'クローズIssue：';

  @override
  String get repos_issue_search => '検索';

  @override
  String get repos_no_support_issue => 'Issueはサポートされていません';

  @override
  String get issue_reply => '返信';

  @override
  String get issue_edit => '編集';

  @override
  String get issue_open => 'オープン';

  @override
  String get issue_close => 'クローズ';

  @override
  String get issue_lock => 'ロック';

  @override
  String get issue_unlock => 'アンロック';

  @override
  String get issue_reply_issue => 'Issueに返信';

  @override
  String get issue_commit_issue => 'Issueをコミット';

  @override
  String get issue_edit_issue => 'Issueを編集';

  @override
  String get issue_edit_issue_commit => '返信を編集';

  @override
  String get issue_edit_issue_edit_commit => '編集';

  @override
  String get issue_edit_issue_delete_commit => '削除';

  @override
  String get issue_edit_issue_copy_commit => 'コピー';

  @override
  String get issue_edit_issue_content_not_be_null => '内容を入力してください';

  @override
  String get issue_edit_issue_title_not_be_null => 'タイトルを入力してください';

  @override
  String get issue_edit_issue_title_tip => 'タイトルを入力してください';

  @override
  String get issue_edit_issue_content_tip => '内容を入力してください';

  @override
  String get notify_title => '通知';

  @override
  String get notify_tab_all => 'すべて';

  @override
  String get notify_tab_part => '一部';

  @override
  String get notify_tab_unread => '未読';

  @override
  String get notify_unread => '未読';

  @override
  String get notify_readed => '既読';

  @override
  String get notify_status => 'ステータス';

  @override
  String get notify_type => 'タイプ';

  @override
  String notify_unsupported_type(String type) {
    return '未対応の通知タイプ：$type、ブラウザで開きました';
  }

  @override
  String get notify_archive => 'アーカイブ';

  @override
  String get notify_subscribe => '購読';

  @override
  String get notify_unsubscribe => '購読解除';

  @override
  String get notify_read_failed => '既読への設定に失敗しました。もう一度お試しください';

  @override
  String get notify_archive_failed => 'アーカイブに失敗しました。もう一度お試しください';

  @override
  String get notify_subscribe_failed => '購読の操作に失敗しました。もう一度お試しください';

  @override
  String get notify_subscribe_success => 'このスレッドを購読しました';

  @override
  String get notify_unsubscribe_success => 'このスレッドの購読を解除しました';

  @override
  String get notify_archive_success => 'アーカイブしました';

  @override
  String get notify_reason => '理由';

  @override
  String get notify_reason_approval_requested => 'デプロイの承認依頼';

  @override
  String get notify_reason_assign => 'あなたに割り当て';

  @override
  String get notify_reason_author => 'あなたが作成';

  @override
  String get notify_reason_ci_activity => 'Actions 実行完了';

  @override
  String get notify_reason_comment => 'あなたがコメント';

  @override
  String get notify_reason_invitation => 'コラボ招待を承諾';

  @override
  String get notify_reason_manual => 'あなたが購読';

  @override
  String get notify_reason_member_feature_requested => 'メンバー機能リクエスト';

  @override
  String get notify_reason_mention => '@メンション';

  @override
  String get notify_reason_review_requested => 'レビュー依頼';

  @override
  String get notify_reason_security_advisory_credit => 'セキュリティ勧告への貢献';

  @override
  String get notify_reason_security_alert => 'セキュリティ警告';

  @override
  String get notify_reason_state_change => '状態を変更';

  @override
  String get notify_reason_subscribed => 'リポジトリを Watch';

  @override
  String get notify_reason_team_mention => 'チームがメンション';

  @override
  String get notify_filter_repo => 'リポジトリで絞り込み';

  @override
  String get notify_filter_repo_all => 'すべてのリポジトリ';

  @override
  String get notify_filter_repo_empty_hint => 'このリポジトリの通知はありません';

  @override
  String get notify_filter_reason => '理由で絞り込み';

  @override
  String get notify_filter_reason_all => 'すべての理由';

  @override
  String get notify_filter_reason_empty_hint => 'この理由の通知はありません';

  @override
  String get search_title => '検索';

  @override
  String get search_tab_repos => 'リポジトリ';

  @override
  String get search_tab_user => 'ユーザー';

  @override
  String get search_tab_issue => 'Issue';

  @override
  String get search_tab_code => 'コード';

  @override
  String get release_tab_release => 'リリース';

  @override
  String get release_tab_tag => 'タグ';

  @override
  String get user_profile_name => '名前';

  @override
  String get user_profile_email => 'メール';

  @override
  String get user_profile_link => 'リンク';

  @override
  String get user_profile_org => '会社';

  @override
  String get user_profile_location => '場所';

  @override
  String get user_profile_info => '情報';

  @override
  String get search_type => 'タイプ';

  @override
  String get search_sort => '並び替え';

  @override
  String get search_language => '言語';

  @override
  String get search_filter_type_best_match => '最適一致';

  @override
  String get search_filter_type_stars => 'スター数';

  @override
  String get search_filter_type_forks => 'フォーク数';

  @override
  String get search_filter_type_updated => '最近更新';

  @override
  String get search_sort_desc => '降順';

  @override
  String get search_sort_asc => '昇順';

  @override
  String get search_history_title => '検索履歴';

  @override
  String get search_history_empty_hint => 'キーワードを入力して検索を開始';

  @override
  String get search_history_clear => 'クリア';

  @override
  String get search_history_clear_confirm => '検索履歴をクリアしますか？';

  @override
  String get feed_back_tip => 'あなたのフィードバックは公開IssueとしてGitHubに送信されます';

  @override
  String get issue_badge_bot => 'ボット';

  @override
  String get issue_badge_edited => '編集済み';

  @override
  String get issue_comment_minimized => 'このコメントは折りたたまれています';

  @override
  String get issue_reactions_add_tooltip => 'リアクションを追加';

  @override
  String get issue_reaction_failed => 'リアクションに失敗しました';

  @override
  String get issue_reaction_remove_failed => 'リアクションの取り消しに失敗しました';

  @override
  String get issue_assoc_owner => 'オーナー';

  @override
  String get issue_assoc_member => 'メンバー';

  @override
  String get issue_assoc_collaborator => 'コラボレーター';

  @override
  String get issue_assoc_contributor => 'コントリビューター';

  @override
  String get issue_assoc_first_time_contributor => '初回コントリビューター';

  @override
  String get issue_assoc_first_timer => '初回参加者';

  @override
  String get issue_assoc_mannequin => 'マネキン';

  @override
  String issue_timeline_labeled(String actor, String label) {
    return '$actor がラベル $label を追加しました';
  }

  @override
  String issue_timeline_unlabeled(String actor, String label) {
    return '$actor がラベル $label を削除しました';
  }

  @override
  String issue_timeline_assigned(String actor, String assignee) {
    return '$actor が $assignee をアサインしました';
  }

  @override
  String issue_timeline_unassigned(String actor, String assignee) {
    return '$actor が $assignee のアサインを解除しました';
  }

  @override
  String issue_timeline_milestoned(String actor, String milestone) {
    return '$actor がマイルストーン $milestone に追加しました';
  }

  @override
  String issue_timeline_demilestoned(String actor, String milestone) {
    return '$actor がマイルストーン $milestone から削除しました';
  }

  @override
  String issue_timeline_renamed(String actor, String from, String to) {
    return '$actor がタイトルを $from から $to に変更しました';
  }

  @override
  String issue_timeline_closed(String actor) {
    return '$actor がこの Issue を閉じました';
  }

  @override
  String issue_timeline_reopened(String actor) {
    return '$actor がこの Issue を再オープンしました';
  }

  @override
  String issue_timeline_locked(String actor) {
    return '$actor が会話をロックしました';
  }

  @override
  String issue_timeline_unlocked(String actor) {
    return '$actor が会話のロックを解除しました';
  }

  @override
  String issue_timeline_pinned(String actor) {
    return '$actor がピン留めしました';
  }

  @override
  String issue_timeline_unpinned(String actor) {
    return '$actor がピン留めを解除しました';
  }

  @override
  String issue_timeline_merged(String actor) {
    return '$actor がマージしました';
  }

  @override
  String issue_timeline_referenced(String actor) {
    return '$actor がこの Issue を参照しました';
  }

  @override
  String issue_timeline_cross_referenced(String actor) {
    return '$actor が別の Issue からこれを参照しました';
  }

  @override
  String issue_timeline_mentioned(String actor) {
    return '$actor がメンションされました';
  }

  @override
  String issue_timeline_subscribed(String actor) {
    return '$actor が購読しました';
  }

  @override
  String issue_timeline_unsubscribed(String actor) {
    return '$actor が購読を解除しました';
  }

  @override
  String issue_timeline_generic(String actor, String event) {
    return '$actor $event';
  }

  @override
  String get pr_state_merged => 'マージ済み';

  @override
  String get pr_state_draft => '下書き';

  @override
  String get pr_review_requested => 'レビュー依頼：';

  @override
  String pr_files_changed(int count) {
    return '$count 件のファイル変更';
  }

  @override
  String pr_commits(int count) {
    return '$count 件のコミット';
  }

  @override
  String pr_timeline_reviewed_approved(String actor) {
    return '$actor が変更を承認しました';
  }

  @override
  String pr_timeline_reviewed_changes_requested(String actor) {
    return '$actor が変更を要求しました';
  }

  @override
  String pr_timeline_reviewed_commented(String actor) {
    return '$actor がレビューしました';
  }

  @override
  String pr_timeline_reviewed_dismissed(String actor) {
    return '$actor がレビューを却下しました';
  }

  @override
  String pr_timeline_review_requested(String actor, String reviewer) {
    return '$actor が $reviewer にレビューを依頼しました';
  }

  @override
  String pr_timeline_review_request_removed(String actor, String reviewer) {
    return '$actor が $reviewer へのレビュー依頼を取り消しました';
  }

  @override
  String pr_timeline_ready_for_review(String actor) {
    return '$actor がこの PR をレビュー可能に設定しました';
  }

  @override
  String pr_timeline_convert_to_draft(String actor) {
    return '$actor がこの PR を下書きに変更しました';
  }

  @override
  String pr_timeline_head_ref_force_pushed(String actor) {
    return '$actor がヘッドブランチに強制プッシュしました';
  }

  @override
  String pr_timeline_base_ref_force_pushed(String actor) {
    return '$actor がベースブランチに強制プッシュしました';
  }

  @override
  String pr_timeline_head_ref_deleted(String actor) {
    return '$actor がヘッドブランチを削除しました';
  }

  @override
  String pr_timeline_head_ref_restored(String actor) {
    return '$actor がヘッドブランチを復元しました';
  }

  @override
  String pr_timeline_base_ref_changed(String actor) {
    return '$actor がベースブランチを変更しました';
  }

  @override
  String pr_timeline_auto_merge_enabled(String actor) {
    return '$actor が自動マージを有効にしました';
  }

  @override
  String pr_timeline_auto_merge_disabled(String actor) {
    return '$actor が自動マージを無効にしました';
  }

  @override
  String pr_timeline_committed(String actor, String shortSha, String message) {
    return '$actor が $shortSha をコミットしました — $message';
  }

  @override
  String pr_timeline_committed_no_message(String actor, String shortSha) {
    return '$actor が $shortSha をコミットしました';
  }

  @override
  String pr_timeline_copilot_work_started(String actor) {
    return '$actor がこの PR の作業を開始しました';
  }

  @override
  String pr_timeline_copilot_work_finished(String actor) {
    return '$actor がこの PR の作業を完了しました';
  }

  @override
  String pr_timeline_added_to_merge_queue(String actor) {
    return '$actor がこの PR をマージキューに追加しました';
  }

  @override
  String pr_timeline_removed_from_merge_queue(String actor) {
    return '$actor がこの PR をマージキューから削除しました';
  }

  @override
  String issue_timeline_added_to_project(String actor) {
    return '$actor がプロジェクトに追加しました';
  }

  @override
  String issue_timeline_project_status_changed(String actor) {
    return '$actor がプロジェクトのステータスを変更しました';
  }

  @override
  String issue_timeline_issue_type_added(String actor) {
    return '$actor が Issue のタイプを設定しました';
  }

  @override
  String event_dynamic_commit_comment(String repo) {
    return '$repo でコミットにコメントしました';
  }

  @override
  String event_dynamic_create_repository(String repo) {
    return 'リポジトリ $repo を作成しました';
  }

  @override
  String event_dynamic_create_ref(String refType, String ref, String repo) {
    return '$repo で $refType $ref を作成しました';
  }

  @override
  String event_dynamic_delete_ref(String refType, String ref, String repo) {
    return '$repo で $refType $ref を削除しました';
  }

  @override
  String event_dynamic_fork_full(String fromRepo, String forker) {
    return '$fromRepo を $forker/$fromRepo に fork しました';
  }

  @override
  String event_dynamic_fork_repo(String repo) {
    return '$repo を fork しました';
  }

  @override
  String get event_dynamic_fork_generic => 'リポジトリを fork しました';

  @override
  String event_dynamic_gollum(String actor) {
    return '$actor が wiki を編集しました';
  }

  @override
  String event_dynamic_installation(String action) {
    return 'GitHub App を $action しました';
  }

  @override
  String event_dynamic_installation_repos(String action) {
    return 'インストールのリポジトリを $action しました';
  }

  @override
  String event_dynamic_issue_comment(
    String action,
    String number,
    String repo,
  ) {
    return '$repo の issue #$number のコメントを $action しました';
  }

  @override
  String event_dynamic_issue(String action, String number, String repo) {
    return '$repo の issue #$number を $action しました';
  }

  @override
  String event_dynamic_marketplace(String action) {
    return 'marketplace プランを $action しました';
  }

  @override
  String event_dynamic_member(String action, String repo) {
    return '$repo のメンバーを $action しました';
  }

  @override
  String event_dynamic_org_block(String action) {
    return 'ユーザーを $action しました';
  }

  @override
  String event_dynamic_project_card(String action) {
    return 'プロジェクトカードを $action しました';
  }

  @override
  String event_dynamic_project_column(String action) {
    return 'プロジェクト列を $action しました';
  }

  @override
  String event_dynamic_project(String action) {
    return 'プロジェクトを $action しました';
  }

  @override
  String event_dynamic_public(String repo) {
    return '$repo を公開しました';
  }

  @override
  String event_dynamic_pull_request(String action, String repo) {
    return '$repo で PR を $action しました';
  }

  @override
  String event_dynamic_pull_request_review(String action, String repo) {
    return '$repo で PR review を $action しました';
  }

  @override
  String event_dynamic_pull_request_review_comment(String action, String repo) {
    return '$repo で PR review コメントを $action しました';
  }

  @override
  String event_dynamic_push(String ref, String repo) {
    return '$repo の $ref に push しました';
  }

  @override
  String event_dynamic_release(String action, String tag, String repo) {
    return '$repo で release $tag を $action しました';
  }

  @override
  String event_dynamic_discussion(String action, String repo) {
    return '$repo でディスカッションを $action しました';
  }

  @override
  String event_dynamic_discussion_comment(String action, String repo) {
    return '$repo でディスカッションコメントを $action しました';
  }

  @override
  String event_dynamic_pull_request_review_thread(String action, String repo) {
    return '$repo で PR レビュースレッドを $action しました';
  }

  @override
  String get discussion_comments_empty => 'コメントはまだありません';

  @override
  String get discussion_comments_load_more => 'さらにコメントを読み込む';

  @override
  String get discussion_comments_loading_more => 'さらにコメントを読み込み中...';

  @override
  String get discussion_comments_no_more => 'これ以上コメントはありません';

  @override
  String get discussion_comments_load_more_failed => 'コメントの読み込みに失敗しました。タップで再試行';

  @override
  String get discussion_comment_answer_badge => '回答';

  @override
  String discussion_comment_replies_count(int count) {
    return '$count 件の返信';
  }

  @override
  String get discussion_reaction_add => 'リアクションを追加';

  @override
  String get discussion_reaction_login_required =>
      'リアクションを送るには GitHub にログインしてください';

  @override
  String discussion_reaction_failed(String error) {
    return 'リアクションに失敗し、ロールバックしました：$error';
  }

  @override
  String discussion_reaction_a11y(String emoji, int count) {
    return '$emoji リアクション、合計 $count 件';
  }

  @override
  String get reaction_thumbs_up => 'いいね';

  @override
  String get reaction_thumbs_down => '低評価';

  @override
  String get reaction_laugh => '笑い';

  @override
  String get reaction_hooray => '祝う';

  @override
  String get reaction_confused => '困惑';

  @override
  String get reaction_heart => 'ハート';

  @override
  String get reaction_rocket => 'ロケット';

  @override
  String get reaction_eyes => '注目';

  @override
  String get discussion_answered_by_author_badge => '作成者が回答';

  @override
  String get discussion_comment_bot_badge => 'Bot';

  @override
  String get discussion_comment_deleted_body => 'このコメントは削除されました';

  @override
  String get discussion_release_footer_title => '紐付いた Release';

  @override
  String event_dynamic_sponsorship(String action) {
    return 'スポンサーシップを $action しました';
  }

  @override
  String event_dynamic_watch(String action, String repo) {
    return '$repo を $action しました';
  }

  @override
  String event_dynamic_watch_started(String repo) {
    return '$repo をスターしました';
  }

  @override
  String event_dynamic_push_head(String sha) {
    return 'head: $sha';
  }

  @override
  String get event_dynamic_push_commit_fallback => 'コミット';

  @override
  String get event_action_started => 'スターしました';

  @override
  String get event_action_opened => 'オープン';

  @override
  String get event_action_edited => '編集';

  @override
  String get event_action_closed => 'クローズ';

  @override
  String get event_action_reopened => '再オープン';

  @override
  String get event_action_assigned => '割り当て';

  @override
  String get event_action_unassigned => '割り当て解除';

  @override
  String get event_action_labeled => 'ラベル付け';

  @override
  String get event_action_unlabeled => 'ラベル削除';

  @override
  String get event_action_created => '作成';

  @override
  String get event_action_deleted => '削除';

  @override
  String get event_action_review_requested => 'レビュー依頼';

  @override
  String get event_action_review_request_removed => 'レビュー依頼を取り消し';

  @override
  String get event_action_synchronize => '更新';

  @override
  String get event_action_ready_for_review => 'レビュー可能に変更';

  @override
  String get event_action_dismissed => '却下';

  @override
  String get event_action_submitted => '提出';

  @override
  String get event_action_published => '公開';

  @override
  String get event_action_prereleased => 'プレリリース';

  @override
  String get event_action_released => 'リリース';

  @override
  String get event_action_added => '追加';

  @override
  String get event_action_removed => '削除';

  @override
  String get event_action_suspend => '停止';

  @override
  String get event_action_unsuspend => '再開';

  @override
  String get event_action_new_permissions_accepted => '新しい権限を承認';

  @override
  String get event_action_purchased => '購入';

  @override
  String get event_action_cancelled => 'キャンセル';

  @override
  String get event_action_pending_change => '変更待ち';

  @override
  String get event_action_pending_change_cancelled => '変更待ちをキャンセル';

  @override
  String get event_action_changed => '変更';

  @override
  String get event_action_moved => '移動';

  @override
  String get event_action_blocked => 'ブロック';

  @override
  String get event_action_unblocked => 'ブロック解除';

  @override
  String get event_action_merged => 'マージ';

  @override
  String get event_action_auto_merge_enabled => '自動マージを有効化';

  @override
  String get event_action_auto_merge_disabled => '自動マージを無効化';

  @override
  String get event_action_converted_to_draft => 'ドラフトに変換';

  @override
  String get event_action_locked => 'ロック';

  @override
  String get event_action_unlocked => 'ロック解除';

  @override
  String get event_action_pinned => 'ピン留め';

  @override
  String get event_action_unpinned => 'ピン留め解除';

  @override
  String get event_action_transferred => '転送';

  @override
  String get event_action_milestoned => 'マイルストーン設定';

  @override
  String get event_action_demilestoned => 'マイルストーン解除';

  @override
  String get event_action_answered => '回答としてマーク';

  @override
  String get event_action_unanswered => '回答マーク解除';

  @override
  String get event_action_category_changed => 'カテゴリ変更';

  @override
  String get event_action_resolved => '解決済みにマーク';

  @override
  String get event_action_unresolved => '解決済みを取り消し';

  @override
  String get event_action_marked_as_duplicate => '重複としてマーク';

  @override
  String get event_action_unmarked_as_duplicate => '重複マークを取り消し';

  @override
  String get event_action_enqueued => 'マージキューに追加';

  @override
  String get event_action_dequeued => 'マージキューから削除';

  @override
  String get event_action_deployed => 'デプロイ済み';

  @override
  String get event_action_deployment_status => 'デプロイ状態変更';

  @override
  String get event_action_updated => '更新';

  @override
  String get event_action_withdrawn => '撤回';

  @override
  String get event_action_performed => '実行';

  @override
  String get event_advisory_severity_critical => '重大';

  @override
  String get event_advisory_severity_high => '高';

  @override
  String get event_advisory_severity_moderate => '中';

  @override
  String get event_advisory_severity_low => '低';

  @override
  String get event_advisory_severity_unknown => '不明';

  @override
  String event_dynamic_security_advisory(
    String action,
    String ghsaId,
    String severity,
  ) {
    return 'セキュリティ勧告 $ghsaId（$severity）を$action';
  }

  @override
  String event_dynamic_security_advisory_no_id(String action, String severity) {
    return 'セキュリティ勧告（$severity）を$action';
  }

  @override
  String get option_pr_files => '変更ファイル';

  @override
  String pr_files_title(int number) {
    return 'PR #$number の変更ファイル';
  }

  @override
  String pr_files_review_comments_count(int count) {
    return 'レビューコメント $count 件';
  }

  @override
  String pr_files_review_line(int line) {
    return '$line 行目';
  }

  @override
  String get pr_files_review_outdated => 'このコメントは古くなっています';

  @override
  String get pr_files_review_thread_resolved => '解決済み';

  @override
  String get pr_files_review_thread_unresolved => '未解決';

  @override
  String get two_pane_detail_empty_title => '左のリストから項目を選択';

  @override
  String get two_pane_detail_empty_hint => '選択した項目の詳細がここに表示されます';

  @override
  String get home_force_full_screen_detail_title => '詳細を常に全画面で開く';

  @override
  String get home_force_full_screen_detail_subtitle =>
      '詳細を常に全画面で開きます。オフにすると、十分な幅のある大画面や折りたたみ端末の内側画面で一覧と詳細を並べて表示します。';
}
