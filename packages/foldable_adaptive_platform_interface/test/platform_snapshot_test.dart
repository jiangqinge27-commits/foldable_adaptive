import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_adaptive_platform_interface/foldable_adaptive_platform_interface.dart';

void main() {
  group('Platform enums', () {
    test('PlatformFoldPosture parses known values and defaults to unknown', () {
      expect(PlatformFoldPosture.parse('folded'), PlatformFoldPosture.folded);
      expect(
        PlatformFoldPosture.parse('halfOpened'),
        PlatformFoldPosture.halfOpened,
      );
      expect(PlatformFoldPosture.parse('flat'), PlatformFoldPosture.flat);
      expect(PlatformFoldPosture.parse('unknown'), PlatformFoldPosture.unknown);
      expect(PlatformFoldPosture.parse(null), PlatformFoldPosture.unknown);
      expect(
        PlatformFoldPosture.parse('futurePosture'),
        PlatformFoldPosture.unknown,
      );
    });

    test('PlatformFoldAxis parses known values and defaults to unknown', () {
      expect(PlatformFoldAxis.parse('vertical'), PlatformFoldAxis.vertical);
      expect(PlatformFoldAxis.parse('horizontal'), PlatformFoldAxis.horizontal);
      expect(PlatformFoldAxis.parse('unknown'), PlatformFoldAxis.unknown);
      expect(PlatformFoldAxis.parse(null), PlatformFoldAxis.unknown);
      expect(PlatformFoldAxis.parse('diagonal'), PlatformFoldAxis.unknown);
    });

    test(
      'PlatformFoldFeatureState parses known values and defaults to unknown',
      () {
        expect(
          PlatformFoldFeatureState.parse('folded'),
          PlatformFoldFeatureState.folded,
        );
        expect(
          PlatformFoldFeatureState.parse('halfOpened'),
          PlatformFoldFeatureState.halfOpened,
        );
        expect(
          PlatformFoldFeatureState.parse('flat'),
          PlatformFoldFeatureState.flat,
        );
        expect(
          PlatformFoldFeatureState.parse('unknown'),
          PlatformFoldFeatureState.unknown,
        );
        expect(
          PlatformFoldFeatureState.parse(null),
          PlatformFoldFeatureState.unknown,
        );
        expect(
          PlatformFoldFeatureState.parse('full'),
          PlatformFoldFeatureState.unknown,
        );
      },
    );

    test(
      'PlatformFoldOcclusion parses known values and defaults to unknown',
      () {
        expect(PlatformFoldOcclusion.parse('none'), PlatformFoldOcclusion.none);
        expect(PlatformFoldOcclusion.parse('full'), PlatformFoldOcclusion.full);
        expect(
          PlatformFoldOcclusion.parse('unknown'),
          PlatformFoldOcclusion.unknown,
        );
        expect(
          PlatformFoldOcclusion.parse(null),
          PlatformFoldOcclusion.unknown,
        );
        expect(
          PlatformFoldOcclusion.parse('partial'),
          PlatformFoldOcclusion.unknown,
        );
      },
    );
  });

  group('PlatformFoldableCapabilities', () {
    test('defaults to all false when values are missing or malformed', () {
      const caps = PlatformFoldableCapabilities();
      expect(caps.foldability, false);
      expect(caps.posture, false);
      expect(caps.featureBounds, false);
      expect(caps.occlusion, false);
      expect(caps.separation, false);
      expect(caps.liveUpdates, false);
    });

    test('parses all true from map', () {
      final caps = PlatformFoldableCapabilities.fromMap(<Object?, Object?>{
        'foldability': true,
        'posture': true,
        'featureBounds': true,
        'occlusion': true,
        'separation': true,
        'liveUpdates': true,
      });
      expect(caps.foldability, true);
      expect(caps.posture, true);
      expect(caps.featureBounds, true);
      expect(caps.occlusion, true);
      expect(caps.separation, true);
      expect(caps.liveUpdates, true);
    });

    test('ignores non-bool values and uses false', () {
      final caps = PlatformFoldableCapabilities.fromMap(<Object?, Object?>{
        'foldability': 'yes',
        'posture': 1,
      });
      expect(caps.foldability, false);
      expect(caps.posture, false);
      expect(caps.featureBounds, false);
    });

    test('supports value equality', () {
      const a = PlatformFoldableCapabilities(foldability: true);
      const b = PlatformFoldableCapabilities(foldability: true);
      const c = PlatformFoldableCapabilities();
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
    });
  });

  group('PlatformFoldFeature', () {
    test('parses exact feature and does not scale bounds by DPR', () {
      final feature = PlatformFoldFeature.fromMap(<Object?, Object?>{
        'left': 440.0,
        'top': 0.0,
        'width': 20.0,
        'height': 800.0,
        'axis': 'vertical',
        'state': 'halfOpened',
        'occlusion': 'full',
        'isSeparating': true,
      })!;
      expect(feature.bounds, const Rect.fromLTWH(440, 0, 20, 800));
      expect(feature.axis, PlatformFoldAxis.vertical);
      expect(feature.state, PlatformFoldFeatureState.halfOpened);
      expect(feature.occlusion, PlatformFoldOcclusion.full);
      expect(feature.isSeparating, true);
    });

    test('accepts int numeric inputs', () {
      final feature = PlatformFoldFeature.fromMap(<Object?, Object?>{
        'left': 440,
        'top': 0,
        'width': 20,
        'height': 800,
      })!;
      expect(feature.bounds, const Rect.fromLTWH(440, 0, 20, 800));
    });

    test('uses unknown defaults for missing optional enums', () {
      final feature = PlatformFoldFeature.fromMap(<Object?, Object?>{
        'left': 0.0,
        'top': 0.0,
        'width': 10.0,
        'height': 10.0,
      })!;
      expect(feature.axis, PlatformFoldAxis.unknown);
      expect(feature.state, PlatformFoldFeatureState.unknown);
      expect(feature.occlusion, PlatformFoldOcclusion.unknown);
      expect(feature.isSeparating, false);
    });

    test('rejects non-finite geometry', () {
      expect(
        PlatformFoldFeature.fromMap(<Object?, Object?>{
          'left': double.infinity,
          'top': 0.0,
          'width': 10.0,
          'height': 10.0,
        }),
        isNull,
      );
      expect(
        PlatformFoldFeature.fromMap(<Object?, Object?>{
          'left': double.nan,
          'top': 0.0,
          'width': 10.0,
          'height': 10.0,
        }),
        isNull,
      );
    });

    test('rejects missing geometry', () {
      expect(
        PlatformFoldFeature.fromMap(<Object?, Object?>{'left': 0.0}),
        isNull,
      );
    });

    test('rejects negative width and height', () {
      expect(
        PlatformFoldFeature.fromMap(<Object?, Object?>{
          'left': 0.0,
          'top': 0.0,
          'width': -1.0,
          'height': 10.0,
        }),
        isNull,
      );
      expect(
        PlatformFoldFeature.fromMap(<Object?, Object?>{
          'left': 0.0,
          'top': 0.0,
          'width': 10.0,
          'height': -1.0,
        }),
        isNull,
      );
    });

    test('allows negative left and top', () {
      final feature = PlatformFoldFeature.fromMap(<Object?, Object?>{
        'left': -10.0,
        'top': -20.0,
        'width': 5.0,
        'height': 5.0,
      })!;
      expect(feature.bounds, const Rect.fromLTWH(-10, -20, 5, 5));
    });

    test('zero width and height are valid', () {
      final feature = PlatformFoldFeature.fromMap(<Object?, Object?>{
        'left': 0.0,
        'top': 0.0,
        'width': 0.0,
        'height': 0.0,
      })!;
      expect(feature.bounds, Rect.zero);
    });

    test('supports value equality', () {
      const a = PlatformFoldFeature(
        bounds: Rect.fromLTWH(0, 0, 10, 10),
        axis: PlatformFoldAxis.horizontal,
      );
      const b = PlatformFoldFeature(
        bounds: Rect.fromLTWH(0, 0, 10, 10),
        axis: PlatformFoldAxis.horizontal,
      );
      const c = PlatformFoldFeature(bounds: Rect.fromLTWH(1, 0, 10, 10));
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
    });
  });

  group('PlatformFoldableSnapshot', () {
    Map<Object?, Object?> fullPayload() => <Object?, Object?>{
      'schemaVersion': 1,
      'available': true,
      'isFoldable': true,
      'posture': 'halfOpened',
      'windowWidth': 900.0,
      'windowHeight': 800.0,
      'devicePixelRatio': 2.5,
      'capabilities': <Object?, Object?>{
        'foldability': true,
        'posture': true,
        'featureBounds': true,
        'occlusion': true,
        'separation': true,
        'liveUpdates': true,
      },
      'features': <Object?>[
        <Object?, Object?>{
          'left': 440.0,
          'top': 0.0,
          'width': 20.0,
          'height': 800.0,
          'axis': 'vertical',
          'state': 'halfOpened',
          'occlusion': 'full',
          'isSeparating': true,
        },
      ],
    };

    test('decodes exact full payload', () {
      final snapshot = PlatformFoldableSnapshot.fromMap(fullPayload());
      expect(snapshot.schemaVersion, 1);
      expect(snapshot.available, true);
      expect(snapshot.isFoldable, true);
      expect(snapshot.posture, PlatformFoldPosture.halfOpened);
      expect(snapshot.windowSize, const Size(900, 800));
      expect(snapshot.devicePixelRatio, 2.5);
      expect(snapshot.capabilities.foldability, true);
      expect(snapshot.features, hasLength(1));
      expect(
        snapshot.features.single.bounds,
        const Rect.fromLTWH(440, 0, 20, 800),
      );
    });

    test(
      'unavailable factory has safe defaults and no features/capabilities',
      () {
        const snapshot = PlatformFoldableSnapshot.unavailable();
        expect(snapshot.schemaVersion, 0);
        expect(snapshot.available, false);
        expect(snapshot.isFoldable, false);
        expect(snapshot.posture, PlatformFoldPosture.unknown);
        expect(snapshot.windowSize, Size.zero);
        expect(snapshot.devicePixelRatio, 1.0);
        expect(snapshot.features, isEmpty);
      },
    );

    test('missing optional fields use safe defaults', () {
      final snapshot = PlatformFoldableSnapshot.fromMap(<Object?, Object?>{
        'schemaVersion': 1,
        'available': true,
        'isFoldable': true,
      });
      expect(snapshot.available, true);
      expect(snapshot.posture, PlatformFoldPosture.unknown);
      expect(snapshot.windowSize, Size.zero);
      expect(snapshot.devicePixelRatio, 1.0);
      expect(snapshot.capabilities.foldability, false);
      expect(snapshot.features, isEmpty);
    });

    test('unknown string enums decode to unknown', () {
      final snapshot = PlatformFoldableSnapshot.fromMap(<Object?, Object?>{
        'schemaVersion': 1,
        'available': true,
        'isFoldable': true,
        'posture': 'closed',
        'features': <Object?>[
          <Object?, Object?>{
            'left': 0.0,
            'top': 0.0,
            'width': 10.0,
            'height': 10.0,
            'axis': 'diagonal',
            'state': 'opened',
            'occlusion': 'huge',
          },
        ],
      });
      expect(snapshot.posture, PlatformFoldPosture.unknown);
      final feature = snapshot.features.single;
      expect(feature.axis, PlatformFoldAxis.unknown);
      expect(feature.state, PlatformFoldFeatureState.unknown);
      expect(feature.occlusion, PlatformFoldOcclusion.unknown);
    });

    test('unsupported schema version yields unavailable', () {
      final snapshot = PlatformFoldableSnapshot.fromMap(<Object?, Object?>{
        'schemaVersion': 2,
        'available': true,
        'isFoldable': true,
      });
      expect(snapshot, const PlatformFoldableSnapshot.unavailable());
    });

    test('missing schema version yields unavailable', () {
      final snapshot = PlatformFoldableSnapshot.fromMap(<Object?, Object?>{
        'available': true,
        'isFoldable': true,
      });
      expect(snapshot, const PlatformFoldableSnapshot.unavailable());
    });

    test('malformed top-level payload yields unavailable', () {
      final snapshot = PlatformFoldableSnapshot.fromMap(<Object?, Object?>{
        'schemaVersion': 1,
        'available': 'yes',
        'isFoldable': true,
      });
      expect(snapshot, const PlatformFoldableSnapshot.unavailable());
    });

    test('malformed feature entry is discarded but valid sibling kept', () {
      final snapshot = PlatformFoldableSnapshot.fromMap(<Object?, Object?>{
        'schemaVersion': 1,
        'available': true,
        'isFoldable': true,
        'features': <Object?>[
          <Object?, Object?>{
            'left': 440.0,
            'top': 0.0,
            'width': 20.0,
            'height': 800.0,
          },
          <Object?, Object?>{
            'left': 'oops',
            'top': 0.0,
            'width': 10.0,
            'height': 10.0,
          },
        ],
      });
      expect(snapshot.features, hasLength(1));
      expect(
        snapshot.features.single.bounds,
        const Rect.fromLTWH(440, 0, 20, 800),
      );
    });

    test('non-list features becomes empty', () {
      final snapshot = PlatformFoldableSnapshot.fromMap(<Object?, Object?>{
        'schemaVersion': 1,
        'available': true,
        'isFoldable': true,
        'features': <Object?, Object?>{'not': 'a list'},
      });
      expect(snapshot.features, isEmpty);
    });

    test('non-finite window values yield unavailable', () {
      final snapshot = PlatformFoldableSnapshot.fromMap(<Object?, Object?>{
        'schemaVersion': 1,
        'available': true,
        'isFoldable': true,
        'windowWidth': double.infinity,
        'windowHeight': 800.0,
      });
      expect(snapshot, const PlatformFoldableSnapshot.unavailable());
    });

    test('negative window dimensions yield unavailable', () {
      final snapshot = PlatformFoldableSnapshot.fromMap(<Object?, Object?>{
        'schemaVersion': 1,
        'available': true,
        'isFoldable': true,
        'windowWidth': -100.0,
        'windowHeight': 800.0,
      });
      expect(snapshot, const PlatformFoldableSnapshot.unavailable());
    });

    test('zero or negative devicePixelRatio falls back to 1.0', () {
      final zero = PlatformFoldableSnapshot.fromMap(<Object?, Object?>{
        'schemaVersion': 1,
        'available': true,
        'isFoldable': true,
        'devicePixelRatio': 0.0,
      });
      expect(zero.devicePixelRatio, 1.0);

      final negative = PlatformFoldableSnapshot.fromMap(<Object?, Object?>{
        'schemaVersion': 1,
        'available': true,
        'isFoldable': true,
        'devicePixelRatio': -2.0,
      });
      expect(negative.devicePixelRatio, 1.0);
    });

    test('feature list is unmodifiable', () {
      final snapshot = PlatformFoldableSnapshot.fromMap(fullPayload());
      expect(
        () => snapshot.features.add(snapshot.features.single),
        throwsUnsupportedError,
      );
    });

    test('supports value equality including features', () {
      final a = PlatformFoldableSnapshot.fromMap(fullPayload());
      final b = PlatformFoldableSnapshot.fromMap(fullPayload());
      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('toString contains useful fields', () {
      const snapshot = PlatformFoldableSnapshot.unavailable();
      expect(snapshot.toString(), contains('PlatformFoldableSnapshot'));
      expect(snapshot.toString(), contains('available'));
    });
  });
}
