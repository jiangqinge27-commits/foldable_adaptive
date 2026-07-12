/// Android implementation of the foldable_adaptive plugin.
///
/// This library exports the static registration entry-point used by the Flutter
/// tool's generated plugin registrant.
library;

import 'package:foldable_adaptive_platform_interface/foldable_adaptive_platform_interface.dart';

/// Static registration entry-point used by the Flutter tool's generated plugin
/// registrant for Android.
class FoldableAdaptiveAndroid {
  /// Installs the shared method-channel platform implementation.
  ///
  /// This method is called automatically by the generated plugin registrant;
  /// application code should not call it directly.
  static void registerWith() {
    FoldableAdaptivePlatform.instance = MethodChannelFoldableAdaptive();
  }
}
