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

  test(
    'each exported scene has a bundled, non-silent mono WAV and a bounded pop',
    () async {
      for (final cue in PulseCue.values) {
        final wav = await rootBundle.load('static/audio/${cue.name}.wav');
        expect(wav.getUint16(22, Endian.little), 1);
        expect(wav.getUint32(24, Endian.little), 24000);
        expect(wav.getUint16(34, Endian.little), 16);
        expect(wav.getUint32(40, Endian.little), wav.lengthInBytes - 44);
        expect(Uint8List.sublistView(wav, 44).any((b) => b != 0), isTrue);
        expect(cue.scale(0), 1);
        expect(cue.scale(.06), greaterThan(1));
        expect(cue.scale(1), 1);
      }
    },
  );

  testWidgets('each cue selects its own asset and stops the preceding sound', (
    tester,
  ) async {
    final sounds = <_Player>[];
    final player = PulsePlayer(
      create: () {
        sounds.add(_Player());
        return sounds.last;
      },
    );
    for (final cue in PulseCue.values) {
      await player.play(cue);
      expect(sounds.last.asset, '${cue.name}.wav');
      expect(sounds.where((sound) => sound.playing).single, sounds.last);
    }
    player.dispose();
    await tester.pump();
    expect(sounds.every((sound) => sound.disposed), isTrue);
  });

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
    final pending = player.play(PulseCue.armed);
    await tester.pump();
    expect(first.asset, 'armed.wav');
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
      final pending = player.play(PulseCue.enable);
      await tester.pump();
      expect(first.asset, 'enable.wav');
      player.stop();
      final next = player.play(PulseCue.enable);
      loading.complete();
      await tester.pump();
      expect(first.starts, 0);
      expect(created, 1);
      releasing.complete();
      await Future.wait([pending, next]);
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
    final attempt = player.play(PulseCue.tab);
    await tester.pump();
    gate.completeError(StateError('output unavailable'), StackTrace.empty);
    await attempt;
    expect(first.starts, 0);
    expect(first.disposed, isTrue);
    await player.play(PulseCue.tab);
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
    final pending = player.play(PulseCue.tab);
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
      final pending = player.play(PulseCue.tab);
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
