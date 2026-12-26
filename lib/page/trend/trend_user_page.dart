import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gsy_github_app_flutter/common/localization/extension.dart';
import 'package:gsy_github_app_flutter/common/utils/navigator_utils.dart';
import 'package:gsy_github_app_flutter/page/trend/trend_user_provider.dart';
import 'package:gsy_github_app_flutter/page/user/widget/user_item.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:material_ui/material_ui.dart';

class TrendUserPage extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  _TrendUserPageState createState() => _TrendUserPageState();
}

class _TrendUserPageState extends ConsumerState<TrendUserPage> {
  final _regionPulse = GlobalKey<GSYPulseState>();

  void _selectCountry(String code) {
    final previous = ref.read(trendUserCountryProvider).value;
    final selected = TrendCountry.fromCode(code);
    if (previous == selected) return;
    final automatic = TrendCountry.forLocale(Localizations.localeOf(context));
    if ((selected ?? automatic) != (previous ?? automatic)) {
      _regionPulse.currentState?.play(PulseCue.region);
    }
    ref.read(trendUserCountryProvider.notifier).select(selected);
  }

  Widget _countryMenu(TrendCountry? selected, TrendCountry automatic) {
    final strings = context.l10n;
    final current = selected ?? automatic;
    return PopupMenuButton<String>(
      tooltip: strings.trend_user_select_country,
      position: PopupMenuPosition.under,
      onSelected: _selectCountry,
      itemBuilder: (_) => [
        CheckedPopupMenuItem(
          value: '',
          checked: selected == null,
          child: Text(
            strings.trend_user_auto(strings.trend_user_country(automatic.code)),
          ),
        ),
        const PopupMenuDivider(),
        for (final country in TrendCountry.values)
          CheckedPopupMenuItem(
            value: country.code,
            checked: country == selected,
            child: Text(strings.trend_user_country(country.code)),
          ),
      ],
      child: GSYPulse(
        key: _regionPulse,
        child: SizedBox(
          height: kMinInteractiveDimension,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.public, size: 18),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  strings.trend_user_country(current.code),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
              const Icon(Icons.arrow_drop_down, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  // 8.2.4：首屏和切换国家只显示居中进度。列表就绪后再挂载下拉刷新，
  // 不同时触发 refreshOnStart 和首屏请求。
  static const _loading = Center(child: CircularProgressIndicator());

  Widget _buildList(TrendCountry country) {
    final provider = trendUserListProvider(country.location);
    final result = ref.watch(provider);
    if (result.isLoading) return _loading;
    final page = result.value;
    if (page == null) {
      return Center(
        child: TextButton.icon(
          icon: const Icon(Icons.refresh),
          onPressed: () {
            _regionPulse.currentState?.play(PulseCue.filter);
            ref.invalidate(provider);
          },
          label: Text(context.l10n.trend_user_retry),
        ),
      );
    }

    Future<IndicatorResult> update({bool loadMore = false}) async {
      final success = await ref
          .read(provider.notifier)
          .updateList(loadMore: loadMore);
      return success ? IndicatorResult.success : IndicatorResult.fail;
    }

    return EasyRefresh(
      key: ValueKey(country),
      header: const MaterialHeader(),
      footer: const BezierFooter(),
      onRefresh: update,
      onLoad: page.nextCursor == null ? null : () => update(loadMore: true),
      child: page.users.isEmpty
          ? CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: Text(context.l10n.app_empty)),
                ),
              ],
            )
          : ListView.builder(
              itemCount: page.users.length,
              itemBuilder: (_, index) {
                final user = page.users[index];
                return UserItem(
                  UserItemViewModel.fromQL(user, index + 1),
                  onPressed: () => NavigatorUtils.goPerson(context, user.login),
                );
              },
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preference = ref.watch(trendUserCountryProvider);
    final automatic = TrendCountry.forLocale(Localizations.localeOf(context));
    return Scaffold(
      appBar: AppBar(
        // 8.2.4：折叠外屏给英文标题和多词国家名留足宽度，保留返回键触控区。
        leadingWidth: kMinInteractiveDimension,
        titleSpacing: 4,
        title: Row(
          children: [
            Expanded(
              child: Text(
                context.l10n.trend_user_title,
                style: const TextStyle(fontSize: 18),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (preference.hasValue)
              Flexible(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: _countryMenu(preference.value, automatic),
                ),
              ),
          ],
        ),
      ),
      body: preference.hasValue
          ? _buildList(preference.value ?? automatic)
          : _loading,
    );
  }
}
