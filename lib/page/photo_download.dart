import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show compute, visibleForTesting;
import 'package:gsy_github_app_flutter/common/localization/extension.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:mime/mime.dart';
import 'package:xml/xml_events.dart';

typedef PhotoDownload = ({Uint8List bytes, String name, String mimeType});

// 8.2.5：系统保存框需要一次传递完整文件。限制响应实际大小，不信任
// Content-Length，下载与拼接在后台完成，不解码、缩放或重新压缩原图。
const _maxPhotoBytes = 20 * 1024 * 1024;
const _timeout = Duration(seconds: 20);

// 8.2.5：仓库图片也包括 SVG。只检查有限长度的 XML 头部和根元素，
// 不信任文件后缀，也不能把含内联 SVG 的 HTML 错误页当成原图保存。
String? _photoMime(Uint8List bytes) {
  final detected = lookupMimeType('', headerBytes: bytes);
  if (detected != null) return detected;
  final header = Uint8List.sublistView(bytes, 0, bytes.length.clamp(0, 8192));
  final prefix = utf8.decode(header, allowMalformed: true).trimLeft();
  if (!prefix.startsWith('<')) return null;
  try {
    final root = parseEvents(prefix)
        .whereType<XmlStartElementEvent>()
        .firstOrNull;
    if (root?.name == 'svg') return 'image/svg+xml';
  } on FormatException {
    return null;
  }
  return null;
}

@visibleForTesting
Future<PhotoDownload> readPhotoDownload(http.StreamedResponse response) async {
  if (response.statusCode != 200 ||
      (response.contentLength ?? 0) > _maxPhotoBytes) {
    throw const FormatException();
  }
  final buffer = BytesBuilder(copy: false);
  await for (final chunk in response.stream.timeout(_timeout)) {
    if (buffer.length + chunk.length > _maxPhotoBytes) {
      throw const FormatException();
    }
    buffer.add(chunk);
  }
  final bytes = buffer.takeBytes();
  // GitHub 的签名下载地址可能不含扩展名。文件名和类型只取自文件本身，
  // 不把 URL、签名参数或服务端给出的路径传给系统文件选择器。
  final mime = _photoMime(bytes);
  if (mime == null || !mime.startsWith('image/')) {
    throw const FormatException();
  }
  final ext = extensionFromMime(mime);
  if (ext == null) throw const FormatException();
  return (
    bytes: bytes,
    name: 'GSY-${DateTime.now().millisecondsSinceEpoch}.$ext',
    mimeType: mime,
  );
}

Future<PhotoDownload> _fetch(String url) async {
  final uri = Uri.parse(url);
  if (!const {'http', 'https'}.contains(uri.scheme) || uri.host.isEmpty) {
    throw const FormatException();
  }
  final client = http.Client();
  try {
    final response = await client
        .send(http.Request('GET', uri))
        .timeout(_timeout);
    return await readPhotoDownload(response);
  } finally {
    client.close();
  }
}

Future<PhotoDownload> _loadPhoto(String url) => compute(_fetch, url);

Future<Uri?> _savePhoto(PhotoDownload photo) => FilePicker.saveFile(
  fileName: photo.name,
  bytes: photo.bytes,
  mimeType: photo.mimeType,
);

class PhotoDownloadButton extends StatefulWidget {
  const new({
    super.key,
    required this.url,
    this.load = _loadPhoto,
    this.save = _savePhoto,
  });

  final String url;
  final Future<PhotoDownload> Function(String url) load;
  final Future<Uri?> Function(PhotoDownload photo) save;

  @override
  State<PhotoDownloadButton> createState() => _PhotoDownloadButtonState();
}

class _PhotoDownloadButtonState extends State<PhotoDownloadButton> {
  final _icon = GlobalKey<GSYPulseState>();
  bool _busy = false;
  AppLifecycleListener? _pendingSave;

  @override
  void dispose() {
    _pendingSave?.dispose();
    super.dispose();
  }

  bool get _visible =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
      ModalRoute.isCurrentOf(context) == true;

  Future<void> _download() async {
    if (_busy || !mounted || !_visible) return;
    setState(() => _busy = true);
    var saving = false;
    PulseCue cue;
    try {
      final photo = await widget.load(widget.url);
      if (!mounted || !_visible) return;
      // 8.2.5：Android 写入完成或 iOS 导出完成才返回 URI。取消返回
      // null，点按钮、网络响应和弹出保存框都不是下载成功。
      saving = true;
      final saved = await widget.save(photo);
      if (saved == null) return;
      cue = PulseCue.download;
    } on Exception {
      // 网络异常可能包含私有图片签名地址，只展示本地化的通用提示。
      cue = PulseCue.failure;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted || ModalRoute.isCurrentOf(context) != true) return;
    // 系统保存结果可能早于前台恢复。成功或写入失败都只提示一次，
    // 取消和后台网络失败不补播。
    if (saving &&
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      _pendingSave = AppLifecycleListener(
        onResume: () {
          _pendingSave?.dispose();
          _pendingSave = null;
          _showResult(cue);
        },
      );
      return;
    }
    _showResult(cue);
  }

  void _showResult(PulseCue cue) {
    if (!mounted || !_visible) return;
    _icon.currentState?.play(cue);
    final strings = context.l10n;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          cue == PulseCue.download
              ? strings.photo_download_complete
              : strings.photo_download_failed,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      tooltip: context.l10n.photo_download,
      onPressed: _busy ? null : _download,
      child: GSYPulse(
        key: _icon,
        highlightResult: true,
        child: _busy
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.file_download),
      ),
    );
  }
}
