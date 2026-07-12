/// Posture of the foldable device reported by the native platform.
enum PlatformFoldPosture {
  /// Posture has not been reported or is ambiguous.
  unknown,

  /// The device is fully folded (screen surfaces face each other).
  folded,

  /// The device is partially open.
  halfOpened,

  /// The device is fully open and flat.
  flat;

  /// Parses a posture value from the version-1 channel payload.
  ///
  /// Unknown or unsupported string values decode to [unknown] so that a newer
  /// platform never breaks an older client.
  static PlatformFoldPosture parse(Object? value) {
    if (value is! String) return unknown;
    switch (value) {
      case 'folded':
        return folded;
      case 'halfOpened':
        return halfOpened;
      case 'flat':
        return flat;
      case 'unknown':
        return unknown;
      default:
        return unknown;
    }
  }
}

/// Direction in which a fold feature line runs.
///
/// A vertical fold line divides the window into left/right regions, while a
/// horizontal fold line divides it into top/bottom regions. All coordinates are
/// in logical pixels relative to the current application window.
enum PlatformFoldAxis {
  /// Axis has not been reported or is ambiguous.
  unknown,

  /// The fold line runs top-to-bottom (taller than wide).
  vertical,

  /// The fold line runs left-to-right (wider than tall).
  horizontal;

  /// Parses an axis value from the version-1 channel payload.
  ///
  /// Unknown or unsupported string values decode to [unknown] so that a newer
  /// platform never breaks an older client.
  static PlatformFoldAxis parse(Object? value) {
    if (value is! String) return unknown;
    switch (value) {
      case 'vertical':
        return vertical;
      case 'horizontal':
        return horizontal;
      case 'unknown':
        return unknown;
      default:
        return unknown;
    }
  }
}

/// Physical state of a single fold feature reported by the native platform.
enum PlatformFoldFeatureState {
  /// State has not been reported or is ambiguous.
  unknown,

  /// The fold is fully folded at this feature.
  folded,

  /// The fold is in a half-open posture at this feature.
  halfOpened,

  /// The fold is flat at this feature.
  flat;

  /// Parses a feature state value from the version-1 channel payload.
  ///
  /// Unknown or unsupported string values decode to [unknown] so that a newer
  /// platform never breaks an older client.
  static PlatformFoldFeatureState parse(Object? value) {
    if (value is! String) return unknown;
    switch (value) {
      case 'folded':
        return folded;
      case 'halfOpened':
        return halfOpened;
      case 'flat':
        return flat;
      case 'unknown':
        return unknown;
      default:
        return unknown;
    }
  }
}

/// Occlusion mode reported for a fold feature.
enum PlatformFoldOcclusion {
  /// Occlusion has not been reported or is ambiguous.
  unknown,

  /// The feature does not occlude content.
  none,

  /// The feature fully occludes content, like a physical hinge.
  full;

  /// Parses an occlusion value from the version-1 channel payload.
  ///
  /// Unknown or unsupported string values decode to [unknown] so that a newer
  /// platform never breaks an older client.
  static PlatformFoldOcclusion parse(Object? value) {
    if (value is! String) return unknown;
    switch (value) {
      case 'none':
        return none;
      case 'full':
        return full;
      case 'unknown':
        return unknown;
      default:
        return unknown;
    }
  }
}
