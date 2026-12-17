import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/localization/l10n/app_localizations.dart';
import 'package:gsy_github_app_flutter/model/issue.dart';
import 'package:gsy_github_app_flutter/page/issue/widget/issue_item.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('窄屏英文 Issue 卡片同时显示作者身份、机器人、编辑标记和相对时间', (tester) async {
    final created = DateTime.now().toUtc().subtract(
      const Duration(minutes: 17),
    );
    final item = IssueItemViewModel.fromMap(
      Issue.fromJson({
        'user': {'login': 'automation[bot]', 'type': 'Bot'},
        'author_association': 'CONTRIBUTOR',
        'created_at': created.toIso8601String(),
        'updated_at': created.add(const Duration(minutes: 1)).toIso8601String(),
        'title': 'Update dependencies',
        'repository_url': 'https://api.github.com/repos/example/project',
        'state': 'open',
        'number': 1,
        'comments': 0,
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SizedBox(width: 360, child: IssueItem(item))),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final bounds = tester.getRect(find.byType(IssueItem));
    for (final label in [
      'automation[bot]',
      'Contributor',
      'bot',
      '· edited',
      '17 minutes ago',
    ]) {
      final text = find.text(label);
      expect(text, findsOneWidget);
      expect(tester.getRect(text).right, lessThanOrEqualTo(bounds.right));
    }
  });
}
