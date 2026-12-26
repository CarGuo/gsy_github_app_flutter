import 'dart:ui' show DisplayFeature, DisplayFeatureType;

import 'package:material_ui/material_ui.dart';

/// 响应式布局断点（对齐 Material 3 Window Size Classes）。
///
/// - compact  = `[0, 600)`
/// - medium   = `[600, 840)`
/// - expanded = `[840, ∞)`
///
/// 手机横屏（宽 ≥ 600 但高 < 500）视为"窄条"，仍走 compact 骨架，
/// 不做 Master-Detail（高度不足以看 detail）。
class GSYBreakpoints {
  const new _();

  static const double compactMax = 600;
  static const double mediumMax = 840;

  static const double narrowHeightLimit = 500;

  static const double cardMaxWidth = 720;

  static const double railWidth = 96;
  static const double railExtendedWidth = 240;

  static const double masterMinWidth = 320;
  static const double masterMaxRatio = 0.42;
}

enum GSYWindowSize { compact, medium, expanded }

GSYWindowSize gsyWindowSizeFromWidth(double width) {
  if (width < GSYBreakpoints.compactMax) return GSYWindowSize.compact;
  if (width < GSYBreakpoints.mediumMax) return GSYWindowSize.medium;
  return GSYWindowSize.expanded;
}

extension GSYResponsiveContext on BuildContext {
  GSYWindowSize get windowSize =>
      gsyWindowSizeFromWidth(MediaQuery.sizeOf(this).width);

  bool get isCompactWindow => windowSize == GSYWindowSize.compact;
  bool get isMediumWindow => windowSize == GSYWindowSize.medium;
  bool get isExpandedWindow => windowSize == GSYWindowSize.expanded;

  bool get isNarrowHeight =>
      MediaQuery.sizeOf(this).height < GSYBreakpoints.narrowHeightLimit;

  // 8.2.4：中等宽度的折叠内屏按真实竖向折痕分栏。保留普通平板的
  // 840dp 断点，不用宽高比猜设备。两侧都要能容纳一张完整的窄屏卡片。
  ({double width, double detailWidth, double gap})? get foldPanes {
    if (!isMediumWindow || isNarrowHeight) return null;
    final bounds = verticalHinge?.bounds;
    if (bounds == null) return null;
    final padding = MediaQuery.viewPaddingOf(this);
    final gap = bounds.width < 1 ? 1.0 : bounds.width;
    final left = bounds.center.dx - gap / 2 - padding.left;
    final right = MediaQuery.sizeOf(this).width -
        padding.right - bounds.center.dx - gap / 2;
    if (left < GSYBreakpoints.masterMinWidth ||
        right < GSYBreakpoints.masterMinWidth) {
      return null;
    }
    return (width: left + gap + right, detailWidth: right, gap: gap);
  }

  bool get canShowTwoPane =>
      !isNarrowHeight && (isExpandedWindow || foldPanes != null);

  DisplayFeature? get verticalHinge {
    for (final feature in MediaQuery.displayFeaturesOf(this)) {
      final isFoldOrHinge = feature.type == DisplayFeatureType.fold ||
          feature.type == DisplayFeatureType.hinge;
      if (!isFoldOrHinge) continue;
      final isVertical = feature.bounds.width < feature.bounds.height;
      if (!isVertical) continue;
      return feature;
    }
    return null;
  }
}
