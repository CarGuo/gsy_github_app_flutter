# 通知功能

## 相关文件

- `lib/page/notify/notify_page.dart`
- `lib/common/repositories/user_repository.dart`
- `lib/model/notification.dart`

## 当前实现

通知页负责展示 GitHub 通知消息，并支持：

- 未读 / 参与 / 全部 三种筛选
- 下拉刷新
- 上拉加载更多
- 将单条通知标记为已读
- 全部标记为已读

## 数据流

1. 首次进入由 EasyRefresh 的 `refreshOnStart` 触发刷新。下拉刷新、详情返回和全部已读成功后均重新请求第 1 页。
2. `createEffect` 监听分类变化，清空列表、仓库和原因筛选，重置分页后请求新分类第 1 页。
3. `_fetchPage` 通过 `UserRepository.getNotifyRequest` 请求指定分类和页码。仅当前请求可以更新页面。
4. 第 1 页成功后替换列表，后续页成功后追加。失败时保留当前分类的进度，重试不会跳过失败页。

## 状态管理

- 该页面主要使用 Signals
- `notifySignal` 保存列表
- `notifyIndexSignal` 保存筛选状态
- `signalPage` 保存最近一次成功加载的页码，0 表示当前分类还未成功加载首页
- `selectedRepoSignal` 和 `selectedReasonSignal` 对已加载的数据做本地筛选

## 高风险点

- 8.2.1 起刷新直接发起请求，不能依赖给页码信号重复写入 1 来触发刷新。
- 分类切换或新刷新会结束旧请求的等待，旧响应不得覆盖最新列表、页码或页脚状态。
- EasyRefresh 关闭 `resetAfterRefresh`，由本次响应条数决定页脚状态。空首页也要清空列表并标记无更多。
- 回归测试见 `test/page/notify/notify_page_test.dart`。

## 修改建议

- 页面交互改动优先保持 Signals 结构稳定
- 如果扩展更多通知类型跳转，集中收口在 `_openNotificationTarget`
- 改分页或刷新逻辑时，必须手工验证切 tab、已读、回退刷新三条链路
