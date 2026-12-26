import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' show AppLifecycleState;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/feedback/pulse_player.dart';

class _Player extends Fake implements AudioPlayer {
  new({this.preparing, this.releasing, this.resuming, this.stopping});

  final Completer<void>? preparing;
  final Completer<void>? releasing;
  final Completer<void>? resuming;
  final Completer<void>? stopping;
  String? asset;
  bool disposed = false;
  bool playing = false;
  int starts = 0;
  int stops = 0;

  @override
  late AudioCache audioCache;

  @override
  PositionUpdater? positionUpdater;

  late AudioContext context;
  @override
  late PlayerMode mode;
  @override
  late ReleaseMode releaseMode;

  @override
  Future<void> setAudioContext(AudioContext value) async => context = value;

  @override
  Future<void> setPlayerMode(PlayerMode value) async => mode = value;

  @override
  Future<void> setReleaseMode(ReleaseMode value) async => releaseMode = value;

  @override
  Future<void> setSourceAsset(String path, {String? mimeType}) async {
    asset = path;
    await preparing?.future;
  }

  @override
  Future<void> resume() async {
    starts++;
    await resuming?.future;
    playing = true;
  }

  @override
  Future<void> stop() async {
    stops++;
    if (stops == 1) await stopping?.future;
    playing = false;
  }

  @override
  Future<void> dispose() async {
    await stop();
    await releasing?.future;
    disposed = true;
  }
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUp(
    () => binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
  );

  const outcomes = [
    PulseCue.allRead,
    PulseCue.download,
    PulseCue.failure,
    PulseCue.newActivity,
  ];
  const audible = [PulseCue.refresh, PulseCue.star, PulseCue.send, ...outcomes];
  final silent = PulseCue.values.where((cue) => !cue.hasAudio);

  test('only seven intentional outcomes ship non-silent mono audio', () async {
    expect(
      PulseCue.values.where((cue) => cue.hasAudio),
      unorderedEquals(audible),
    );
    final assets = await AssetManifest.loadFromAssetBundle(rootBundle);
    final paths = audible.map((cue) => 'static/audio/${cue.name}.wav');
    expect(
      assets.listAssets().where((path) => path.startsWith('static/audio/')),
      unorderedEquals(paths),
    );
    for (final path in paths) {
      final wav = await rootBundle.load(path);
      expect(wav.getUint16(22, Endian.little), 1);
      expect(wav.getUint32(24, Endian.little), 24000);
      expect(wav.getUint16(34, Endian.little), 16);
      expect(wav.getUint32(40, Endian.little), wav.lengthInBytes - 44);
      expect(Uint8List.sublistView(wav, 44).any((b) => b != 0), isTrue);
    }
  });

  test('刷新、加星、发送的短音保留动态余量，避免小扬声器上的信号过弱', () async {
    for (final cue in [PulseCue.refresh, PulseCue.star, PulseCue.send]) {
      final data = await rootBundle.load('static/audio/${cue.name}.wav');
      final samples = Int16List.sublistView(data, 44);
      var energy = 0;
      var peak = 0;
      for (final sample in samples) {
        energy += sample * sample;
        if (sample.abs() > peak) peak = sample.abs();
      }
      // 8.2.6：整段 RMS 为 −35 至 −31 dBFS，峰值不超过 −16 dBFS。
      expect(
        energy / samples.length,
        inInclusiveRange(339547, 852904),
        reason: cue.name,
      );
      expect(peak, lessThanOrEqualTo(5193), reason: cue.name);
    }
  });

  test('新增短音保留足够余量，不超过 −30 dBFS 峰值和 −43 dBFS 均方根', () async {
    for (final cue in outcomes) {
      final data = await rootBundle.load('static/audio/${cue.name}.wav');
      final samples = Int16List.sublistView(data, 44);
      var peak = 0;
      var energy = 0;
      for (final sample in samples) {
        if (sample.abs() > peak) peak = sample.abs();
        energy += sample * sample;
      }
      expect(peak, inInclusiveRange(1, 1036), reason: cue.name);
      expect(energy / samples.length, lessThan(53815), reason: cue.name);
      expect(samples.length, lessThanOrEqualTo(24000 * .45), reason: cue.name);
    }
  });

  test(
    'all scenes including silent controls have bounded motion that resets',
    () {
      expect(PulseCue.values, hasLength(29));
      for (final cue in PulseCue.values) {
        expect(cue.sample(0), const PulseFrame(), reason: cue.name);
        expect(cue.sample(1), const PulseFrame(), reason: cue.name);
        for (var i = 1; i < 100; i++) {
          final frame = cue.sample(i / 100);
          expect(frame.dx.abs(), lessThan(6), reason: cue.name);
          expect(frame.dy.abs(), lessThan(6), reason: cue.name);
          expect(frame.radians.abs(), lessThan(.08), reason: cue.name);
          expect(frame.scaleX, inInclusiveRange(.9, 1.1), reason: cue.name);
          expect(frame.scaleY, inInclusiveRange(.9, 1.1), reason: cue.name);
        }
        final frame = cue.sample(.06);
        switch (cue.motion) {
          case .pop:
            expect(frame.scaleX, greaterThan(1));
            expect(frame.scaleY, frame.scaleX);
          case .jump:
            expect(frame.dy, lessThan(0));
            expect(frame.scaleY, greaterThan(1));
          case .drag:
            expect(frame.dx, lessThan(0));
          case .spring:
            expect(frame.scaleX, greaterThan(1));
            expect(frame.scaleY, lessThan(1));
          case .crush:
            expect(frame.dy, greaterThan(0));
            expect(frame.scaleX, greaterThan(1));
            expect(frame.scaleY, lessThan(1));
          case .lean:
            expect(frame.radians, greaterThan(0));
          case .bounce:
            expect(frame.dy, greaterThan(0));
        }
      }
    },
  );

  testWidgets('only audible scenes allocate, reuse and replace sounds', (
    tester,
  ) async {
    final sounds = <_Player>[];
    final player = PulsePlayer(
      create: () {
        sounds.add(_Player());
        return sounds.last;
      },
    );
    for (final cue in silent) {
      await player.play(cue);
    }
    expect(sounds, isEmpty);
    for (final cue in audible.take(3)) {
      await player.play(cue);
      expect(sounds.last.asset, '${cue.name}.wav');
      expect(sounds.where((sound) => sound.playing).single, sounds.last);
    }
    await player.play(audible.first);
    expect(sounds, hasLength(3));
    expect(sounds.first.starts, 2);
    expect(sounds.where((sound) => sound.playing).single, sounds.first);
    for (final cue in outcomes) {
      await player.play(cue);
      expect(sounds.last.asset, '${cue.name}.wav');
      expect(sounds.where((sound) => sound.playing).single, sounds.last);
      expect(sounds.where((sound) => !sound.disposed), hasLength(3));
      if (cue == PulseCue.allRead) {
        expect(sounds.first.disposed, isFalse);
        expect(sounds[1].disposed, isTrue);
      }
    }
    expect(sounds, hasLength(audible.length));
    player.dispose();
    await tester.pump();
    expect(sounds.every((sound) => sound.disposed), isTrue);
  });

  group('手动刷新预热', () {
    late List<_Player> sounds;
    Completer<void>? nextLoad;

    PulsePlayer createPlayer() {
      sounds = [];
      nextLoad = null;
      return PulsePlayer(
        create: () {
          final audio = _Player(preparing: nextLoad);
          nextLoad = null;
          sounds.add(audio);
          return audio;
        },
      );
    }

    testWidgets('只加载需要的声音，重复越线复用，结果到达后只启动对应声音', (tester) async {
      final player = createPlayer();
      await player.prepareRefresh(withOutcomes: false);
      expect(sounds.single.asset, 'refresh.wav');
      await player.prepareRefresh(withOutcomes: true);
      await player.prepareRefresh(withOutcomes: true);
      expect(sounds.map((s) => s.asset), [
        'refresh.wav',
        'newActivity.wav',
        'failure.wav',
      ]);
      expect(sounds.every((s) => s.starts == 0), isTrue);
      await player.play(PulseCue.newActivity);
      expect(sounds.map((s) => s.starts), [0, 1, 0]);
      player.dispose();
      await tester.pump();
    });

    testWidgets('保留当前播放和普通刷新声，最多占用三个播放器', (tester) async {
      final player = createPlayer();
      await player.play(PulseCue.send);
      await player.play(PulseCue.download);
      await player.play(PulseCue.star);
      final active = sounds.last;
      await player.prepareRefresh(withOutcomes: true);
      expect(active.stops, 0);
      expect(active.playing, isTrue);
      expect(sounds.where((s) => !s.disposed).map((s) => s.asset), [
        'star.wav',
        'refresh.wav',
        'newActivity.wav',
      ]);
      player.dispose();
      await tester.pump();
    });

    for (final recent in [PulseCue.newActivity, PulseCue.failure]) {
      testWidgets('${recent.name} 后加星，再预热时普通刷新和新动态优先于失败声', (tester) async {
        final player = createPlayer();
        await player.prepareRefresh(withOutcomes: true);
        final activity = sounds[1];
        await player.play(recent);
        await player.play(PulseCue.star);
        final active = sounds.last;
        expect(sounds.first.disposed, isTrue);
        await player.prepareRefresh(withOutcomes: true);
        expect(active.playing, isTrue);
        expect(activity.disposed, isFalse);
        expect(sounds.where((s) => !s.disposed).map((s) => s.asset), [
          'newActivity.wav',
          'star.wav',
          'refresh.wav',
        ]);
        expect(sounds.last.starts, 0);
        player.dispose();
        await tester.pump();
      });
    }

    testWidgets('预热途中有新操作，跳过剩余音色', (tester) async {
      final player = createPlayer();
      final gate = nextLoad = Completer<void>();
      final warming = player.prepareRefresh(withOutcomes: true);
      await tester.pump();
      expect(sounds.single.asset, 'refresh.wav');
      final play = player.play(PulseCue.star);
      gate.complete();
      await Future.wait([warming, play]);
      expect(sounds.map((s) => s.asset), ['refresh.wav', 'star.wav']);
      expect(sounds.map((s) => s.starts), [0, 1]);
      player.dispose();
      await tester.pump();
    });

    testWidgets('预热失败只释放失败项，原声音继续，刷新时可以重试', (tester) async {
      final player = createPlayer();
      await player.play(PulseCue.star);
      final active = sounds.single;
      final gate = nextLoad = Completer<void>();
      final warming = player.prepareRefresh(withOutcomes: false);
      await tester.pump();
      gate.completeError(StateError('unavailable'), StackTrace.empty);
      await warming;
      expect(active.playing, isTrue);
      expect(sounds.last.disposed, isTrue);
      await player.play(PulseCue.refresh);
      expect(sounds.last.asset, 'refresh.wav');
      expect(sounds.last.starts, 1);
      player.dispose();
      await tester.pump();
    });

    testWidgets('预热中关闭开关会取消后续加载，未播放的缓存也能空闲释放', (tester) async {
      final player = createPlayer();
      final gate = nextLoad = Completer<void>();
      final warming = player.prepareRefresh(withOutcomes: true);
      await tester.pump();
      player.stop();
      gate.complete();
      await warming;
      await tester.pump();
      expect(sounds.single.disposed, isTrue);
      await player.prepareRefresh(withOutcomes: true);
      expect(sounds.where((s) => !s.disposed), hasLength(3));
      await tester.pump(const Duration(minutes: 1));
      expect(sounds.every((s) => s.disposed && s.starts == 0), isTrue);
      player.dispose();
    });
  });

  testWidgets('连续失败一秒内只响一次，不影响成功确认', (tester) async {
    final sounds = <_Player>[];
    final player = PulsePlayer(
      create: () {
        sounds.add(_Player());
        return sounds.last;
      },
    );
    await player.play(PulseCue.failure);
    await tester.pump(const Duration(milliseconds: 100));
    await player.play(PulseCue.failure);
    expect(sounds.single.starts, 1);
    await player.play(PulseCue.download);
    await player.play(PulseCue.failure);
    expect(sounds.last.playing, isTrue);
    expect(sounds.first.starts, 1);
    await tester.pump(const Duration(milliseconds: 900));
    await player.play(PulseCue.failure);
    expect(sounds.first.starts, 2);
    player.dispose();
    await tester.pump();
  });

  testWidgets(
    'silent actions bypass loading and leave playback and idle expiry alone',
    (tester) async {
      final gate = Completer<void>();
      final audio = _Player(preparing: gate);
      var created = 0;
      final player = PulsePlayer(
        create: () {
          created++;
          return audio;
        },
      );
      final pending = player.play(PulseCue.refresh);
      await tester.pump();
      expect(audio.asset, 'refresh.wav');
      var completed = 0;
      for (final cue in silent) {
        unawaited(
          player.play(cue).then((_) {
            completed++;
          }),
        );
      }
      await tester.pump();
      expect(completed, silent.length);
      expect(audio.starts, 0);
      gate.complete();
      await pending;
      expect(audio.playing, isTrue);

      await tester.pump(const Duration(seconds: 59));
      for (final cue in silent) {
        await player.play(cue);
      }
      expect(created, 1);
      expect(audio.starts, 1);
      expect(audio.stops, 0);
      expect(audio.playing, isTrue);
      expect(audio.disposed, isFalse);
      await tester.pump(const Duration(seconds: 1));
      expect(audio.disposed, isTrue);
      player.dispose();
    },
  );

  testWidgets('latest cue wins while preparing, repeat stops and reuses clip', (
    tester,
  ) async {
    final gate = Completer<void>();
    final first = _Player(preparing: gate);
    final second = _Player();
    final players = [first, second].iterator;
    final player = PulsePlayer(
      create: () {
        players.moveNext();
        return players.current;
      },
    );
    final pending = player.play(PulseCue.star);
    await tester.pump();
    expect(first.asset, 'star.wav');
    final next = player.play(PulseCue.refresh);
    gate.complete();
    await Future.wait([pending, next]);
    expect(first.starts, 0);
    expect(second.starts, 1);
    expect(second.audioCache.prefix, 'static/audio/');
    expect(second.asset, 'refresh.wav');
    expect(second.context.android.audioFocus, AndroidAudioFocus.none);
    expect(
      second.context.android.usageType,
      AndroidUsageType.assistanceSonification,
    );
    expect(second.context.iOS.category, AVAudioSessionCategory.ambient);
    expect(second.mode, PlayerMode.lowLatency);
    expect(second.releaseMode, ReleaseMode.stop);
    await tester.pump(const Duration(seconds: 5));
    expect(second.disposed, isFalse);
    await player.play(PulseCue.refresh);
    expect(second.starts, 2);
    expect(second.stops, 1);
    await tester.pump(const Duration(minutes: 1));
    expect(first.disposed && second.disposed, isTrue);
    player.dispose();
  });

  testWidgets(
    'switch off during load cancels playback and serializes re-enable',
    (tester) async {
      final loading = Completer<void>();
      final releasing = Completer<void>();
      final first = _Player(preparing: loading, releasing: releasing);
      final second = _Player();
      var created = 0;
      final player = PulsePlayer(create: () => ++created == 1 ? first : second);
      final pending = player.play(PulseCue.send);
      await tester.pump();
      expect(first.asset, 'send.wav');
      player.stop();
      final next = player.play(PulseCue.send);
      loading.complete();
      await tester.pump();
      expect(first.starts, 0);
      expect(created, 1);
      // 释放期间的新提示必须覆盖此前排队的音效。
      final latest = player.play(PulseCue.star);
      releasing.complete();
      await Future.wait([pending, next, latest]);
      expect(created, 2);
      expect(second.asset, 'star.wav');
      expect(second.starts, 1);
      expect(first.disposed, isTrue);
      expect(second.playing, isTrue);
      player.dispose();
      await tester.pump();
      expect(second.disposed, isTrue);
      await player.play(PulseCue.star);
      expect(created, 2);
    },
  );

  testWidgets('an unavailable output is released and the next cue retries', (
    tester,
  ) async {
    final gate = Completer<void>();
    final first = _Player(preparing: gate);
    final second = _Player();
    var created = 0;
    final player = PulsePlayer(create: () => ++created == 1 ? first : second);
    final attempt = player.play(PulseCue.star);
    await tester.pump();
    gate.completeError(StateError('output unavailable'), StackTrace.empty);
    await attempt;
    expect(first.starts, 0);
    expect(first.disposed, isTrue);
    await player.play(PulseCue.star);
    expect(second.playing, isTrue);
    player.dispose();
    await tester.pump();
  });

  testWidgets('wait for native stop before disposing a failed resume', (
    tester,
  ) async {
    final resuming = Completer<void>();
    final stopping = Completer<void>();
    final audio = _Player(resuming: resuming, stopping: stopping);
    final player = PulsePlayer(create: () => audio);
    final pending = player.play(PulseCue.star);
    await tester.pump();
    player.stop();
    resuming.completeError(StateError('resume failed'), StackTrace.empty);
    await tester.pump();
    expect(audio.disposed, isFalse);
    stopping.complete();
    await pending;
    expect(audio.disposed, isTrue);
    player.dispose();
  });

  testWidgets(
    'background during native resume releases and blocks new sounds',
    (tester) async {
      final resuming = Completer<void>();
      final audio = _Player(resuming: resuming);
      final player = PulsePlayer(create: () => audio);
      final pending = player.play(PulseCue.star);
      await tester.pump();
      expect(audio.starts, 1);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      try {
        expect(audio.stops, 1);
        resuming.complete();
        await pending;
        await tester.pump();
        expect(audio.playing, isFalse);
        expect(audio.disposed, isTrue);
        await player.play(PulseCue.star);
        expect(audio.starts, 1);
      } finally {
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        player.dispose();
      }
    },
  );
}
