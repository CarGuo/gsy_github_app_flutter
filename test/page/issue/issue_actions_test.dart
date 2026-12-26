import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/localization/l10n/app_localizations.dart';
import 'package:gsy_github_app_flutter/model/issue.dart';
import 'package:gsy_github_app_flutter/model/user.dart';
import 'package:gsy_github_app_flutter/page/issue/widget/issue_actions.dart';
import 'package:gsy_github_app_flutter/page/issue/widget/issue_header_item.dart';
import 'package:gsy_github_app_flutter/redux/gsy_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:redux/redux.dart';

void main() {
  GSYState viewer(int? id) => GSYState(userInfo: User.empty()..id = id);

  IssueHeaderViewModel header({int? authorId, bool pull = false}) {
    return IssueHeaderViewModel.fromMap(Issue.fromJson({
      'user': {'id': authorId, 'login': 'author'},
      'created_at': '2026-07-01T11:00:00Z',
      'state': 'closed',
      'locked': true,
      if (pull) 'pull_request': <String, dynamic>{},
    }));
  }

  testWidgets('本人只能编辑自己的正文或评论，切换账号后操作跟随作者身份更新', (tester) async {
    final store = Store<GSYState>(
      (_, action) => action as GSYState,
      initialState: viewer(17),
    );
    addTearDown(store.teardown);
    final actions = <String>[];
    await tester.pumpWidget(
      StoreProvider<GSYState>(
        store: store,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: IssueCommentActions(
              comment: Issue.fromJson({
                'id': 203,
                'user': {'id': 23},
              }),
              onEdit: () => actions.add('comment'),
              onCopy: (_) => actions.add('copy'),
            ),
            persistentFooterButtons: [
              IssueFooterActions(
                issue: header(authorId: 17),
                onReply: (_) => actions.add('reply'),
                onEdit: (_) => actions.add('issue'),
              ),
            ],
          ),
        ),
      ),
    );

    List<String?> labels(Type widget) => tester
        .widgetList<Text>(find.descendant(
          of: find.byType(widget),
          matching: find.byType(Text),
        ))
        .map((text) => text.data)
        .toList();

    expect(labels(IssueFooterActions), ['Reply', 'Edit']);
    expect(labels(IssueCommentActions), ['Copy']);
    await tester.tap(find.text('Edit'));
    await tester.tap(find.text('Copy'));

    store.dispatch(viewer(23));
    await tester.pumpAndSettle();
    expect(labels(IssueFooterActions), ['Reply']);
    expect(labels(IssueCommentActions), ['Edit', 'Copy']);
    await tester.tap(find.text('Reply'));
    await tester.tap(find.text('Edit'));
    expect(actions, ['issue', 'copy', 'reply', 'comment']);

    store.dispatch(viewer(null));
    await tester.pumpAndSettle();
    expect(labels(IssueFooterActions), ['Reply']);
    expect(labels(IssueCommentActions), ['Copy']);
  });

  test('PR 作者也不能编辑 PR 正文，评论仍按评论作者判断', () {
    final pr = header(authorId: 17, pull: true);
    expect(canEditIssueBody(pr, 17), isFalse);
    final comment = Issue.fromJson({
      'id': 203,
      'user': {'id': 17},
    });
    expect(canEditIssueComment(comment, 17), isTrue);
    expect(canEditIssueComment(comment..id = null, 17), isFalse);
  });

  test('缺少用户 ID 时两端同时为空也不算本人', () {
    expect(canEditIssueBody(header(), null), isFalse);
    expect(canEditIssueComment(Issue.fromJson({'id': 203}), null), isFalse);
  });

  test('历史 Issue 缺少作者和时间仍能阅读且不显示编辑', () {
    final model = IssueHeaderViewModel.fromMap(
      Issue.fromJson({'user': null, 'title': 'old issue'}),
    );
    expect(model.issueComment, 'old issue');
    expect(model.actionUser, isNull);
    expect(model.actionTime(lookupAppLocalizations(const Locale('en'))), '---');
    expect(canEditIssueBody(model, 17), isFalse);
  });
}
