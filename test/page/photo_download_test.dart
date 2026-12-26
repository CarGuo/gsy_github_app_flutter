import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/localization/l10n/app_localizations.dart';
import 'package:gsy_github_app_flutter/page/photo_download.dart';
import 'package:gsy_github_app_flutter/provider/app_state_provider.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

class _Recorder extends AppPulseState {
  final played = <PulseCue>[];

  @override
  bool build() => true;

  @override
  void play(PulseCue cue) => played.add(cue);
}

final _image = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
);

late PhotoDownload _sample;

Future<PhotoDownload> _load(String url) async => _sample;

Future<PhotoDownload> _parse() => readPhotoDownload(
  http.StreamedResponse(
    Stream.fromIterable([_image.sublist(0, 4), _image.sublist(4)]),
    200,
    headers: {'content-type': 'image/jpeg'},
  ),
);

Future<_Recorder> _mount(
  WidgetTester tester,
  Future<Uri?> Function(PhotoDownload) save, {
  Future<PhotoDownload> Function(String) load = _load,
}) async {
  final recorder = _Recorder();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [appPulseStateProvider.overrideWith(() => recorder)],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          floatingActionButton: PhotoDownloadButton(
            url: 'https://example.invalid/private.jpg?ticket=private',
            load: load,
            save: save,
          ),
        ),
      ),
    ),
  );
  return recorder;
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    _sample = await _parse();
  });
  setUp(
    () => binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
  );
  test('拒绝非图片、错误响应和超限内容，未知长度也限制实际收到的大小', () async {
    for (final response in [
      http.StreamedResponse(Stream.value(_image), 403),
      http.StreamedResponse(Stream.value(utf8.encode('<html>')), 200),
      http.StreamedResponse(Stream.value(_image), 200, contentLength: 1 << 26),
      http.StreamedResponse(
        Stream.fromIterable(List.filled(21, Uint8List(1 << 20))),
        200,
      ),
    ]) {
      await expectLater(readPhotoDownload(response), throwsFormatException);
    }
  });

  test('仓库 SVG 检查根元素并保留原文，内嵌 SVG 的网页不允许作为图片保存', () async {
    final bytes = utf8.encode(
      '<?xml version="1.0"?><!-- header --><svg xmlns="http://www.w3.org/2000/svg"/>',
    );
    final photo = await readPhotoDownload(
      http.StreamedResponse(Stream.value(bytes), 200),
    );
    expect(photo.name, endsWith('.svg'));
    expect(photo.mimeType, 'image/svg+xml');
    expect(photo.bytes, bytes);
    for (final doc in [
      '<html><svg/></html>',
      '<svg',
      '<!DOCTYPE html><html/>',
    ]) {
      await expectLater(
        readPhotoDownload(
          http.StreamedResponse(
            Stream.value(utf8.encode(doc)),
            200,
            headers: {'content-type': 'image/svg+xml'},
          ),
        ),
        throwsFormatException,
      );
    }
  });

  final button = find.byType(FloatingActionButton);
  final icon = find.byIcon(Icons.file_download);
  testWidgets('原图格式按字节识别，下载图标等系统返回再回弹，忙碌时不重复请求', (tester) async {
    final pending = Completer<Uri?>();
    final files = <PhotoDownload>[];
    final recorder = await _mount(tester, (photo) {
      files.add(photo);
      return pending.future;
    });
    final press = tester.widget<FloatingActionButton>(button).onPressed!;
    press();
    press();
    await tester.pump();
    expect(files.single.name, matches(RegExp(r'^GSY-\d+\.png$')));
    expect(files.single.mimeType, 'image/png');
    expect(files.single.bytes, _image);
    expect(tester.widget<FloatingActionButton>(button).onPressed, isNull);
    expect(recorder.played, isEmpty);
    pending.complete(Uri.file('/picked/image.png'));
    await tester.pump();
    await tester.pump();
    expect(recorder.played, [PulseCue.download]);
    expect(find.text('Image saved'), findsOneWidget);
    await tester.pump(PulseCue.download.duration ~/ 4);
    expect(tester.getCenter(icon).dy, isNot(tester.getCenter(button).dy));
    await tester.pumpAndSettle();
    expect(tester.getCenter(icon), tester.getCenter(button));
    expect(recorder.played, [PulseCue.download]);
  });

  testWidgets('取消保存无反馈，失败只提示一次且不暴露签名链接', (tester) async {
    var cancel = true;
    final recorder = await _mount(tester, (_) async {
      if (cancel) return null;
      throw const FormatException('private');
    });
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(recorder.played, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
    cancel = false;
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(recorder.played, [PulseCue.failure]);
    expect(find.textContaining('private'), findsNothing);
    expect(find.text('Couldn’t save the image. Try again.'), findsOneWidget);
  });

  for (final cue in [PulseCue.download, PulseCue.failure]) {
    testWidgets('系统先返回 ${cue.name}，恢复后只提示一次', (tester) async {
      final pending = Completer<Uri?>();
      final recorder = await _mount(tester, (_) => pending.future);
      await tester.tap(button);
      await tester.pump();
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      if (cue == PulseCue.download) {
        pending.complete(Uri.file('/picked/image.png'));
      } else {
        pending.completeError(const FormatException());
      }
      await tester.pump();
      expect(recorder.played, isEmpty);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(recorder.played, [cue]);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(recorder.played, [cue]);
    });
  }

  testWidgets('保存成功后离开页面，回到前台不再播放', (tester) async {
    final pending = Completer<Uri?>();
    final recorder = await _mount(tester, (_) => pending.future);
    await tester.tap(button);
    await tester.pump();
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    pending.complete(Uri.file('/picked/image.png'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(recorder.played, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('后台网络错误恢复后不补播', (tester) async {
    final pending = Completer<PhotoDownload>();
    final recorder = await _mount(
      tester,
      (_) async => fail('请求失败不应启动保存'),
      load: (_) => pending.future,
    );
    await tester.tap(button);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    pending.completeError(const FormatException());
    await tester.pump();
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(recorder.played, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('请求返回前离开页面不再弹保存框', (tester) async {
    final pending = Completer<PhotoDownload>();
    final recorder = await _mount(
      tester,
      (_) async => fail('不可从已关闭页面启动保存'),
      load: (_) => pending.future,
    );
    await tester.tap(button);
    await tester.pumpWidget(const SizedBox());
    pending.complete(_load(''));
    await tester.pump();
    expect(recorder.played, isEmpty);
  });
}
