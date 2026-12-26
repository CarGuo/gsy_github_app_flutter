# GSY 交互反馈

使用 [Pulse Kit 2.2.1（ed1ef17）](https://github.com/CarGuo/Pulse-Kit/tree/ed1ef17e06b540489857722cfa3e9f654b46628c) 离线制作和验证。工程包含 29 组动效，其中 7 组带音效。导航、筛选、输入和普通开关保持安静。首次弹窗或侧栏主动开启音效时试听一次 `refresh`，`enable` 节点只控制开关动效。恢复偏好、重复开启和关闭时不试听。

| 有声节点 | 触发时机 | 声音 | 动效 |
| --- | --- | --- | --- |
| refresh | 主动开启时试听，或手动刷新成功且没有新动态 | 低频脉冲与气流，20 ms 后加入星光泛音 | 松手时掠光 450 ms，结果返回时边光亮起 168 ms |
| newActivity | 手动刷新收到新动态 | 星尘泛音、气流和轻微的星点声 | 首张卡片轻抬，右上角散开星点 |
| star | 仓库加星成功 | 轻柔上行音，带星点尾音 | 星标轻抬，图标上方散开三颗星点 |
| send | 发布或回复成功 | 气流上扬后双音确认 | 发送控件轻抬，右上角画出确认勾 |
| allRead | 当前通知列表有未读，全部标为已读成功 | 丝绸擦过后轻轻收拢 | 顶部图标轻压并显示勾号 |
| download | 在图片预览页下载，系统确认保存成功 | 水滴声叠加轻柔的确认音 | 下载图标回弹并显示勾号 |
| failure | 手动刷新、加星或取消加星、发布或回复、处理通知、保存图片失败 | 短促的低沉回落声 | 操作控件或首张卡片轻微横向摇动 |

工作台中其余节点只保留动作。下表列出可用于对应控件的动作，页面转场和星球光照由应用自身绘制。

| 静音节点 | 动作 |
| --- | --- |
| armed | 越过阈值时，应用取 168 ms 调整星球光晕 |
| enable、reaction | pop 弹起 |
| tab、expand、share | jump 轻抬 |
| open、drawer、clear、detail | drag 横移 |
| toggle、filter、branch | spring 弹性伸缩 |
| success、collapse、read | crush 轻压 |
| search、region、history、watch | lean 倾斜复位 |
| copy、unstar | bounce 上下回弹 |

## 在工作台修改

导入 `gsy.pulse.json`，保留节点 ID。每个节点使用一段从 0 ms 开始的 `hit` 动效，曲线可选 `out`、`smooth` 或 `linear`。静音时将每个声音层设为 `mute: true`，保持动效层开启。Kit 播放时会跳过全零混音，但离线混音仍保留时长。GSY 导出脚本把未静音的声音层视为需要打包的音效，若最终样本全为零会报错，以免发布一份无声的 WAV。

下拉声使用工程内嵌的原创采样。`refresh` 的 `upulse`、`uair`、`udust` 三层增益分别为 10、7、6。刷新、加星和发送的整段均方根电平控制在 −35 到 −31 dBFS，峰值不超过 −16 dBFS。点按 `armed` 应只看到动作。工作台用两次拖动和 28 次点按检查节点。短拖 `refresh` 不命中，长拖过阈值后松手可单独试听。App 中的播放时机由实际刷新结果决定。

调完后导出可编辑项目覆盖原文件。若变更有声节点，同步更新 `checks.json` 中的 `audible`、`pubspec.yaml` 的音频白名单和应用测试。静音动作仍应有 `hits: 1`。

## 重新生成

先在 Pulse Kit 用 Flutter 3.47.9 运行 `flutter pub get`。在 GSY 根目录执行下列命令，按本地位置调整路径。

```sh
PULSE=../Pulse-Kit
"$PULSE/tool/pulse" check tool/pulse/gsy.pulse.json tool/pulse/checks.json
~/fvm/versions/3.47.9/bin/dart --packages="$PULSE/.dart_tool/package_config.json" \
  tool/pulse/render.dart.txt "$PULSE"
```

脚本只为存在未静音声音层的节点调用 Pulse Kit 的 `Patch.mix`，在 `static/audio/` 生成 24 kHz 单声道 PCM16 WAV。旧文件保留在磁盘上，应用只打包 `pubspec.yaml` 列出的七个文件。各节点的 `hasAudio`、动效类型、时长、强度和曲线写入 `lib/common/feedback/pulse_cue.dart`。`PulseCue.sample` 按 Kit 的 `lib/art.dart` 公式计算位移、双轴缩放和旋转弧度。保留脚本的 `.dart.txt` 后缀，让 GSY 的分析器无需加载另一个工程。应用运行时只使用生成结果。CLI 的 audible 表示播放器合成了非零 PCM，实际听感和系统静音行为仍要在设备上验证。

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
  test/feedback_tokens_test.dart test/feedback_session_test.dart \
  test/silent_output_test.dart test/silent_scene_test.dart
```

## App 播放策略

手动越线时异步准备短音，松手后先显示掠光。网络结果返回后，`refresh`、`newActivity`、`failure` 三选一，同一次刷新最多播放一段。数据先更新，画板用 `armed` 的 168 ms 让边光随提示音亮起，再收起。减少动态效果时不等待边光。缓存命中、自动刷新和翻页保持静音。单条已读成功、没有未读时点全部已读、取消保存也不播放提示音。

图片预览页通过系统文件保存框导出原图，单张上限 20 MiB。`download` 仅覆盖应用内的图片保存，跳转外部浏览器下载时无法获知结果。

在侧栏「震动反馈」下开启「音效与动效」。默认关闭，已有的震动和 Rive 下拉仍独立工作。Android 用低延迟模式播放本地资源，iOS 使用 ambient。最多复用三个播放器。手动越线时优先准备普通刷新和新动态，再准备失败提示音。预加载不打断正在播放的声音。其他音色按需加载。连续触发有声反馈时只播放最新一段，静音操作不会打断已触发的声音。进入后台、关闭开关或空闲一分钟后释放播放器。

`GSYPulse` 和 `GSYPulse.control` 将动作应用在对应控件上，点击范围保持不变。已有独立动画的控件可用 `GSYPulse.play` 单独播放声音。系统要求减少动态效果时，保留声音并跳过局部变换。
