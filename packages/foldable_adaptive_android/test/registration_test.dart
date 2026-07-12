import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_adaptive_android/foldable_adaptive_android.dart';
import 'package:foldable_adaptive_platform_interface/foldable_adaptive_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    // Restore the default method-channel instance after each test so that
    // subsequent tests start from a known state.
    FoldableAdaptivePlatform.instance = MethodChannelFoldableAdaptive();
  });

  test(
    'registerWith sets MethodChannelFoldableAdaptive as platform instance',
    () {
      FoldableAdaptiveAndroid.registerWith();

      expect(
        FoldableAdaptivePlatform.instance,
        isA<MethodChannelFoldableAdaptive>(),
      );
    },
  );
}
