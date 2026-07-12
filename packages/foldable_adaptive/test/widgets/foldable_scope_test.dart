import 'dart:async';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_adaptive/foldable_adaptive.dart';
import 'package:foldable_adaptive_platform_interface/foldable_adaptive_platform_interface.dart';

class _FakePlatform extends FoldableAdaptivePlatform {
  final _subscriptions = <_FakeStreamSubscription>[];
  Future<PlatformFoldableSnapshot> Function()? onGetSnapshot;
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
  Stream<PlatformFoldableSnapshot> get snapshots => _FakeStream(this);

  void emit(PlatformFoldableSnapshot snapshot) {
    for (final subscription in _subscriptions) {
      if (!subscription._canceled) subscription._deliver(snapshot);
    }
  }

  bool get hasListeners => _subscriptions.any((s) => !s._canceled);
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
  final Object? _cancelError;
  final Duration _cancelDelay;
  var _canceled = false;

  _FakeStreamSubscription(
    this._onData, {
    Object? cancelError,
    Duration cancelDelay = Duration.zero,
  }) : _cancelError = cancelError,
       _cancelDelay = cancelDelay;

  void _deliver(PlatformFoldableSnapshot snapshot) {
    _onData?.call(snapshot);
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

PlatformFoldableSnapshot _platformSnapshot({
  required bool isFoldable,
  PlatformFoldPosture posture = PlatformFoldPosture.halfOpened,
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
      'foldability': true,
      'posture': true,
      'featureBounds': true,
      'occlusion': true,
      'separation': true,
      'liveUpdates': true,
    },
    'features': [],
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FoldableScope', () {
    testWidgets('seeds controller with MediaQuery metrics before first build', (
      tester,
    ) async {
      FoldableSnapshot? builderSnapshot;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(900, 800),
            devicePixelRatio: 2.5,
          ),
          child: FoldableScope(
            child: Builder(
              builder: (context) {
                builderSnapshot = FoldableScope.of(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      expect(builderSnapshot, isNotNull);
      expect(builderSnapshot!.windowSize, const Size(900, 800));
      expect(builderSnapshot!.devicePixelRatio, 2.5);
    });

    testWidgets(
      'emits exactly one post-frame notification when silent seed changes injected controller snapshot',
      (tester) async {
        final platform = _FakePlatform()
          ..onGetSnapshot = () async => _platformSnapshot(isFoldable: true);
        final controller = FoldableController(platform: platform);
        await controller.start();
        var notifications = 0;
        var notificationsDuringBuild = -1;
        controller.addListener(() => notifications++);

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(1000, 900),
              devicePixelRatio: 3.0,
            ),
            child: FoldableScope(
              controller: controller,
              child: Builder(
                builder: (context) {
                  notificationsDuringBuild = notifications;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        );
        expect(notificationsDuringBuild, 0);
        expect(notifications, 1);
        expect(controller.snapshot.windowSize, const Size(1000, 900));

        await tester.pump();
        expect(notifications, 1);
      },
    );

    testWidgets(
      'emits exactly one post-frame notification when replacement controller seed changes snapshot',
      (tester) async {
        final oldPlatform = _FakePlatform()
          ..onGetSnapshot = () async =>
              const PlatformFoldableSnapshot.unavailable();
        final newPlatform = _FakePlatform()
          ..onGetSnapshot = () async => _platformSnapshot(isFoldable: true);
        final oldController = FoldableController(platform: oldPlatform);
        final newController = FoldableController(platform: newPlatform);
        await newController.start();

        var notifications = 0;
        var notificationsDuringBuild = -1;
        newController.addListener(() => notifications++);

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(900, 800),
              devicePixelRatio: 2.5,
            ),
            child: FoldableScope(
              controller: oldController,
              child: const SizedBox.shrink(),
            ),
          ),
        );
        await tester.pump();

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(1000, 900),
              devicePixelRatio: 3.0,
            ),
            child: FoldableScope(
              controller: newController,
              child: Builder(
                builder: (context) {
                  notificationsDuringBuild = notifications;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        );
        expect(notificationsDuringBuild, 0);
        expect(notifications, 1);
        expect(newController.snapshot.windowSize, const Size(1000, 900));

        await tester.pump();
        expect(notifications, 1);
      },
    );

    testWidgets(
      'initial seeding does not notify injected controller listeners during build',
      (tester) async {
        final platform = _FakePlatform()
          ..onGetSnapshot = () async => _platformSnapshot(isFoldable: true);
        final controller = FoldableController(platform: platform);
        await controller.start();
        var notifications = 0;
        var notificationsDuringBuild = -1;
        controller.addListener(() => notifications++);

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(900, 800),
              devicePixelRatio: 2.5,
            ),
            child: FoldableScope(
              controller: controller,
              child: Builder(
                builder: (context) {
                  notificationsDuringBuild = notifications;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        );
        expect(notificationsDuringBuild, 0);
        expect(notifications, 1);
      },
    );

    testWidgets(
      'defensively caches MediaQuery display features to detect mutation',
      (tester) async {
        final platform = _FakePlatform()
          ..onGetSnapshot = () async =>
              const PlatformFoldableSnapshot.unavailable();
        final controller = FoldableController(platform: platform);
        final mutableFeatures = <DisplayFeature>[
          DisplayFeature(
            bounds: const Rect.fromLTWH(445, 0, 10, 800),
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ];
        Widget build(
          List<DisplayFeature> features, {
          EdgeInsets padding = EdgeInsets.zero,
        }) => MediaQuery(
          data: MediaQueryData(
            size: const Size(900, 800),
            devicePixelRatio: 2.5,
            displayFeatures: features,
            padding: padding,
          ),
          child: FoldableScope(
            controller: controller,
            child: const SizedBox.shrink(),
          ),
        );

        await tester.pumpWidget(build(mutableFeatures));
        await tester.pump();
        expect(controller.snapshot.features, hasLength(1));

        mutableFeatures.clear();
        // Change an unrelated MediaQuery field so dependents are notified even
        // though both MediaQueryData instances share the mutated source list.
        await tester.pumpWidget(
          build(mutableFeatures, padding: const EdgeInsets.only(top: 1)),
        );
        await tester.pump();
        expect(controller.snapshot.features, isEmpty);
      },
    );

    testWidgets(
      'does not post-frame notify when seed does not change snapshot',
      (tester) async {
        final platform = _FakePlatform()
          ..onGetSnapshot = () async => _platformSnapshot(isFoldable: true);
        final controller = FoldableController(platform: platform);
        controller.seedWindow(const Size(900, 800), 2.5, const []);
        controller.flushPendingSeed();
        await controller.start();

        var notifications = 0;
        controller.addListener(() => notifications++);

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(900, 800),
              devicePixelRatio: 2.5,
            ),
            child: FoldableScope(
              controller: controller,
              child: const SizedBox.shrink(),
            ),
          ),
        );
        expect(notifications, 0);
        await tester.pump();
        expect(notifications, 0);
      },
    );

    testWidgets('provides fallback snapshot for ordinary window', (
      tester,
    ) async {
      FoldableSnapshot? builderSnapshot;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(900, 800),
            devicePixelRatio: 2.5,
          ),
          child: FoldableScope(
            child: FoldableBuilder(
              builder: (context, snapshot) {
                builderSnapshot = snapshot;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      await tester.pump();
      expect(builderSnapshot, isNotNull);
      expect(builderSnapshot!.isFoldable, isFalse);
      expect(builderSnapshot!.posture, FoldPosture.unknown);
      expect(builderSnapshot!.windowSize, const Size(900, 800));
      expect(builderSnapshot!.devicePixelRatio, 2.5);
    });

    testWidgets('refreshes from platform on start', (tester) async {
      final platform = _FakePlatform()
        ..onGetSnapshot = () async => _platformSnapshot(isFoldable: true);
      final controller = FoldableController(platform: platform);
      FoldableSnapshot? builderSnapshot;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(900, 800),
            devicePixelRatio: 2.5,
          ),
          child: FoldableScope(
            controller: controller,
            child: FoldableBuilder(
              builder: (context, snapshot) {
                builderSnapshot = snapshot;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      await tester.pump();
      expect(platform.getSnapshotCount, 1);
      expect(builderSnapshot?.isFoldable, isTrue);
      expect(builderSnapshot?.posture, FoldPosture.halfOpened);
    });

    testWidgets('updates builder when platform emits an event', (tester) async {
      final platform = _FakePlatform()
        ..onGetSnapshot = () async => _platformSnapshot(isFoldable: true);
      final controller = FoldableController(platform: platform);
      FoldableSnapshot? builderSnapshot;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(900, 800),
            devicePixelRatio: 2.5,
          ),
          child: FoldableScope(
            controller: controller,
            child: FoldableBuilder(
              builder: (context, snapshot) {
                builderSnapshot = snapshot;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      await tester.pump();
      expect(builderSnapshot?.posture, FoldPosture.halfOpened);

      platform.emit(
        _platformSnapshot(isFoldable: true, posture: PlatformFoldPosture.flat),
      );
      await tester.pump();
      expect(builderSnapshot?.posture, FoldPosture.flat);
    });

    testWidgets('reacts to MediaQuery size and display feature changes', (
      tester,
    ) async {
      final platform = _FakePlatform()
        ..onGetSnapshot = () async =>
            const PlatformFoldableSnapshot.unavailable();
      final controller = FoldableController(platform: platform);
      FoldableSnapshot? builderSnapshot;
      Widget build(Size size, List<DisplayFeature> features) => MediaQuery(
        data: MediaQueryData(
          size: size,
          devicePixelRatio: 2.5,
          displayFeatures: features,
        ),
        child: FoldableScope(
          controller: controller,
          child: FoldableBuilder(
            builder: (context, snapshot) {
              builderSnapshot = snapshot;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      await tester.pumpWidget(build(const Size(900, 800), const []));
      await tester.pump();
      expect(builderSnapshot?.windowSize, const Size(900, 800));
      expect(builderSnapshot?.features, isEmpty);

      final feature = DisplayFeature(
        bounds: const Rect.fromLTWH(445, 0, 10, 800),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureHalfOpened,
      );
      await tester.pumpWidget(build(const Size(1000, 900), [feature]));
      await tester.pump();
      expect(builderSnapshot?.windowSize, const Size(1000, 900));
      expect(builderSnapshot?.features, hasLength(1));
    });

    testWidgets(
      'pauses platform listening on lifecycle pause and resumes on resume',
      (tester) async {
        final platform = _FakePlatform()
          ..onGetSnapshot = () async => _platformSnapshot(isFoldable: true);
        final controller = FoldableController(platform: platform);
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(900, 800),
              devicePixelRatio: 2.5,
            ),
            child: FoldableScope(controller: controller, child: Container()),
          ),
        );
        await tester.pump();
        expect(platform.hasListeners, isTrue);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        expect(platform.hasListeners, isFalse);

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();
        expect(platform.hasListeners, isTrue);
        expect(platform.getSnapshotCount, 2);
      },
    );

    testWidgets(
      'throws clear assertion when FoldableScope.of is used without scope',
      (tester) async {
        Object? captured;
        await tester.pumpWidget(
          Builder(
            builder: (context) {
              try {
                FoldableScope.of(context);
              } catch (e) {
                captured = e;
              }
              return const SizedBox.shrink();
            },
          ),
        );
        expect(captured, isA<AssertionError>());
      },
    );

    testWidgets('stops old injected controller when controller is replaced', (
      tester,
    ) async {
      final oldPlatform = _FakePlatform()
        ..onGetSnapshot = () async => _platformSnapshot(isFoldable: true);
      final newPlatform = _FakePlatform()
        ..onGetSnapshot = () async =>
            const PlatformFoldableSnapshot.unavailable();
      final oldController = FoldableController(platform: oldPlatform);
      final newController = FoldableController(platform: newPlatform);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(900, 800),
            devicePixelRatio: 2.5,
          ),
          child: FoldableScope(
            controller: oldController,
            child: const SizedBox.shrink(),
          ),
        ),
      );
      await tester.pump();
      expect(oldPlatform.hasListeners, isTrue);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(900, 800),
            devicePixelRatio: 2.5,
          ),
          child: FoldableScope(
            controller: newController,
            child: const SizedBox.shrink(),
          ),
        ),
      );
      await tester.pump();
      expect(oldPlatform.hasListeners, isFalse);
      expect(newPlatform.hasListeners, isTrue);
    });

    testWidgets(
      'seeds replacement controller with current metrics before build',
      (tester) async {
        final oldPlatform = _FakePlatform()
          ..onGetSnapshot = () async =>
              const PlatformFoldableSnapshot.unavailable();
        final newPlatform = _FakePlatform()
          ..onGetSnapshot = () async =>
              const PlatformFoldableSnapshot.unavailable();
        final oldController = FoldableController(platform: oldPlatform);
        final newController = FoldableController(platform: newPlatform);

        FoldableSnapshot? builderSnapshot;
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(900, 800),
              devicePixelRatio: 2.5,
            ),
            child: FoldableScope(
              controller: oldController,
              child: FoldableBuilder(
                builder: (context, snapshot) {
                  builderSnapshot = snapshot;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        );
        await tester.pump();
        expect(builderSnapshot?.windowSize, const Size(900, 800));

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(1000, 900),
              devicePixelRatio: 3.0,
            ),
            child: FoldableScope(
              controller: newController,
              child: FoldableBuilder(
                builder: (context, snapshot) {
                  builderSnapshot = snapshot;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        );
        expect(builderSnapshot?.windowSize, const Size(1000, 900));
        expect(builderSnapshot?.devicePixelRatio, 3.0);
      },
    );

    testWidgets('dispose of owned scope does not leak cancel error', (
      tester,
    ) async {
      final previousPlatform = FoldableAdaptivePlatform.instance;
      final platform = _FakePlatform()
        ..onGetSnapshot = () async {
          return _platformSnapshot(isFoldable: true);
        }
        ..cancelError = PlatformException(code: 'cancel_error')
        ..cancelDelay = const Duration(milliseconds: 10);
      FoldableAdaptivePlatform.instance = platform;
      addTearDown(() => FoldableAdaptivePlatform.instance = previousPlatform);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(900, 800),
            devicePixelRatio: 2.5,
          ),
          child: const FoldableScope(child: SizedBox.shrink()),
        ),
      );
      await tester.pump();
      await tester.pumpWidget(Container());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
    });

    testWidgets('does not dispose externally supplied controller', (
      tester,
    ) async {
      final platform = _FakePlatform()
        ..onGetSnapshot = () async =>
            const PlatformFoldableSnapshot.unavailable();
      final controller = FoldableController(platform: platform);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(900, 800),
            devicePixelRatio: 2.5,
          ),
          child: FoldableScope(
            controller: controller,
            child: const SizedBox.shrink(),
          ),
        ),
      );
      await tester.pump();
      await tester.pumpWidget(Container());
      await tester.pump();

      expect(() => controller.notifyListeners(), returnsNormally);
    });

    testWidgets('maybeOf returns null when scope is absent', (tester) async {
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            return const SizedBox.shrink();
          },
        ),
      );
      final context = tester.element(find.byType(Builder));
      final result = FoldableScope.maybeOf(context);
      expect(result, isNull);
    });
  });
}
