import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';
import 'package:gsy_github_app_flutter/common/logger.dart';

import 'pulse_cue.dart';

export 'pulse_cue.dart';

/// 8.2.3 · 只播放最新的操作反馈。串行准备、播放和释放，避免异步加载
/// 在关闭开关或退出前台后重新启动声音。
class PulsePlayer {
  new({this._create = AudioPlayer.new}) {
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (state != AppLifecycleState.resumed) stop();
      },
    );
  }

  static final _context = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.assistanceSonification,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
  );

  final AudioPlayer Function() _create;
  final _cache = AudioCache(prefix: 'static/audio/', cacheId: 'gsy_pulse');
  final _players = <PulseCue, AudioPlayer>{};
  late final AppLifecycleListener _lifecycle;
  Future<void> _pending = Future.value();
  Future<void>? _interrupt;
  AudioPlayer? _active;
  Timer? _idle;
  Timer? _failureWindow;
  int _generation = 0;
  bool _disposed = false;

  static const _refreshCues = [
    PulseCue.refresh,
    PulseCue.newActivity,
    PulseCue.failure,
  ];

  // 8.2.6：手指越线时先准备短音，避免列表收起时才开始原生加载。
  // 不停止正在播放的声音。新操作只需等当前这一个加载，其余预热让路。
  Future<void> prepareRefresh({required bool withOutcomes}) {
    if (_disposed ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return Future.value();
    }
    final request = _generation;
    final cues = withOutcomes ? _refreshCues : const [PulseCue.refresh];
    return _pending = _pending.then((_) async {
      if (request != _generation) return;
      _resetIdle();
      for (final cue in cues) {
        if (request != _generation) return;
        if (_players.containsKey(cue)) continue;
        try {
          await _prepare(cue, request, priority: cues);
        } catch (error, stack) {
          printError('Pulse prepare ${cue.name}', error, stack);
          final failed = _players.remove(cue);
          if (failed != null) await _disposePlayer(failed);
        }
      }
    });
  }

  Future<AudioPlayer?> _prepare(
    PulseCue cue,
    int request, {
    List<PulseCue> priority = const [],
  }) async {
    final cached = _players.remove(cue);
    if (cached != null) return _players[cue] = cached;
    // 保留在播声音，先淘汰无关的旧缓存，再让低优先级结果让位给普通刷新。
    if (_players.length >= 3) {
      final idle = _players.keys.where((key) => _players[key] != _active);
      final lower = priority.reversed.takeWhile((key) => key != cue);
      final victim =
          idle.where((key) => !priority.contains(key)).firstOrNull ??
          lower.where(idle.contains).firstOrNull;
      if (victim == null) return null;
      await _players.remove(victim)!.dispose();
      if (request != _generation) return null;
    }
    final player = _players[cue] = _create()
      ..audioCache = _cache
      // Android SoundPool 不提供进度或完成回调，避免空转的逐帧查询。
      ..positionUpdater = null;
    await player.setAudioContext(_context);
    await player.setPlayerMode(PlayerMode.lowLatency);
    await player.setReleaseMode(ReleaseMode.stop);
    await player.setSourceAsset('${cue.name}.wav');
    return player;
  }

  void _resetIdle() {
    _idle?.cancel();
    _idle = Timer(const Duration(minutes: 1), stop);
  }

  Future<void> play(PulseCue cue) {
    // 8.2.4：动效不能抢占正在加载或播放的提示音，也不能延长缓存寿命。
    if (!cue.hasAudio ||
        _disposed ||
        (cue == PulseCue.failure && _failureWindow != null) ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return Future.value();
    }
    final request = ++_generation;
    _idle?.cancel();
    return _pending = _pending.then((_) async {
      if (request != _generation) return;
      try {
        await _stopActive();
        if (request != _generation) return;

        final player = await _prepare(cue, request);
        if (player == null || request != _generation) return;
        _active = player;
        await player.resume();
        if (request == _generation) {
          // 连续重试只重复按钮动效，短时间内不反复打断用户。
          if (cue == PulseCue.failure) {
            _failureWindow = Timer(
              const Duration(seconds: 1),
              () => _failureWindow = null,
            );
          }
          // 前台连续操作复用已解码短音。关闭开关和离开前台仍会立即停止。
          _resetIdle();
        }
      } catch (error, stack) {
        printError('Pulse ${cue.name}', error, stack);
        await _release();
      }
    });
  }

  Future<void> _stopActive() async {
    final player = _active;
    _active = null;
    await player?.stop();
  }

  Future<void> _disposePlayer(AudioPlayer player) async {
    try {
      await player.dispose();
    } catch (error, stack) {
      printError('Pulse dispose', error, stack);
    }
  }

  Future<void> _release() async {
    _active = null;
    await _interrupt;
    _interrupt = null;
    await Future.wait(_players.values.map(_disposePlayer));
    _players.clear();
  }

  void stop() {
    _generation++;
    _idle?.cancel();
    _failureWindow?.cancel();
    _failureWindow = null;
    // 同步提交 stop，使尚未完成的 resume 也能感知取消。
    if (_active != null) {
      _interrupt = _stopActive().catchError((Object error, StackTrace stack) {
        printError('Pulse stop', error, stack);
      });
    }
    _pending = _pending.then((_) => _release());
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _lifecycle.dispose();
    stop();
  }
}
