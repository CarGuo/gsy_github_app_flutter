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

        // 8.2.5：音色增加后仍只保留三个最近用过的原生播放器。
        // 播放串行化，淘汰前已经停止旧声音。
        var player = _players.remove(cue);
        if (player != null) {
          _players[cue] = player;
        } else {
          if (_players.length >= 3) {
            final oldest = _players.remove(_players.keys.first)!;
            await oldest.dispose();
            if (request != _generation) return;
          }
          player = _players[cue] = _create()
            ..audioCache = _cache
            // Android SoundPool 不提供进度或完成回调，避免空转的逐帧查询。
            ..positionUpdater = null;
          await player.setAudioContext(_context);
          await player.setPlayerMode(PlayerMode.lowLatency);
          await player.setReleaseMode(ReleaseMode.stop);
          await player.setSourceAsset('${cue.name}.wav');
        }
        if (request != _generation) return;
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
          _idle = Timer(const Duration(minutes: 1), stop);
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

  Future<void> _release() async {
    _active = null;
    await _interrupt;
    _interrupt = null;
    await Future.wait(
      _players.values.map((player) async {
        try {
          await player.dispose();
        } catch (error, stack) {
          printError('Pulse dispose', error, stack);
        }
      }),
    );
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
