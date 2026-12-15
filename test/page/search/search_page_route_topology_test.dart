import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/localization/l10n/app_localizations.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_adaptive_shell.dart';
import 'package:gsy_github_app_flutter/page/search/search_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SearchPage 分档适配契约（[docs/01-architecture/route-topology.md](file:///d:/workspace/project/gsy_github_app_flutter/docs/01-architecture/route-topology.md) §3.1 分档 1）：
///
/// - compact 保留 [CRAnimation] 弧形入场（`ClipPath + AnimationClipper`）；
/// - medium / expanded 使用外层路由的默认转场，避免宽屏露出弧外底色。
///
/// 该契约是本次修复的核心视觉证据，若被静默回退（例如未来有人把 CRAnimation 又
/// 包回外层），本 case 会立刻失败提示。
void main() {
  setUp(() {
    // SearchPage.initState 内 _loadHistory 触发 SharedPreferences.getInstance()，
    // 单测无 platform channel 会抛 MissingPluginException 中断 pump。
    SharedPreferences.setMockInitialValues(const {});
  });

  tearDown(() {
    GSYAdaptiveNavigation.instance.resetDelegateForTest();
  });

  Widget mount(Size size) {
    return MediaQuery(
      data: MediaQueryData(size: size),
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SearchPage(const Offset(200, 200)),
      ),
    );
  }

  // 2026-12-15 / Flutter 3.50.3：compact 在入场结束后移除裁剪，避免跨断点
  // 重放时残留缺角。三档都要在动画过程中检查，单看稳态无法区分分档。
  Future<void> pumpEntry(WidgetTester tester, Size size) async {
    await tester.pumpWidget(mount(size));
    await tester.pump(Duration.zero); // 执行 initState 中延迟启动的 forward。
    await tester.pump(const Duration(milliseconds: 150));
    expect(MediaQuery.sizeOf(tester.element(find.byType(SearchPage))), size);
  }

  testWidgets('compact 窗口（宽 400）→ 仅入场时使用 CRAnimation', (tester) async {
    await pumpEntry(tester, const Size(400, 800));
    expect(find.byType(CRAnimation), findsOneWidget,
        reason: 'compact 分档必须保留弧形入场动画，否则移动端搜索体感回退');
    final entry = tester.widget<CRAnimation>(find.byType(CRAnimation));
    expect(entry.animation!.value, inExclusiveRange(0.0, 1.0));

    await tester.pumpAndSettle();
    expect(find.byType(CRAnimation), findsNothing, reason: '入场结束后必须移除裁剪');
    expect(find.byType(Scaffold), findsOneWidget);
  });

  testWidgets(
      'medium 窗口（宽 720）→ CRAnimation 不再包裹 Scaffold，'
      '避免弧形 clip 在宽屏对角线 > height 时露底色',
      (tester) async {
    await pumpEntry(tester, const Size(720, 1024));
    expect(find.byType(CRAnimation), findsNothing, reason: 'medium 应使用外层路由的默认转场');
    await tester.pumpAndSettle();

    expect(find.byType(CRAnimation), findsNothing);
    expect(find.byType(Scaffold), findsOneWidget,
        reason: '弱化后仍必须渲染 Scaffold 骨架');
  });

  testWidgets(
      'expanded 窗口（宽 1600）→ CRAnimation 不再包裹 Scaffold',
      (tester) async {
    await pumpEntry(tester, const Size(1600, 1000));
    expect(find.byType(CRAnimation), findsNothing,
        reason: 'expanded 窗口入场时使用弧形裁剪会露出弧外底色');
    await tester.pumpAndSettle();

    expect(find.byType(CRAnimation), findsNothing);
    expect(find.byType(Scaffold), findsOneWidget);
  });
}
