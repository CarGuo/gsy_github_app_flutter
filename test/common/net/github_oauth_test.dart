import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/net/github_oauth.dart';
import 'package:gsy_github_app_flutter/common/net/interceptors/log_interceptor.dart';

void main() {
  String state(GitHubOAuthSession s) =>
      s.authorizationUri.queryParameters['state']!;
  Uri callback(GitHubOAuthSession s) => GitHubOAuthSession.callback.replace(
    queryParameters: {'state': state(s), 'code': 'fixture'},
  );

  test('#949 callbacks belong to one request and one redirect URI', () {
    final first = GitHubOAuthSession();
    final second = GitHubOAuthSession();
    expect(state(first), isNot(state(second)));
    expect(first.finish(callback(second)), isNull);
    expect(first.finish(callback(first)), isNull);
    expect(second.finish(callback(second)), isNotNull);
    expect(second.finish(callback(second)), isNull);

    for (final invalid in <String>[
      'https://authed?state=STATE&code=test',
      'gsygithubapp://authed.example?state=STATE&code=test',
      'gsygithubapp://authed/other?state=STATE&code=test',
      'gsygithubapp://authed?code=test',
      'gsygithubapp://authed?state=STATE&code=',
      'gsygithubapp://authed?state=STATE&code=test&error=access_denied',
      'gsygithubapp://authed?state=STATE&state=other&code=test',
      'gsygithubapp://authed?state=STATE&code=test&code=other',
    ]) {
      final session = GitHubOAuthSession();
      final uri = Uri.parse(invalid.replaceFirst('STATE', state(session)));
      expect(session.finish(uri), isNull, reason: invalid);
    }
  });

  test(
    '#949 exchange binds the verifier and never sends it in a URL',
    () async {
      final client = Dio();
      addTearDown(client.close);
      final session = GitHubOAuthSession();
      final grant = session.finish(callback(session))!;
      late RequestOptions exchange;
      client.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            exchange = request;
            handler.resolve(
              Response(
                requestOptions: request,
                statusCode: 200,
                data: {'access_token': 'fixture-result'},
              ),
            );
          },
        ),
      );

      expect(await grant.exchange(client), 'fixture-result');
      expect(exchange.method, 'POST');
      expect(
        exchange.uri.toString(),
        'https://github.com/login/oauth/access_token',
      );
      expect(exchange.followRedirects, isFalse);
      final form = exchange.data as Map;
      expect(form['code'], 'fixture');
      expect(form['redirect_uri'], 'gsygithubapp://authed');
      final verifier = form['code_verifier'] as String;
      final hash = sha256.convert(ascii.encode(verifier));
      expect(
        base64Url.encode(hash.bytes).replaceAll('=', ''),
        session.authorizationUri.queryParameters['code_challenge'],
      );
    },
  );

  test('#949 a denied exchange never produces a login token', () async {
    final session = GitHubOAuthSession();
    final client = Dio();
    addTearDown(client.close);
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) => handler.resolve(
          Response(
            requestOptions: request,
            statusCode: 200,
            data: {'error': 'bad_verification_code'},
          ),
        ),
      ),
    );
    expect(await session.finish(callback(session))!.exchange(client), isNull);
  });

  test(
    '#949 authorization stays on the request but out of the network panel',
    () async {
      final options = RequestOptions(
        path: '/user',
        headers: {
          'aUtHoRiZaTiOn': 'fixture-only',
          'Accept': 'application/json',
        },
      );
      final handler = RequestInterceptorHandler();
      LogsInterceptors().onRequest(options, handler);
      expect(options.headers['aUtHoRiZaTiOn'], 'fixture-only');
      final logged = LogsInterceptors.sHttpRequest.last!['header:'] as Map;
      expect(logged.containsValue('fixture-only'), isFalse);
      expect(logged['Accept'], 'application/json');
    },
  );
}
