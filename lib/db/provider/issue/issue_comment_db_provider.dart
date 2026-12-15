import 'dart:async';
import 'package:gsy_github_app_flutter/common/utils/code_utils.dart';

import 'package:flutter/foundation.dart';
import 'package:gsy_github_app_flutter/db/sql_provider.dart';
import 'package:sqflite/sqflite.dart';

/// issue评论表
/// Created by guoshuyu
/// Date: 2018-08-07

class IssueCommentDbProvider extends BaseDbProvider {
  final String name = 'IssueComment';
  final String columnId = "_id";
  final String columnFullName = "fullName";
  final String columnNumber = "number";
  final String columnCommentId = "commentId";
  final String columnData = "data";

  int? id;
  String? fullName;
  String? commentId;
  String? number;
  String? data;

  new();

  Map<String, dynamic> toMap(String? fullName, String number, String data) {
    Map<String, dynamic> map = {
      columnFullName: fullName,
      columnData: data,
      columnNumber: number
    };
    if (id != null) {
      map[columnId] = id;
    }
    return map;
  }

  new fromMap(Map map) {
    id = map[columnId];
    number = map[columnNumber];
    fullName = map[columnFullName];
    data = map[columnData];
  }

  @override
  tableSqlString() {
    return tableBaseString(name, columnId) +
        '''
        $columnFullName text not null,
        $columnNumber text not null,
        $columnCommentId text,
        $columnData text not null)
      ''';
  }

  @override
  tableName() {
    return name;
  }

  Future _getProvider(Database db, String? fullName, String number) async {
    List<Map<String, dynamic>> maps = await db.query(name,
        columns: [columnId, columnFullName, columnNumber, columnData],
        where: "$columnFullName = ? and $columnNumber = ?",
        whereArgs: [fullName, number]);
    if (maps.isNotEmpty) {
      IssueCommentDbProvider provider =
          IssueCommentDbProvider.fromMap(maps.first);
      return provider;
    }
    return null;
  }

  ///插入到数据库
  Future insert(String? fullName, String number, String dataMapString) async {
    Database db = await getDataBase();
    var provider = await _getProvider(db, fullName, number);
    if (provider != null) {
      await db.delete(name,
          where: "$columnFullName = ? and $columnNumber = ?",
          whereArgs: [fullName, number]);
    }
    return await db.insert(name, toMap(fullName, number, dataMapString));
  }

  /// 8.2.1：保留首屏原始 JSON，兼容旧版纯评论和新版混合时间线。
  Future<List<dynamic>?> getData(String? fullName, String number) async {
    final db = await getDataBase();
    final provider = await _getProvider(db, fullName, number);
    if (provider == null) return null;
    return compute(CodeUtils.decodeListResult, provider.data as String?);
  }
}
