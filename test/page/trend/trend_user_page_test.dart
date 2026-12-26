import 'dart:async';
import 'dart:io';

import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/localization/l10n/app_localizations.dart';
import 'package:gsy_github_app_flutter/common/repositories/data_result.dart';
import 'package:gsy_github_app_flutter/model/search_user_ql.dart';
import 'package:gsy_github_app_flutter/model/user.dart';
import 'package:gsy_github_app_flutter/page/trend/trend_user_page.dart';
import 'package:gsy_github_app_flutter/page/trend/trend_user_provider.dart';
import 'package:gsy_github_app_flutter/redux/gsy_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:redux/redux.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _avatar = 'https://example.invalid/trend-user.png';

DataResult _page(String? name, {String? nextCursor}) => DataResult((
  users: <SearchUserQL>[
    if (name != null) SearchUserQL(name: name, login: name, avatarUrl: _avatar),
  ],
  nextCursor: nextCursor,
), true);

class _Requests(final List<FutureOr<DataResult>> replies) {
  final calls = <(String, String?)>[];
  late final container = ProviderContainer(
    overrides: [
      trendUserRequestProvider.overrideWithValue((location, {cursor}) async {
        calls.add((location, cursor));
        return replies.removeAt(0);
      }),
    ],
  );

  Future<void> mount(WidgetTester tester, Locale locale) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: StoreProvider<GSYState>(
          store: Store(
            appReducer,
            initialState: GSYState(userInfo: User.empty()),
          ),
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: [locale],
            home: const TrendUserPage(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('外屏能同时完整显示英文趋势标题和默认国家', (tester) async {
    // 8.2.4：默认 Ahem 把每个字母都画成等宽方块，测不出真实窄屏文字宽度。
    await tester.runAsync(() async {
      final root = Platform.environment['FLUTTER_ROOT']!;
      final font = File(
        '$root/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
      );
      final bytes = await font.readAsBytes();
      await (FontLoader(
        'Roboto',
      )..addFont(Future.value(bytes.buffer.asByteData()))).load();
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(345, 760);
    addTearDown(tester.view.reset);
    final requests = _Requests([_page(null)]);
    addTearDown(requests.container.dispose);
    await requests.mount(tester, const Locale('en', 'US'));
    await tester.pumpAndSettle();
    for (final label in ['Trending users', 'United States']) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
      expect(paragraph.didExceedMaxLines, isFalse, reason: label);
    }
  });

  test('优先当前地区，缺省时按应用语言选榜', () {
    expect(
      TrendCountry.forLocale(const Locale('zh', 'CH')),
      TrendCountry.china,
    );
    expect(
      TrendCountry.forLocale(const Locale('en')),
      TrendCountry.unitedStates,
    );
    expect(
      TrendCountry.forLocale(const Locale('en', 'GB')),
      TrendCountry.unitedKingdom,
    );
    expect(TrendCountry.forLocale(const Locale('ja')), TrendCountry.japan);
    expect(TrendCountry.forLocale(const Locale('ko')), TrendCountry.southKorea);
  });

  testWidgets('首屏和切换时只有一个 loading，旧请求晚到不会覆盖新榜，重进恢复偏好', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final avatar = await tester.runAsync(() => createTestImage());
    PaintingBinding.instance.imageCache.putIfAbsent(
      const NetworkImage(_avatar),
      () =>
          OneFrameImageStreamCompleter(Future.value(ImageInfo(image: avatar!))),
    );
    final china = Completer<DataResult>();
    final japan = Completer<DataResult>();
    final requests = _Requests([china.future, japan.future]);
    addTearDown(requests.container.dispose);
    await requests.mount(tester, const Locale('zh'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(requests.calls, [('China', null)]);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(EasyRefresh), findsNothing);

    await tester.tap(find.text('中国'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.widgetWithText(CheckedPopupMenuItem<String>, '日本'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(requests.calls, [('China', null), ('Japan', null)]);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(EasyRefresh), findsNothing);

    japan.complete(_page('jp-account'));
    await tester.pumpAndSettle();
    china.complete(_page('cn-account'));
    await tester.pumpAndSettle();
    expect(find.text('jp-account'), findsOneWidget);
    expect(find.text('cn-account'), findsNothing);
    expect(tester.widget<EasyRefresh>(find.byType(EasyRefresh)).onLoad, isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    final reopened = _Requests([_page(null), _page(null), _page(null)]);
    addTearDown(reopened.container.dispose);
    await reopened.mount(tester, const Locale('en', 'GB'));
    await tester.pumpAndSettle();
    expect(reopened.calls, [('Japan', null)]);
    await tester.tap(find.text('Japan'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(
        CheckedPopupMenuItem<String>,
        'App language (United Kingdom)',
      ),
    );
    await tester.pumpAndSettle();
    expect(reopened.calls.last, ('United Kingdom', null));
    await reopened.mount(tester, const Locale('ko'));
    await tester.pumpAndSettle();
    expect(reopened.calls.last, ('South Korea', null));
    expect(find.text('대한민국'), findsOneWidget);
  });

  testWidgets('失败允许重试，空榜仍支持下拉刷新且不会重复拉取首页', (tester) async {
    final requests = _Requests([
      DataResult(null, false),
      _page(null),
      _page(null),
    ]);
    addTearDown(requests.container.dispose);
    await requests.mount(tester, const Locale('zh'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('加载失败，点击重试'));
    await tester.pumpAndSettle();
    final refresh = tester.widget<EasyRefresh>(find.byType(EasyRefresh));
    expect(refresh.refreshOnStart, isFalse);
    expect(refresh.onLoad, isNull);
    expect(await refresh.onRefresh!(), IndicatorResult.success);
    await tester.pumpAndSettle();
    expect(requests.calls, List.filled(3, ('China', null)));
  });

  test('分页与刷新各用自己的游标，刷新失败保留旧列表，末页不再拉首页', () async {
    final requests = _Requests([
      _page('first', nextCursor: 'cursor1'),
      DataResult(null, false),
      _page('second'),
      _page('new'),
    ]);
    final container = requests.container;
    addTearDown(container.dispose);
    final provider = trendUserListProvider('Japan');
    container.listen(provider, (_, _) {});
    await container.read(provider.future);
    final notifier = container.read(provider.notifier);
    expect(await notifier.updateList(), isFalse);
    expect(await notifier.updateList(loadMore: true), isTrue);
    expect(container.read(provider).value!.users.map((e) => e.name), [
      'first',
      'second',
    ]);
    expect(await notifier.updateList(loadMore: true), isFalse);
    expect(await notifier.updateList(), isTrue);
    expect(container.read(provider).value!.users.single.name, 'new');
    expect(requests.calls, [
      ('Japan', null),
      ('Japan', null),
      ('Japan', 'cursor1'),
      ('Japan', null),
    ]);
  });
}
