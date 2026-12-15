import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/localization/l10n/app_localizations.dart';
import 'package:gsy_github_app_flutter/common/style/legacy_material_bridge.dart';
import 'package:material_ui/material_ui.dart';
import 'package:talker_flutter/talker_flutter.dart';

void main() {
  testWidgets('在新版 MaterialApp 中复制 Talker 日志时仍能显示确认提示', (tester) async {
    final log = Talker(settings: TalkerSettings(useConsoleLogs: false));
    log.info('sample log');
    final messenger = tester.binding.defaultBinaryMessenger;
    String? copied;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = call.arguments['text'] as String;
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });

    await tester.pumpWidget(
      MaterialApp(
        builder: buildLegacyMaterialBridge,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: TalkerScreen(talker: log),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.copy));
    await tester.pumpAndSettle();
    expect(copied, contains('sample log'));
    expect(tester.takeException(), isNull);
    expect(find.text('Log item is copied in clipboard'), findsOneWidget);
  });
}
