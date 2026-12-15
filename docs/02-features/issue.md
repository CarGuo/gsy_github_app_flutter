# Issue 与 PR 详情

## 展示与分页

- [issue_detail_page.dart](../../lib/page/issue/issue_detail_page.dart) 用页面本地状态维护头部，PR 另取合并状态等摘要。列表继续使用 `GSYListState`。
- 8.2.1 起，[IssueRepository](../../lib/common/repositories/issue_repository.dart) 读取 [GitHub 时间线](https://docs.github.com/en/rest/issues/timeline#list-timeline-events-for-an-issue)。同一页含评论和事件。[IssueTimelinePager](../../lib/common/repositories/issue_timeline_pager.dart) 把 `commented` 解析成 `Issue`，其他行交给 `IssueTimelineEvent`，不再用两套不同的页码拼接。
- 第一页复用本地缓存。旧版纯评论缓存仍可读，网络返回后替换为完整首屏。空列表也是成功结果。仅首页返回 404、410 或 501 时切换到评论接口，后续页沿用该来源。刷新时重新尝试时间线。
- [IssueTimelineListState](../../lib/page/issue/issue_timeline_list_state.dart) 按服务端原始条数判断是否继续加载。已加载记录按时间排列，相同时间保留原顺序，无时间的排在末尾。重复的评论和有稳定标识的事件只显示一次。后续页失败时回退页码，再次触底重试原页。

## 操作范围

- 可以回复、复制评论和使用已有表情回应功能。新建 Issue 保留标题输入。
- [操作组件](../../lib/page/issue/widget/issue_actions.dart) 按当前用户和作者的 GitHub 数字 ID 判断编辑权限，提交时再次核对。仅允许编辑自己发布的 Issue 正文和自己的评论，PR 正文不在编辑范围。编辑请求只传 `body`。
- 已移除删除评论、关闭或重开 Issue、锁定或解锁会话的操作。时间线仍可展示历史事件。

## 验证

- `flutter test test/page/issue` 覆盖旧缓存、首屏替换、时间排序、去重、失败重试、匿名评论和作者权限。
- 主仓 #13 第 2 页应出现置顶和交叉引用，#938 应显示 Copilot 评审正文。验证评论菜单时只查看并取消，禁止在主仓写入测试数据。
