import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:foldable_adaptive_platform_interface/foldable_adaptive_platform_interface.dart';

import '../model/fold_enums.dart';
import '../model/foldable_snapshot.dart';
import 'snapshot_merger.dart';

/// Coordinates foldable fact collection from the native platform and Flutter
/// display features for the current window.
///
/// The controller is a [ChangeNotifier]. Its [snapshot] updates whenever the
/// merged facts change.
///
/// Window metrics can be seeded silently during build with [seedWindow] and
/// updated normally with [updateWindow]. The controller always reports that
/// live updates are available because it subscribes to the platform event
/// stream while listening.
class FoldableController extends ChangeNotifier {
  /// Creates a controller.
  ///
  /// [platform] defaults to the current [FoldableAdaptivePlatform.instance].
  /// [scheduleFrameCallback] is used in tests to control when pending platform
  /// events are processed; in production it schedules a frame callback.
  FoldableController({
    FoldableAdaptivePlatform? platform,
    void Function(VoidCallback)? scheduleFrameCallback,
  }) : _platform = platform ?? FoldableAdaptivePlatform.instance,
       _scheduleFrameCallback = scheduleFrameCallback ?? _defaultFrameScheduler;

  static void Function(VoidCallback) get _defaultFrameScheduler =>
      (callback) =>
          SchedulerBinding.instance.scheduleFrameCallback((_) => callback());

  final FoldableAdaptivePlatform _platform;
  final void Function(VoidCallback) _scheduleFrameCallback;

  var _isListening = false;
  var _sessionGeneration = 0;
  var _refreshGeneration = 0;
  var _disposed = false;
  StreamSubscription<PlatformFoldableSnapshot>? _subscription;

  Size _windowSize = Size.zero;
  double _devicePixelRatio = 1.0;
  List<DisplayFeature> _displayFeatures = const [];

  PlatformFoldableSnapshot _lastPlatformSnapshot =
      const PlatformFoldableSnapshot.unavailable();
  PlatformFoldableSnapshot? _pendingEvent;
  var _frameScheduled = false;
  var _pendingSeedNotification = false;

  FoldableSnapshot _snapshot = FoldableSnapshot.fallback(Size.zero);

  /// Current merged snapshot for the controller's window.
  FoldableSnapshot get snapshot => _snapshot;

  /// Whether the foldable device is currently in the expanded, large-screen
  /// state.
  ///
  /// This is judged internally from the merged posture: it is `true` when the
  /// device is on its large inner display, that is when the posture is
  /// [FoldPosture.flat] (fully unfolded) or [FoldPosture.halfOpened]
  /// (partially unfolded). It is `false` when the device is
  /// [FoldPosture.folded] (using the small cover display), when the posture is
  /// [FoldPosture.unknown], and on non-foldable devices.
  ///
  /// Listen to this [ChangeNotifier] to be notified whenever the value
  /// changes; widgets should prefer [FoldableScope.isExpandedOf], which
  /// rebuilds dependents automatically.
  bool get isExpanded =>
      _snapshot.posture == FoldPosture.flat ||
      _snapshot.posture == FoldPosture.halfOpened;

  /// Whether the controller is currently subscribed to platform updates.
  bool get isListening => _isListening;

  /// Updates the current window metrics and Flutter display features, then
  /// merges a new snapshot immediately and notifies listeners.
  ///
  /// The [displayFeatures] list is copied into an unmodifiable list, so later
  /// mutations of the provided list do not affect the controller.
  void updateWindow(
    Size windowSize,
    double devicePixelRatio,
    List<DisplayFeature> displayFeatures,
  ) {
    if (_disposed) return;
    _windowSize = windowSize;
    _devicePixelRatio = devicePixelRatio;
    _displayFeatures = List<DisplayFeature>.unmodifiable(displayFeatures);
    _mergeAndNotify();
  }

  /// Seeds window metrics without notifying listeners.
  ///
  /// Used by [FoldableScope] during initial build and controller replacement
  /// so the controller's snapshot is correct before descendants read it,
  /// without triggering notifications during the build phase.
  ///
  /// If the seed changes the snapshot, [flushPendingSeed] will emit exactly
  /// one notification. Callers should schedule a post-frame flush.
  ///
  /// The [displayFeatures] list is copied into an unmodifiable list, so later
  /// mutations of the provided list do not affect the controller.
  void seedWindow(
    Size windowSize,
    double devicePixelRatio,
    List<DisplayFeature> displayFeatures,
  ) {
    if (_disposed) return;
    _windowSize = windowSize;
    _devicePixelRatio = devicePixelRatio;
    _displayFeatures = List<DisplayFeature>.unmodifiable(displayFeatures);
    final changed = _mergeAndNotify(notify: false);
    if (changed) _pendingSeedNotification = true;
  }

  /// Flushes any notification withheld by the last [seedWindow].
  ///
  /// Does nothing if the seeded snapshot did not change, if a notification has
  /// already been sent by another path, or if the controller is disposed.
  void flushPendingSeed() {
    if (_disposed) return;
    if (!_pendingSeedNotification) return;
    _pendingSeedNotification = false;
    notifyListeners();
  }

  /// Starts listening to platform updates.
  ///
  /// This is idempotent: calling it while already listening does nothing.
  /// The latest platform snapshot is refreshed first, then the event stream
  /// is subscribed to.
  Future<void> start() async {
    if (_disposed || _isListening) return;
    final session = ++_sessionGeneration;
    _isListening = true;
    await refresh();
    if (_disposed || !_isListening || session != _sessionGeneration) return;
    _subscribe(session);
  }

  /// Stops listening to platform updates.
  ///
  /// This is idempotent and safe to call multiple times.
  Future<void> stop() async {
    if (_disposed) return;
    try {
      await _teardown();
    } on Object {
      // Ignore cancellation errors during explicit stop.
    }
  }

  Future<void> _teardown() {
    _isListening = false;
    _sessionGeneration++;
    _refreshGeneration++;
    _pendingEvent = null;
    _frameScheduled = false;
    final subscription = _subscription;
    _subscription = null;
    return subscription?.cancel() ?? Future<void>.value();
  }

  /// Fetches the latest platform snapshot and merges it immediately.
  Future<void> refresh() async {
    if (_disposed) return;
    final generation = ++_refreshGeneration;
    PlatformFoldableSnapshot snapshot;
    try {
      snapshot = await _platform.getSnapshot();
    } on Object {
      snapshot = const PlatformFoldableSnapshot.unavailable();
    }
    if (_disposed || generation != _refreshGeneration) return;
    _lastPlatformSnapshot = snapshot;
    _mergeAndNotify();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    unawaited(_teardown().catchError((_) {}));
    super.dispose();
  }

  void _subscribe(int session) {
    if (_disposed ||
        !_isListening ||
        _subscription != null ||
        session != _sessionGeneration) {
      return;
    }
    try {
      _subscription = _platform.snapshots.listen(
        (event) => _onPlatformEvent(event, session),
        onError: (_) => _onPlatformEvent(
          const PlatformFoldableSnapshot.unavailable(),
          session,
        ),
        onDone: () => _onPlatformDone(session),
      );
    } on Object {
      if (session != _sessionGeneration) return;
      _sessionGeneration++;
      _isListening = false;
      _lastPlatformSnapshot = const PlatformFoldableSnapshot.unavailable();
      _mergeAndNotify();
    }
  }

  void _onPlatformDone(int session) {
    if (_disposed || session != _sessionGeneration) return;
    _isListening = false;
    _sessionGeneration++;
    _refreshGeneration++;
    _pendingEvent = null;
    _frameScheduled = false;
    _subscription = null;
  }

  void _onPlatformEvent(PlatformFoldableSnapshot event, int session) {
    if (_disposed || session != _sessionGeneration) return;
    // An accepted live event is newer than every refresh already in flight,
    // even though publishing the event is coalesced until the next frame.
    _refreshGeneration++;
    _pendingEvent = event;
    if (_frameScheduled) return;
    _frameScheduled = true;
    _scheduleFrameCallback(() => _processPendingEvent(session));
  }

  void _processPendingEvent(int session) {
    if (_disposed || session != _sessionGeneration) return;
    _frameScheduled = false;
    final event = _pendingEvent;
    if (event == null) return;
    _pendingEvent = null;
    _lastPlatformSnapshot = event;
    _mergeAndNotify();
  }

  bool _mergeAndNotify({bool notify = true}) {
    if (_disposed) return false;
    final next = SnapshotMerger.merge(
      windowSize: _windowSize,
      devicePixelRatio: _devicePixelRatio,
      platformSnapshot: _lastPlatformSnapshot,
      displayFeatures: _displayFeatures,
      liveUpdates: true,
    );
    if (next == _snapshot) return false;
    _snapshot = next;
    if (notify) {
      _pendingSeedNotification = false;
      notifyListeners();
    }
    return true;
  }
}
