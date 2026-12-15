import 'package:gsy_github_app_flutter/common/logger.dart';
import 'package:gsy_github_app_flutter/common/net/code.dart';
import 'package:gsy_github_app_flutter/common/net/result_data.dart';
import 'package:gsy_github_app_flutter/common/repositories/data_result.dart';
import 'package:gsy_github_app_flutter/model/issue.dart';
import 'package:gsy_github_app_flutter/model/issue_timeline_event.dart';

/// 8.2.1：每次刷新选定一种分页来源。timeline 的 commented 行和普通评论
/// 共用 Issue 模型，仍可显示 reaction、编辑信息和作者。旧缓存只有评论。
class IssueTimelinePager {
  final Future<ResultData?> Function(int page, {required bool commentsOnly})
  fetch;
  final Future<List<dynamic>?> Function() readCache;
  final Future<void> Function(List<dynamic> rows) writeCache;

  bool _commentsOnly = false;

  new({required this.fetch, required this.readCache, required this.writeCache});

  Future<DataResult> load(int page) async {
    if (page == 1) {
      _commentsOnly = false;
      try {
        final cache = await readCache();
        if (cache != null) {
          return DataResult(
            _parse(cache, cached: true),
            true,
            next: () => _request(1),
          );
        }
      } catch (e, stack) {
        printError('Issue timeline cache read failed', e, stack);
      }
    }
    return _request(page);
  }

  Future<DataResult> _request(int page) async {
    try {
      var response = await fetch(page, commentsOnly: _commentsOnly);
      // 只有首页端点不可用才切换数据源。超时或服务异常时保留已有混合缓存。
      if (page == 1 && const {404, 410, 501}.contains(response?.code)) {
        _commentsOnly = true;
        response = await fetch(page, commentsOnly: true);
      }
      final raw = response?.data;
      if (response?.result != true || raw is! List) {
        // 无网络时拦截器已提示，返回的失败结果没有 HTTP 状态码。
        if (response == null || response.result || response.code != null) {
          Code.errorHandleFunction(
            response == null || response.result
                ? Code.NETWORK_JSON_EXCEPTION
                : response.code,
            null,
            false,
          );
        }
        return DataResult(null, false, code: response?.code);
      }
      final items = _parse(raw, commentsOnly: _commentsOnly);
      if (page == 1) {
        try {
          await writeCache(raw);
        } catch (e, stack) {
          printError('Issue timeline cache write failed', e, stack);
        }
      }
      return DataResult(items, true);
    } catch (e, stack) {
      printError('Issue timeline request failed', e, stack);
      Code.errorHandleFunction(Code.NETWORK_JSON_EXCEPTION, null, false);
      return DataResult(null, false);
    }
  }

  static List<Object> _parse(
    List<dynamic> rows, {
    bool commentsOnly = false,
    bool cached = false,
  }) {
    return rows.map<Object>((item) {
      final json = item as Map<String, dynamic>;
      final legacyComment =
          cached &&
          !json.containsKey('event') &&
          json.containsKey('body') &&
          json.containsKey('id') &&
          !json.containsKey('sha');
      if (commentsOnly || legacyComment || json['event'] == 'commented') {
        return Issue.fromJson(json);
      }
      return IssueTimelineEvent.fromJson(json);
    }).toList();
  }

  /// 分页边界可能重复。同一秒的事件保留服务端顺序，无时间的事件放末尾。
  /// 无 ID 的交叉引用不能简单按 event 类型去重。
  static void orderRows(List<dynamic> rows) {
    final seen = <(String?, Object)>{};
    final entries = <({Object row, DateTime? time, int index})>[];
    for (final (index, row) in rows.indexed) {
      final (kind, id, time) = switch (row) {
        Issue c => ('commented', c.id, c.createdAt),
        IssueTimelineEvent e => (e.event, e.id ?? e.commitSha, e.createdAt),
        _ => throw ArgumentError('Unexpected issue timeline row'),
      };
      if (id != null && !seen.add((kind, id))) continue;
      entries.add((row: row as Object, time: time, index: index));
    }
    entries.sort((a, b) {
      final x = a.time;
      final y = b.time;
      if (x == null && y != null) return 1;
      if (x != null && y == null) return -1;
      final order = x?.compareTo(y!) ?? 0;
      return order == 0 ? a.index.compareTo(b.index) : order;
    });
    rows
      ..clear()
      ..addAll(entries.map<Object>((e) => e.row));
  }
}
