# 登录功能

## 登录入口

[登录页](../../lib/page/login/login_page.dart) 保留 Token 和应用内 OAuth 登录。2026-12-17 的 #949 增加「使用浏览器登录」，供希望使用 Google 等 GitHub 社交登录方式的用户选择。

- 点击「使用浏览器登录」后，如果 GitHub 提供「Continue with Google」，可直接选择它。未显示时，可使用 GitHub 页面提供的其他登录方式，或返回应用使用个人访问令牌。浏览器已登录 GitHub 时，可以直接出现账号选择或授权页。可用方式取决于 [GitHub 账号设置](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/about-authentication-to-github)。
- [Google 的 OAuth 政策](https://developers.google.com/identity/protocols/oauth2/policies#use-secure-browsers)要求使用受支持的浏览器。应用不接收 Google 密码或 Google 令牌。Android 使用浏览器授权标签页，iOS 使用系统授权会话。
- 点击应用内 OAuth 按钮时仍使用 [LoginWebView](../../lib/page/login/login_webview.dart)。Token 登录接受个人访问令牌。旧版用户名密码 API 已停用。

## 授权与状态

1. [GitHubOAuthSession](../../lib/common/net/github_oauth.dart) 按 [GitHub OAuth 流程](https://docs.github.com/en/apps/oauth-apps/building-oauth-apps/authorizing-oauth-apps) 为每次尝试创建随机 state 和 PKCE S256 挑战，沿用现有授权范围和回调地址。
2. 登录页收到浏览器或 WebView 的回调后，校验回调地址、state 和唯一授权码。取消后允许重试，失效或不匹配的回调不会触发换码。
3. [Redux](../../lib/redux/login_redux.dart) 接收 OAuthAction。[UserRepository.oauth](../../lib/common/repositories/user_repository.dart) 用独立客户端向 GitHub 提交换码表单，避免调试面板保存授权数据。
4. 浏览器、应用内授权与 PAT 共用 loginWithToken。用户资料验证成功后更新全局用户态，由 LoginSuccessAction 进入首页。资料校验失败或抛出异常时清理本次登录凭据。

## 验证

从访客状态验证取消、重试和授权返回。浏览器首次跳出时不要把 URL、授权码或响应粘贴到日志。项目配置见[本地开发说明](../03-runbooks/local-setup.md)。自动化用例见[浏览器入口和回滚](../../test/page/login/)与[回调校验和换码](../../test/common/net/github_oauth_test.dart)。
