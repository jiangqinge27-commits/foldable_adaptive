import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_adaptive_platform_interface/foldable_adaptive_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class FakeFoldableAdaptivePlatform extends FoldableAdaptivePlatform
    with MockPlatformInterfaceMixin {
  @override
  Future<PlatformFoldableSnapshot> getSnapshot() async =>
      const PlatformFoldableSnapshot.unavailable();

  @override
  Stream<PlatformFoldableSnapshot> get snapshots =>
      const Stream<PlatformFoldableSnapshot>.empty();
}

class ImplementsFoldableAdaptivePlatform implements FoldableAdaptivePlatform {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<Object?, Object?> _liveSnapshotPayload() => <Object?, Object?>{
  'schemaVersion': 1,
  'available': true,
  'isFoldable': true,
  'posture': 'flat',
  'windowWidth': 600.0,
  'windowHeight': 400.0,
  'devicePixelRatio': 1.0,
  'capabilities': <Object?, Object?>{'liveUpdates': true},
  'features': <Object?>[],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpEventQueue({int times = 5}) async {
    for (var i = 0; i < times; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  group('FoldableAdaptivePlatform', () {
    late FoldableAdaptivePlatform previousInstance;

    setUp(() {
      previousInstance = FoldableAdaptivePlatform.instance;
    });

    tearDown(() {
      FoldableAdaptivePlatform.instance = previousInstance;
    });

    test('default instance is MethodChannelFoldableAdaptive', () {
      expect(
        FoldableAdaptivePlatform.instance,
        isA<MethodChannelFoldableAdaptive>(),
      );
    });

    test('can be mocked with MockPlatformInterfaceMixin', () {
      final fake = FakeFoldableAdaptivePlatform();
      FoldableAdaptivePlatform.instance = fake;
      expect(FoldableAdaptivePlatform.instance, fake);
    });

    test('rejects unverified implementation', () {
      final invalid = ImplementsFoldableAdaptivePlatform();
      expect(
        () => FoldableAdaptivePlatform.instance = invalid,
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('MethodChannelFoldableAdaptive method calls', () {
    const channel = MethodChannel('dev.foldable_adaptive/methods');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test(
      'calls getSnapshot on the correct channel and decodes result',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              expect(call.method, 'getSnapshot');
              return _liveSnapshotPayload();
            });

        final impl = MethodChannelFoldableAdaptive();
        final snapshot = await impl.getSnapshot();
        expect(snapshot.available, true);
        expect(snapshot.isFoldable, true);
        expect(snapshot.posture, PlatformFoldPosture.flat);
        expect(snapshot.windowSize, const Size(600, 400));
        expect(snapshot.devicePixelRatio, 1.0);
        expect(snapshot.features, isEmpty);
      },
    );

    test('MissingPluginException returns unavailable', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            throw MissingPluginException('not implemented');
          });

      final impl = MethodChannelFoldableAdaptive();
      final snapshot = await impl.getSnapshot();
      expect(snapshot, const PlatformFoldableSnapshot.unavailable());
    });

    test('PlatformException returns unavailable', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            throw PlatformException(code: 'ERROR');
          });

      final impl = MethodChannelFoldableAdaptive();
      final snapshot = await impl.getSnapshot();
      expect(snapshot, const PlatformFoldableSnapshot.unavailable());
    });

    test('malformed method result returns unavailable', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            return 'not a map';
          });

      final impl = MethodChannelFoldableAdaptive();
      final snapshot = await impl.getSnapshot();
      expect(snapshot, const PlatformFoldableSnapshot.unavailable());
    });
  });

  group('MethodChannelFoldableAdaptive snapshots stream', () {
    const methodChannel = MethodChannel('dev.foldable_adaptive/methods');
    const eventChannel = EventChannel('dev.foldable_adaptive/events');

    setUp(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(methodChannel, (call) async {
            return _liveSnapshotPayload();
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(methodChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(eventChannel, null);
    });

    test('getter returns the same stream instance', () {
      final impl = MethodChannelFoldableAdaptive();
      expect(impl.snapshots, same(impl.snapshots));
    });

    test('operationally quiet unsupported fallback', () async {
      // Clear the getSnapshot handler so the initial snapshot is unavailable.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(methodChannel, null);

      final capturedErrors = <FlutterErrorDetails>[];
      final previousHandler = FlutterError.onError;
      FlutterError.onError = capturedErrors.add;
      try {
        final impl = MethodChannelFoldableAdaptive();
        final snapshot = await impl.snapshots.first.timeout(
          const Duration(seconds: 1),
        );
        expect(snapshot, const PlatformFoldableSnapshot.unavailable());
        await pumpEventQueue(times: 10);
        expect(capturedErrors, isEmpty);
      } finally {
        FlutterError.onError = previousHandler;
      }
    });

    test('delayed cancel / immediate relisten is serialized', () async {
      final cancelCompleter = Completer<void>();
      var listenCount = 0;
      var cancelCount = 0;

      Future<Object?>? handleEventCall(MethodCall call) async {
        if (call.method == 'listen') {
          listenCount++;
          return null;
        }
        if (call.method == 'cancel') {
          cancelCount++;
          await cancelCompleter.future;
          return null;
        }
        return null;
      }

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            MethodChannel(eventChannel.name, eventChannel.codec),
            handleEventCall,
          );

      final impl = MethodChannelFoldableAdaptive();
      final sub1 = impl.snapshots.listen(null);
      await pumpEventQueue();
      expect(listenCount, 1);
      expect(cancelCount, 0);

      final cancelFuture = sub1.cancel();
      // Relisten while the native cancel is still pending.
      final sub2 = impl.snapshots.listen(null);
      await pumpEventQueue(times: 3);
      expect(listenCount, 1);
      expect(cancelCount, 1);

      cancelCompleter.complete();
      await cancelFuture;
      await pumpEventQueue();
      expect(listenCount, 2);
      expect(cancelCount, 1);

      await sub2.cancel();
      await pumpEventQueue();
      expect(cancelCount, 2);
    });

    test('StreamSubscription.cancel is idempotent', () async {
      var listenCount = 0;
      var cancelCount = 0;
      late MockStreamHandlerEventSink eventSink;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(
            eventChannel,
            MockStreamHandler.inline(
              onListen: (args, sink) {
                listenCount++;
                eventSink = sink;
              },
              onCancel: (args) {
                cancelCount++;
              },
            ),
          );

      final impl = MethodChannelFoldableAdaptive();
      final eventsB = <PlatformFoldableSnapshot>[];
      final subA = impl.snapshots.listen(null);
      final subB = impl.snapshots.listen(eventsB.add);
      await pumpEventQueue();
      expect(listenCount, 1);
      expect(cancelCount, 0);

      final cancelAFuture1 = subA.cancel();
      final cancelAFuture2 = subA.cancel();
      expect(cancelAFuture2, same(cancelAFuture1));
      await Future.wait([cancelAFuture1, cancelAFuture2]);
      await pumpEventQueue();
      expect(cancelCount, 0);

      eventSink.success(<Object?, Object?>{
        'schemaVersion': 1,
        'available': true,
        'isFoldable': true,
        'posture': 'halfOpened',
        'windowWidth': 100.0,
        'windowHeight': 200.0,
        'devicePixelRatio': 1.0,
        'capabilities': <Object?, Object?>{},
        'features': <Object?>[],
      });
      await pumpEventQueue();
      expect(eventsB, hasLength(2));
      expect(eventsB.last.posture, PlatformFoldPosture.halfOpened);

      await subB.cancel();
      await pumpEventQueue();
      expect(cancelCount, 1);
    });

    test('serialized pending-deactivation ownership across '
        'cancel -> relisten -> cancel -> third listen', () async {
      final cancelCompleter = Completer<void>();
      var listenCount = 0;
      var cancelCount = 0;

      Future<Object?>? handleEventCall(MethodCall call) async {
        if (call.method == 'listen') {
          listenCount++;
          return null;
        }
        if (call.method == 'cancel') {
          cancelCount++;
          await cancelCompleter.future;
          return null;
        }
        return null;
      }

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            MethodChannel(eventChannel.name, eventChannel.codec),
            handleEventCall,
          );

      final impl = MethodChannelFoldableAdaptive();
      final sub1 = impl.snapshots.listen(null);
      await pumpEventQueue();
      expect(listenCount, 1);
      expect(cancelCount, 0);

      final cancel1 = sub1.cancel();
      final sub2 = impl.snapshots.listen(null);
      await pumpEventQueue(times: 3);
      expect(listenCount, 1);
      expect(cancelCount, 1);

      final cancel2 = sub2.cancel();
      final sub3 = impl.snapshots.listen(null);
      await pumpEventQueue(times: 3);
      expect(listenCount, 1);
      expect(cancelCount, 1);

      cancelCompleter.complete();
      await cancel1;
      await cancel2;
      await pumpEventQueue(times: 5);
      expect(listenCount, 2);
      expect(cancelCount, 1);

      await sub3.cancel();
      await pumpEventQueue();
      expect(cancelCount, 2);
    });

    test(
      'cancel during in-flight native listen serializes and reactivates',
      () async {
        final listenCompleter = Completer<void>();
        final cancelCompleter = Completer<void>();
        var listenCount = 0;
        var cancelCount = 0;

        Future<Object?>? handleEventCall(MethodCall call) async {
          if (call.method == 'listen') {
            listenCount++;
            await listenCompleter.future;
            return null;
          }
          if (call.method == 'cancel') {
            cancelCount++;
            await cancelCompleter.future;
            return null;
          }
          return null;
        }

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              MethodChannel(eventChannel.name, eventChannel.codec),
              handleEventCall,
            );

        final impl = MethodChannelFoldableAdaptive();
        final sub1 = impl.snapshots.listen(null);
        await pumpEventQueue();
        expect(listenCount, 1);
        expect(cancelCount, 0);

        final cancel1Future = sub1.cancel();
        var cancel1Completed = false;
        unawaited(cancel1Future.then((_) => cancel1Completed = true));
        await pumpEventQueue(times: 10);
        expect(
          cancel1Completed,
          isFalse,
          reason: 'cancel must await in-flight listen before completing',
        );
        expect(
          cancelCount,
          0,
          reason: 'native cancel must not start until listen settles',
        );

        final events2 = <PlatformFoldableSnapshot>[];
        final sub2 = impl.snapshots.listen(events2.add);
        await pumpEventQueue(times: 10);
        expect(
          listenCount,
          1,
          reason:
              'relistener must not start a new listen while one is in flight',
        );
        expect(cancelCount, 0);

        listenCompleter.complete();
        await pumpEventQueue(times: 10);
        expect(
          cancelCount,
          1,
          reason: 'native cancel must start only after listen settles',
        );

        cancelCompleter.complete();
        await cancel1Future;
        await pumpEventQueue(times: 10);
        expect(
          listenCount,
          2,
          reason: 'relistener must trigger a fresh native listen',
        );
        expect(cancelCount, 1);

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .handlePlatformMessage(
              eventChannel.name,
              eventChannel.codec.encodeSuccessEnvelope(<Object?, Object?>{
                'schemaVersion': 1,
                'available': true,
                'isFoldable': true,
                'posture': 'halfOpened',
                'windowWidth': 100.0,
                'windowHeight': 200.0,
                'devicePixelRatio': 1.0,
                'capabilities': <Object?, Object?>{},
                'features': <Object?>[],
              }),
              null,
            );
        await pumpEventQueue(times: 10);

        expect(
          events2.length,
          greaterThanOrEqualTo(2),
          reason: 'sub2 must receive initial snapshot plus live events',
        );
        expect(events2.last.posture, PlatformFoldPosture.halfOpened);

        await sub2.cancel();
        await pumpEventQueue();
        expect(cancelCount, 2);
      },
    );

    test(
      'activation failure is not retried until next 0 -> 1 transition',
      () async {
        var listenCount = 0;
        var cancelCount = 0;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              MethodChannel(eventChannel.name, eventChannel.codec),
              (call) async {
                if (call.method == 'listen') {
                  listenCount++;
                  throw MissingPluginException('not implemented');
                }
                if (call.method == 'cancel') {
                  cancelCount++;
                }
                return null;
              },
            );

        final impl = MethodChannelFoldableAdaptive();
        final events1 = <PlatformFoldableSnapshot>[];
        final sub1 = impl.snapshots.listen(events1.add);
        await pumpEventQueue(times: 10);
        expect(listenCount, 1);
        expect(cancelCount, 0);
        expect(events1.last, const PlatformFoldableSnapshot.unavailable());

        // A second listener arriving while the failure cleanup is in flight (or
        // after it finishes) must not trigger a retry loop.
        final sub2 = impl.snapshots.listen(null);
        await pumpEventQueue(times: 10);
        expect(
          listenCount,
          1,
          reason: 'activation failure must not retry while listeners remain',
        );

        await sub1.cancel();
        await sub2.cancel();
        await pumpEventQueue(times: 10);

        // A fresh 0 -> 1 transition after all listeners left is allowed to try
        // again.
        final sub3 = impl.snapshots.listen(null);
        await pumpEventQueue(times: 10);
        expect(
          listenCount,
          2,
          reason: 'next inactive -> active cycle must retry activation',
        );

        await sub3.cancel();
      },
    );

    test('malformed event envelope yields unavailable snapshot', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(
            eventChannel,
            MockStreamHandler.inline(
              onListen: (args, sink) {
                // No event; we will inject a malformed envelope manually.
              },
            ),
          );

      final impl = MethodChannelFoldableAdaptive();
      final future = impl.snapshots.skip(1).first;
      await pumpEventQueue();

      // Inject garbage bytes that cannot be decoded as a method-codec envelope.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
            eventChannel.name,
            Uint8List.fromList(<int>[0xFF, 0xFF, 0xFF]).buffer.asByteData(),
            null,
          );
      await pumpEventQueue(times: 5);

      final snapshot = await future.timeout(const Duration(seconds: 1));
      expect(snapshot, const PlatformFoldableSnapshot.unavailable());
    });

    test(
      'first snapshot completes on unsupported platform via timeout',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(methodChannel, null);

        final impl = MethodChannelFoldableAdaptive();
        final snapshot = await impl.snapshots.first.timeout(
          const Duration(seconds: 1),
        );
        expect(snapshot, const PlatformFoldableSnapshot.unavailable());
      },
    );

    test('concurrent subscriptions cause exactly one native listen', () async {
      var listenCount = 0;
      var cancelCount = 0;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(
            eventChannel,
            MockStreamHandler.inline(
              onListen: (args, sink) {
                listenCount++;
              },
              onCancel: (args) {
                cancelCount++;
              },
            ),
          );

      final impl = MethodChannelFoldableAdaptive();
      final stream = impl.snapshots;
      final sub1 = stream.listen(null);
      final sub2 = stream.listen(null);
      await pumpEventQueue();

      expect(listenCount, 1);
      expect(cancelCount, 0);

      await sub1.cancel();
      await pumpEventQueue();
      expect(listenCount, 1);
      expect(cancelCount, 0);

      await sub2.cancel();
      await pumpEventQueue();
      expect(listenCount, 1);
      expect(cancelCount, 1);
    });

    test('reactivates after all listeners cancel', () async {
      var listenCount = 0;
      var cancelCount = 0;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(
            eventChannel,
            MockStreamHandler.inline(
              onListen: (args, sink) {
                listenCount++;
              },
              onCancel: (args) {
                cancelCount++;
              },
            ),
          );

      final impl = MethodChannelFoldableAdaptive();
      final sub = impl.snapshots.listen(null);
      await pumpEventQueue();
      await sub.cancel();
      await pumpEventQueue();

      final sub2 = impl.snapshots.listen(null);
      await pumpEventQueue();
      expect(listenCount, 2);
      expect(cancelCount, 1);

      await sub2.cancel();
    });

    test(
      'cancel during async initial refresh does not attach stale subscription',
      () async {
        var listenCount = 0;

        // Make getSnapshot fail asynchronously so the initial refresh is in
        // flight when we cancel.
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(methodChannel, (call) async {
              throw MissingPluginException('not implemented');
            });

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockStreamHandler(
              eventChannel,
              MockStreamHandler.inline(
                onListen: (args, sink) {
                  listenCount++;
                },
              ),
            );

        final impl = MethodChannelFoldableAdaptive();
        final sub = impl.snapshots.listen(null);
        await sub.cancel();
        await pumpEventQueue(times: 10);

        expect(listenCount, 0);
      },
    );

    test('emits initial snapshot then live events', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(
            eventChannel,
            MockStreamHandler.inline(
              onListen: (args, sink) {
                sink.success(<Object?, Object?>{
                  'schemaVersion': 1,
                  'available': true,
                  'isFoldable': true,
                  'posture': 'folded',
                  'windowWidth': 100.0,
                  'windowHeight': 200.0,
                  'devicePixelRatio': 1.0,
                  'capabilities': <Object?, Object?>{},
                  'features': <Object?>[],
                });
              },
            ),
          );

      final impl = MethodChannelFoldableAdaptive();
      final events = await impl.snapshots.take(2).toList();
      expect(events[0].posture, PlatformFoldPosture.flat);
      expect(events[0].windowSize, const Size(600, 400));
      expect(events[1].posture, PlatformFoldPosture.folded);
      expect(events[1].windowSize, const Size(100, 200));
    });

    test('malformed event yields unavailable snapshot', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(
            eventChannel,
            MockStreamHandler.inline(
              onListen: (args, sink) {
                sink.success('not a map');
              },
            ),
          );

      final impl = MethodChannelFoldableAdaptive();
      final snapshot = await impl.snapshots.skip(1).first;
      expect(snapshot, const PlatformFoldableSnapshot.unavailable());
    });

    test('stream error after activation yields unavailable snapshot', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(
            eventChannel,
            MockStreamHandler.inline(
              onListen: (args, sink) {
                sink.error(code: 'code', message: 'message', details: null);
              },
            ),
          );

      final impl = MethodChannelFoldableAdaptive();
      final snapshot = await impl.snapshots.skip(1).first;
      expect(snapshot, const PlatformFoldableSnapshot.unavailable());
    });
  });
}
