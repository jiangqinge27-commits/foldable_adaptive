/// Width-based window size classes used for responsive layout decisions.
enum WindowSizeClass {
  /// Narrow windows: less than 600 logical pixels wide.
  compact,

  /// Medium windows: 600 to 839 logical pixels wide.
  medium,

  /// Wide windows: 840 logical pixels or wider.
  expanded;

  /// Returns the size class for the given window logical width.
  ///
  /// [width] must be finite and non-negative.
  static WindowSizeClass fromWidth(double width) {
    if (!width.isFinite || width < 0) {
      throw ArgumentError.value(
        width,
        'width',
        'must be finite and non-negative',
      );
    }
    if (width < 600) return compact;
    if (width < 840) return medium;
    return expanded;
  }
}
