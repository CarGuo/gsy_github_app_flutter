# 动态页功能

## 相关文件

- `lib/page/dynamic/dynamic_page.dart`
- `lib/page/dynamic/dynamic_bloc.dart`
- `lib/common/repositories/event_repository.dart`
- `lib/widget/pull/gsy_pull_new_load_widget.dart`
- `lib/common/utils/event_utils.dart`

## 当前实现

动态页是首页第一个 tab，展示当前用户相关动态流。
页面支持：

- 首次加载
- 下拉刷新
- 上拉加载更多
- 生命周期恢复时自动刷新
- 事件点击跳转

## 数据流

1. 首次进入时先读数据库或本地缓存链路
2. 再触发刷新
3. 页面恢复到前台时，如果已有数据则再次触发刷新
4. 列表项点击后通过 `EventUtils.ActionUtils`（[event_utils.dart#L523](file:///d:/workspace/project/gsy_github_app_flutter/lib/common/utils/event_utils.dart#L523)，类是 [EventUtils](file:///d:/workspace/project/gsy_github_app_flutter/lib/common/utils/event_utils.dart#L40)，`ActionUtils` 是它的静态方法）分发跳转；同类工具还有 `EventUtils.getActionAndDes` 用于把 event 翻译成本地化文案

## 手动刷新反馈

`DynamicBloc.requestRefresh` 按账号记录最近展示过的首屏事件 ID，最多保留两页的数量，同时记住首条事件最新的已知时间。网络结果的首条事件只有在 ID 非空、近期未出现，且已知时间没有倒退时，才会报告 `newActivity`。空结果按刷新成功处理。请求失败时保留原列表和分页进度。

手动下拉越过阈值时，在后台准备提示音。松手后星球上先掠过一道光。开启[音效与动效](../../tool/pulse/README.md)后，`GSYPullLoadWidget` 会根据最终结果播放普通刷新音、新动态音或失败提示音，每次刷新最多响一次。结果返回后，列表立即更新，星球边光随声音亮起 168 毫秒再收起。减少动态效果时跳过边光。收到新动态时，第一张卡片轻抬并闪出星点。缓存读取、首次加载、恢复前台的自动刷新和上拉翻页都保持静音。手动刷新过程中切走动态页或退到后台，结果只更新列表，返回时不会补播。

## 状态管理

- 主要通过 `DynamicBloc` 管理列表数据
- 页面本地管理滚动、刷新和忽略点击状态
- 用户名来源于 Redux store

## 高风险点

- 首次加载、手动刷新、生命周期恢复刷新是三条不同入口
- `_ignoring` 会影响页面交互时机
- 数据来源和跳转逻辑分布在 bloc、repository、event utils

## 修改建议

- 列表行为问题优先看 `dynamic_page.dart`
- 数据加载与分页问题看 `dynamic_bloc.dart`
- 事件跳转问题看 [EventUtils](file:///d:/workspace/project/gsy_github_app_flutter/lib/common/utils/event_utils.dart#L40)（`ActionUtils` / `getActionAndDes` / `translateNotifyReason` 三个静态方法都是词典化翻译入口）
