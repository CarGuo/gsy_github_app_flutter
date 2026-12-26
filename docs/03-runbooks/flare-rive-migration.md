# Flare → Rive 资源迁移

2026-09-13：三个旧 `.flr` 已转换为 `.riv`，下拉刷新改用 Rive；生产依赖中移除
`flare_flutter`。转换源码、原始文件、纯 Rive macOS demo 和完整迁移记录迁至
[CarGuo/OldFlareToRive](https://github.com/CarGuo/OldFlareToRive)。

## 应用内改动

- `static/file/loading_world_now.riv` 保留原版 `Earth Moving` 海岸线，8.2.6 将原有八个月坑从随拖动平移改为绕球面自转。`Starlight` 的六秒循环同时驱动星光和月坑，`Orbit depth` 控制远近星点和星球的相对移动，`Atmosphere` 与 `Sunrise` 分别控制大气光和松手时的掠光。系统减少动态效果时停用自动播放。
- `static/file/Space-Demo.riv`、`flare_flutter_logo_.riv`：替换已有备用素材，保留原动画名称。
- `GSYRivePullAnimation` / `GSYRivePullPainter`：手指停住时月面继续自转。两颗星球的景深由同一阻尼弹簧控制。Flutter Renderer 按宽度取景，用 `static/shaders/gsy_orbit.frag` 将 `static/images/orbit_coast.png` 投影到自转的球面，边缘压缩、反光和昼夜过渡都由球面法线计算。
- 删除两个旧 Flare 控制器与 Flare git 依赖。旧原件由独立仓库 `sources/` 保存，GSY 不再打包 `.flr`。

`launch.riv` 和既有 Rive 版本不变，不涉及状态管理或网络逻辑迁移。

## 构建与复现

使用 `.fvmrc` 指定的 Flutter 3.50.3。不要混用 PATH 上其他 SDK 的 Gradle 配置、
package config 或生成的插件注册文件。迁移移除了 Flare 依赖；2026-09-14 的 iOS
启动修复另移除旧 test_api / matcher override，并由 pub 生成配套锁文件。
版本与故障说明见 [本地环境搭建](local-setup.md)。

转换成品已经提交到独立工程；无需运行 CLI 即可运行纯 Rive demo。修改转换器后，在独立仓库运行：

```sh
python3 -m unittest -v test_conversion
python3 build.py --rive /path/to/rive
```

仅把 `demo/assets/` 中的 Space 和 Logo 两个备用素材同步至 GSY `static/file/`，核对
`evidence/artifact-hashes.json`。转换和运行时精度限制见独立仓库的
[VALIDATION.md](https://github.com/CarGuo/OldFlareToRive/blob/main/docs/VALIDATION.md)。

### 重建下拉地球

GSY 已打包最终画板。修改光照或星空时，在 GSY 根目录用 Python 3.10+ 和 Rive CLI 1.0.2 执行以下命令。源文件来自 [OldFlareToRive 的原始迁移工程](https://github.com/CarGuo/OldFlareToRive/blob/8769d7b1de63c41350b05cec2d652573dc3e5a30/projects/loading_world/scene.rml)，与两个备用素材分开维护。

```sh
python3 tool/rive/orbit.py ../OldFlareToRive/projects/loading_world/scene.rml
rive build/orbit --advance=3.6s --screenshot=build/orbit/preview.png
rive build/orbit --bench=360
```

脚本核对原始画板指纹，用 Rive CLI 将去掉圆形裁剪的原始大陆矢量导出为黑白海岸线贴图，再生成并检查 `build/orbit/`，更新 `static/file/loading_world_now.riv`。CLI 预览可检查原画、月球和光层。球面投影和手势景深需在 Flutter 中验证。改动 `Orbit depth` 的缩放或中心位置时要同步修改 `GSYRivePullPainter.paint` 的投影参数，避免光圈偏离球面。原版和新版的光照不同，历史像素对比仅适用于 2026-09 的原始转换。越线时只增强光晕。松手时显示掠光，时长由 [Pulse Kit 项目](../../tool/pulse/README.md) 的 `refresh` 动效决定。动态页等网络结果返回后，只播放普通刷新、新动态或失败中的一种提示音。自动刷新保持静音。

### 8.2.6 华为真机渐变与回弹检查

在 HBN-AL00（Maleoon 910，Android API 31）开启 Impeller 时，纯 Flutter 的径向渐变从第三个色标起就会在中间色标附近出现碎块。画板内每个径向渐变只保留两个端点，用不同半径的光层叠加出月晕和大气层。保留 `rive.Factory.flutter`，画板与球面着色器共用一张画布。将画板单独放在原生纹理上，快速改变下拉高度时曾出现月球被拉长和球面错位。

修改后用默认渲染设置连续拖动、停住并松手。按住不动时，月坑应持续移动，靠近轮廓时压缩，转到背面后隐藏。确认月球、球缘和夜空没有碎块或第二个轮廓。手动越线时仅准备音效，网络结果返回时播放一段提示音。边光跟随 `armed` 时长收尾，列表更新不等待声音播放结束。

## GSY 运行时冒烟

`tool/ai/smoke/rive_refresh.dart` 使用真实 `GSYPullLoadWidget`、刷新 sliver 和
`GSYTabBarWidget` adaptive shell，显示本地 fixture 行，不需要账号和网络数据。

```sh
fvm flutter run -d <device-id> -t tool/ai/smoke/rive_refresh.dart
```

用官方 Dart MCP 连接 DTD，`vm_service` 调用入口中的 `beginPull`、`updatePull`、
`releasePull`、`finishRefresh`，通过 `ScrollPosition.drag` 驱动实际滚动。
`smokeSnapshot` 只读取已挂载的生产组件状态。避免新增 adb 坐标点击脚本。

覆盖小幅下拉、越过阈值后释放、刷新保持、完成回收、再次刷新，并收集 widget tree
与 runtime errors。实际经过分栏路径，须在 Pixel Fold 执行硬件 `emu fold` / `emu unfold`
各验证一次，结束后恢复展开。截图仅补充视觉证据；多显示屏设备应通过
`dumpsys SurfaceFlinger --display-id` 获取屏幕 ID，再传给 `screencap -d`，避免警告文本污染 PNG。

本次证据目录：`tool/ai/smoke/evidence/20260913-rive-refresh/`。
最终设备、状态、编译结论与证据文件见该目录 `VALIDATION.md`。

## 精度边界

地球通过既定严格像素阈值；Space 和 Logo 保留颜色量化及透明边缘差异，未通过同一
严格阈值。转换器未以放宽阈值或图片序列伪装通过。只有实际覆盖到的旧格式子集受到支持；
独立对比工程的 Flare 依赖仅供验证，GSY 和默认 demo 都不需要它。
