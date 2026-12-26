import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/widget/pull/gsy_rive_pull_animation.dart';

void main() {
  _motionTests();
  test('migration preserves the legacy pull threshold and unbounded time', () {
    expect(gsyRefreshAnimationTime(10, 0, 140), 0);
    expect(gsyRefreshAnimationTime(10, 140, 140), closeTo(3.6, 1e-12));
    expect(gsyRefreshAnimationTime(10, 350, 140), closeTo(2.5, 1e-12));
    expect(gsyRefreshAnimationTime(10, 140 / .6, 140), closeTo(10, 1e-12));
    expect(gsyRefreshAnimationTime(10, 140 / .6 + .01, 140), lessThan(1e-7));
    // Flare applies the last pose beyond the duration, but keeps the raw time
    // when refresh switches into a looping animation. Do not clamp the model.
    expect(gsyRefreshAnimationTime(10, 600, 140), greaterThan(10));
  });
}

void _motionTests() {
  GSYOrbitMotion pull(double extent, {bool armed = false}) =>
      GSYOrbitMotion()
        ..update(extent, refreshing: false, armed: armed, finishing: false);

  test('下拉靠近，星球在定点继续旋转，越线光晕只触发一次', () {
    final close = pull(1.3, armed: true);
    final far = pull(.55);
    final base = pull(1.3);
    for (final m in [close, far, base]) {
      m.advance(.084, reduceMotion: false);
    }
    expect(close.depth, greaterThan(far.depth));
    expect(close.light, closeTo(base.light + .18, 1e-6));
    close.update(1.3, refreshing: false, armed: true, finishing: false);
    for (final m in [close, base]) {
      m.advance(.084, reduceMotion: false);
    }
    expect(close.light, closeTo(base.light, 1e-6));
    close.advance(.8, reduceMotion: false);
    final x = close.longitude;
    final light = close.light;
    close.advance(.5, reduceMotion: false);
    expect(close.longitude, greaterThan(x));
    expect(close.light, isNot(closeTo(light, .01)));
  });

  test('回弹保留速度与经度，松手掠光跟随 Kit 时长，重复布局不重放', () {
    final m = pull(1.35, armed: true)..advance(1, reduceMotion: false);
    final before = m.depth;
    final x = m.longitude;
    m.update(.72, refreshing: false, armed: true, finishing: false);
    expect(m.depth, before);
    m.advance(.08, reduceMotion: false);
    expect(m.depth, inExclusiveRange(.2, before));
    expect(m.longitude, greaterThan(x));
    m.advance(.55, reduceMotion: false);
    final rest = m.depth;
    m.update(.72, refreshing: true, armed: false, finishing: false);
    m.advance(.05, reduceMotion: false);
    expect(m.depth, greaterThan(rest));
    expect(m.flash, closeTo(.05 / .45, .00001));
    m.update(.72, refreshing: true, armed: false, finishing: false);
    m.advance(.45, reduceMotion: false);
    expect(m.flash, 1);
    expect(m.depth, closeTo(rest, .003));
  });

  test('减少动态效果时保持固定姿态，不旋转、闪光或惯性过冲', () {
    final m = pull(1.2, armed: true)..advance(0, reduceMotion: true);
    final staticFrame = (m.depth, m.light, m.longitude, m.flash);
    m.advance(.5, reduceMotion: true);
    expect((m.depth, m.light, m.longitude, m.flash), staticFrame);
    expect(m.flash, 1);
  });

  test('刷新结果只增强一拍边光，球面位置和松手掠光不重置', () {
    final result = pull(.72);
    final baseline = pull(.72);
    for (final m in [result, baseline]) {
      m.update(.72, refreshing: true, armed: false, finishing: false);
      m.advance(1, reduceMotion: false);
    }
    result.pulseLight();
    result.advance(.084, reduceMotion: false);
    baseline.advance(.084, reduceMotion: false);
    expect(result.longitude, baseline.longitude);
    expect(result.depth, baseline.depth);
    expect(result.flash, 1);
    expect(result.light, closeTo(baseline.light + .18, .00001));
    result.advance(.084, reduceMotion: false);
    baseline.advance(.084, reduceMotion: false);
    expect(result.light, closeTo(baseline.light, .00001));
  });
}
