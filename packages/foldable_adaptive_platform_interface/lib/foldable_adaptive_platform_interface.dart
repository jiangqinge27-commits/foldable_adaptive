/// The common platform interface for the foldable_adaptive federated plugin.
///
/// This library defines the native contract and method-channel codec shared by
/// the Android and HarmonyOS implementations. All coordinates in the version-1
/// channel payload are logical pixels relative to the current application
/// window.
library;

export 'src/foldable_adaptive_platform.dart';
export 'src/method_channel_foldable_adaptive.dart';
export 'src/models/platform_capabilities.dart';
export 'src/models/platform_enums.dart';
export 'src/models/platform_feature.dart';
export 'src/models/platform_snapshot.dart';
