#!/usr/bin/env bash
# Verify the foldable_adaptive workspace without rewriting source files.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OFFICIAL_FLUTTER="${OFFICIAL_FLUTTER:-/Users/taibai/flutter-official-3.35.7}"
OHOS_FLUTTER="${OHOS_FLUTTER:-/Users/taibai/flutter_flutter}"
HVIGORW="${HVIGORW:-/Applications/DevEco-Studio.app/Contents/tools/hvigor/bin/hvigorw}"
GRADLE_BIN="${GRADLE_BIN:-$ROOT/example/android/gradlew}"

OFFICIAL_FLUTTER_BIN="$OFFICIAL_FLUTTER/bin/flutter"
OHOS_FLUTTER_BIN="$OHOS_FLUTTER/bin/flutter"
DART="$OFFICIAL_FLUTTER/bin/cache/dart-sdk/bin/dart"
FLUTTER_ENGINE_REVISION_FILE="$OFFICIAL_FLUTTER/bin/internal/engine.version"
TMP_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/foldable-adaptive-verify.XXXXXX")"
trap 'rm -rf "$TMP_ROOT"' EXIT

failures=0

run() {
  echo "+ $*"
  if "$@"; then
    echo "  PASS"
  else
    echo "  FAIL"
    failures=$((failures + 1))
  fi
}

run_in() {
  local directory="$1"
  shift
  echo "+ (cd $directory && $*)"
  if (cd "$directory" && "$@"); then
    echo "  PASS"
  else
    echo "  FAIL"
    failures=$((failures + 1))
  fi
}

skip() {
  echo "  SKIP: $*"
}

check_heap_dumps() {
  local dumps
  dumps="$(find "$ROOT" -name '*.hprof' -type f -print)"
  if [[ -n "$dumps" ]]; then
    echo "  FAIL: JVM heap dump(s) found in the workspace:"
    echo "$dumps"
    failures=$((failures + 1))
  else
    echo "  PASS: no JVM heap dumps in the workspace."
  fi
}

run_doc() {
  local directory="$1"
  local name
  local output
  local log
  name="$(basename "$directory")"
  output="$TMP_ROOT/dartdoc/$name"
  log="$TMP_ROOT/dartdoc-$name.log"
  echo "+ (cd $directory && dart doc --validate-links)"
  if (cd "$directory" && env FLUTTER_ROOT="$OFFICIAL_FLUTTER" \
    "$DART" doc --output "$output" --validate-links . >"$log" 2>&1); then
    cat "$log"
    if grep -Eq 'warning:|Found [1-9][0-9]* warnings' "$log"; then
      echo "  FAIL: dartdoc reported warnings."
      failures=$((failures + 1))
    else
      echo "  PASS"
    fi
  else
    cat "$log"
    echo "  FAIL"
    failures=$((failures + 1))
  fi
}

echo "foldable_adaptive verification"
echo "workspace: $ROOT"
echo

echo "== Workspace artifact check =="
check_heap_dumps
echo

if [[ ! -x "$OFFICIAL_FLUTTER_BIN" || ! -x "$DART" ]]; then
  echo "Official Flutter/Dart SDK is unavailable at $OFFICIAL_FLUTTER."
  exit 1
fi

echo "== Format check (read-only) =="
run "$DART" format --output=none --set-exit-if-changed \
  "$ROOT/packages/foldable_adaptive/lib" \
  "$ROOT/packages/foldable_adaptive/test" \
  "$ROOT/packages/foldable_adaptive_platform_interface/lib" \
  "$ROOT/packages/foldable_adaptive_platform_interface/test" \
  "$ROOT/packages/foldable_adaptive_android/lib" \
  "$ROOT/packages/foldable_adaptive_android/test" \
  "$ROOT/packages/foldable_adaptive_ohos/lib" \
  "$ROOT/packages/foldable_adaptive_ohos/test" \
  "$ROOT/example/lib" \
  "$ROOT/example/test"
echo

echo "== Official Flutter analyze/test =="
for package in \
  packages/foldable_adaptive_platform_interface \
  packages/foldable_adaptive \
  packages/foldable_adaptive_android \
  example; do
  run_in "$ROOT/$package" "$OFFICIAL_FLUTTER_BIN" analyze --no-pub
  run_in "$ROOT/$package" "$OFFICIAL_FLUTTER_BIN" test --no-pub
done
echo

echo "== OpenHarmony Flutter analyze/test =="
if [[ -x "$OHOS_FLUTTER_BIN" ]]; then
  run_in "$ROOT/packages/foldable_adaptive_ohos" "$OHOS_FLUTTER_BIN" analyze --no-pub
  run_in "$ROOT/packages/foldable_adaptive_ohos" "$OHOS_FLUTTER_BIN" test --no-pub
else
  skip "OpenHarmony Flutter SDK is unavailable at $OHOS_FLUTTER."
fi
echo

echo "== Android native unit tests =="
if [[ -x "$GRADLE_BIN" && -f "$FLUTTER_ENGINE_REVISION_FILE" ]]; then
  FLUTTER_EMBEDDING_VERSION="1.0.0-$(tr -d '[:space:]' < "$FLUTTER_ENGINE_REVISION_FILE")"
  GRADLE_JVM_ARGS="-Xmx4G -XX:MaxMetaspaceSize=1G -XX:+HeapDumpOnOutOfMemoryError -XX:HeapDumpPath=$TMP_ROOT/gradle.hprof"
  run "$GRADLE_BIN" -p \
    "$ROOT/packages/foldable_adaptive_android/android" \
    "-PflutterEmbeddingVersion=$FLUTTER_EMBEDDING_VERSION" \
    "-Dorg.gradle.jvmargs=$GRADLE_JVM_ARGS" \
    testDebugUnitTest
else
  echo "  FAIL: Gradle or the Flutter engine revision is unavailable."
  echo "        GRADLE_BIN=$GRADLE_BIN"
  echo "        FLUTTER_ENGINE_REVISION_FILE=$FLUTTER_ENGINE_REVISION_FILE"
  failures=$((failures + 1))
fi
echo

echo "== Android example build =="
run_in "$ROOT/example" "$OFFICIAL_FLUTTER_BIN" build apk --debug --no-pub
echo

echo "== HarmonyOS local unit tests and example package =="
if [[ -x "$OHOS_FLUTTER_BIN" && -x "$HVIGORW" && -d "$ROOT/example/ohos" ]]; then
  # Official Flutter omits unknown OHOS plugin metadata when it regenerates
  # .flutter-plugins-dependencies. Create that metadata and all Hvigor output
  # in a temporary source mirror so verification does not rewrite the checkout.
  OHOS_VERIFY_ROOT="$TMP_ROOT/ohos-workspace"
  echo "+ prepare temporary HarmonyOS verification workspace"
  if command -v rsync >/dev/null 2>&1 && \
    mkdir -p "$OHOS_VERIFY_ROOT/packages" "$OHOS_VERIFY_ROOT/example" && \
    rsync -a \
      --exclude '.dart_tool/' \
      --exclude '.gradle/' \
      --exclude '.hvigor/' \
      --exclude 'build/' \
      --exclude 'node_modules/' \
      --exclude 'oh_modules/' \
      "$ROOT/packages/" "$OHOS_VERIFY_ROOT/packages/" && \
    rsync -a \
      --exclude '.dart_tool/' \
      --exclude '.gradle/' \
      --exclude '.hvigor/' \
      --exclude 'build/' \
      --exclude 'node_modules/' \
      --exclude 'oh_modules/' \
      "$ROOT/example/" "$OHOS_VERIFY_ROOT/example/"; then
    echo "  PASS"
    run_in "$OHOS_VERIFY_ROOT/example" "$OHOS_FLUTTER_BIN" pub get
    run_in "$OHOS_VERIFY_ROOT/example/ohos" "$HVIGORW" test \
      --mode module \
      -p product=default \
      -p module=foldable_adaptive_ohos@default \
      -p buildMode=debug \
      -p unitTestMode=true \
      -p isLocalTest=true \
      --no-daemon \
      --error
    run_in "$OHOS_VERIFY_ROOT/example/ohos" "$HVIGORW" \
      --mode module \
      -p product=default \
      -p module=entry@default \
      -p buildMode=debug \
      assembleHap \
      --no-daemon \
      --error
  else
    echo "  FAIL: unable to prepare the temporary HarmonyOS workspace."
    failures=$((failures + 1))
  fi
else
  skip "OpenHarmony Flutter, DevEco hvigor, or the generated OHOS example is unavailable."
fi
echo

echo "== Dart API documentation and link validation =="
for package in \
  packages/foldable_adaptive_platform_interface \
  packages/foldable_adaptive \
  packages/foldable_adaptive_android \
  packages/foldable_adaptive_ohos \
  example; do
  run_doc "$ROOT/$package"
done
echo

echo "== Connected-device diagnostics (non-gating) =="
"$OFFICIAL_FLUTTER_BIN" devices || true
if [[ -x "$OHOS_FLUTTER_BIN" ]]; then
  "$OHOS_FLUTTER_BIN" devices || true
else
  skip "OpenHarmony Flutter SDK is unavailable; HarmonyOS devices were not listed."
fi
echo

echo "See doc/verification-results.md for the recorded posture-validation status."
echo

echo "== Final workspace artifact check =="
check_heap_dumps
echo

if [[ "$failures" -ne 0 ]]; then
  echo "$failures verification step(s) failed."
  exit 1
fi

echo "All verification steps passed."
