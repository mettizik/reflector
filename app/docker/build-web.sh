#!/usr/bin/env bash
# Builds the installable web app (PWA) and writes it to $OUT/web.
# Paths default to the Docker layout; cloudflare-build.sh overrides them.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/build-id.sh"

SRC=${SRC:-/src}
WORK=${WORK:-/work/project}
OUT=${OUT:-/out}
OVERLAY=${OVERLAY:-/docker/web}
APP_NAME=${APP_NAME:-emotion_app}
APP_ORG=${APP_ORG:-dev.example}
APP_LABEL=${APP_LABEL:-Reflector}
APP_DESCRIPTION=${APP_DESCRIPTION:-Щоденник усвідомленості й саморефлексії}
BUILD_MODE=${BUILD_MODE:-release}
WEB_BG=${WEB_BG:-#FCF8F2}
WEB_ACCENT=${WEB_ACCENT:-#B4532A}
WEB_ACCENT2=${WEB_ACCENT2:-#F2C79B}

rm -rf "$WORK" && mkdir -p "$WORK"
tar -C "$SRC" --exclude=./build --exclude=./android --exclude=./web --exclude=./.dart_tool \
    --exclude=./dist --exclude=./docker --exclude=./.git -cf - . | tar -C "$WORK" -xf -
cd "$WORK"

flutter config --enable-web >/dev/null
flutter create . --platforms=web --project-name "$APP_NAME" --org "$APP_ORG"
rm -f test/widget_test.dart

sed -e "s|@APP_LABEL@|$APP_LABEL|g" -e "s|@BG@|$WEB_BG|g" "$OVERLAY/manifest.json" > web/manifest.json
python3 "$OVERLAY/make_icons.py" web/icons "$WEB_BG" "$WEB_ACCENT" "$WEB_ACCENT2"
cp "$OVERLAY/update_banner.js" web/update_banner.js
sed -i \
  -e 's|<html>|<html lang="uk">|' \
  -e "s|<title>[^<]*</title>|<title>$APP_LABEL</title>|" \
  -e "s|name=\"apple-mobile-web-app-title\" content=\"[^\"]*\"|name=\"apple-mobile-web-app-title\" content=\"$APP_LABEL\"|" \
  -e "s|name=\"description\" content=\"[^\"]*\"|name=\"description\" content=\"$APP_DESCRIPTION\"|" \
  -e "s|</head>|  <meta name=\"theme-color\" content=\"$WEB_BG\">\n  <script src=\"update_banner.js\" defer></script>\n</head>|" \
  web/index.html

flutter pub get
dart run sqflite_common_ffi_web:setup --force

flutter build web "--$BUILD_MODE" --no-web-resources-cdn --dart-define=BUILD_ID="$BUILD_ID" --dart-define=BUILD_TIME="$BUILD_TIME"

rm -rf "$OUT/web" && mkdir -p "$OUT/web"
cp -r build/web/. "$OUT/web/"
cp "$OVERLAY/_headers" "$OUT/web/_headers"
echo "Web app: $OUT/web"
