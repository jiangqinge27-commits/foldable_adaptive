# Verification results

[中文](verification-results.zh.md)

Results captured on 2026-07-12 in the local macOS development environment.

## Automated verification

`./tool/verify.sh` completed with exit code 0. It verified:

- read-only Dart formatting across 56 source and test files;
- clean analysis and passing Dart/widget tests for all four packages and the
  example;
- 41 passing Android native unit tests and a debug APK build;
- passing HarmonyOS local unit tests and an unsigned debug HAP build;
- API documentation and link validation for all packages and the example with
  zero warnings and zero errors;
- no JVM heap dumps left in the workspace.

Generated artifacts:

- Android: `example/build/app/outputs/flutter-apk/app-debug.apk`
- HarmonyOS: `example/ohos/entry/build/default/outputs/default/entry-default-unsigned.hap`

## Device and emulator validation

Both the official Flutter SDK and the OpenHarmony Flutter SDK reported only
macOS desktop and Chrome web devices. No physical Android or HarmonyOS device
was connected.

The official SDK's `flutter emulators` command listed only `Pixel_9_Pro`, which
is not a foldable emulator. The OpenHarmony SDK's emulator command terminated
inside that SDK because its CLI did not register the
`--launch-ohos-emulator` option.

Therefore Android and HarmonyOS are **build/test verified**, but physical or
emulated flat-to-half-opened posture transitions were **not executed** on
either platform in this environment. Run the example on supported foldable
hardware before a production rollout that depends on live posture changes.
