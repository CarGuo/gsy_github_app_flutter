# GSY 交互反馈

使用 Pulse Kit 2.2.1（446e8ce）离线制作。打开工作台，在“导入项目”选择 `gsy.pulse.json`。十个控件分别保存一个 `pulse/1` 配置，可分轨调整音量、音高、时间和动效强度。保留节点 ID，每个场景使用一段从 0 ms 开始的 `hit / pop / out` 动效。调完后导出可编辑项目覆盖原文件。

| 节点 | 触发时机 | 音效 |
| --- | --- | --- |
| enable | 开启反馈 | 上行双音，带气声和薄玻璃尾音 |
| tab | 切换标签 | 轻木音，保留短促起音 |
| armed | 下拉越过阈值 | 轻响和气泡声 |
| refresh | 松手刷新 | 洞箫单音，带微弱气声 |
| star | 加星 | 上行三音，带星点尾音 |
| open | 打开详情或编辑 | 短促低音，带轻微掠过声 |
| toggle | 切换选项、开关或取消 | 轻敲木音，低频收尾 |
| success | 提交、标已读或复制成功 | 柔和上行双音 |
| reaction | 添加表情 | 气泡弹起，叠一层轻音 |
| search | 主动提交搜索 | 短促上浮音 |

工作台左栏依次是前五组，右栏是后五组。点按 `armed` 可单独试听越线提示，`refresh` 的音轨中内嵌 410 ms 的自定义采样 `uxiao`。用手势操作 `refresh` 时，短拖未过阈值应保持静音，长拖超过阈值后松手应听到洞箫。工作台检查覆盖这两次拖动和其余九次点按。

## 重新生成

先在 Pulse Kit 用 Flutter 3.47.9 运行 `flutter pub get`。在 GSY 根目录执行下列命令，按本地位置调整路径。

```sh
PULSE=../Pulse-Kit
"$PULSE/tool/pulse" check tool/pulse/gsy.pulse.json tool/pulse/checks.json
~/fvm/versions/3.47.9/bin/dart --packages="$PULSE/.dart_tool/package_config.json" \
  tool/pulse/render.dart.txt "$PULSE"
```

脚本通过 Pulse Kit 的 `Patch.mix` 离线混音，在 `static/audio/` 生成 24 kHz 单声道 PCM16 WAV，同时将动效时长和强度写入 `lib/common/feedback/pulse_cue.dart`。保留脚本的 `.dart.txt` 后缀，让 GSY 的分析器无需加载另一个工程。应用运行时只使用生成结果。CLI 的 audible 表示播放器合成了非零 PCM，实际听感和系统静音行为仍要在设备上验证。

## 复验 Pulse Kit

在 GSY 根目录还能导出整套手机验收包，并对导出结果再次执行同一组检查。项目使用 Pulse Kit 内置的手势控件，`scene` 命令仅适用于注册过的 Flutter 控件。

```sh
PULSE=../Pulse-Kit
OUT=$(mktemp -d)
"$PULSE/tool/pulse" device tool/pulse/gsy.pulse.json "$OUT/gsy.device.json"
"$PULSE/tool/pulse" check "$OUT/gsy.device.json" tool/pulse/checks.json
```

在 Pulse Kit 根目录使用该项目锁定的 SDK 运行下列命令，覆盖手势取消、PCM 混音、WAV 一致性、动效几何、减弱动态效果与反馈配置。

```sh
flutter test --no-pub -r expanded test/pulse_test.dart test/studio_test.dart \
  test/feedback_tokens_test.dart test/feedback_session_test.dart
```

## App 播放策略

在侧栏「震动反馈」下开启「音效与动效」。默认关闭，已有的震动和 Rive 下拉仍独立工作。Android 用低延迟模式播放本地资源，iOS 使用 ambient。首次用到某个音色时才准备，连续操作只保留最新反馈，进入后台、关闭开关或空闲一分钟后释放播放器。

`GSYPulse` 将导出的缩放曲线应用于下拉指示器、底部标签、Star 和 Watch、编辑标题、搜索标题、Discussion 表情和回复等局部控件。已有的页面切换、Rail、顶部标签和列表操作保留自身视觉反馈，通过 `GSYPulse.play` 调用同一套提示音。系统要求减少动态效果时，保留声音，跳过新增缩放和自动旋转。
