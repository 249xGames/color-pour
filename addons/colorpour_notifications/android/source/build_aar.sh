#!/usr/bin/env bash
# Rebuilds colorpour-notifications.aar from the Kotlin sources in this folder
# and installs it into ../bin/libs/ (where the Godot export plugin expects it).
#
# Requirements: JDK 17, Android SDK (ANDROID_HOME or ~/Android/sdk), and the
# project's exported Godot Gradle template under <repo>/android (run any
# Android export once, or extract the template, so godot-lib.*.aar exists).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ADDON_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"
REPO_DIR="$(cd "${ADDON_DIR}/../.." && pwd)"
OUT_AAR="${ADDON_DIR}/android/bin/libs/colorpour-notifications.aar"

SDK_DIR="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/sdk}}"
if [ ! -d "$SDK_DIR" ]; then
  echo "error: Android SDK not found at $SDK_DIR (set ANDROID_HOME)" >&2
  exit 1
fi

# Godot engine classes.jar from the exported template (release preferred).
GODOT_AAR=""
for candidate in \
  "$REPO_DIR/android/libs/release/godot-lib.template_release.aar" \
  "$REPO_DIR/android/libs/debug/godot-lib.template_debug.aar"; do
  if [ -f "$candidate" ]; then
    GODOT_AAR="$candidate"
    break
  fi
done
if [ -z "$GODOT_AAR" ]; then
  echo "error: godot-lib template AAR not found under $REPO_DIR/android/libs" >&2
  echo "Run an Android export in Godot first so the template is extracted." >&2
  exit 1
fi

BUILD_DIR="$(mktemp -d /tmp/opencode/colorpour-fcm-build.XXXXXX)"
trap 'rm -rf "$BUILD_DIR"' EXIT
mkdir -p "$BUILD_DIR/godotlib"
unzip -o -q "$GODOT_AAR" classes.jar -d "$BUILD_DIR/godotlib"

cp -r "${SCRIPT_DIR}/notifications" "${SCRIPT_DIR}/build.gradle" \
      "${SCRIPT_DIR}/settings.gradle" "${SCRIPT_DIR}/gradle.properties" "$BUILD_DIR/"
cp "$REPO_DIR/android/gradlew" "$BUILD_DIR/"
cp -r "$REPO_DIR/android/gradle" "$BUILD_DIR/"
printf 'sdk.dir=%s\n' "$SDK_DIR" > "$BUILD_DIR/local.properties"

cd "$BUILD_DIR"
./gradlew --no-daemon :notifications:assembleRelease \
  -PgodotLibJar="$BUILD_DIR/godotlib/classes.jar"

mkdir -p "$(dirname "$OUT_AAR")"
cp "$BUILD_DIR/notifications/build/outputs/aar/notifications-release.aar" "$OUT_AAR"
echo "installed: $OUT_AAR"
