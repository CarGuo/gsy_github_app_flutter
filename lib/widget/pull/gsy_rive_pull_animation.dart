import 'package:material_ui/material_ui.dart';
import 'package:rive/rive.dart' as rive;

/// 8.2.3：地球跟随下拉，星空按真实时间闪烁。画板源文件见 tool/rive/orbit.py。
class GSYRivePullAnimation extends StatefulWidget {
  final double pulledExtent;
  final double refreshTriggerPullDistance;
  final bool playAuto;

  const new({
    super.key,
    required this.pulledExtent,
    required this.refreshTriggerPullDistance,
    required this.playAuto,
  });

  @override
  State<GSYRivePullAnimation> createState() => _GSYRivePullAnimationState();
}

class _GSYRivePullAnimationState extends State<GSYRivePullAnimation> {
  final _painter = GSYRivePullPainter();
  rive.File? _file;
  rive.Artboard? _artboard;
  late final Future<void> _load;

  @override
  void initState() {
    super.initState();
    _updateProgress();
    _load = _loadAsset();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _painter.reduceMotion = MediaQuery.disableAnimationsOf(context);
  }

  Future<void> _loadAsset() async {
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
  );

  @override
  void didUpdateWidget(covariant GSYRivePullAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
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
      if (artboard == null) return const SizedBox.shrink();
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

final class GSYRivePullPainter extends rive.BasicArtboardPainter {
  new() : super(fit: rive.Fit.cover, alignment: Alignment.topCenter);

  rive.Animation? _animation;
  rive.Animation? _stars;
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

  void setProgress(double extent, double trigger, bool playAuto) {
    if (_pulledExtent == extent &&
        _trigger == trigger &&
        _playAuto == playAuto) {
      return;
    }
    _pulledExtent = extent;
    _trigger = trigger;
    _earthDirty = true;
    _playAuto = playAuto;
    scheduleRepaint();
  }

  @override
  void artboardChanged(rive.Artboard artboard) {
    super.artboardChanged(artboard);
    _animation?.dispose();
    _stars?.dispose();
    _earthDirty = true;
    _animation = artboard.animationNamed('Earth Moving');
    _stars = artboard.animationNamed('Starlight');
    if (_animation == null) throw StateError('Missing Earth Moving animation');
    if (_stars == null) throw StateError('Missing Starlight animation');
    scheduleRepaint();
  }

  @override
  void paint(rive.Renderer renderer, Size size, double paintPixelRatio) {
    // 8.2.3：宽屏按全宽 cover 会把地球裁到只剩弧线。根据可见区域
    // 限制取景宽度，左右由画板外延的星空填充，下拉时仍可继续放大。
    final width = size.width.clamp(0.0, size.height * 2.55);
    renderer.translate((size.width - width) / 2, 0);
    super.paint(renderer, Size(width, size.height), paintPixelRatio);
  }

  @override
  bool advance(double elapsedSeconds) {
    final animation = _animation;
    if (animation == null) return false;
    // 拖住时只推进星空，不反复计算地球和月球的位置。
    if (_earthDirty || (_playAuto && !_reduceMotion)) {
      _earthDirty = false;
      if (!_playAuto) {
        _time = gsyRefreshAnimationTime(
          animation.duration,
          _pulledExtent,
          _trigger,
        );
      } else if (!_reduceMotion) {
        _time = (_time + elapsedSeconds * 2) % animation.duration;
      }
      animation.time = _time.clamp(0, animation.duration);
      animation.apply();
    }
    if (_reduceMotion) {
      super.advance(0);
    } else {
      _stars?.advanceAndApply(elapsedSeconds);
    }
    return !_reduceMotion && _pulledExtent > 0;
  }

  @override
  void dispose() {
    _animation?.dispose();
    _stars?.dispose();
    super.dispose();
  }
}
