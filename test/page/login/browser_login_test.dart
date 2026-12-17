import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/localization/l10n/app_localizations.dart';
import 'package:gsy_github_app_flutter/page/login/login_page.dart';
import 'package:gsy_github_app_flutter/redux/gsy_state.dart';
import 'package:gsy_github_app_flutter/redux/login_redux.dart';
import 'package:material_ui/material_ui.dart';
import 'package:redux/redux.dart';

void main() {
  const channel = MethodChannel('flutter_web_auth_2');

  testWidgets('#949 Guest can cancel, retry and authorize in the browser', (
    tester,
  ) async {
    final actions = <Object>[];
    final store = Store<GSYState>((state, action) {
      actions.add(action);
      return state;
    }, initialState: GSYState());
    addTearDown(store.teardown);

    final calls = <MethodCall>[];
    final first = Completer<String>();
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (calls.length == 1) return first.future;
      final uri = Uri.parse(call.arguments['url'] as String);
      return Uri.parse('gsygithubapp://authed')
          .replace(
            queryParameters: {
              'state': uri.queryParameters['state'],
              'code': 'fixture',
            },
          )
          .toString();
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(
      ProviderScope(
        child: StoreProvider<GSYState>(
          store: store,
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: LoginPage(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Token Login'), findsOneWidget);
    expect(find.text('OAuth'), findsOneWidget);
    expect(find.textContaining('Continue with Google'), findsOneWidget);

    final button = find.text('Sign in via browser');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pump();
    expect(calls, hasLength(1));
    expect(calls.first.method, 'authenticate');
    expect(calls.first.arguments['callbackUrlScheme'], 'gsygithubapp');
    final uri = Uri.parse(calls.first.arguments['url'] as String);
    expect(uri.origin, 'https://github.com');
    expect(uri.path, '/login/oauth/authorize');
    expect(uri.queryParameters['redirect_uri'], 'gsygithubapp://authed');
    expect(uri.queryParameters['code_challenge_method'], 'S256');
    expect(uri.queryParameters['code_challenge'], hasLength(43));
    expect(uri.queryParameters.containsKey('code_verifier'), isFalse);
    expect(uri.queryParameters.containsKey('client_secret'), isFalse);

    first.completeError(PlatformException(code: 'CANCELED'));
    await tester.pump();
    expect(actions, isEmpty);

    await tester.tap(button);
    await tester.pump();
    expect(calls, hasLength(2));
    expect(actions.single, isA<OAuthAction>());
    expect(tester.takeException(), isNull);
  });
}
