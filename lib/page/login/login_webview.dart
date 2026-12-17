import 'package:material_ui/material_ui.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:gsy_github_app_flutter/common/localization/extension.dart';
import 'package:gsy_github_app_flutter/common/net/github_oauth.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_style.dart';

class LoginWebView extends StatefulWidget {
  final String url;
  final String title;

  const new(this.url, this.title, {super.key});

  @override
  _LoginWebViewState createState() => _LoginWebViewState();
}

class _LoginWebViewState extends State<LoginWebView> {
  bool isLoading = true;
  bool _returned = false;

  @override
  void initState() {
    super.initState();
    // #949：插件的默认调试日志包含导航参数，不能将授权回调写入日志。
    PlatformInAppWebViewController.debugLoggingSettings.enabled = false;
  }

  // 2026-12-17 #949：只返回一次完整回调，交给发起登录的页面校验 state。
  bool _returnCallback(WebUri? url) {
    if (url == null || url.scheme != GitHubOAuthSession.callback.scheme) {
      return false;
    }
    if (mounted && !_returned && ModalRoute.isCurrentOf(context) == true) {
      _returned = true;
      Navigator.of(context).pop(url.toString());
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
      ),
      body: Stack(
        children: <Widget>[
          InAppWebView(
            initialUrlRequest: URLRequest(url: WebUri(widget.url)),
            initialSettings: InAppWebViewSettings(
              useHybridComposition: true,
              allowsInlineMediaPlayback: true,
              mediaPlaybackRequiresUserGesture: true,
              useShouldOverrideUrlLoading: true,
            ),
            shouldOverrideUrlLoading: (controller, action) async {
              if (action.isForMainFrame && _returnCallback(action.request.url)) {
                return NavigationActionPolicy.CANCEL;
              }
              return NavigationActionPolicy.ALLOW;
            },
            onLoadStart: (controller, url) {
              if (mounted && !_returned && !isLoading) {
                setState(() => isLoading = true);
              }
            },
            onLoadStop: (controller, url) {
              if (!_returnCallback(url) && mounted && !_returned && isLoading) {
                setState(() => isLoading = false);
              }
            },
            onProgressChanged: (controller, progress) {
              if (progress == 100 && mounted && !_returned && isLoading) {
                setState(() => isLoading = false);
              }
            },
          ),
          if (isLoading)
            Center(
              child: Container(
                width: 200.0,
                height: 200.0,
                padding: const EdgeInsets.all(4.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    SpinKitDoubleBounce(color: Theme.of(context).primaryColor),
                    Container(width: 10.0),
                    Text(context.l10n.loading_text,
                        style: GSYConstant.middleText),
                  ],
                ),
              ),
            )
        ],
      ),
    );
  }
}
