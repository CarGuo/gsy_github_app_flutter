import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:gsy_github_app_flutter/common/config/ignoreConfig.dart';

/// 2026-12-17 #949：浏览器和应用内登录都绑定单次授权请求。
/// Google 社交登录由 GitHub 提供，客户端只向 GitHub 请求授权。
class GitHubOAuthSession {
  static final callback = Uri.parse('gsygithubapp://authed');
  final String _state = _nonce();
  final String _verifier = _nonce();
  bool _finished = false;

  static String _nonce() {
    final random = Random.secure();
    return _encode(List.generate(32, (_) => random.nextInt(256)));
  }

  static String _encode(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');

  Uri get authorizationUri => Uri.https(
    'github.com',
    '/login/oauth/authorize',
    {
      'client_id': NetConfig.CLIENT_ID,
      'redirect_uri': callback.toString(),
      'scope': 'user repo gist notifications read:org workflow',
      'state': _state,
      'code_challenge': _encode(sha256.convert(ascii.encode(_verifier)).bytes),
      'code_challenge_method': 'S256',
    },
  );

  static bool isCallback(Uri uri) =>
      uri.scheme == callback.scheme &&
      uri.authority == callback.authority &&
      (uri.path.isEmpty || uri.path == '/') &&
      !uri.hasFragment;

  GitHubOAuthGrant? finish(Uri uri) {
    if (_finished) return null;
    _finished = true;
    if (!isCallback(uri)) return null;
    final params = uri.queryParametersAll;
    final states = params['state'];
    final codes = params['code'];
    if (params.containsKey('error') ||
        states == null ||
        states.length != 1 ||
        states.single != _state ||
        codes == null ||
        codes.length != 1 ||
        codes.single.trim().isEmpty) {
      return null;
    }
    return GitHubOAuthGrant._(codes.single, _verifier);
  }
}

class GitHubOAuthGrant {
  final String _code;
  final String _verifier;
  new _(this._code, this._verifier);

  /// 换码使用独立客户端，授权参数和响应不进入通用网络调试记录。
  Future<String?> exchange(Dio client) async {
    final response = await client.post<Object?>(
      'https://github.com/login/oauth/access_token',
      options: Options(
        followRedirects: false,
        headers: {'Accept': 'application/json'},
        contentType: Headers.formUrlEncodedContentType,
      ),
      data: {
        'client_id': NetConfig.CLIENT_ID,
        'client_secret': NetConfig.CLIENT_SECRET,
        'redirect_uri': GitHubOAuthSession.callback.toString(),
        'code': _code,
        'code_verifier': _verifier,
      },
    );
    final data = response.data;
    if (data is! Map || data.containsKey('error')) return null;
    final token = data['access_token'];
    return token is String && token.trim().isNotEmpty ? token : null;
  }
}
