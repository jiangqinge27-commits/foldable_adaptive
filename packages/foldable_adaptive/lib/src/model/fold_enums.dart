/// Overall posture of a foldable device relative to the user.
///
/// This is the merged posture after native facts and Flutter display features
/// have been combined. If neither source reports a known posture, the value is
/// [unknown].
enum FoldPosture {
  /// Posture has not been reported or is ambiguous.
  unknown,

  /// The device is fully folded (screen surfaces face each other).
  folded,

  /// The device is partially open, forming an angle between displays.
  halfOpened,

  /// The device is fully open and flat.
  flat,
}

/// Direction the fold line runs.
///
/// A vertical fold line divides the window into left/right regions, while a
/// horizontal fold line divides it into top/bottom regions. All coordinates are
/// in logical pixels relative to the current application window.
enum FoldAxis {
  /// Axis has not been reported or is ambiguous.
  unknown,

  /// The fold line runs top-to-bottom (taller than wide).
  vertical,

  /// The fold line runs left-to-right (wider than tall).
  horizontal,
}

/// Physical state of a single fold feature.
///
/// This value is merged from native and Flutter display-feature sources. If a
/// capability reports that feature state is unavailable, the merged value is
/// [unknown].
enum FoldFeatureState {
  /// State has not been reported or is ambiguous.
  unknown,

  /// The fold is fully folded at this feature.
  folded,

  /// The fold is in a half-open posture at this feature.
  halfOpened,

  /// The fold is flat at this feature.
  flat,
}

/// Occlusion mode reported for a fold feature.
///
/// If the platform does not report occlusion, the merged value is [unknown].
enum FoldOcclusion {
  /// Occlusion has not been reported or is ambiguous.
  unknown,

  /// The feature does not occlude content.
  none,

  /// The feature fully occludes content, like a physical hinge.
  full,
}

/// Source that produced a fold fact.
enum FoldDataSource {
  /// Produced by the native platform implementation.
  native,

  /// Produced from Flutter's `dart:ui` display feature APIs.
  flutterDisplayFeature,
}
