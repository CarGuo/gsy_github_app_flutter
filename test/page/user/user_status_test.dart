import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/page/user/user_status_provider.dart';
import 'package:gsy_github_app_flutter/page/user/widget/user_status.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('#950 状态表情 :smiley: 显示为 😃，右侧消息 👋 原样保留', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fetchUserStatusProvider('reader').overrideWith(
            (ref) => UserStatusViewModel.fromMap({
              'emoji': ':smiley:',
              'message': '👋',
              'indicatesLimitedAvailability': false,
            }),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: UserStatusSection(userName: 'reader')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('😃'), findsOneWidget);
    expect(find.text('👋'), findsOneWidget);
    expect(find.text(':smiley:'), findsNothing);
  });
}
