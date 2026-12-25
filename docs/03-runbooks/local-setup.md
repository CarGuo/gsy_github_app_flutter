# 本地开发环境

## 8.2.0 构建基线

- [Flutter 3.50.3 stable](https://github.com/flutter/flutter/releases/tag/3.50.3) 自带 Dart 3.14.3。[.fvmrc](../../.fvmrc) 与 CI 共用版本号，[pubspec.yaml](../../pubspec.yaml) 的 Dart 下限为 3.14.0。
- Android 使用 JDK 21、Gradle 9.5.0、AGP 9.3.1 和 Kotlin 2.4.20。编译平台为 API 37（`sdkmanager "platforms;android-37.0"`），安装下限为 API 24。此次保留已有的 targetSdk 35。
- iOS 部署目标为 15.0。插件由 Swift Package Manager 解析，工程中仍有 CocoaPods 集成，模拟器构建需要安装 CocoaPods。

## 首次启动

1. 在仓库根目录运行 `fvm install 3.50.3 && fvm use 3.50.3`。VS Code 从 `.fvm/flutter_sdk` 读取 SDK。
2. 用自己的 GitHub OAuth 应用配置创建本地 `lib/common/config/ignoreConfig.dart`。CI 在构建时单独生成，不要将此文件提交到仓库。
3. 运行以下命令。使用 FVM 时，也可将各命令的 `flutter` 和 `dart` 分别替换成 `fvm flutter` 和 `fvm dart`。

```dart
class NetConfig {
  static const CLIENT_ID = "xxxx";
  static const CLIENT_SECRET = "xxxx";
}
```

```bash
flutter --version
flutter pub get
flutter gen-l10n
dart run build_runner build
flutter analyze
flutter test
flutter build apk --release --target-platform=android-arm64 -t lib/main_prod.dart
flutter build ios --simulator --no-codesign -t lib/main_prod.dart
```

## GitHub 浏览器登录

- 在 GitHub OAuth 应用中将 Authorization callback URL 设为 `gsygithubapp://authed`。使用原有配置即可，无需单独创建 Google OAuth 客户端。
- Android 在 [AndroidManifest.xml](../../android/app/src/main/AndroidManifest.xml) 注册 [flutter_web_auth_2](https://pub.dev/packages/flutter_web_auth_2) 的 CallbackActivity，只接收对应 scheme 和 host。iOS 使用系统授权会话。变更原生插件后需重新构建应用。
- 首次登录时点击「使用浏览器登录」。如果 GitHub 显示 Google 选项，可以在该页面使用 Google。取消后应回到登录页，重新发起授权时应打开新会话。勿在已登录的测试设备上卸载应用或清空账号来制造访客状态。

## 8.2.0 升级和发布

Flutter 3.50 已弃用 SDK 中的 Material 和 Cupertino 入口。应用和测试统一从
[material_ui](https://pub.dev/packages/material_ui) 和 [cupertino_ui](https://pub.dev/packages/cupertino_ui)
导入，修改依赖后应重新运行 `flutter gen-l10n`，让委托与组件来自同一套包。
`flutter_markdown_plus` 和 `talker_flutter` 仍使用 SDK 组件，暂时由
`MaterialApp.builder` 的官方兼容组件提供旧版主题和本地化。后续移除前需复核 Markdown
链接、代码块、深浅主题和日志页。

构建发布包时保留 Flutter 默认的依赖准备步骤。开发构建后直接用 `--no-pub` 打发布包，
可能复用包含 Patrol 的开发版插件注册表，导致 Android 编译找不到仅供测试的插件。
本地测试用的 `.env` 不参与打包，也不能替代 OAuth 配置。

在 `pubspec.yaml` 统一维护版本名与构建号，如 `8.2.0+73`。Android 与 iOS 均读取这两个值。
本地开发使用 `lib/main.dart`，发布包使用 `lib/main_prod.dart` 关闭调试标签，两个入口共用 Rive 初始化。

8.2.3 引入 `audioplayers` 播放本地短音，首次更新依赖后需要完整重建 App。正常构建直接使用已导出的资源。仅调整反馈时需要 [Pulse Kit 导出步骤](../../tool/pulse/README.md) 或 [Rive 画板生成步骤](flare-rive-migration.md#重建下拉地球)。

发布时，使用与版本名一致的附注标签，把面向用户的更新说明写入标签消息。
[CI](../../.github/workflows/ci.yml) 校验标签，执行静态检查、全量测试和 arm64 构建，
成功后将同一次构建的 `build/app/outputs/flutter-apk/app-release.apk` 上传至 GitHub Release。
应用内更新检查解析的是 Release 标题，标题应保持与版本名一致。

## 什么时候需要重新生成

- 改模型、序列化、Riverpod 注解或 env 源文件时，跑 `build_runner`
- 改 ARB 多语言文件时，重新生成本地化输出

## 常见失败原因

- 缺少 `ignoreConfig.dart`
- Flutter 版本不匹配（本地未按 [`.fvmrc`](../../.fvmrc) 切到 3.50.3，可能撞到 iOS 15.0 部署目标 / AGP 9 兼容性等新硬约束）
- 拉包时网络或代理异常
- 手改生成文件但没同步源文件

### iOS 编译提示 `Declarer` / `Invoker` 缺失（2026-09-14）

若错误来自 `test_core/lib/src/scaffolding.dart`，先检查测试包的配套版本。
本次失败时实际加载了 `test_core 0.6.20`，但旧 `dependency_overrides` 强制使用
`test_api 0.7.7` 与 `matcher 0.12.17`，绕过了依赖自身的兼容范围。
`riverpod` 的运行库导入 `package:test/test.dart`，因此正常 App 编译也会受影响。

修复是移除这两个过时 override，让 `flutter_test` 与 `test/test_core` 共同求解。
当时 Flutter 3.47.2 下解析结果为 `test 1.31.1`、`test_core 0.6.18`、
`test_api 0.7.12`、`matcher 0.12.20`。不要单独换成另一组硬编码 override。
依据见 [Dart dependency overrides 文档](https://dart.dev/tools/pub/dependencies#dependency-overrides)
及当前 Flutter SDK 的 `packages/flutter_test/pubspec.yaml`。

使用同一个 SDK 和包源重新生成依赖配置；本仓库锁文件使用 `pub.flutter-io.cn`：

```bash
PUB_HOSTED_URL=https://pub.flutter-io.cn fvm flutter pub get
fvm flutter test --no-pub test/app/smoke_post_frame_test.dart
PUB_HOSTED_URL=https://pub.flutter-io.cn fvm flutter run -d <ios-simulator-id>
```

不要只还原 `pubspec.lock` 而保留旧 `.dart_tool/package_config.json`，也不要为了这个
Dart 编译错误去删除 Pods、改变 SwiftPM 配置或恢复 Flare 依赖。修复前后测试与 iOS
运行证据保存在 `tool/ai/smoke/evidence/20260914-ios-test-dependencies/`。

本次修复后，iOS 模拟器已进入真实首页并跑通 Rive 下拉刷新，Android release APK
也构建成功。同次交互另捕获 `IOSScrollViewFlingVelocityTracker` 的时间戳倒退断言；
它发生在运行阶段，具体触发原因尚未确认，不能用这次依赖修复宣称它也已解决。
原始错误、后续刷新无新增错误的记录与验证边界见该目录的 `VALIDATION.md`。
同次日志还有已捕获的 HTTP 401，因此动画生命周期通过不等同于服务端数据刷新成功。

## 当前本地验证策略

仓库已有 `test/` 与 `patrol_test/` 双自动化测试目录，本地验证走"静态检查 + 单测 + Patrol 集成 + 手工冒烟"的组合：

- 静态：`flutter analyze`
- 单测：`fvm flutter test`
- 集成：Patrol 场景见 [patrol-regression.md](../04-quality/patrol-regression.md)
- 构建：对构建相关改动跑 APK 构建
- 冒烟：真机 / 模拟器上手工验证改动功能，走 `mcp_dart` 抓 widget tree + runtime errors 作为主证据
