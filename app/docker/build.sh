#!/usr/bin/env bash
# Builds the Android APK from /src inside the container and writes it to /out.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/build-id.sh"

WORK=/work/project
rm -rf "$WORK" && mkdir -p "$WORK"
tar -C /src --exclude=./build --exclude=./android --exclude=./.dart_tool \
    --exclude=./dist --exclude=./docker --exclude=./.git -cf - . | tar -C "$WORK" -xf -
cd "$WORK"

flutter create . --platforms=android --project-name "$APP_NAME" --org "$APP_ORG"
rm -f test/widget_test.dart
bash /docker/patch-android.sh "$WORK/android"

flutter pub get
if [ "$RUN_CHECKS" = "true" ]; then
  flutter analyze
  flutter test
fi

if [ "${CHECKS_ONLY:-false}" = "true" ]; then
  echo "Checks passed (APK build skipped)"
  exit 0
fi

flutter build apk "--$BUILD_MODE" --dart-define=BUILD_ID="$BUILD_ID" --dart-define=BUILD_TIME="$BUILD_TIME"
mkdir -p /out
cp build/app/outputs/flutter-apk/app-"$BUILD_MODE".apk "/out/$APK_NAME-$BUILD_MODE.apk"
echo "APK: dist/$APK_NAME-$BUILD_MODE.apk"
