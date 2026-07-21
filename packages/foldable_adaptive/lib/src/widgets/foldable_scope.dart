import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../core/foldable_controller.dart';
import '../model/foldable_snapshot.dart';

/// Provides a [FoldableController] and exposes the current [FoldableSnapshot]
/// to descendants via [FoldableScope.of], along with the expanded
/// large-screen state via [FoldableScope.isExpandedOf].
///
/// The scope observes application lifecycle and [MediaQuery] changes. It owns
/// and disposes only the controller it creates; an injected controller is
/// never disposed by the scope.
///
/// Native listening is started while the application is resumed and paused
/// while it is backgrounded. Multiple native updates arriving within a single
/// Flutter frame are coalesced into at most one visible rebuild.
class FoldableScope extends StatefulWidget {
  /// Creates a foldable scope.
  ///
  /// [controller] is optional; when omitted, the scope creates and manages its
  /// own controller.
  const FoldableScope({super.key, this.controller, required this.child});

  /// Optional externally owned controller. When omitted, the scope creates and
  /// manages its own controller.
  ///
  /// An injected controller is not disposed when the scope is disposed or when
  /// it is replaced by another injected controller.
  final FoldableController? controller;

  /// Widget below the scope in the tree.
  final Widget child;

  /// Returns the current [FoldableSnapshot] for [context].
  ///
  /// Throws a clear assertion error when there is no [FoldableScope] ancestor.
  /// The returned snapshot is in logical pixels relative to the current
  /// application window.
  static FoldableSnapshot of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_FoldableScopeInherited>();
    assert(scope != null, 'No FoldableScope found in context');
    return scope!.notifier!.snapshot;
  }

  /// Returns the current [FoldableSnapshot] for [context], or `null` if there
  /// is no [FoldableScope] ancestor.
  static FoldableSnapshot? maybeOf(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_FoldableScopeInherited>();
    return scope?.notifier?.snapshot;
  }

  /// Returns whether the foldable device is currently in the expanded,
  /// large-screen state for [context].
  ///
  /// The expanded state is judged internally from the merged posture: `true`
  /// while the device is on its large inner display (fully or partially
  /// unfolded), `false` while folded onto the small cover display, when the
  /// posture is unknown, and on non-foldable devices.
  ///
  /// The calling widget registers a dependency on the scope, so it rebuilds
  /// automatically when the expanded state changes. This is the recommended
  /// way to refresh a local part of the UI when the device is folded or
  /// unfolded.
  ///
  /// Throws a clear assertion error when there is no [FoldableScope] ancestor.
  static bool isExpandedOf(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_FoldableScopeInherited>();
    assert(scope != null, 'No FoldableScope found in context');
    return scope!.notifier!.isExpanded;
  }

  /// Returns whether the foldable device is currently in the expanded,
  /// large-screen state for [context], or `null` if there is no
  /// [FoldableScope] ancestor.
  static bool? maybeIsExpandedOf(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_FoldableScopeInherited>();
    return scope?.notifier?.isExpanded;
  }

  @override
  State<FoldableScope> createState() => _FoldableScopeState();
}

class _FoldableScopeState extends State<FoldableScope>
    with WidgetsBindingObserver {
  late FoldableController _controller;
  late bool _ownController;
  AppLifecycleState? _lifecycleState;

  Size? _lastWindowSize;
  double? _lastDevicePixelRatio;
  List<DisplayFeature>? _lastDisplayFeatures;
  var _updatePending = false;

  @override
  void initState() {
    super.initState();
    _ownController = widget.controller == null;
    _controller = widget.controller ?? FoldableController();
    _lifecycleState = WidgetsBinding.instance.lifecycleState;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _readMediaQuery();
  }

  @override
  void didUpdateWidget(covariant FoldableScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      final oldController = _controller;
      final oldOwnController = _ownController;
      _ownController = widget.controller == null;
      _controller = widget.controller ?? FoldableController();
      if (oldController != _controller) {
        if (oldOwnController) {
          oldController.dispose();
        } else {
          oldController.stop();
        }
        _readAndSeedCurrentMetrics();
        _scheduleControllerStart();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycleState = state;
    if (state == AppLifecycleState.resumed) {
      _controller.start();
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_ownController) {
      _controller.dispose();
    } else {
      _controller.stop();
    }
    super.dispose();
  }

  void _readMediaQuery() {
    final mq = MediaQuery.maybeOf(context);
    final windowSize = mq?.size ?? Size.zero;
    final devicePixelRatio = mq?.devicePixelRatio ?? 1.0;
    final displayFeatures = List<DisplayFeature>.unmodifiable(
      mq?.displayFeatures ?? const <DisplayFeature>[],
    );

    final isFirstRead = _lastWindowSize == null;
    if (!isFirstRead &&
        windowSize == _lastWindowSize &&
        devicePixelRatio == _lastDevicePixelRatio &&
        listEquals(displayFeatures, _lastDisplayFeatures)) {
      return;
    }

    _lastWindowSize = windowSize;
    _lastDevicePixelRatio = devicePixelRatio;
    _lastDisplayFeatures = displayFeatures;

    if (isFirstRead) {
      _seedControllerWithCurrentMetrics();
      _scheduleControllerStart();
    } else {
      _scheduleControllerUpdate();
    }
  }

  void _seedControllerWithCurrentMetrics() {
    _controller.seedWindow(
      _lastWindowSize ?? Size.zero,
      _lastDevicePixelRatio ?? 1.0,
      _lastDisplayFeatures ?? const <DisplayFeature>[],
    );
  }

  void _readAndSeedCurrentMetrics() {
    final mq = MediaQuery.maybeOf(context);
    _lastWindowSize = mq?.size ?? Size.zero;
    _lastDevicePixelRatio = mq?.devicePixelRatio ?? 1.0;
    _lastDisplayFeatures = List<DisplayFeature>.unmodifiable(
      mq?.displayFeatures ?? const <DisplayFeature>[],
    );
    _seedControllerWithCurrentMetrics();
  }

  void _scheduleControllerStart() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controller.flushPendingSeed();
      _startControllerIfNeeded();
    });
  }

  void _startControllerIfNeeded() {
    if ((_lifecycleState == null ||
            _lifecycleState == AppLifecycleState.resumed) &&
        !_controller.isListening) {
      _controller.start();
    }
  }

  void _applyMetricsToController() {
    _controller.updateWindow(
      _lastWindowSize ?? Size.zero,
      _lastDevicePixelRatio ?? 1.0,
      _lastDisplayFeatures ?? const <DisplayFeature>[],
    );
    _startControllerIfNeeded();
  }

  void _scheduleControllerUpdate() {
    if (_updatePending) return;
    _updatePending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updatePending = false;
      if (!mounted) return;
      _applyMetricsToController();
    });
  }

  @override
  Widget build(BuildContext context) {
    return _FoldableScopeInherited(notifier: _controller, child: widget.child);
  }
}

class _FoldableScopeInherited extends InheritedNotifier<FoldableController> {
  const _FoldableScopeInherited({
    required super.notifier,
    required super.child,
  });
}
