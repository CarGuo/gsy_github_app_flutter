// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'trend_user_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// null 表示跟随界面语言。只保存手动选择，避免换语言后仍停留在旧的默认国家。

@ProviderFor(TrendUserCountry)
final trendUserCountryProvider = TrendUserCountryProvider._();

/// null 表示跟随界面语言。只保存手动选择，避免换语言后仍停留在旧的默认国家。
final class TrendUserCountryProvider
    extends $AsyncNotifierProvider<TrendUserCountry, TrendCountry?> {
  /// null 表示跟随界面语言。只保存手动选择，避免换语言后仍停留在旧的默认国家。
  TrendUserCountryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trendUserCountryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trendUserCountryHash();

  @$internal
  @override
  TrendUserCountry create() => TrendUserCountry();
}

String _$trendUserCountryHash() => r'aa54287dc05ba4d9b9a8de5f04425cfa409d675f';

/// null 表示跟随界面语言。只保存手动选择，避免换语言后仍停留在旧的默认国家。

abstract class _$TrendUserCountry extends $AsyncNotifier<TrendCountry?> {
  FutureOr<TrendCountry?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<TrendCountry?>, TrendCountry?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<TrendCountry?>, TrendCountry?>,
              AsyncValue<TrendCountry?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// 8.2.4：每个国家的列表和游标一起更新，切换时旧请求即使晚到也不能覆盖新榜。

@ProviderFor(TrendUserList)
final trendUserListProvider = TrendUserListFamily._();

/// 8.2.4：每个国家的列表和游标一起更新，切换时旧请求即使晚到也不能覆盖新榜。
final class TrendUserListProvider
    extends $AsyncNotifierProvider<TrendUserList, TrendUsers?> {
  /// 8.2.4：每个国家的列表和游标一起更新，切换时旧请求即使晚到也不能覆盖新榜。
  TrendUserListProvider._({
    required TrendUserListFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'trendUserListProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$trendUserListHash();

  @override
  String toString() {
    return r'trendUserListProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  TrendUserList create() => TrendUserList();

  @override
  bool operator ==(Object other) {
    return other is TrendUserListProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$trendUserListHash() => r'21234e756fe3ae6198ec4cf2ace64ffd9b2d12d2';

/// 8.2.4：每个国家的列表和游标一起更新，切换时旧请求即使晚到也不能覆盖新榜。

final class TrendUserListFamily extends $Family
    with
        $ClassFamilyOverride<
          TrendUserList,
          AsyncValue<TrendUsers?>,
          TrendUsers?,
          FutureOr<TrendUsers?>,
          String
        > {
  TrendUserListFamily._()
    : super(
        retry: null,
        name: r'trendUserListProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// 8.2.4：每个国家的列表和游标一起更新，切换时旧请求即使晚到也不能覆盖新榜。

  TrendUserListProvider call(String location) =>
      TrendUserListProvider._(argument: location, from: this);

  @override
  String toString() => r'trendUserListProvider';
}

/// 8.2.4：每个国家的列表和游标一起更新，切换时旧请求即使晚到也不能覆盖新榜。

abstract class _$TrendUserList extends $AsyncNotifier<TrendUsers?> {
  late final _$args = ref.$arg as String;
  String get location => _$args;

  FutureOr<TrendUsers?> build(String location);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<TrendUsers?>, TrendUsers?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<TrendUsers?>, TrendUsers?>,
              AsyncValue<TrendUsers?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
