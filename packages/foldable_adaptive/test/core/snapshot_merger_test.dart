import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_adaptive/foldable_adaptive.dart';
import 'package:foldable_adaptive/src/core/snapshot_merger.dart';
import 'package:foldable_adaptive_platform_interface/foldable_adaptive_platform_interface.dart';

void main() {
  group('SnapshotMerger', () {
    const windowSize = Size(900, 800);
    const dpr = 2.5;

    PlatformFoldableSnapshot platformSnapshot({
      bool available = true,
      bool isFoldable = true,
      PlatformFoldPosture posture = PlatformFoldPosture.unknown,
      PlatformFoldableCapabilities capabilities =
          const PlatformFoldableCapabilities(),
      List<PlatformFoldFeature> features = const [],
    }) {
      return PlatformFoldableSnapshot.fromMap({
        'schemaVersion': 1,
        'available': available,
        'isFoldable': isFoldable,
        'posture': posture.name,
        'windowWidth': windowSize.width,
        'windowHeight': windowSize.height,
        'devicePixelRatio': dpr,
        'capabilities': {
          'foldability': capabilities.foldability,
          'posture': capabilities.posture,
          'featureBounds': capabilities.featureBounds,
          'occlusion': capabilities.occlusion,
          'separation': capabilities.separation,
          'liveUpdates': capabilities.liveUpdates,
        },
        'features': features
            .map(
              (f) => {
                'left': f.bounds.left,
                'top': f.bounds.top,
                'width': f.bounds.width,
                'height': f.bounds.height,
                'axis': f.axis.name,
                'state': f.state.name,
                'occlusion': f.occlusion.name,
                'isSeparating': f.isSeparating,
              },
            )
            .toList(),
      });
    }

    FoldableSnapshot merge({
      required PlatformFoldableSnapshot platformSnapshot,
      required List<DisplayFeature> displayFeatures,
      bool liveUpdates = false,
    }) {
      return SnapshotMerger.merge(
        windowSize: windowSize,
        devicePixelRatio: dpr,
        platformSnapshot: platformSnapshot,
        displayFeatures: displayFeatures,
        liveUpdates: liveUpdates,
      );
    }

    test('native posture takes precedence over Flutter', () {
      final platform = platformSnapshot(
        posture: PlatformFoldPosture.flat,
        capabilities: const PlatformFoldableCapabilities(posture: true),
      );
      final displayFeatures = [
        DisplayFeature(
          bounds: const Rect.fromLTWH(445, 0, 10, 800),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        ),
      ];
      final result = merge(
        platformSnapshot: platform,
        displayFeatures: displayFeatures,
      );
      expect(result.posture, FoldPosture.flat);
    });

    test('Flutter fills missing native posture with halfOpened', () {
      final platform = platformSnapshot(
        posture: PlatformFoldPosture.unknown,
        capabilities: const PlatformFoldableCapabilities(),
      );
      final displayFeatures = [
        DisplayFeature(
          bounds: const Rect.fromLTWH(445, 0, 10, 800),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        ),
      ];
      final result = merge(
        platformSnapshot: platform,
        displayFeatures: displayFeatures,
      );
      expect(result.posture, FoldPosture.halfOpened);
    });

    test('Flutter posture strength prefers halfOpened over flat', () {
      final platform = platformSnapshot(posture: PlatformFoldPosture.unknown);
      final displayFeatures = [
        DisplayFeature(
          bounds: const Rect.fromLTWH(0, 200, 900, 10),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureFlat,
        ),
        DisplayFeature(
          bounds: const Rect.fromLTWH(445, 0, 10, 800),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        ),
      ];
      final result = merge(
        platformSnapshot: platform,
        displayFeatures: displayFeatures,
      );
      expect(result.posture, FoldPosture.halfOpened);
    });

    test(
      'ignores native isFoldable when native foldability capability is false',
      () {
        final platform = platformSnapshot(
          isFoldable: true,
          capabilities: const PlatformFoldableCapabilities(foldability: false),
        );
        final result = merge(
          platformSnapshot: platform,
          displayFeatures: const [],
        );
        expect(result.isFoldable, isFalse);
      },
    );

    test(
      'derives isFoldable from Flutter features when native foldability is false',
      () {
        final platform = platformSnapshot(
          isFoldable: false,
          capabilities: const PlatformFoldableCapabilities(foldability: false),
        );
        final displayFeatures = [
          DisplayFeature(
            bounds: const Rect.fromLTWH(445, 0, 10, 800),
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ];
        final result = merge(
          platformSnapshot: platform,
          displayFeatures: displayFeatures,
        );
        expect(result.isFoldable, isTrue);
      },
    );

    test(
      'derives isFoldable from native features when native foldability is false',
      () {
        final platform = platformSnapshot(
          isFoldable: false,
          capabilities: const PlatformFoldableCapabilities(
            foldability: false,
            featureBounds: true,
          ),
          features: [
            PlatformFoldFeature(
              bounds: const Rect.fromLTWH(440, 0, 20, 800),
              axis: PlatformFoldAxis.vertical,
              state: PlatformFoldFeatureState.halfOpened,
              occlusion: PlatformFoldOcclusion.none,
              isSeparating: true,
            ),
          ],
        );
        final result = merge(
          platformSnapshot: platform,
          displayFeatures: const [],
        );
        expect(result.isFoldable, isTrue);
      },
    );

    test(
      'native isFoldable is authoritative when foldability capability is true',
      () {
        final platform = platformSnapshot(
          isFoldable: false,
          capabilities: const PlatformFoldableCapabilities(foldability: true),
        );
        final displayFeatures = [
          DisplayFeature(
            bounds: const Rect.fromLTWH(445, 0, 10, 800),
            type: DisplayFeatureType.hinge,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ];
        final result = merge(
          platformSnapshot: platform,
          displayFeatures: displayFeatures,
        );
        expect(result.isFoldable, isFalse);
      },
    );

    test(
      'genuine fold feature makes isFoldable true when native foldability is absent',
      () {
        final platform = platformSnapshot(
          isFoldable: false,
          capabilities: const PlatformFoldableCapabilities(),
        );
        final displayFeatures = [
          DisplayFeature(
            bounds: const Rect.fromLTWH(445, 0, 10, 800),
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ];
        final result = merge(
          platformSnapshot: platform,
          displayFeatures: displayFeatures,
        );
        expect(result.isFoldable, isTrue);
      },
    );

    test('native features take precedence over Flutter geometry', () {
      final platform = platformSnapshot(
        capabilities: const PlatformFoldableCapabilities(
          featureBounds: true,
          posture: true,
        ),
        features: [
          PlatformFoldFeature(
            bounds: const Rect.fromLTWH(440, 0, 20, 800),
            axis: PlatformFoldAxis.vertical,
            state: PlatformFoldFeatureState.halfOpened,
            occlusion: PlatformFoldOcclusion.none,
            isSeparating: true,
          ),
        ],
      );
      final displayFeatures = [
        DisplayFeature(
          bounds: const Rect.fromLTWH(445, 0, 10, 800),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureFlat,
        ),
      ];
      final result = merge(
        platformSnapshot: platform,
        displayFeatures: displayFeatures,
      );
      expect(result.features, hasLength(1));
      expect(
        result.features.single.bounds,
        const Rect.fromLTWH(440, 0, 20, 800),
      );
      expect(result.features.single.state, FoldFeatureState.halfOpened);
      expect(result.features.single.source, FoldDataSource.native);
    });

    test(
      'one-to-one matching pairs each Flutter feature with nearest native',
      () {
        final platform = platformSnapshot(
          capabilities: const PlatformFoldableCapabilities(featureBounds: true),
          features: [
            PlatformFoldFeature(
              bounds: const Rect.fromLTWH(440, 0, 20, 800),
              axis: PlatformFoldAxis.vertical,
              state: PlatformFoldFeatureState.halfOpened,
              occlusion: PlatformFoldOcclusion.none,
              isSeparating: true,
            ),
            PlatformFoldFeature(
              bounds: const Rect.fromLTWH(0, 200, 900, 10),
              axis: PlatformFoldAxis.horizontal,
              state: PlatformFoldFeatureState.flat,
              occlusion: PlatformFoldOcclusion.none,
              isSeparating: false,
            ),
          ],
        );
        final displayFeatures = [
          DisplayFeature(
            bounds: const Rect.fromLTWH(445, 0, 10, 800),
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureHalfOpened,
          ),
          DisplayFeature(
            bounds: const Rect.fromLTWH(0, 201, 900, 10),
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ];
        final result = merge(
          platformSnapshot: platform,
          displayFeatures: displayFeatures,
        );
        expect(result.features, hasLength(2));
        final vertical = result.features.firstWhere(
          (f) => f.axis == FoldAxis.vertical,
        );
        final horizontal = result.features.firstWhere(
          (f) => f.axis == FoldAxis.horizontal,
        );
        expect(vertical.source, FoldDataSource.native);
        expect(horizontal.source, FoldDataSource.native);
        expect(vertical.bounds, const Rect.fromLTWH(440, 0, 20, 800));
        expect(horizontal.bounds, const Rect.fromLTWH(0, 200, 900, 10));
      },
    );

    test(
      'Flutter fills native unknown axis/state/occlusion for overlapping feature',
      () {
        final platform = platformSnapshot(
          capabilities: const PlatformFoldableCapabilities(featureBounds: true),
          features: [
            PlatformFoldFeature(
              bounds: const Rect.fromLTWH(440, 0, 20, 800),
              axis: PlatformFoldAxis.unknown,
              state: PlatformFoldFeatureState.unknown,
              occlusion: PlatformFoldOcclusion.unknown,
              isSeparating: false,
            ),
          ],
        );
        final displayFeatures = [
          DisplayFeature(
            bounds: const Rect.fromLTWH(445, 0, 10, 800),
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ];
        final result = merge(
          platformSnapshot: platform,
          displayFeatures: displayFeatures,
        );
        expect(result.features.single.axis, FoldAxis.vertical);
        expect(result.features.single.state, FoldFeatureState.halfOpened);
        expect(result.features.single.occlusion, FoldOcclusion.none);
      },
    );

    test(
      'respects native isSeparating when native separation capability is true',
      () {
        final platform = platformSnapshot(
          capabilities: const PlatformFoldableCapabilities(
            featureBounds: true,
            separation: true,
          ),
          features: [
            PlatformFoldFeature(
              bounds: const Rect.fromLTWH(440, 0, 20, 800),
              axis: PlatformFoldAxis.vertical,
              state: PlatformFoldFeatureState.halfOpened,
              occlusion: PlatformFoldOcclusion.none,
              isSeparating: false,
            ),
          ],
        );
        final displayFeatures = [
          DisplayFeature(
            bounds: const Rect.fromLTWH(445, 0, 10, 800),
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ];
        final result = merge(
          platformSnapshot: platform,
          displayFeatures: displayFeatures,
        );
        expect(result.features.single.isSeparating, isFalse);
      },
    );

    test(
      'fills isSeparating from Flutter when native separation capability is false',
      () {
        final platform = platformSnapshot(
          capabilities: const PlatformFoldableCapabilities(
            featureBounds: true,
            separation: false,
          ),
          features: [
            PlatformFoldFeature(
              bounds: const Rect.fromLTWH(440, 0, 20, 800),
              axis: PlatformFoldAxis.vertical,
              state: PlatformFoldFeatureState.halfOpened,
              occlusion: PlatformFoldOcclusion.none,
              isSeparating: false,
            ),
          ],
        );
        final displayFeatures = [
          DisplayFeature(
            bounds: const Rect.fromLTWH(445, 0, 10, 800),
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ];
        final result = merge(
          platformSnapshot: platform,
          displayFeatures: displayFeatures,
        );
        expect(result.features.single.isSeparating, isTrue);
      },
    );

    test('deduplicates equivalent fold geometry within tolerance', () {
      final platform = platformSnapshot(
        capabilities: const PlatformFoldableCapabilities(featureBounds: true),
        features: [
          PlatformFoldFeature(
            bounds: const Rect.fromLTWH(440, 0, 20, 800),
            axis: PlatformFoldAxis.vertical,
            state: PlatformFoldFeatureState.halfOpened,
            occlusion: PlatformFoldOcclusion.none,
            isSeparating: true,
          ),
        ],
      );
      final displayFeatures = [
        DisplayFeature(
          bounds: const Rect.fromLTWH(442, 0, 16, 800),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        ),
      ];
      final result = merge(
        platformSnapshot: platform,
        displayFeatures: displayFeatures,
      );
      expect(result.features, hasLength(1));
      expect(result.features.single.source, FoldDataSource.native);
    });

    test(
      'matches equivalent geometry within exactly 1 logical pixel tolerance',
      () {
        final platform = platformSnapshot(
          capabilities: const PlatformFoldableCapabilities(featureBounds: true),
          features: [
            PlatformFoldFeature(
              bounds: const Rect.fromLTWH(440, 0, 20, 800),
              axis: PlatformFoldAxis.vertical,
              state: PlatformFoldFeatureState.halfOpened,
              occlusion: PlatformFoldOcclusion.none,
              isSeparating: true,
            ),
          ],
        );
        final displayFeatures = [
          // Center offset is exactly 1 logical px; top/bottom match exactly.
          DisplayFeature(
            bounds: const Rect.fromLTWH(444, 0, 10, 800),
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ];
        final result = merge(
          platformSnapshot: platform,
          displayFeatures: displayFeatures,
        );
        expect(result.features, hasLength(1));
        expect(result.features.single.source, FoldDataSource.native);
      },
    );

    test(
      'does not match when perpendicular center differs by more than 1 logical pixel',
      () {
        final platform = platformSnapshot(
          capabilities: const PlatformFoldableCapabilities(featureBounds: true),
          features: [
            PlatformFoldFeature(
              bounds: const Rect.fromLTWH(440, 0, 20, 800),
              axis: PlatformFoldAxis.vertical,
              state: PlatformFoldFeatureState.halfOpened,
              occlusion: PlatformFoldOcclusion.none,
              isSeparating: true,
            ),
          ],
        );
        final displayFeatures = [
          DisplayFeature(
            bounds: const Rect.fromLTWH(443.8, 0, 10.2, 800),
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ];
        final result = merge(
          platformSnapshot: platform,
          displayFeatures: displayFeatures,
        );
        expect(result.features, hasLength(2));
      },
    );

    test(
      'does not match when longitudinal start differs by more than 1 logical pixel',
      () {
        final platform = platformSnapshot(
          capabilities: const PlatformFoldableCapabilities(featureBounds: true),
          features: [
            PlatformFoldFeature(
              bounds: const Rect.fromLTWH(440, 0, 20, 800),
              axis: PlatformFoldAxis.vertical,
              state: PlatformFoldFeatureState.halfOpened,
              occlusion: PlatformFoldOcclusion.none,
              isSeparating: true,
            ),
          ],
        );
        final displayFeatures = [
          DisplayFeature(
            bounds: const Rect.fromLTWH(445, 1.0001, 10, 798.9999),
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ];
        final result = merge(
          platformSnapshot: platform,
          displayFeatures: displayFeatures,
        );
        expect(result.features, hasLength(2));
      },
    );

    test(
      'does not merge long partial overlaps with small perpendicular offset',
      () {
        final platform = platformSnapshot(
          capabilities: const PlatformFoldableCapabilities(featureBounds: true),
          features: [
            PlatformFoldFeature(
              bounds: const Rect.fromLTWH(440, 0, 20, 800),
              axis: PlatformFoldAxis.vertical,
              state: PlatformFoldFeatureState.halfOpened,
              occlusion: PlatformFoldOcclusion.none,
              isSeparating: true,
            ),
          ],
        );
        final displayFeatures = [
          DisplayFeature(
            bounds: const Rect.fromLTWH(445, 100, 10, 100),
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ];
        final result = merge(
          platformSnapshot: platform,
          displayFeatures: displayFeatures,
        );
        expect(result.features, hasLength(2));
      },
    );

    test(
      'one-to-one matches two close distinct features without cross merging',
      () {
        final platform = platformSnapshot(
          capabilities: const PlatformFoldableCapabilities(featureBounds: true),
          features: [
            PlatformFoldFeature(
              bounds: const Rect.fromLTWH(190, 0, 20, 800),
              axis: PlatformFoldAxis.vertical,
              state: PlatformFoldFeatureState.halfOpened,
              occlusion: PlatformFoldOcclusion.none,
              isSeparating: true,
            ),
            PlatformFoldFeature(
              bounds: const Rect.fromLTWH(690, 0, 20, 800),
              axis: PlatformFoldAxis.vertical,
              state: PlatformFoldFeatureState.halfOpened,
              occlusion: PlatformFoldOcclusion.none,
              isSeparating: true,
            ),
          ],
        );
        final displayFeatures = [
          // Offset by 1 px toward the other native feature, but still closer to
          // the intended partner and within tolerance.
          DisplayFeature(
            bounds: const Rect.fromLTWH(196, 0, 10, 800),
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureHalfOpened,
          ),
          DisplayFeature(
            bounds: const Rect.fromLTWH(694, 0, 10, 800),
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ];
        final result = merge(
          platformSnapshot: platform,
          displayFeatures: displayFeatures,
        );
        expect(result.features, hasLength(2));
        final left = result.features.firstWhere((f) => f.bounds.left == 190);
        final right = result.features.firstWhere((f) => f.bounds.left == 690);
        expect(left.source, FoldDataSource.native);
        expect(right.source, FoldDataSource.native);
      },
    );

    test('deduplicates zero-width crease lines', () {
      final platform = platformSnapshot(
        capabilities: const PlatformFoldableCapabilities(featureBounds: true),
        features: [
          PlatformFoldFeature(
            bounds: const Rect.fromLTWH(450, 0, 0, 800),
            axis: PlatformFoldAxis.unknown,
            state: PlatformFoldFeatureState.unknown,
            occlusion: PlatformFoldOcclusion.unknown,
            isSeparating: false,
          ),
        ],
      );
      final displayFeatures = [
        DisplayFeature(
          bounds: const Rect.fromLTWH(450, 0, 0, 800),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        ),
      ];
      final result = merge(
        platformSnapshot: platform,
        displayFeatures: displayFeatures,
      );
      expect(result.features, hasLength(1));
      expect(result.features.single.axis, FoldAxis.vertical);
    });

    test('keeps multiple genuinely distinct hinges', () {
      final displayFeatures = [
        DisplayFeature(
          bounds: const Rect.fromLTWH(200, 0, 10, 800),
          type: DisplayFeatureType.hinge,
          state: DisplayFeatureState.postureHalfOpened,
        ),
        DisplayFeature(
          bounds: const Rect.fromLTWH(700, 0, 10, 800),
          type: DisplayFeatureType.hinge,
          state: DisplayFeatureState.postureHalfOpened,
        ),
      ];
      final result = merge(
        platformSnapshot: platformSnapshot(),
        displayFeatures: displayFeatures,
      );
      expect(result.features, hasLength(2));
    });

    test('ignores native features when featureBounds capability is false', () {
      final platform = platformSnapshot(
        capabilities: const PlatformFoldableCapabilities(
          featureBounds: false,
          posture: true,
          foldability: true,
        ),
        features: [
          PlatformFoldFeature(
            bounds: const Rect.fromLTWH(440, 0, 20, 800),
            axis: PlatformFoldAxis.vertical,
            state: PlatformFoldFeatureState.halfOpened,
            occlusion: PlatformFoldOcclusion.none,
            isSeparating: true,
          ),
        ],
      );
      final result = merge(
        platformSnapshot: platform,
        displayFeatures: const [],
      );
      expect(result.features, isEmpty);
      expect(result.isFoldable, isTrue);
    });

    test('ignores native feature state when posture capability is false', () {
      final platform = platformSnapshot(
        capabilities: const PlatformFoldableCapabilities(
          featureBounds: true,
          posture: false,
          foldability: true,
        ),
        features: [
          PlatformFoldFeature(
            bounds: const Rect.fromLTWH(440, 0, 20, 800),
            axis: PlatformFoldAxis.vertical,
            state: PlatformFoldFeatureState.flat,
            occlusion: PlatformFoldOcclusion.none,
            isSeparating: false,
          ),
        ],
      );
      final displayFeatures = [
        DisplayFeature(
          bounds: const Rect.fromLTWH(445, 0, 10, 800),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        ),
      ];
      final result = merge(
        platformSnapshot: platform,
        displayFeatures: displayFeatures,
      );
      expect(result.features.single.state, FoldFeatureState.halfOpened);
    });

    test(
      'ignores native feature occlusion when occlusion capability is false',
      () {
        final platform = platformSnapshot(
          capabilities: const PlatformFoldableCapabilities(
            featureBounds: true,
            occlusion: false,
            foldability: true,
          ),
          features: [
            PlatformFoldFeature(
              bounds: const Rect.fromLTWH(440, 0, 20, 800),
              axis: PlatformFoldAxis.vertical,
              state: PlatformFoldFeatureState.halfOpened,
              occlusion: PlatformFoldOcclusion.full,
              isSeparating: false,
            ),
          ],
        );
        final displayFeatures = [
          DisplayFeature(
            bounds: const Rect.fromLTWH(445, 0, 10, 800),
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ];
        final result = merge(
          platformSnapshot: platform,
          displayFeatures: displayFeatures,
        );
        expect(result.features.single.occlusion, FoldOcclusion.none);
      },
    );

    test('discards invalid Flutter features independently', () {
      final displayFeatures = [
        DisplayFeature(
          bounds: Rect.fromLTWH(double.nan, 0, 10, 800),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        ),
        DisplayFeature(
          bounds: const Rect.fromLTWH(445, 0, 10, 800),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        ),
      ];
      final result = merge(
        platformSnapshot: platformSnapshot(),
        displayFeatures: displayFeatures,
      );
      expect(result.features, hasLength(1));
      expect(
        result.features.single.bounds,
        const Rect.fromLTWH(445, 0, 10, 800),
      );
    });

    test('unavailable native snapshot is ignored for isFoldable', () {
      final platform = platformSnapshot(
        available: false,
        isFoldable: true,
        capabilities: const PlatformFoldableCapabilities(foldability: true),
      );
      final result = merge(
        platformSnapshot: platform,
        displayFeatures: const [],
      );
      expect(result.isFoldable, isFalse);
      expect(result.posture, FoldPosture.unknown);
      expect(result.features, isEmpty);
      expect(result.capabilities, const FoldableCapabilities());
    });

    test('falls back to Flutter when native is unavailable', () {
      final platform = platformSnapshot(available: false);
      final displayFeatures = [
        DisplayFeature(
          bounds: const Rect.fromLTWH(445, 0, 10, 800),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        ),
      ];
      final result = merge(
        platformSnapshot: platform,
        displayFeatures: displayFeatures,
      );
      expect(result.isFoldable, isTrue);
      expect(result.posture, FoldPosture.halfOpened);
      expect(
        result.features.single.source,
        FoldDataSource.flutterDisplayFeature,
      );
    });

    test('empty input produces ordinary responsive snapshot', () {
      final result = merge(
        platformSnapshot: const PlatformFoldableSnapshot.unavailable(),
        displayFeatures: const [],
      );
      expect(result.windowSize, windowSize);
      expect(result.devicePixelRatio, dpr);
      expect(result.isFoldable, isFalse);
      expect(result.posture, FoldPosture.unknown);
      expect(result.features, isEmpty);
      expect(result.capabilities.foldability, isFalse);
      expect(result.capabilities.posture, isFalse);
      expect(result.capabilities.liveUpdates, isFalse);
    });

    test('Flutter fold flat yields separation capability true', () {
      final platform = platformSnapshot(
        capabilities: const PlatformFoldableCapabilities(),
      );
      final displayFeatures = [
        DisplayFeature(
          bounds: const Rect.fromLTWH(445, 0, 10, 800),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureFlat,
        ),
      ];
      final result = merge(
        platformSnapshot: platform,
        displayFeatures: displayFeatures,
      );
      expect(result.capabilities.separation, isTrue);
    });

    test(
      'Flutter fold with unknown state does not yield separation capability',
      () {
        final platform = platformSnapshot(
          capabilities: const PlatformFoldableCapabilities(),
        );
        final displayFeatures = [
          DisplayFeature(
            bounds: const Rect.fromLTWH(445, 0, 10, 800),
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.unknown,
          ),
        ];
        final result = merge(
          platformSnapshot: platform,
          displayFeatures: displayFeatures,
        );
        expect(result.capabilities.separation, isFalse);
      },
    );

    test('liveUpdates capability is true when explicitly enabled', () {
      final platform = platformSnapshot(available: false);
      final result = merge(
        platformSnapshot: platform,
        displayFeatures: const [],
        liveUpdates: true,
      );
      expect(result.capabilities.liveUpdates, isTrue);
    });

    test('liveUpdates capability is not inferred from Flutter features', () {
      final platform = platformSnapshot(
        capabilities: const PlatformFoldableCapabilities(),
      );
      final displayFeatures = [
        DisplayFeature(
          bounds: const Rect.fromLTWH(445, 0, 10, 800),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        ),
      ];
      final result = merge(
        platformSnapshot: platform,
        displayFeatures: displayFeatures,
      );
      expect(result.capabilities.liveUpdates, isFalse);
    });

    test(
      'native isSeparating false is authoritative when separation capability is true',
      () {
        final platform = platformSnapshot(
          capabilities: const PlatformFoldableCapabilities(
            featureBounds: true,
            separation: true,
          ),
          features: [
            PlatformFoldFeature(
              bounds: const Rect.fromLTWH(440, 0, 20, 800),
              axis: PlatformFoldAxis.vertical,
              state: PlatformFoldFeatureState.halfOpened,
              occlusion: PlatformFoldOcclusion.none,
              isSeparating: false,
            ),
          ],
        );
        final displayFeatures = [
          DisplayFeature(
            bounds: const Rect.fromLTWH(445, 0, 10, 800),
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ];
        final result = merge(
          platformSnapshot: platform,
          displayFeatures: displayFeatures,
        );
        expect(result.features.single.isSeparating, isFalse);
      },
    );

    test('capabilities union includes Flutter fallback', () {
      final platform = platformSnapshot(
        capabilities: const PlatformFoldableCapabilities(
          foldability: false,
          posture: false,
          featureBounds: false,
          occlusion: false,
          separation: false,
          liveUpdates: true,
        ),
      );
      final displayFeatures = [
        DisplayFeature(
          bounds: const Rect.fromLTWH(445, 0, 10, 800),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        ),
      ];
      final result = merge(
        platformSnapshot: platform,
        displayFeatures: displayFeatures,
      );
      expect(result.capabilities.foldability, isTrue);
      expect(result.capabilities.posture, isTrue);
      expect(result.capabilities.featureBounds, isTrue);
      expect(result.capabilities.occlusion, isTrue);
      expect(result.capabilities.separation, isTrue);
      expect(result.capabilities.liveUpdates, isTrue);
    });
  });
}
