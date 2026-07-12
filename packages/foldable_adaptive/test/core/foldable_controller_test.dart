import 'dart:async';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_adaptive/foldable_adaptive.dart';
import 'package:foldable_adaptive_platform_interface/foldable_adaptive_platform_interface.dart';

class _FakePlatform extends FoldableAdaptivePlatform {
  final _subscriptions = <_FakeStreamSubscription>[];
  Future<PlatformFoldableSnapshot> Function()? onGetSnapshot;
  Object? throwOnSnapshots;
  Object? throwOnListen;
  Object? cancelError;
  Duration cancelDelay = Duration.zero;
  var _getSnapshotCount = 0;

  int get getSnapshotCount => _getSnapshotCount;

  @override
  Future<PlatformFoldableSnapshot> getSnapshot() async {
    _getSnapshotCount++;
    if (onGetSnapshot != null) return onGetSnapshot!();
    return const PlatformFoldableSnapshot.unavailable();
  }

  @override
  Stream<PlatformFoldableSnapshot> get snapshots {
    if (throwOnSnapshots != null) throw throwOnSnapshots!;
    if (throwOnListen != null) return _ThrowingStream(throwOnListen!);
    return _FakeStream(this);
  }

  void emit(PlatformFoldableSnapshot snapshot) {
    for (final subscription in _subscriptions) {
      if (!subscription._canceled) subscription._deliver(snapshot);
    }
  }

  void emitDone() {
    for (final subscription in _subscriptions) {
      if (!subscription._canceled) subscription._deliverDone();
    }
  }

  void emitDoneTo(int index) {
    _subscriptions[index]._deliverDone();
  }

  void emitError(Object error) {
    for (final subscription in _subscriptions) {
      if (!subscription._canceled) subscription._deliverError(error);
    }
  }

  void emitTo(int index, PlatformFoldableSnapshot snapshot) {
    _subscriptions[index]._deliver(snapshot);
  }

  bool get hasListeners => _subscriptions.any((s) => !s._canceled);

  int get listenerCount => _subscriptions.length;
}

class _FakeStream extends Stream<PlatformFoldableSnapshot> {
  final _FakePlatform _platform;

  _FakeStream(this._platform);

  @override
  StreamSubscription<PlatformFoldableSnapshot> listen(
    void Function(PlatformFoldableSnapshot event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    final subscription = _FakeStreamSubscription(
      onData,
      onError,
      onDone: onDone,
      cancelError: _platform.cancelError,
      cancelDelay: _platform.cancelDelay,
    );
    _platform._subscriptions.add(subscription);
    return subscription;
  }
}

class _FakeStreamSubscription
    implements StreamSubscription<PlatformFoldableSnapshot> {
  final void Function(PlatformFoldableSnapshot)? _onData;
  final Function? _onError;
  final void Function()? _onDone;
  final Object? _cancelError;
  final Duration _cancelDelay;
  var _canceled = false;

  _FakeStreamSubscription(
    this._onData,
    this._onError, {
    void Function()? onDone,
    Object? cancelError,
    Duration cancelDelay = Duration.zero,
  }) : _onDone = onDone,
       _cancelError = cancelError,
       _cancelDelay = cancelDelay;

  void _deliver(PlatformFoldableSnapshot snapshot) {
    _onData?.call(snapshot);
  }

  void _deliverError(Object error) {
    final onError = _onError;
    if (onError == null) return;
    if (onError is void Function(Object, StackTrace)) {
      onError(error, StackTrace.empty);
    } else if (onError is void Function(Object)) {
      onError(error);
    }
  }

  void _deliverDone() {
    _onDone?.call();
    _canceled = true;
  }

  @override
  Future<void> cancel() async {
    _canceled = true;
    if (_cancelDelay > Duration.zero) {
      await Future<void>.delayed(_cancelDelay);
    }
    if (_cancelError != null) throw _cancelError;
  }

  @override
  void onData(void Function(PlatformFoldableSnapshot data)? handleData) {}

  @override
  void onError(Function? handleError) {}

  @override
  void onDone(void Function()? handleDone) {}

  @override
  void pause([Future<void>? resumeSignal]) {}

  @override
  void resume() {}

  @override
  bool get isPaused => false;

  @override
  Future<E> asFuture<E>([E? futureValue]) => Future<E>.value(futureValue as E);
}

class _ThrowingStream<T> extends Stream<T> {
  final Object error;
  _ThrowingStream(this.error);

  @override
  StreamSubscription<T> listen(
    void Function(T event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    throw error;
  }
}

PlatformFoldableSnapshot _foldableSnapshot({
  required bool isFoldable,
  PlatformFoldPosture posture = PlatformFoldPosture.halfOpened,
  PlatformFoldableCapabilities capabilities =
      const PlatformFoldableCapabilities(
        foldability: true,
        posture: true,
        featureBounds: true,
        occlusion: true,
        separation: true,
        liveUpdates: true,
      ),
  List<PlatformFoldFeature> features = const [],
}) {
  return PlatformFoldableSnapshot.fromMap({
    'schemaVersion': 1,
    'available': true,
    'isFoldable': isFoldable,
    'posture': posture.name,
    'windowWidth': 900.0,
    'windowHeight': 800.0,
    'devicePixelRatio': 2.5,
    'capabilities': {
      'foldability': capabilities.foldability,
      'posture': capabilities.posture,
      'featureBounds': capabilities.featureBounds,
      'occlusion': capabilities.occlusion,
      'separation': capabilities.separation,
      'liveUpdates': capabilities.liveUpdates,
    },
    'features': features
        .map(
          (f) => <String, Object?>{
            'left': f.bounds.left,
            'top': f.bounds.top,
            'width': f.bounds.width,
            'height': f.bounds.height,
            'axis': f.axis.name,
            'state': f.state.name,
            'occlusion': f.occlusion.name,
            'isSeparating': f.isSeparating,
          },
        )
        .toList(),
  });
}

void main() {
  group('FoldableController', () {
    late _FakePlatform platform;
    late List<VoidCallback> scheduledFrames;
    void Function(VoidCallback)? scheduler;

    setUp(() {
      platform = _FakePlatform();
      scheduledFrames = [];
      scheduler = (callback) => scheduledFrames.add(callback);
    });

    test('initial refresh fetches platform snapshot', () async {
      platform.onGetSnapshot = () async => _foldableSnapshot(isFoldable: true);
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      await controller.start();
      expect(controller.isListening, isTrue);
      expect(controller.snapshot.isFoldable, isTrue);
      expect(controller.snapshot.posture, FoldPosture.halfOpened);
      expect(platform.getSnapshotCount, 1);
      await controller.stop();
    });

    test('platform event updates snapshot after next frame', () async {
      platform.onGetSnapshot = () async => _foldableSnapshot(isFoldable: true);
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      await controller.start();
      expect(controller.snapshot.posture, FoldPosture.halfOpened);

      platform.emit(
        _foldableSnapshot(isFoldable: true, posture: PlatformFoldPosture.flat),
      );
      expect(scheduledFrames, hasLength(1));

      scheduledFrames.single();
      expect(controller.snapshot.posture, FoldPosture.flat);
      await controller.stop();
    });

    test('stream event outranks older refresh', () async {
      platform.onGetSnapshot = () async => _foldableSnapshot(isFoldable: true);
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      await controller.start();
      expect(controller.snapshot.posture, FoldPosture.halfOpened);

      final refreshCompleter = Completer<PlatformFoldableSnapshot>();
      platform.onGetSnapshot = () => refreshCompleter.future;
      var notifications = 0;
      controller.addListener(() => notifications++);

      final refreshFuture = controller.refresh();
      platform.emit(
        _foldableSnapshot(isFoldable: true, posture: PlatformFoldPosture.flat),
      );
      expect(scheduledFrames, hasLength(1));

      // The event has already arrived, so an older refresh completing before
      // the scheduled frame must not publish even a transient stale value.
      refreshCompleter.complete(
        _foldableSnapshot(
          isFoldable: true,
          posture: PlatformFoldPosture.folded,
        ),
      );
      await refreshFuture;
      expect(controller.snapshot.posture, FoldPosture.halfOpened);
      expect(notifications, 0);

      scheduledFrames.single();
      expect(controller.snapshot.posture, FoldPosture.flat);
      expect(notifications, 1);

      await controller.stop();
    });

    test('stream error degrades to unavailable snapshot', () async {
      platform.onGetSnapshot = () async => _foldableSnapshot(isFoldable: true);
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      await controller.start();
      expect(controller.snapshot.isFoldable, isTrue);

      platform.emitError(PlatformException(code: 'error'));
      expect(scheduledFrames, hasLength(1));
      scheduledFrames.single();

      expect(controller.snapshot.isFoldable, isFalse);
      expect(controller.snapshot.posture, FoldPosture.unknown);
      await controller.stop();
    });

    test('getSnapshot exception degrades to unavailable snapshot', () async {
      platform.onGetSnapshot = () async =>
          throw PlatformException(code: 'error');
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      await controller.start();
      expect(controller.snapshot.isFoldable, isFalse);
      expect(controller.snapshot.posture, FoldPosture.unknown);
      await controller.stop();
    });

    test(
      'flushPendingSeed notifies once after seedWindow changes snapshot',
      () {
        final controller = FoldableController(
          platform: platform,
          scheduleFrameCallback: scheduler,
        );
        var notifications = 0;
        controller.addListener(() => notifications++);

        controller.seedWindow(const Size(900, 800), 2.5, const []);
        expect(notifications, 0);
        expect(controller.snapshot.windowSize, const Size(900, 800));

        controller.flushPendingSeed();
        expect(notifications, 1);

        controller.dispose();
      },
    );

    test(
      'flushPendingSeed does not notify when seedWindow did not change snapshot',
      () async {
        platform.onGetSnapshot = () async =>
            _foldableSnapshot(isFoldable: true);
        final controller = FoldableController(
          platform: platform,
          scheduleFrameCallback: scheduler,
        );
        await controller.start();
        await controller.stop();

        var notifications = 0;
        controller.addListener(() => notifications++);

        controller.seedWindow(
          controller.snapshot.windowSize,
          controller.snapshot.devicePixelRatio,
          const [],
        );
        expect(notifications, 0);

        controller.flushPendingSeed();
        expect(notifications, 0);

        controller.dispose();
      },
    );

    test('updateWindow clears pending seed and notifies once', () {
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.seedWindow(const Size(900, 800), 2.5, const []);
      expect(notifications, 0);

      controller.updateWindow(const Size(1000, 900), 3.0, const []);
      expect(notifications, 1);

      controller.flushPendingSeed();
      expect(notifications, 1);

      controller.dispose();
    });

    test('flushPendingSeed is no-op after dispose', () {
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      var notifications = 0;
      controller.addListener(() => notifications++);
      controller.seedWindow(const Size(900, 800), 2.5, const []);
      controller.dispose();

      controller.flushPendingSeed();
      expect(notifications, 0);
    });

    test('stop cancels subscription and stops listening', () async {
      platform.onGetSnapshot = () async => _foldableSnapshot(isFoldable: true);
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      await controller.start();
      expect(platform.hasListeners, isTrue);
      await controller.stop();
      expect(controller.isListening, isFalse);
      expect(platform.hasListeners, isFalse);
    });

    test('resume re-fetches and re-subscribes', () async {
      platform.onGetSnapshot = () async => _foldableSnapshot(isFoldable: true);
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      await controller.start();
      await controller.stop();
      await controller.start();
      expect(controller.isListening, isTrue);
      expect(platform.hasListeners, isTrue);
      expect(platform.getSnapshotCount, 2);
      await controller.stop();
    });

    test('coalesces bursty platform events to one frame', () async {
      platform.onGetSnapshot = () async => _foldableSnapshot(isFoldable: true);
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      await controller.start();

      platform.emit(
        _foldableSnapshot(isFoldable: true, posture: PlatformFoldPosture.flat),
      );
      platform.emit(
        _foldableSnapshot(
          isFoldable: true,
          posture: PlatformFoldPosture.halfOpened,
        ),
      );
      platform.emit(
        _foldableSnapshot(isFoldable: true, posture: PlatformFoldPosture.flat),
      );

      expect(scheduledFrames, hasLength(1));
      scheduledFrames.single();
      expect(controller.snapshot.posture, FoldPosture.flat);
      await controller.stop();
    });

    test('events after stop do not notify or update snapshot', () async {
      platform.onGetSnapshot = () async => _foldableSnapshot(isFoldable: true);
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      await controller.start();
      await controller.stop();

      platform.emit(
        _foldableSnapshot(isFoldable: true, posture: PlatformFoldPosture.flat),
      );
      expect(scheduledFrames, isEmpty);
      expect(controller.snapshot.posture, FoldPosture.halfOpened);
    });

    test(
      'synchronous snapshots getter exception degrades to unavailable',
      () async {
        platform.onGetSnapshot = () async =>
            _foldableSnapshot(isFoldable: true);
        platform.throwOnSnapshots = PlatformException(code: 'stream_error');
        final controller = FoldableController(
          platform: platform,
          scheduleFrameCallback: scheduler,
        );
        await controller.start();
        expect(controller.isListening, isFalse);
        expect(controller.snapshot.isFoldable, isFalse);
        expect(controller.snapshot.posture, FoldPosture.unknown);
      },
    );

    test('synchronous listen exception degrades to unavailable', () async {
      platform.onGetSnapshot = () async => _foldableSnapshot(isFoldable: true);
      platform.throwOnListen = PlatformException(code: 'listen_error');
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      await controller.start();
      expect(controller.isListening, isFalse);
      expect(controller.snapshot.isFoldable, isFalse);
      expect(controller.snapshot.posture, FoldPosture.unknown);
    });

    test('stale refresh result is discarded after stop', () async {
      final completer = Completer<PlatformFoldableSnapshot>();
      platform.onGetSnapshot = () => completer.future;
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      final future = controller.start();
      expect(controller.isListening, isTrue);

      await controller.stop();
      completer.complete(_foldableSnapshot(isFoldable: true));
      await future;

      expect(controller.isListening, isFalse);
      expect(controller.snapshot.isFoldable, isFalse);
      expect(controller.snapshot.posture, FoldPosture.unknown);
    });

    test('stale refresh result is discarded after dispose', () async {
      final completer = Completer<PlatformFoldableSnapshot>();
      platform.onGetSnapshot = () => completer.future;
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      final future = controller.start();
      controller.dispose();
      completer.complete(_foldableSnapshot(isFoldable: true));
      await future;

      expect(controller.snapshot.isFoldable, isFalse);
      expect(controller.snapshot.posture, FoldPosture.unknown);
    });

    test(
      'restart discards old refresh and subscribes only current session',
      () async {
        final completerA = Completer<PlatformFoldableSnapshot>();
        final completerB = Completer<PlatformFoldableSnapshot>();
        var callIndex = 0;
        platform.onGetSnapshot = () {
          callIndex++;
          return callIndex == 1 ? completerA.future : completerB.future;
        };
        final controller = FoldableController(
          platform: platform,
          scheduleFrameCallback: scheduler,
        );

        final futureA = controller.start();
        expect(controller.isListening, isTrue);
        await controller.stop();
        expect(controller.isListening, isFalse);

        final futureB = controller.start();
        expect(controller.isListening, isTrue);

        completerA.complete(_foldableSnapshot(isFoldable: true));
        await futureA;
        expect(platform.hasListeners, isFalse);
        expect(controller.snapshot.isFoldable, isFalse);

        completerB.complete(_foldableSnapshot(isFoldable: true));
        await futureB;
        expect(platform.hasListeners, isTrue);
        expect(controller.snapshot.isFoldable, isTrue);
        expect(platform.listenerCount, 1);

        await controller.stop();
      },
    );

    test(
      'restart with B completing before A subscribes only current session',
      () async {
        final completerA = Completer<PlatformFoldableSnapshot>();
        final completerB = Completer<PlatformFoldableSnapshot>();
        var callIndex = 0;
        platform.onGetSnapshot = () {
          callIndex++;
          return callIndex == 1 ? completerA.future : completerB.future;
        };
        final controller = FoldableController(
          platform: platform,
          scheduleFrameCallback: scheduler,
        );

        final futureA = controller.start();
        await controller.stop();

        final futureB = controller.start();

        completerB.complete(_foldableSnapshot(isFoldable: true));
        await futureB;
        expect(platform.hasListeners, isTrue);
        expect(controller.snapshot.isFoldable, isTrue);

        completerA.complete(_foldableSnapshot(isFoldable: true));
        await futureA;
        expect(platform.listenerCount, 1);
        expect(controller.snapshot.isFoldable, isTrue);

        await controller.stop();
      },
    );

    test(
      'late event from canceled subscription is ignored after restart',
      () async {
        platform.onGetSnapshot = () async =>
            _foldableSnapshot(isFoldable: true);
        final controller = FoldableController(
          platform: platform,
          scheduleFrameCallback: scheduler,
        );
        await controller.start();
        expect(platform.listenerCount, 1);

        await controller.stop();
        await controller.start();
        expect(platform.listenerCount, 2);
        expect(controller.snapshot.posture, FoldPosture.halfOpened);

        platform.emitTo(
          0,
          _foldableSnapshot(
            isFoldable: true,
            posture: PlatformFoldPosture.flat,
          ),
        );
        expect(scheduledFrames, isEmpty);
        expect(controller.snapshot.posture, FoldPosture.halfOpened);

        await controller.stop();
      },
    );

    test('operations after dispose are no-ops', () async {
      platform.onGetSnapshot = () async => _foldableSnapshot(isFoldable: true);
      final completer = Completer<PlatformFoldableSnapshot>();
      platform.onGetSnapshot = () => completer.future;
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      controller.start();
      controller.dispose();
      completer.complete(_foldableSnapshot(isFoldable: true));
      await pumpEventQueue();

      expect(controller.isListening, isFalse);
      expect(controller.snapshot.isFoldable, isFalse);
      expect(
        () => controller.updateWindow(const Size(900, 800), 2.5, const []),
        returnsNormally,
      );
      expect(controller.snapshot.windowSize, Size.zero);
    });

    test(
      'synchronous subscribe failure leaves controller restartable',
      () async {
        platform.onGetSnapshot = () async =>
            _foldableSnapshot(isFoldable: true);
        platform.throwOnListen = PlatformException(code: 'listen_error');
        final controller = FoldableController(
          platform: platform,
          scheduleFrameCallback: scheduler,
        );
        await controller.start();
        expect(controller.isListening, isFalse);

        platform.throwOnListen = null;
        await controller.start();
        expect(controller.isListening, isTrue);
        expect(platform.hasListeners, isTrue);

        await controller.stop();
      },
    );

    test('dispose cancels subscription safely', () async {
      platform.onGetSnapshot = () async => _foldableSnapshot(isFoldable: true);
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      await controller.start();
      expect(platform.hasListeners, isTrue);
      controller.dispose();
      expect(platform.hasListeners, isFalse);
      expect(controller.isListening, isFalse);
    });

    test('stop swallows subscription cancel error', () async {
      platform.onGetSnapshot = () async => _foldableSnapshot(isFoldable: true);
      platform.cancelError = PlatformException(code: 'cancel_error');
      platform.cancelDelay = const Duration(milliseconds: 10);
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      await controller.start();
      await expectLater(controller.stop(), completes);
    });

    test('dispose does not leak subscription cancel error', () async {
      platform.onGetSnapshot = () async => _foldableSnapshot(isFoldable: true);
      platform.cancelError = PlatformException(code: 'cancel_error');
      platform.cancelDelay = const Duration(milliseconds: 10);
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      await controller.start();

      Object? uncaught;
      final zone = Zone.current.fork(
        specification: ZoneSpecification(
          handleUncaughtError: (self, parent, zone, error, stackTrace) {
            uncaught = error;
          },
        ),
      );
      zone.run(controller.dispose);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(uncaught, isNull);
      expect(controller.isListening, isFalse);
    });

    test(
      'stale frame callback does not clear current session frame flag',
      () async {
        platform.onGetSnapshot = () async =>
            _foldableSnapshot(isFoldable: true);
        final controller = FoldableController(
          platform: platform,
          scheduleFrameCallback: scheduler,
        );
        await controller.start();

        platform.emit(
          _foldableSnapshot(
            isFoldable: true,
            posture: PlatformFoldPosture.halfOpened,
          ),
        );
        expect(scheduledFrames, hasLength(1));
        final staleFrame = scheduledFrames.single;

        await controller.stop();
        await controller.start();
        scheduledFrames.clear();

        platform.emit(
          _foldableSnapshot(
            isFoldable: true,
            posture: PlatformFoldPosture.flat,
          ),
        );
        expect(scheduledFrames, hasLength(1));
        expect(controller.snapshot.posture, FoldPosture.halfOpened);

        staleFrame();
        expect(scheduledFrames, hasLength(1));

        platform.emit(
          _foldableSnapshot(
            isFoldable: true,
            posture: PlatformFoldPosture.halfOpened,
          ),
        );
        expect(scheduledFrames, hasLength(1));

        scheduledFrames.single();
        expect(controller.snapshot.posture, FoldPosture.halfOpened);

        await controller.stop();
      },
    );

    test('stream done clears listening state and allows restart', () async {
      platform.onGetSnapshot = () async => _foldableSnapshot(isFoldable: true);
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      await controller.start();
      expect(controller.isListening, isTrue);
      expect(platform.hasListeners, isTrue);

      platform.emitDone();
      expect(controller.isListening, isFalse);
      expect(platform.hasListeners, isFalse);

      await controller.start();
      expect(controller.isListening, isTrue);
      expect(platform.hasListeners, isTrue);

      await controller.stop();
    });

    test('stale stream done from old session is ignored', () async {
      platform.onGetSnapshot = () async => _foldableSnapshot(isFoldable: true);
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      await controller.start();
      await controller.stop();
      await controller.start();

      expect(controller.isListening, isTrue);
      expect(platform.hasListeners, isTrue);

      platform.emitDoneTo(0);
      expect(controller.isListening, isTrue);
      expect(platform.hasListeners, isTrue);

      await controller.stop();
    });

    test('cached display features are immutable', () async {
      platform.onGetSnapshot = () async =>
          const PlatformFoldableSnapshot.unavailable();
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      await controller.start();

      final mutable = <DisplayFeature>[
        DisplayFeature(
          bounds: const Rect.fromLTWH(445, 0, 10, 800),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        ),
      ];
      controller.updateWindow(const Size(900, 800), 2.5, mutable);
      expect(controller.snapshot.features, hasLength(1));

      mutable.clear();
      expect(controller.snapshot.features, hasLength(1));
      expect(
        () => controller.snapshot.features.clear(),
        throwsUnsupportedError,
      );

      await controller.stop();
    });

    test('suppresses notification when snapshot value is unchanged', () async {
      platform.onGetSnapshot = () async => _foldableSnapshot(isFoldable: true);
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      await controller.start();

      var notifications = 0;
      controller.addListener(() => notifications++);

      platform.emit(_foldableSnapshot(isFoldable: true));
      scheduledFrames.single();
      expect(notifications, 0);
      scheduledFrames.clear();

      platform.emit(
        _foldableSnapshot(isFoldable: true, posture: PlatformFoldPosture.flat),
      );
      scheduledFrames.single();
      expect(notifications, 1);

      await controller.stop();
    });

    test('updateWindow merges display features deterministically', () async {
      platform.onGetSnapshot = () async => _foldableSnapshot(
        isFoldable: false,
        capabilities: const PlatformFoldableCapabilities(),
      );
      final controller = FoldableController(
        platform: platform,
        scheduleFrameCallback: scheduler,
      );
      await controller.start();
      expect(controller.snapshot.isFoldable, isFalse);

      controller.updateWindow(const Size(900, 800), 2.5, [
        DisplayFeature(
          bounds: const Rect.fromLTWH(445, 0, 10, 800),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        ),
      ]);

      expect(controller.snapshot.isFoldable, isTrue);
      expect(controller.snapshot.posture, FoldPosture.halfOpened);
      expect(controller.snapshot.features, hasLength(1));
      await controller.stop();
    });
  });
}
