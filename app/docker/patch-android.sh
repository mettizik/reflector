#!/usr/bin/env bash
# Applies the Android-side changes required by the app to a generated android/ project.
# Usage: patch-android.sh <android-dir>
set -euo pipefail

ANDROID_DIR=$1
PATCHES=/docker/patches
MANIFEST="$ANDROID_DIR/app/src/main/AndroidManifest.xml"
GRADLE="$ANDROID_DIR/app/build.gradle.kts"

sed -i "/<manifest /r $PATCHES/manifest-permissions.xml" "$MANIFEST"
sed -i "s|android:label=\"[^\"]*\"|android:label=\"$APP_LABEL\" android:allowBackup=\"false\"|" "$MANIFEST"
sed -i "/<\/application>/e cat $PATCHES/manifest-receivers.xml" "$MANIFEST"

sed -i "s|applicationId = \"[^\"]*\"|applicationId = \"$APP_ID\"|" "$GRADLE"
sed -i 's|^\(\s*\)compileOptions {|&\n\1    isCoreLibraryDesugaringEnabled = true|' "$GRADLE"
sed "s|@DESUGAR_VERSION@|$DESUGAR_VERSION|" "$PATCHES/gradle-dependencies.kts" >> "$GRADLE"
