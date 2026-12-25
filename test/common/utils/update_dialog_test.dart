import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/localization/l10n/app_localizations.dart';
import 'package:gsy_github_app_flutter/common/utils/common_utils.dart';
import 'package:material_ui/material_ui.dart';

Future<AppLocalizations> _showUpdate(WidgetTester tester, String notes) async {
  await tester.pumpWidget(
    const MaterialApp(
      locale: Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(),
    ),
  );
  CommonUtils.showUpdateDialog(tester.element(find.byType(Scaffold)), notes);
  await tester.pumpAndSettle();
  return AppLocalizations.of(tester.element(find.byType(AlertDialog)))!;
}

void main() {
  testWidgets('长更新说明可滑至末尾，标题及操作按钮保持可见', (tester) async {
    final notes = List.generate(60, (i) => 'Change ${i + 1}').join('\n');
    final l10n = await _showUpdate(tester, notes);

    final title = find.text(l10n.app_version_title);
    final cancel = find.text(l10n.app_cancel);
    final ok = find.text(l10n.app_ok);
    final initialTitle = tester.getRect(title);
    final initialCancel = tester.getRect(cancel);
    final initialOk = tester.getRect(ok);
    final body = find.byType(Scrollable);
    expect(body, findsOneWidget);
    final position = tester.state<ScrollableState>(body).position;
    expect(position.maxScrollExtent, greaterThan(0));
    await tester.drag(body, Offset(0, -position.maxScrollExtent - 50));
    await tester.pumpAndSettle();

    expect(position.extentAfter, 0);
    expect(
      tester.getRect(find.text(notes)).bottom,
      tester.getRect(body).bottom,
    );
    expect(tester.getRect(title), initialTitle);
    expect(tester.getRect(cancel), initialCancel);
    expect(tester.getRect(ok), initialOk);
    expect(ok.hitTestable(), findsOneWidget);
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('短更新说明按正文高度展示，无额外滚动空间', (tester) async {
    const notes = 'Bug fixes';
    await _showUpdate(tester, notes);
    expect(
      tester.getSize(find.byType(Scrollable)).height,
      tester.getSize(find.text(notes)).height,
    );
  });
}
