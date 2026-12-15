import 'package:material_ui/material_ui.dart';
import 'package:gsy_github_app_flutter/common/localization/extension.dart';
import 'package:gsy_github_app_flutter/common/localization/l10n/app_localizations.dart';
import 'package:gsy_github_app_flutter/common/style/gsy_style.dart';

/// 搜索drawer
/// Created by guoshuyu
/// Date: 2018-07-18

typedef SearchSelectItemChanged<String> = void Function(String value);

class GSYSearchDrawer extends StatefulWidget {
  final SearchSelectItemChanged<String?> typeCallback;
  final SearchSelectItemChanged<String?> sortCallback;
  final SearchSelectItemChanged<String?> languageCallback;

  /// 当前搜索 tab 索引：0 repo / 1 user / 2 issue / 3 code。
  ///
  /// 抽屉按此索引隐藏对上游 GitHub API 无意义的分段，避免用户在
  /// Code tab 上瞎调 sort（GitHub 只支持 relevance，调了也没用），
  /// 也避免在 User tab 上勾语言（BLoC 已经把 language 关掉了）。
  final int selectIndex;

  const new(
    this.typeCallback,
    this.sortCallback,
    this.languageCallback, {
    super.key,
    this.selectIndex = 0,
  });

  @override
  _GSYSearchDrawerState createState() => _GSYSearchDrawerState();
}

class _GSYSearchDrawerState extends State<GSYSearchDrawer> {

  final double itemWidth = 200.0;

  /// Code tab：GitHub 官方只支持 relevance，不支持排序，
  /// 所以隐藏「排序类型」+「升降序」两段。
  bool get _showSort => widget.selectIndex != 3;

  /// User tab：BLoC 层已明确把 language 关掉（仅 repo 生效）；
  /// Code tab：GitHub 支持 `language:` 修饰符，走 q 拼接依然有效。
  /// 所以只在 User 上隐藏语言段。
  bool get _showLanguage => widget.selectIndex != 1;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        color: Theme.of(context).primaryColor,
        child: Container(
          color: GSYColors.white,
          child: SingleChildScrollView(
            child: Column(
              children: _renderList(),
            ),
          ),
        ),
      ),
    );
  }

  _renderList() {
    List<Widget> list = [];
    list.add(Container(
      width: itemWidth,
    ));
    if (_showSort) {
      list.add(_renderTitle(context.l10n.search_type));
      for (int i = 0; i < searchFilterType.length; i++) {
        FilterModel model = searchFilterType[i];
        list.add(_renderItem(model, searchFilterType, i, widget.typeCallback));
        list.add(_renderDivider());
      }
      list.add(_renderTitle(context.l10n.search_sort));

      for (int i = 0; i < sortType.length; i++) {
        FilterModel model = sortType[i];
        list.add(_renderItem(model, sortType, i, widget.sortCallback));
        list.add(_renderDivider());
      }
    }
    if (_showLanguage) {
      list.add(_renderTitle(context.l10n.search_language));
      for (int i = 0; i < searchLanguageType.length; i++) {
        FilterModel model = searchLanguageType[i];
        list.add(
            _renderItem(model, searchLanguageType, i, widget.languageCallback));
        list.add(_renderDivider());
      }
    }
    return list;
  }

  // 2026-10 FPR-113: preserve the section minimum while allowing localized
  // titles to grow vertically at the available width and system text scale.
  _renderTitle(String title) {
    return Container(
      color: Theme.of(context).primaryColor,
      width: itemWidth + 50,
      constraints: const BoxConstraints(minHeight: 50.0),
      child: Center(
        child: Text(
          title,
          style: GSYConstant.middleTextWhite,
          textAlign: TextAlign.start,
        ),
      ),
    );
  }

  _renderDivider() {
    return Container(
      color: GSYColors.subTextColor,
      width: itemWidth,
      height: 0.3,
    );
  }

  _renderItem(FilterModel model, List<FilterModel> list, int index,
      SearchSelectItemChanged<String?>? select) {
    // 2026-10 FPR-113: labels belong to the remaining row width, and their
    // locale/text scale determines row height. The whole adaptive row remains
    // one tap target; increasing a fixed width or clipping text loses content.
    return SizedBox(
      width: itemWidth,
      child: Stack(
        children: <Widget>[
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 50.0),
            child: Row(
              children: <Widget>[
                Checkbox(value: model.select, onChanged: (value) {}),
                Expanded(child: Text(model.displayName(context))),
              ],
            ),
          ),
          Positioned.fill(
            child: TextButton(
              onPressed: () {
                setState(() {
                  for (FilterModel model in list) {
                    model.select = false;
                  }
                  list[index].select = true;
                });
                select?.call(model.value);
              },
              child: const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}

/// FilterModel
///
/// 之前 name 同时兼任「UI 显示文案」+「唯一标识」，
/// 结果一堆纯代码 raw 值（`best_match` / `trendAll` / `Objective_C` / `C__`）
/// 直接被拿去当中文界面文案，用户看不懂。
///
/// 现在拆成：
/// - [labelBuilder]：接受 [AppLocalizations] 返回本地化显示文案（走 arb）；
///   对固定不需要翻译的名字（比如 `Java` / `Kotlin` / `Objective-C`），
///   labelBuilder 可以直接返回字面量。
/// - [value]：送去 GitHub API 的原始值，**保持原文不做 URL 编码**。
///   `Address.search` 走 `Uri.encodeFull` 统一处理，会保留 `+` / `:` /
///   `#` 等 GitHub 语法字符，只把空格、中文等真正会破坏 URL 的字符编码。
///   所以这里手工写 `best%20match` / `c%23` 反而会 double-encode 成
///   `best%2520match` / `c%2523`，被 GitHub 当成字面字符。
/// - [select]：是否选中，UI 状态。
class FilterModel {
  final String Function(AppLocalizations l10n) labelBuilder;
  final String? value;
  bool? select;

  new({
    required this.labelBuilder,
    required this.value,
    this.select,
  });

  /// 便捷方法，读取 context 里的 AppLocalizations 生成文案。
  String displayName(BuildContext context) => labelBuilder(context.l10n);
}

var sortType = [
  FilterModel(labelBuilder: (l) => l.search_sort_desc, value: 'desc', select: true),
  FilterModel(labelBuilder: (l) => l.search_sort_asc, value: 'asc', select: false),
];
var searchFilterType = [
  FilterModel(labelBuilder: (l) => l.search_filter_type_best_match, value: 'best match', select: true),
  FilterModel(labelBuilder: (l) => l.search_filter_type_stars, value: 'stars', select: false),
  FilterModel(labelBuilder: (l) => l.search_filter_type_forks, value: 'forks', select: false),
  FilterModel(labelBuilder: (l) => l.search_filter_type_updated, value: 'updated', select: false),
];

/// 语言列表：与 [trendType] 保持齐平（Kotlin / Go / Python / C# 都补齐），
/// 首项复用已有的 trend_all_languages（"所有语言"）避免歧义。
/// 编程语言名本身是专有名词，不做翻译，直接返回字面量。
var searchLanguageType = [
  FilterModel(labelBuilder: (l) => l.trend_all_languages, value: null, select: true),
  FilterModel(labelBuilder: (_) => 'Java', value: 'Java', select: false),
  FilterModel(labelBuilder: (_) => 'Kotlin', value: 'Kotlin', select: false),
  FilterModel(labelBuilder: (_) => 'Dart', value: 'Dart', select: false),
  FilterModel(labelBuilder: (_) => 'Objective-C', value: 'Objective-C', select: false),
  FilterModel(labelBuilder: (_) => 'Swift', value: 'Swift', select: false),
  FilterModel(labelBuilder: (_) => 'JavaScript', value: 'JavaScript', select: false),
  FilterModel(labelBuilder: (_) => 'PHP', value: 'PHP', select: false),
  FilterModel(labelBuilder: (_) => 'Go', value: 'Go', select: false),
  FilterModel(labelBuilder: (_) => 'C++', value: 'C++', select: false),
  FilterModel(labelBuilder: (_) => 'C', value: 'C', select: false),
  FilterModel(labelBuilder: (_) => 'HTML', value: 'HTML', select: false),
  FilterModel(labelBuilder: (_) => 'CSS', value: 'CSS', select: false),
  FilterModel(labelBuilder: (_) => 'Python', value: 'Python', select: false),
  FilterModel(labelBuilder: (_) => 'C#', value: 'C#', select: false),
];

void resetSearchDrawerFilters() {
  _resetFilterList(sortType);
  _resetFilterList(searchFilterType);
  _resetFilterList(searchLanguageType);
}

void _resetFilterList(List<FilterModel> list) {
  for (int i = 0; i < list.length; i++) {
    list[i].select = i == 0;
  }
}
