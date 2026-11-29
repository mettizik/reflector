#!/usr/bin/env bash
# Builds the web preview from /src inside the container and serves it on $PREVIEW_PORT.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/build-id.sh"

WORK=/work/project
rm -rf "$WORK" && mkdir -p "$WORK"
tar -C /src --exclude=./build --exclude=./android --exclude=./web --exclude=./.dart_tool \
    --exclude=./dist --exclude=./docker --exclude=./.git -cf - . | tar -C "$WORK" -xf -
cd "$WORK"

flutter config --enable-web >/dev/null
flutter create . --platforms=web --project-name "$APP_NAME" --org "$APP_ORG"
rm -f test/widget_test.dart
flutter pub get
dart run sqflite_common_ffi_web:setup --force

flutter build web "--$BUILD_MODE" --dart-define=BUILD_ID="$BUILD_ID" --dart-define=BUILD_TIME="$BUILD_TIME"
echo "Preview: http://localhost:$PREVIEW_PORT"
exec python3 -m http.server "$PREVIEW_PORT" --directory build/web --bind 0.0.0.0
