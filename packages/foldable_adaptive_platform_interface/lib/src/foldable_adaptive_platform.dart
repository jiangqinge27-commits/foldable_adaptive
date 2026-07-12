import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'method_channel_foldable_adaptive.dart';
import 'models/platform_snapshot.dart';

/// Platform interface for the foldable_adaptive federated plugin.
///
/// Implementations provide a one-shot snapshot and a broadcast stream of
/// snapshots for the current application window. The default implementation
/// uses the shared method/event channel contract.
///
/// New platform implementations must call
/// `PlatformInterface.verify(instance, _token)` before they can be installed as
/// the global instance.
abstract class FoldableAdaptivePlatform extends PlatformInterface {
  /// Creates a platform interface instance.
  ///
  /// Subclasses must invoke this with the platform token.
  FoldableAdaptivePlatform() : super(token: _token);

  static final Object _token = Object();

  static FoldableAdaptivePlatform _instance = MethodChannelFoldableAdaptive();

  /// The current platform implementation.
  ///
  /// Defaults to a [MethodChannelFoldableAdaptive] backed by
  /// `dev.foldable_adaptive/methods` and `dev.foldable_adaptive/events`.
  static FoldableAdaptivePlatform get instance => _instance;

  /// Installs a new platform implementation.
  ///
  /// Throws an assertion error if [instance] does not carry the platform token.
  static set instance(FoldableAdaptivePlatform instance) {
    PlatformInterface.verify(instance, _token);
    _instance = instance;
  }

  /// Fetches the latest platform snapshot.
  ///
  /// Implementations should return [PlatformFoldableSnapshot.unavailable]
  /// rather than throwing when the plugin is missing or the platform call
  /// fails.
  Future<PlatformFoldableSnapshot> getSnapshot();

  /// Broadcast stream of platform snapshot updates.
  ///
  /// The stream emits a new snapshot whenever the native platform reports a
  /// change. Implementations should emit [PlatformFoldableSnapshot.unavailable]
  /// on errors.
  Stream<PlatformFoldableSnapshot> get snapshots;
}
