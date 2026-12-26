import 'dart:ui' show Locale;

import 'package:flutter_riverpod/flutter_riverpod.dart' show Provider;
import 'package:gsy_github_app_flutter/common/local/local_storage.dart';
import 'package:gsy_github_app_flutter/common/logger.dart';
import 'package:gsy_github_app_flutter/common/repositories/user_repository.dart';
import 'package:gsy_github_app_flutter/model/search_user_ql.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'trend_user_provider.g.dart';

/// 8.2.4：偏好用国家代码，GitHub location 用英文地名，菜单单独本地化。
enum TrendCountry {
  china('CN', 'China'),
  unitedStates('US', 'United States'),
  japan('JP', 'Japan'),
  southKorea('KR', 'South Korea'),
  unitedKingdom('GB', 'United Kingdom'),
  india('IN', 'India'),
  germany('DE', 'Germany'),
  france('FR', 'France'),
  canada('CA', 'Canada'),
  australia('AU', 'Australia'),
  brazil('BR', 'Brazil'),
  singapore('SG', 'Singapore');

  new(this.code, this.location);

  final String code;
  final String location;

  static TrendCountry? fromCode(Object? code) =>
      values.where((country) => country.code == code).firstOrNull;

  static TrendCountry forLocale(Locale locale) =>
      fromCode(locale.countryCode) ??
      switch (locale.languageCode) {
        'zh' => china,
        'ja' => japan,
        'ko' => southKorea,
        _ => unitedStates,
      };
}

/// null 表示跟随界面语言。只保存手动选择，避免换语言后仍停留在旧的默认国家。
@riverpod
class TrendUserCountry extends _$TrendUserCountry {
  static const _storageKey = 'trend-user-country';

  @override
  Future<TrendCountry?> build() async {
    try {
      return TrendCountry.fromCode(await LocalStorage.get(_storageKey));
    } catch (error) {
      talker.warning('Read trend country failed: ${error.runtimeType}');
      return null;
    }
  }

  Future<void> select(TrendCountry? country) async {
    state = AsyncData(country);
    try {
      if (country == null) {
        await LocalStorage.remove(_storageKey);
      } else {
        await LocalStorage.save(_storageKey, country.code);
      }
    } catch (error) {
      talker.warning('Save trend country failed: ${error.runtimeType}');
    }
  }
}

final trendUserRequestProvider = Provider(
  (ref) => UserRepository.searchTrendUserRequest,
);

typedef TrendUsers = ({List<SearchUserQL> users, String? nextCursor});

/// 8.2.4：每个国家的列表和游标一起更新，切换时旧请求即使晚到也不能覆盖新榜。
@riverpod
class TrendUserList extends _$TrendUserList {
  bool _updating = false;

  @override
  Future<TrendUsers?> build(String location) => _fetch(location);

  Future<TrendUsers?> _fetch(String location, {String? cursor}) async {
    try {
      final request = ref.read(trendUserRequestProvider);
      final result = await request(location, cursor: cursor);
      return result.data as TrendUsers?;
    } catch (error) {
      talker.warning('Trend users for $location failed: ${error.runtimeType}');
      return null;
    }
  }

  Future<bool> updateList({bool loadMore = false}) async {
    final previous = state.value;
    if (_updating ||
        previous == null ||
        (loadMore && previous.nextCursor == null)) {
      return false;
    }
    _updating = true;
    try {
      final page = await _fetch(
        location,
        cursor: loadMore ? previous.nextCursor : null,
      );
      if (!ref.mounted || page == null) return false;
      state = AsyncData((
        users: loadMore ? [...previous.users, ...page.users] : page.users,
        nextCursor: page.nextCursor,
      ));
      return true;
    } finally {
      _updating = false;
    }
  }
}
