import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_adaptive/foldable_adaptive.dart';
import 'package:foldable_adaptive/src/core/feature_normalizer.dart';
import 'package:foldable_adaptive_platform_interface/foldable_adaptive_platform_interface.dart';

void main() {
  group('FeatureNormalizer', () {
    const windowSize = Size(900, 800);

    test('does not scale platform bounds by DPR', () {
      final feature = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(100, 100, 50, 700),
        axis: PlatformFoldAxis.vertical,
        state: PlatformFoldFeatureState.halfOpened,
        occlusion: PlatformFoldOcclusion.none,
        isSeparating: true,
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        feature,
      ], windowSize);
      expect(result, hasLength(1));
      expect(result.single.bounds, const Rect.fromLTWH(100, 100, 50, 700));
      expect(result.single.source, FoldDataSource.native);
    });

    test('passes through a valid feature', () {
      final feature = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(100, 100, 50, 700),
        axis: PlatformFoldAxis.vertical,
        state: PlatformFoldFeatureState.halfOpened,
        occlusion: PlatformFoldOcclusion.none,
        isSeparating: true,
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        feature,
      ], windowSize);
      expect(result.single.axis, FoldAxis.vertical);
      expect(result.single.state, FoldFeatureState.halfOpened);
      expect(result.single.occlusion, FoldOcclusion.none);
      expect(result.single.isSeparating, isTrue);
    });

    test('clips a partially visible feature to the window', () {
      final feature = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(850, 750, 100, 100),
        axis: PlatformFoldAxis.horizontal,
        state: PlatformFoldFeatureState.flat,
        occlusion: PlatformFoldOcclusion.full,
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        feature,
      ], windowSize);
      expect(result.single.bounds, const Rect.fromLTWH(850, 750, 50, 50));
    });

    test('keeps a feature with negative left/top that still intersects', () {
      final feature = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(-10, -20, 100, 100),
        axis: PlatformFoldAxis.horizontal,
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        feature,
      ], windowSize);
      expect(result.single.bounds, const Rect.fromLTWH(0, 0, 90, 80));
    });

    test('drops a feature with negative width', () {
      final feature = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(100, 100, -1, 100),
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        feature,
      ], windowSize);
      expect(result, isEmpty);
    });

    test('drops a feature with negative height', () {
      final feature = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(100, 100, 100, -1),
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        feature,
      ], windowSize);
      expect(result, isEmpty);
    });

    test('drops a feature with NaN coordinates', () {
      final feature = PlatformFoldFeature(
        bounds: Rect.fromLTWH(double.nan, 100, 100, 100),
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        feature,
      ], windowSize);
      expect(result, isEmpty);
    });

    test('drops a feature with infinite dimensions', () {
      final feature = PlatformFoldFeature(
        bounds: Rect.fromLTWH(0, 0, double.infinity, 100),
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        feature,
      ], windowSize);
      expect(result, isEmpty);
    });

    test('drops a feature fully outside the window', () {
      final feature = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(1000, 1000, 50, 50),
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        feature,
      ], windowSize);
      expect(result, isEmpty);
    });

    test('drops a positive-area feature fully outside horizontally', () {
      final right = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(1000, 100, 50, 50),
      );
      final left = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(-100, 100, 50, 50),
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        right,
        left,
      ], windowSize);
      expect(result, isEmpty);
    });

    test('drops a positive-area feature fully outside vertically', () {
      final below = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(100, 1000, 50, 50),
      );
      final above = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(100, -100, 50, 50),
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        below,
        above,
      ], windowSize);
      expect(result, isEmpty);
    });

    test('drops a zero-width feature fully outside horizontally', () {
      final feature = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(1000, 0, 0, 800),
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        feature,
      ], windowSize);
      expect(result, isEmpty);
    });

    test('drops a zero-height feature fully outside vertically', () {
      final feature = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(0, 1000, 900, 0),
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        feature,
      ], windowSize);
      expect(result, isEmpty);
    });

    test(
      'drops a positive-area rectangle touching an edge outside the window',
      () {
        final touchesLeft = PlatformFoldFeature(
          bounds: const Rect.fromLTWH(-50, 100, 50, 50),
        );
        final touchesRight = PlatformFoldFeature(
          bounds: const Rect.fromLTWH(900, 100, 50, 50),
        );
        final touchesTop = PlatformFoldFeature(
          bounds: const Rect.fromLTWH(100, -50, 50, 50),
        );
        final touchesBottom = PlatformFoldFeature(
          bounds: const Rect.fromLTWH(100, 800, 50, 50),
        );
        final result = FeatureNormalizer.normalizePlatformFeatures([
          touchesLeft,
          touchesRight,
          touchesTop,
          touchesBottom,
        ], windowSize);
        expect(result, isEmpty);
      },
    );

    test('preserves a zero-width vertical crease on the left edge', () {
      final feature = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(0, 0, 0, 800),
        axis: PlatformFoldAxis.vertical,
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        feature,
      ], windowSize);
      expect(result, hasLength(1));
      expect(result.single.bounds, const Rect.fromLTWH(0, 0, 0, 800));
    });

    test('preserves a zero-width vertical crease on the right edge', () {
      final feature = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(900, 0, 0, 800),
        axis: PlatformFoldAxis.vertical,
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        feature,
      ], windowSize);
      expect(result, hasLength(1));
      expect(result.single.bounds, const Rect.fromLTWH(900, 0, 0, 800));
    });

    test('preserves a zero-height horizontal crease on the top edge', () {
      final feature = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(0, 0, 900, 0),
        axis: PlatformFoldAxis.horizontal,
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        feature,
      ], windowSize);
      expect(result, hasLength(1));
      expect(result.single.bounds, const Rect.fromLTWH(0, 0, 900, 0));
    });

    test('preserves a zero-height horizontal crease on the bottom edge', () {
      final feature = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(0, 800, 900, 0),
        axis: PlatformFoldAxis.horizontal,
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        feature,
      ], windowSize);
      expect(result, hasLength(1));
      expect(result.single.bounds, const Rect.fromLTWH(0, 800, 900, 0));
    });

    test('preserves a zero-width vertical crease that spans the window', () {
      final feature = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(450, 0, 0, 800),
        axis: PlatformFoldAxis.vertical,
        state: PlatformFoldFeatureState.halfOpened,
        isSeparating: true,
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        feature,
      ], windowSize);
      expect(result, hasLength(1));
      expect(result.single.bounds, const Rect.fromLTWH(450, 0, 0, 800));
      expect(result.single.axis, FoldAxis.vertical);
    });

    test('preserves a zero-height horizontal crease that spans the window', () {
      final feature = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(0, 400, 900, 0),
        axis: PlatformFoldAxis.horizontal,
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        feature,
      ], windowSize);
      expect(result, hasLength(1));
      expect(result.single.bounds, const Rect.fromLTWH(0, 400, 900, 0));
      expect(result.single.axis, FoldAxis.horizontal);
    });

    test('drops a zero-area point feature', () {
      final feature = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(100, 100, 0, 0),
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        feature,
      ], windowSize);
      expect(result, isEmpty);
    });

    test('skips malformed siblings without affecting valid features', () {
      final valid = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(100, 100, 50, 50),
      );
      final invalid = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(double.nan, 0, 10, 10),
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        valid,
        invalid,
      ], windowSize);
      expect(result, hasLength(1));
      expect(result.single.bounds, valid.bounds);
    });

    test('maps Flutter hinge to full occlusion and separating', () {
      final feature = DisplayFeature(
        bounds: const Rect.fromLTWH(445, 0, 10, 800),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.postureFlat,
      );
      final result = FeatureNormalizer.normalizeDisplayFeatures([
        feature,
      ], windowSize);
      expect(result, hasLength(1));
      expect(result.single.occlusion, FoldOcclusion.full);
      expect(result.single.isSeparating, isTrue);
      expect(result.single.state, FoldFeatureState.flat);
      expect(result.single.source, FoldDataSource.flutterDisplayFeature);
    });

    test('maps Flutter fold to none occlusion and half-open separating', () {
      final feature = DisplayFeature(
        bounds: const Rect.fromLTWH(445, 0, 10, 800),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureHalfOpened,
      );
      final result = FeatureNormalizer.normalizeDisplayFeatures([
        feature,
      ], windowSize);
      expect(result, hasLength(1));
      expect(result.single.occlusion, FoldOcclusion.none);
      expect(result.single.isSeparating, isTrue);
      expect(result.single.state, FoldFeatureState.halfOpened);
    });

    test('maps Flutter fold flat to non-separating', () {
      final feature = DisplayFeature(
        bounds: const Rect.fromLTWH(445, 0, 10, 800),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureFlat,
      );
      final result = FeatureNormalizer.normalizeDisplayFeatures([
        feature,
      ], windowSize);
      expect(result.single.occlusion, FoldOcclusion.none);
      expect(result.single.isSeparating, isFalse);
      expect(result.single.state, FoldFeatureState.flat);
    });

    test('ignores Flutter cutout and unknown display features', () {
      final cutout = DisplayFeature(
        bounds: const Rect.fromLTWH(0, 0, 50, 20),
        type: DisplayFeatureType.cutout,
        state: DisplayFeatureState.unknown,
      );
      final unknown = DisplayFeature(
        bounds: const Rect.fromLTWH(0, 0, 10, 10),
        type: DisplayFeatureType.unknown,
        state: DisplayFeatureState.unknown,
      );
      final result = FeatureNormalizer.normalizeDisplayFeatures([
        cutout,
        unknown,
      ], windowSize);
      expect(result, isEmpty);
    });

    test('determines vertical axis from tall geometry', () {
      final feature = DisplayFeature(
        bounds: const Rect.fromLTWH(445, 0, 10, 800),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureHalfOpened,
      );
      final result = FeatureNormalizer.normalizeDisplayFeatures([
        feature,
      ], windowSize);
      expect(result.single.axis, FoldAxis.vertical);
    });

    test('determines horizontal axis from wide geometry', () {
      final feature = DisplayFeature(
        bounds: const Rect.fromLTWH(0, 395, 900, 10),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureHalfOpened,
      );
      final result = FeatureNormalizer.normalizeDisplayFeatures([
        feature,
      ], windowSize);
      expect(result.single.axis, FoldAxis.horizontal);
    });

    test('marks ambiguous equal-axis geometry as unknown', () {
      final feature = DisplayFeature(
        bounds: const Rect.fromLTWH(100, 100, 10, 10),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureHalfOpened,
      );
      final result = FeatureNormalizer.normalizeDisplayFeatures([
        feature,
      ], windowSize);
      expect(result.single.axis, FoldAxis.unknown);
    });

    test(
      'infers vertical axis from original bounds when clipped at top and bottom edges',
      () {
        final feature = DisplayFeature(
          bounds: const Rect.fromLTWH(445, -10, 10, 820),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        );
        final result = FeatureNormalizer.normalizeDisplayFeatures([
          feature,
        ], windowSize);
        expect(result.single.axis, FoldAxis.vertical);
      },
    );

    test(
      'infers horizontal axis from original bounds when clipped at left and right edges',
      () {
        final feature = DisplayFeature(
          bounds: const Rect.fromLTWH(-10, 395, 920, 10),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        );
        final result = FeatureNormalizer.normalizeDisplayFeatures([
          feature,
        ], windowSize);
        expect(result.single.axis, FoldAxis.horizontal);
      },
    );

    test(
      'infers vertical axis from original bounds when clipped dimensions become square',
      () {
        final feature = DisplayFeature(
          bounds: const Rect.fromLTWH(0, -100, 800, 950),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        );
        final result = FeatureNormalizer.normalizeDisplayFeatures([
          feature,
        ], windowSize);
        expect(result.single.axis, FoldAxis.vertical);
      },
    );

    test(
      'infers horizontal axis from original bounds when clipped dimensions become square',
      () {
        final feature = DisplayFeature(
          bounds: const Rect.fromLTWH(-100, 0, 950, 900),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        );
        final result = FeatureNormalizer.normalizeDisplayFeatures([
          feature,
        ], windowSize);
        expect(result.single.axis, FoldAxis.horizontal);
      },
    );

    test(
      'keeps ambiguous original axis unknown even if clipped shape is oriented',
      () {
        final feature = DisplayFeature(
          bounds: const Rect.fromLTWH(-10, -20, 810, 810),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        );
        final result = FeatureNormalizer.normalizeDisplayFeatures([
          feature,
        ], windowSize);
        expect(result.single.axis, FoldAxis.unknown);
      },
    );

    test('returns empty list for an invalid window', () {
      final feature = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(0, 0, 10, 10),
      );
      expect(
        FeatureNormalizer.normalizePlatformFeatures([feature], Size.zero),
        isEmpty,
      );
      expect(
        FeatureNormalizer.normalizePlatformFeatures([
          feature,
        ], const Size(double.infinity, 800)),
        isEmpty,
      );
    });

    test('maps platform enums one-to-one and preserves native source', () {
      final feature = PlatformFoldFeature(
        bounds: const Rect.fromLTWH(100, 100, 50, 50),
        axis: PlatformFoldAxis.horizontal,
        state: PlatformFoldFeatureState.folded,
        occlusion: PlatformFoldOcclusion.full,
        isSeparating: true,
      );
      final result = FeatureNormalizer.normalizePlatformFeatures([
        feature,
      ], windowSize);
      expect(result.single.source, FoldDataSource.native);
      expect(result.single.axis, FoldAxis.horizontal);
      expect(result.single.state, FoldFeatureState.folded);
      expect(result.single.occlusion, FoldOcclusion.full);
    });
  });
}
