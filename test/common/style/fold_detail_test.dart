import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/localization/l10n/app_localizations.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_adaptive_shell.dart';
import 'package:gsy_github_app_flutter/common/utils/common_utils.dart';
import 'package:gsy_github_app_flutter/common/utils/navigator_utils.dart';
import 'package:gsy_github_app_flutter/page/repos/repository_detail_page.dart';
import 'package:gsy_github_app_flutter/provider/app_state_provider.dart';
import 'package:gsy_github_app_flutter/widget/gsy_tabbar_widget.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final nav = GSYAdaptiveNavigation.instance;
  const inner = Size(692, 763);
  const crease = DisplayFeature(
    type: DisplayFeatureType.fold,
    state: DisplayFeatureState.postureFlat,
    bounds: Rect.fromLTWH(346, 0, 0, 763),
  );
  const master = Key('feed');
  final masterWidths = <double>[];

  tearDown(nav.resetDelegateForTest);

  Future<void> mount(WidgetTester tester) async {
    final root = GlobalKey<NavigatorState>();
    nav.attachRootNavigator(root);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = inner
      ..displayFeatures = [crease];
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          navigatorKey: root,
          navigatorObservers: [nav.createShellDetailObserver()],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: GSYTabBarWidget(
            type: TabType.bottom,
            tabItems: const [
              Tab(text: 'Feed'),
              Tab(text: 'Trend'),
            ],
            tabViews: [
              LayoutBuilder(
                builder: (context, constraints) {
                  masterWidths.add(constraints.maxWidth);
                  return const SizedBox.expand(key: master);
                },
              ),
              const SizedBox.expand(),
            ],
            railDestinations: const [
              GSYAdaptiveDestination(icon: Icons.feed, label: 'Feed'),
              GSYAdaptiveDestination(icon: Icons.star, label: 'Trend'),
            ],
            clearDetailStackOnDispose: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, String label) async {
    final ctx = tester.element(find.byKey(master));
    const name = 'repos/owner/project';
    Widget page(BuildContext _) => Scaffold(body: Text(label));
    nav.trackShellDetailEntry(
      GSYShellDetailEntry(routeName: name, builder: page),
    );
    nav.openDetail(ctx, Builder(builder: page), routeName: name);
    await tester.pumpAndSettle();
  }

  testWidgets('竖向折痕让出铰链区域，两侧至少 320dp，窄高和普通中屏保持单栏', (tester) async {
    await mount(tester);
    expect(find.byType(NavigationRail), findsNothing);
    expect(tester.getRect(find.byKey(master)).right, closeTo(345.5, .01));
    expect(
      tester.getRect(find.byKey(nav.detailNavigatorKey)).left,
      closeTo(346.5, .01),
    );

    tester.view.displayFeatures = const [
      DisplayFeature(
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.postureHalfOpened,
        bounds: Rect.fromLTWH(323, 0, 20, 763),
      ),
    ];
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(master)).right, 323);
    expect(tester.getRect(find.byKey(nav.detailNavigatorKey)).left, 343);
    expect(tester.getRect(find.text('Trend')).right, lessThan(323));
    final right = nav.detailNavigatorKey.currentContext!;
    expect(nav.canShowTwoPane(right), isTrue);
    showDialog<void>(
      context: tester.element(find.byType(GSYTwoPaneDetailPlaceholder)),
      useRootNavigator: false,
      builder: (_) => const AlertDialog(title: Text('right dialog')),
    );
    await tester.pumpAndSettle();
    final dialog = tester.getRect(find.text('right dialog'));
    expect(dialog.left, greaterThan(343));
    expect(dialog.width, greaterThan(80));
    nav.detailNavigatorKey.currentState!.pop();
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(652, 763);
    await tester.pumpAndSettle();
    expect(nav.detailNavigatorKey.currentState, isNull);
    tester.view
      ..physicalSize = const Size(692, 480)
      ..displayFeatures = [crease];
    await tester.pumpAndSettle();
    expect(nav.detailNavigatorKey.currentState, isNull);
    tester.view
      ..physicalSize = inner
      ..displayFeatures = [];
    await tester.pumpAndSettle();
    expect(nav.detailNavigatorKey.currentState, isNull);
    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets('全屏详情盖住列表时展开，隐藏的列表也必须保持可用宽度', (tester) async {
    await mount(tester);
    tester.view
      ..displayFeatures = []
      ..physicalSize = const Size(351, 805);
    await tester.pumpAndSettle();
    await open(tester, 'first');
    masterWidths.clear();
    tester.view
      ..physicalSize = inner
      ..displayFeatures = [crease];
    await tester.pumpAndSettle();
    expect(masterWidths, isNotEmpty);
    expect(masterWidths, everyElement(greaterThanOrEqualTo(320)));
    expect(find.text('first'), findsOneWidget);
    expect(nav.detailNavigatorKey.currentState!.canPop(), isTrue);
  });

  for (final expand in [false, true]) {
    testWidgets('编辑框及提交回调随详情保留，关闭后才${expand ? "展开" : "折叠"}', (tester) async {
      await mount(tester);
      void resize(bool opened) {
        tester.view
          ..physicalSize = opened ? inner : const Size(351, 805)
          ..displayFeatures = opened ? [crease] : [];
      }

      resize(!expand);
      await tester.pumpAndSettle();
      await open(tester, 'issue');
      final source = tester.element(find.text('issue'));
      String? result;
      showDialog<void>(
        context: source,
        useRootNavigator: false,
        builder: (context) => AlertDialog(
          content: TextField(onChanged: (value) => result = value),
          actions: [
            TextButton(
              onPressed: () {
                expect(source.mounted, isTrue);
                expect(
                  ModalRoute.of(source)!.settings.name,
                  'repos/owner/project',
                );
                Navigator.of(source).pop();
              },
              child: const Text('confirm'),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'draft');
      resize(expand);
      await tester.pumpAndSettle();
      expect(find.text('draft'), findsOneWidget);
      expect(source.mounted, isTrue);
      await tester.tap(find.text('confirm'));
      await tester.pumpAndSettle();
      expect(result, 'draft');
      expect(find.byType(AlertDialog), findsNothing);
      expect(nav.debugShellDetailRouteNames, ['repos/owner/project']);
      final page = tester.element(find.text('issue'));
      expect(
        Navigator.of(page),
        (expand ? nav.detailNavigatorKey : nav.rootNavigatorKey)!.currentState,
      );
    });
  }

  testWidgets('右栏菜单折叠后继续编辑，确认回调属于原详情', (tester) async {
    await mount(tester);
    await open(tester, 'issue');
    final source = tester.element(find.text('issue'));
    String draft = '';
    String? saved;
    NavigatorUtils.showAdaptiveGSYDialog<void>(
      context: source,
      routeName: 'dialog-issue-comment-actions',
      builder: (menu) => AlertDialog(
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(menu).pop();
              NavigatorUtils.showAdaptiveGSYDialog<void>(
                context: source,
                routeName: 'dialog-edit-form',
                builder: (editor) => AlertDialog(
                  content: TextField(onChanged: (text) => draft = text),
                  actions: [
                    TextButton(
                      onPressed: () {
                        if (!source.mounted) return;
                        saved = draft;
                        Navigator.of(source).pop();
                      },
                      child: const Text('confirm'),
                    ),
                  ],
                ),
              );
            },
            child: const Text('edit'),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    tester.view
      ..physicalSize = const Size(351, 805)
      ..displayFeatures = [];
    await tester.pumpAndSettle();
    await tester.tap(find.text('edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'draft');
    await tester.tap(find.text('confirm'));
    await tester.pumpAndSettle();
    expect(saved, 'draft');
    expect(find.byType(AlertDialog), findsNothing);
    expect(
      Navigator.of(tester.element(find.text('issue'))),
      nav.rootNavigatorKey!.currentState,
    );
  });

  testWidgets('分支选择跟随详情，折叠后选中的回调仍可用', (tester) async {
    await mount(tester);
    await open(tester, 'repo');
    final source = tester.element(find.text('repo'));
    final route = RepositoryDetailPage.routeBuilder('owner', 'project');
    final other = RepositoryDetailPage.routeBuilder('owner', 'project');
    final page = route(source) as RepositoryDetailPage;
    const branches = ['main', 'dev'];
    CommonUtils.showCommitOptionDialog(source, branches, (value) {
      if (source.mounted) page.onBranchSelected!(branches[value]);
    });
    await tester.pumpAndSettle();
    tester.view
      ..physicalSize = const Size(351, 805)
      ..displayFeatures = [];
    await tester.pumpAndSettle();
    await tester.tap(find.text('dev'));
    await tester.pumpAndSettle();
    final rebuilt = tester.element(find.text('repo'));
    expect(Navigator.of(rebuilt), nav.rootNavigatorKey!.currentState);
    expect((route(rebuilt) as RepositoryDetailPage).initialBranch, 'dev');
    expect((other(rebuilt) as RepositoryDetailPage).initialBranch, isNull);
  });

  testWidgets('双栏折回外屏时根弹窗仍在详情上方，关闭后才展示详情', (tester) async {
    await mount(tester);
    await open(tester, 'first');
    showDialog<void>(
      context: tester.element(find.text('first')),
      builder: (_) => const AlertDialog(title: Text('still open')),
    );
    await tester.pumpAndSettle();
    tester.view
      ..displayFeatures = []
      ..physicalSize = const Size(351, 805);
    await tester.pumpAndSettle();
    expect(find.text('still open'), findsOneWidget);
    expect(nav.detailNavigatorKey.currentState, isNull);
    nav.rootNavigatorKey!.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('first'), findsOneWidget);
    expect(nav.rootNavigatorKey!.currentState!.canPop(), isTrue);
    nav.rootNavigatorKey!.currentState!.pop();
    await tester.pumpAndSettle();
    expect(nav.debugShellDetailRouteNames, isEmpty);
  });

  testWidgets('切换全屏和折叠往返保留同名详情顺序，弹窗关闭不误删详情', (tester) async {
    await mount(tester);
    final ctx = tester.element(find.byKey(master));
    final preference = ProviderScope.containerOf(
      ctx,
      listen: false,
    ).read(appForceFullScreenDetailStateProvider.notifier);
    await open(tester, 'first');
    await open(tester, 'second');

    void verify({
      required bool split,
      required String label,
      required int count,
    }) {
      expect(nav.debugShellDetailRouteNames, hasLength(count));
      expect(nav.rootNavigatorKey!.currentState!.canPop(), !split);
      expect(nav.detailNavigatorKey.currentState?.canPop() ?? false, split);
      final page = tester.element(find.text(label, skipOffstage: false));
      expect(
        Navigator.of(page),
        (split ? nav.detailNavigatorKey : nav.rootNavigatorKey)!.currentState,
      );
    }

    verify(split: true, label: 'second', count: 2);
    preference.change(true, save: false);
    await tester.pumpAndSettle();
    verify(split: false, label: 'second', count: 2);
    nav.rootNavigatorKey!.currentState!.pop();
    await tester.pumpAndSettle();
    verify(split: false, label: 'first', count: 1);
    preference.change(false, save: false);
    await tester.pumpAndSettle();
    verify(split: true, label: 'first', count: 1);

    tester.view
      ..displayFeatures = []
      ..physicalSize = const Size(351, 805);
    await tester.pumpAndSettle();
    verify(split: false, label: 'first', count: 1);
    showDialog<void>(
      context: tester.element(find.text('first')),
      builder: (_) => const AlertDialog(title: Text('still open')),
    );
    await tester.pumpAndSettle();
    tester.view
      ..physicalSize = inner
      ..displayFeatures = [crease];
    await tester.pumpAndSettle();
    expect(find.text('still open'), findsOneWidget);
    nav.rootNavigatorKey!.currentState!.pop();
    await tester.pumpAndSettle();
    verify(split: true, label: 'first', count: 1);
    nav.detailNavigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.byType(GSYTwoPaneDetailPlaceholder), findsOneWidget);
    expect(nav.debugShellDetailRouteNames, isEmpty);
  });
}
