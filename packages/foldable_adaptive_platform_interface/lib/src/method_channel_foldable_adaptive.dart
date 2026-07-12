import 'dart:async';

import 'package:flutter/services.dart';

import 'models/platform_snapshot.dart';
import 'foldable_adaptive_platform.dart';

/// Default platform implementation using the shared method/event channel
/// contract.
///
/// Method calls use `dev.foldable_adaptive/methods` (`getSnapshot`). Event
/// updates use `dev.foldable_adaptive/events`. Every platform exception or
/// missing-plugin situation is converted to
/// [PlatformFoldableSnapshot.unavailable] so that layout never crashes.
///
/// The stream is lazily activated on the first listener and fully deactivated
/// when the last listener cancels, with serialization between activation and
/// deactivation to avoid overlapping native listen/cancel calls.
class MethodChannelFoldableAdaptive extends FoldableAdaptivePlatform {
  /// Creates the default method-channel implementation.
  MethodChannelFoldableAdaptive()
    : _methodChannel = const MethodChannel('dev.foldable_adaptive/methods'),
      _eventChannel = const EventChannel('dev.foldable_adaptive/events'),
      _eventMethodChannel = const MethodChannel(
        'dev.foldable_adaptive/events',
        StandardMethodCodec(),
      );

  final MethodChannel _methodChannel;
  final EventChannel _eventChannel;
  final MethodChannel _eventMethodChannel;

  Stream<PlatformFoldableSnapshot>? _snapshots;
  StreamController<PlatformFoldableSnapshot>? _controller;
  StreamSubscription<PlatformFoldableSnapshot>? _eventsSubscription;
  StreamController<PlatformFoldableSnapshot>? _eventController;
  Future<void>? _pendingDeactivation;
  Future<void>? _pendingListen;
  var _listenerCount = 0;
  var _activating = false;
  var _nativeListening = false;
  var _activationFailed = false;

  @override
  Future<PlatformFoldableSnapshot> getSnapshot() async {
    try {
      final result = await _methodChannel.invokeMethod<Object?>('getSnapshot');
      return PlatformFoldableSnapshot.fromMap(_asMap(result));
    } on MissingPluginException {
      return const PlatformFoldableSnapshot.unavailable();
    } on PlatformException {
      return const PlatformFoldableSnapshot.unavailable();
    } catch (_) {
      return const PlatformFoldableSnapshot.unavailable();
    }
  }

  @override
  Stream<PlatformFoldableSnapshot> get snapshots =>
      _snapshots ??= _createSnapshotsStream();

  Stream<PlatformFoldableSnapshot> _createSnapshotsStream() {
    _controller = StreamController<PlatformFoldableSnapshot>.broadcast();
    return _LifecycleBroadcastStream(_controller!, this);
  }

  void _onListen(StreamController<PlatformFoldableSnapshot> controller) {
    _listenerCount++;
    if (_listenerCount == 1) {
      // A fresh 0 -> 1 listener transition resets any previous activation
      // failure so the next activation attempt is allowed to run.
      _activationFailed = false;
      if (!_activating && _pendingDeactivation == null) {
        _activate(controller);
      }
    }
  }

  void _removeListener() {
    assert(_listenerCount > 0);
    _listenerCount--;
  }

  Future<void> _queueDeactivate() {
    final previous = _pendingDeactivation;
    final next = (previous ?? Future<void>.value()).then((_) async {
      try {
        await _deactivate();
      } catch (_) {
        // Deactivation is best-effort; a failed cleanup must not stall the
        // serialized chain for subsequent activations.
      }
    });
    _pendingDeactivation = next;
    next.whenComplete(() {
      if (_pendingDeactivation == next) {
        _pendingDeactivation = null;
      }
      // If listeners arrived during the deactivation tail, restart the live
      // stream once cleanup is fully finished. Activation failures are not
      // retried until the next 0 -> 1 listener transition.
      if (!_activationFailed &&
          _listenerCount > 0 &&
          !_activating &&
          _eventsSubscription == null &&
          _controller != null) {
        _activate(_controller!);
      }
    });
    return next;
  }

  Future<void> _activate(
    StreamController<PlatformFoldableSnapshot> controller,
  ) async {
    if (_activating) return;
    _activating = true;
    try {
      // Wait until every deactivation queued before this activation has
      // completed, so we never issue a new native listen while a previous
      // native cancel is still in flight.
      while (_pendingDeactivation != null) {
        final pending = _pendingDeactivation!;
        try {
          await pending;
        } catch (_) {
          // A deactivation failed; clear it only if nothing newer replaced it
          // so the chain can keep moving forward.
          if (_pendingDeactivation == pending) {
            _pendingDeactivation = null;
          }
        }
      }
      if (_listenerCount == 0 || _eventsSubscription != null) {
        return;
      }

      // Emit an initial snapshot promptly so callers never hang waiting for a
      // live event source that may fail to activate.
      final initial = await getSnapshot();
      if (_listenerCount == 0 || _eventsSubscription != null) {
        return;
      }
      controller.add(initial);

      // Only attach the native event channel when the platform reports live
      // updates are supported; otherwise the stream stays quiet.
      if (!initial.available || !initial.capabilities.liveUpdates) {
        return;
      }

      try {
        _eventController =
            StreamController<PlatformFoldableSnapshot>.broadcast();
        _eventsSubscription = _eventController!.stream.listen(
          controller.add,
          onError: (_, __) =>
              controller.add(const PlatformFoldableSnapshot.unavailable()),
        );

        final binaryMessenger = ServicesBinding.instance.defaultBinaryMessenger;
        binaryMessenger.setMessageHandler(
          _eventChannel.name,
          (reply) async => _handleEventMessage(reply, controller),
        );

        _nativeListening = false;
        _pendingListen = _eventMethodChannel.invokeMethod<void>('listen');
        await _pendingListen;
        _nativeListening = true;
        _pendingListen = null;

        // If all listeners left while the native listen was in flight, cancel
        // the newly started native subscription before any events arrive.
        if (_listenerCount == 0 || _eventController == null) {
          await _queueDeactivate();
        }
      } on MissingPluginException {
        controller.add(const PlatformFoldableSnapshot.unavailable());
        _activationFailed = true;
        await _queueDeactivate();
      } on PlatformException {
        controller.add(const PlatformFoldableSnapshot.unavailable());
        _activationFailed = true;
        await _queueDeactivate();
      } catch (_) {
        controller.add(const PlatformFoldableSnapshot.unavailable());
        _activationFailed = true;
        await _queueDeactivate();
      }
    } finally {
      _activating = false;
      // Listeners that arrived during activation/deactivation may need a fresh
      // start now that this activation attempt has fully finished.
      if (!_activationFailed &&
          _listenerCount > 0 &&
          _pendingDeactivation == null &&
          _eventsSubscription == null &&
          _controller != null) {
        _activate(_controller!);
      }
    }
  }

  Future<ByteData?> _handleEventMessage(
    ByteData? reply,
    StreamController<PlatformFoldableSnapshot> controller,
  ) async {
    final eventController = _eventController;
    if (eventController == null || eventController.isClosed) {
      return null;
    }
    if (reply == null) {
      eventController.close();
      return null;
    }
    try {
      final event = _eventChannel.codec.decodeEnvelope(reply);
      if (!eventController.isClosed) {
        eventController.add(PlatformFoldableSnapshot.fromMap(_asMap(event)));
      }
    } on PlatformException catch (e) {
      if (!eventController.isClosed) {
        eventController.addError(e);
      }
    } catch (_) {
      if (!eventController.isClosed) {
        eventController.add(const PlatformFoldableSnapshot.unavailable());
      }
    }
    return null;
  }

  Future<void> _deactivate() async {
    await _eventsSubscription?.cancel();
    _eventsSubscription = null;

    ServicesBinding.instance.defaultBinaryMessenger.setMessageHandler(
      _eventChannel.name,
      null,
    );

    final eventController = _eventController;
    _eventController = null;
    eventController?.close();

    // Wait for any in-flight native listen to settle before deciding whether
    // a matching native cancel is needed.
    await _pendingListen;
    _pendingListen = null;

    if (_nativeListening) {
      _nativeListening = false;
      try {
        await _eventMethodChannel.invokeMethod<void>('cancel');
      } on MissingPluginException {
        // ignore
      } on PlatformException {
        // ignore
      }
    }
  }

  static Map<Object?, Object?>? _asMap(Object? value) {
    if (value is Map<Object?, Object?>) return value;
    return null;
  }
}

/// A broadcast stream whose listener count and native deactivation are managed
/// explicitly so that cancellations can be serialized with re-listens.
class _LifecycleBroadcastStream extends Stream<PlatformFoldableSnapshot> {
  _LifecycleBroadcastStream(this._controller, this._parent);

  final StreamController<PlatformFoldableSnapshot> _controller;
  final MethodChannelFoldableAdaptive _parent;

  @override
  bool get isBroadcast => true;

  @override
  StreamSubscription<PlatformFoldableSnapshot> listen(
    void Function(PlatformFoldableSnapshot event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    final subscription = _controller.stream.listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
    _parent._onListen(_controller);
    return _LifecycleSubscription(subscription, _parent);
  }
}

class _LifecycleSubscription
    implements StreamSubscription<PlatformFoldableSnapshot> {
  _LifecycleSubscription(this._subscription, this._parent);

  final StreamSubscription<PlatformFoldableSnapshot> _subscription;
  final MethodChannelFoldableAdaptive _parent;

  bool _canceled = false;
  Future<void>? _cancelFuture;

  @override
  bool get isPaused => _subscription.isPaused;

  @override
  void onData(void Function(PlatformFoldableSnapshot data)? handleData) =>
      _subscription.onData(handleData);

  @override
  void onError(Function? handleError) => _subscription.onError(handleError);

  @override
  void onDone(void Function()? handleDone) => _subscription.onDone(handleDone);

  @override
  void pause([Future<void>? resumeSignal]) => _subscription.pause(resumeSignal);

  @override
  void resume() => _subscription.resume();

  @override
  Future<void> cancel() {
    if (_canceled) return _cancelFuture!;
    _canceled = true;

    final subscriptionCancel = _subscription.cancel();
    final wasLast = _parent._listenerCount == 1;
    if (wasLast) {
      _parent._removeListener();
      _cancelFuture = Future.wait<void>([
        subscriptionCancel,
        _parent._queueDeactivate(),
      ]);
    } else {
      _parent._removeListener();
      _cancelFuture = subscriptionCancel;
    }
    return _cancelFuture!;
  }

  @override
  Future<E> asFuture<E>([E? futureValue]) =>
      _subscription.asFuture(futureValue);
}
