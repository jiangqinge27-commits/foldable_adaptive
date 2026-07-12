import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_adaptive/foldable_adaptive.dart';

void main() {
  group('FoldableSnapshot', () {
    test('defensively copies mutable features list', () {
      final mutable = <FoldFeature>[
        FoldFeature(
          bounds: Rect.zero,
          axis: FoldAxis.vertical,
          state: FoldFeatureState.halfOpened,
          occlusion: FoldOcclusion.none,
          isSeparating: true,
          source: FoldDataSource.native,
        ),
      ];
      final snapshot = FoldableSnapshot(
        windowSize: const Size(100, 100),
        features: mutable,
      );
      mutable.clear();
      expect(snapshot.features, hasLength(1));
    });
  });
}
