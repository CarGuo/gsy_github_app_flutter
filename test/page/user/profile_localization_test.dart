import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/localization/l10n/app_localizations.dart';
import 'package:gsy_github_app_flutter/common/utils/common_utils.dart';
import 'package:gsy_github_app_flutter/model/event.dart';
import 'package:gsy_github_app_flutter/model/user.dart';
import 'package:gsy_github_app_flutter/page/user/widget/user_header.dart';
import 'package:gsy_github_app_flutter/widget/gsy_event_item.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('English relative dates agree with the count and use elapsed units', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    final now = DateTime.now().toUtc();
    String ago(Duration duration) =>
        CommonUtils.getNewsTimeStr(now.subtract(duration), l10n);

    expect(ago(const Duration(seconds: 20)), '20 seconds ago');
    expect(ago(const Duration(minutes: 2)), '2 minutes ago');
    expect(ago(const Duration(minutes: 100)), '1 hour ago');
    expect(ago(const Duration(hours: 2)), '2 hours ago');
    expect(ago(const Duration(days: 1)), '1 day ago');
    expect(ago(const Duration(days: 2)), '2 days ago');
    expect(ago(const Duration(days: -1)), 'right now');
    expect(
      ago(const Duration(days: 30)),
      CommonUtils.getDateStr(now.subtract(const Duration(days: 30))),
    );
  });

  testWidgets('English profile distinguishes followers and following', (
    tester,
  ) async {
    final user = User.empty()
      ..followers = 9
      ..following = 75;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: UserHeaderBottom(user, const Radius.circular(10)),
          ),
        ),
      ),
    );
    expect(find.text('Followers\n9', findRichText: true), findsOneWidget);
    expect(find.text('Following\n75', findRichText: true), findsOneWidget);
  });

  testWidgets('Issue timestamps follow the system and in-app language', (
    tester,
  ) async {
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.localeTestValue = const Locale('en', 'GB');
    addTearDown(dispatcher.clearLocaleTestValue);
    final event = Event.fromJson({
      'type': 'IssuesEvent',
      'actor': {'login': 'reader'},
      'repo': {'name': 'CarGuo/gsy_github_app_flutter'},
      'payload': {
        'action': 'opened',
        'issue': {'number': 949, 'title': 'Login'},
      },
      'created_at': DateTime.now()
          .toUtc()
          .subtract(const Duration(minutes: 1))
          .toIso8601String(),
    });
    final feed = Builder(
      builder: (context) => GSYEventItem(
        EventViewModel.fromEventMap(context, event),
        needImage: false,
      ),
    );

    Future<void> show(Locale? locale, String text) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: feed),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget);
    }

    await show(null, '1 minute ago');
    expect(
      find.text('opened issue #949 in CarGuo/gsy_github_app_flutter'),
      findsOneWidget,
    );
    await show(const Locale('zh'), '1 分钟前');
    await show(const Locale('ja'), '1分前');
    await show(const Locale('ko'), '1분 전');
    await show(const Locale('en'), '1 minute ago');
  });
}
