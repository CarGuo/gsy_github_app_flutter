import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/physics.dart';
import 'package:gsy_github_app_flutter/widget/gsy_pulse.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rive/rive.dart' as rive;

/// 8.2.3：地球跟随下拉，星空按真实时间闪烁。画板源文件见 tool/rive/orbit.py。
class GSYRivePullAnimation extends StatefulWidget {
  final double pulledExtent;
  final double refreshTriggerPullDistance;
  final bool playAuto;
  final bool armed;
  final bool finishing;
  final PulseCue? feedback;

  const new({
    super.key,
    required this.pulledExtent,
    required this.refreshTriggerPullDistance,
    required this.playAuto,
    this.armed = false,
    this.finishing = false,
    this.feedback,
  });

  @override
  State<GSYRivePullAnimation> createState() => GSYRivePullAnimationState();
}

class GSYRivePullAnimationState extends State<GSYRivePullAnimation> {
  final _painter = GSYRivePullPainter();
  rive.File? _file;
  rive.Artboard? _artboard;
  late final Future<void> _load;

  @override
  void initState() {
    super.initState();
    _updateProgress();
    _playFeedback();
    _load = _loadAsset();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _painter.reduceMotion = MediaQuery.disableAnimationsOf(context);
  }

  // 海岸线由 Flutter 的图片缓存管理，GPU 着色器只绘制球面所在的方框。
  Future<void> _loadSurface() async {
    final program = await ui.FragmentProgram.fromAsset(
      'static/shaders/gsy_orbit.frag',
    );
    if (!mounted) return;
    final stream = const AssetImage('static/images/orbit_coast.png')
        .resolve(ImageConfiguration.empty);
    final ready = Completer<ImageInfo>();
    final listener = ImageStreamListener(
      (image, _) => ready.complete(image),
      onError: ready.completeError,
    );
    stream.addListener(listener);
    try {
      final image = await ready.future;
      if (!mounted) {
        image.dispose();
        return;
      }
      _painter.setSurface(program, image);
    } finally {
      stream.removeListener(listener);
    }
  }

  Future<void> _loadAsset() async {
    await Future.wait([_loadSurface(), _loadBoard()]);
  }

  Future<void> _loadBoard() async {
    final file = await rive.File.asset(
      'static/file/loading_world_now.riv',
      riveFactory: rive.Factory.flutter,
    );
    if (!mounted) {
      file?.dispose();
      return;
    }
    if (file == null) throw StateError('Cannot decode loading_world_now.riv');
    final artboard = file.defaultArtboard();
    if (artboard == null) {
      file.dispose();
      throw StateError('Missing loading_world_now artboard');
    }
    _file = file;
    _artboard = artboard..frameOrigin = false;
  }

  void _updateProgress() => _painter.setProgress(
    widget.pulledExtent,
    widget.refreshTriggerPullDistance,
    widget.playAuto,
    armed: widget.armed,
    finishing: widget.finishing,
  );

  // 星球已经有独立的深度、边光轨道，不能再让整个星空做按钮缩放。
  void _playFeedback() {
    final cue = widget.feedback;
    if (cue != null) GSYPulse.play(context, cue);
  }

  // 8.2.6：结果声起音时保持地球可见，让边光在原 Rive 时钟上走完一拍。
  // 不等待音频结束，也不为尚未显示的画板或减少动态效果的用户停留。
  Future<void>? showResult() {
    if (!widget.playAuto ||
        _artboard == null ||
        MediaQuery.disableAnimationsOf(context)) {
      return null;
    }
    _painter.motion.pulseLight();
    return Future<void>.delayed(PulseCue.armed.duration);
  }

  @override
  void didUpdateWidget(covariant GSYRivePullAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.feedback != widget.feedback) _playFeedback();
    _updateProgress();
  }

  @override
  void dispose() {
    _painter.dispose();
    _artboard?.dispose();
    _file?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _load,
    builder: (context, snapshot) {
      if (snapshot.hasError) return ErrorWidget(snapshot.error!);
      final artboard = _artboard;
      if (snapshot.connectionState != ConnectionState.done ||
          artboard == null) {
        return const SizedBox.shrink();
      }
      // FlareActor clipped its own bounds by default. RiveArtboardWidget
      // does not, so cover-fit content needs the same viewport clip.
      return ClipRect(
        child: rive.RiveArtboardWidget(artboard: artboard, painter: _painter),
      );
    },
  );
}

/// The progress mapping is independent of either animation file format.
double gsyRefreshAnimationTime(
  double duration,
  double pulledExtent,
  double trigger,
) {
  assert(trigger > 0);
  final extent = pulledExtent * 0.6;
  final adjusted = extent > trigger ? extent - trigger : extent;
  final position = adjusted / trigger;
  return duration * position * position;
}

/// 8.2.4：只改变前景的景深，手势更新保留弹簧速度。松开后光照和回弹
/// 共用 Rive 的帧时钟，不为列表增加 ticker，也不改滚动的物理模型。
final class GSYOrbitMotion {
  static final _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 510,
    ratio: .62,
  );

  SpringSimulation? _simulation;
  double _elapsed = 0;
  double _target = 0;
  double _time = 0;
  double _light = 0;
  double _depth = 0;
  bool _refreshing = false;
  bool _finishing = false;
  double _flash = 1;
  double _threshold = 1;
  double _drift = 0;
  double _travel = 0;
  bool _armed = false;

  double get longitude => .10 + .58 * _travel + _drift;

  double get depth => _depth.clamp(0, 1);
  double get light =>
      (_light + .18 * math.sin(math.pi * _threshold)).clamp(0, 1);
  double get flash => _flash;

  void pulseLight() => _threshold = 0;

  void update(
    double pull, {
    required bool refreshing,
    required bool finishing,
    required bool armed,
  }) {
    // 从浅拖到过拉连续减速，屏幕宽高比切换时不再突然变焦。
    final p = ((pull - .28) / 1.42).clamp(0.0, 1.0);
    final target = .04 + .90 * p * p * (3 - 2 * p);
    final release = refreshing && !_refreshing;
    if (release) _flash = 0;
    if (armed && !_armed) pulseLight();
    _armed = armed;
    _refreshing = refreshing;
    _finishing = finishing;
    if (_target == target && !release) return;
    final speed = _simulation?.dx(_elapsed) ?? 0;
    _target = target;
    _simulation = SpringSimulation(
      _spring,
      _depth,
      target,
      speed + (release ? 4.2 : 0),
    );
    _elapsed = 0;
  }

  void advance(double dt, {required bool reduceMotion}) {
    if (reduceMotion) {
      _depth = _target;
      _travel = _depth;
      _simulation = null;
      _flash = 1;
      _threshold = 1;
      _light = .2 + .65 * depth;
      return;
    }
    _time += dt;
    final motion = _simulation;
    if (motion != null) {
      _elapsed += dt;
      if (motion.isDone(_elapsed)) {
        _depth = _target;
        _simulation = null;
      } else {
        _depth = motion.x(_elapsed);
      }
    }
    if (!_finishing) {
      if (!_refreshing) _travel = _armed ? math.max(_travel, depth) : depth;
      _drift = (_drift + dt * (_refreshing ? .105 : .027)) % 1;
    }
    if (_flash < 1) {
      _flash = math.min(
        1,
        _flash + dt * 1000 / PulseCue.refresh.duration.inMilliseconds,
      );
    }
    // 固定拉距时仍有缓慢移动的明暗交界；刷新结束后只让光晕柔和衰减。
    final breathing = math.sin(_time * 2.6);
    final energy = _finishing
        ? .04
        : _refreshing
        ? .57 + .24 * breathing
        : .13 + .65 * depth + .13 * breathing;
    final response = dt * 1000 / PulseCue.armed.duration.inMilliseconds;
    _threshold = math.min(1, _threshold + response);
    _light += (energy - _light) * (1 - math.exp(-2.4 * response));
  }
}

final class GSYRivePullPainter extends rive.BasicArtboardPainter {
  new() : super(fit: rive.Fit.fitWidth, alignment: Alignment.topCenter);

  final motion = GSYOrbitMotion();
  final _surface = Paint();
  ui.FragmentShader? _shader;
  ImageInfo? _coast;

  void setSurface(ui.FragmentProgram program, ImageInfo image) {
    _coast = image;
    // 连续旋转时在相邻海岸线采样点间插值，避免边缘随经度跳动。
    _shader = program.fragmentShader()
      ..setImageSampler(0, image.image, filterQuality: ui.FilterQuality.low);
    _surface.shader = _shader;
  }

  rive.Animation? _animation;
  rive.Animation? _stars;
  rive.Animation? _depth;
  rive.Animation? _light;
  rive.Animation? _sunrise;
  bool _earthDirty = true;
  bool _reduceMotion = false;
  set reduceMotion(bool value) {
    if (_reduceMotion == value) return;
    _reduceMotion = value;
    scheduleRepaint();
  }

  double _pulledExtent = 0;
  double _trigger = 140;
  double _time = 0;
  bool _playAuto = false;
  bool _finishing = false;
  double _mapExtent = 0;

  void setProgress(
    double extent,
    double trigger,
    bool playAuto, {
    required bool armed,
    required bool finishing,
  }) {
    _pulledExtent = extent;
    _trigger = trigger;
    _playAuto = playAuto;
    _finishing = finishing;
    // 越过阈值后的回弹仅改变景深，不倒放地图。收起时保持当前经度。
    if (!playAuto && !finishing && (!armed || extent > _mapExtent)) {
      _mapExtent = extent;
      _earthDirty = true;
    }
    motion.update(
      extent / trigger,
      refreshing: playAuto,
      finishing: finishing,
      armed: armed,
    );
    scheduleRepaint();
  }

  void _disposeTracks() {
    _animation?.dispose();
    _stars?.dispose();
    _depth?.dispose();
    _light?.dispose();
    _sunrise?.dispose();
  }

  @override
  void artboardChanged(rive.Artboard artboard) {
    super.artboardChanged(artboard);
    _disposeTracks();
    _earthDirty = true;
    rive.Animation track(String name) =>
        artboard.animationNamed(name) ??
        (throw StateError('Missing $name animation'));
    _animation = track('Earth Moving');
    _stars = track('Starlight');
    _depth = track('Orbit depth');
    _light = track('Atmosphere');
    _sunrise = track('Sunrise');
    // 首次绘制前就把 Rive 光层和 GPU 球面放在同一景深。
    advance(0);
    scheduleRepaint();
  }

  @override
  void paint(rive.Renderer renderer, Size size, double paintPixelRatio) {
    // 固定远景的比例，月球保留在上方；浅拖只揭开一部分星空。
    final width = math.min(size.width, _trigger * 2.78);
    renderer.save();
    renderer.translate((size.width - width) / 2, 0);
    super.paint(renderer, Size(width, size.height), paintPixelRatio);
    renderer.restore();

    final shader = _shader;
    if (shader == null || width <= 0) return;
    // 与 orbit.py 的 Orbit depth、Atmosphere 共用画板投影和光源方向。
    final unit = width / 1024;
    final center = Offset(size.width / 2, (164 + 230 * motion.depth) * unit);
    final radius = 238.5 * (.42 + .72 * motion.depth) * unit;
    final angle = -.78 + 1.46 * motion.light;
    shader
      ..setFloat(0, center.dx)
      ..setFloat(1, center.dy)
      ..setFloat(2, radius)
      ..setFloat(3, motion.longitude)
      ..setFloat(4, math.sin(angle))
      ..setFloat(5, -math.cos(angle))
      ..setFloat(6, math.sin(math.pi * motion.flash));
    (renderer as rive.FlutterRenderer).canvas.drawRect(
      Rect.fromCircle(center: center, radius: radius),
      _surface,
    );
  }

  void _sample(rive.Animation track, double fraction) {
    track.time = fraction * track.duration;
    track.apply();
  }

  @override
  bool advance(double elapsedSeconds) {
    final animation = _animation;
    if (animation == null) return false;
    motion.advance(elapsedSeconds, reduceMotion: _reduceMotion);
    if (_earthDirty || (_playAuto && !_reduceMotion)) {
      _earthDirty = false;
      if (!_playAuto && !_finishing) {
        _time = gsyRefreshAnimationTime(
          animation.duration,
          _mapExtent,
          _trigger,
        );
      } else if (_playAuto && !_reduceMotion) {
        _time = (_time + elapsedSeconds * 2) % animation.duration;
      }
      animation.time = _time.clamp(0, animation.duration);
      animation.apply();
    }
    _sample(_depth!, motion.depth);
    _sample(_light!, motion.light);
    _sample(_sunrise!, motion.flash);
    if (_reduceMotion) {
      super.advance(0);
    } else {
      _stars!.advanceAndApply(elapsedSeconds);
    }
    return !_reduceMotion && _pulledExtent > 0;
  }

  @override
  void dispose() {
    _disposeTracks();
    _shader?.dispose();
    _coast?.dispose();
    super.dispose();
  }
}
