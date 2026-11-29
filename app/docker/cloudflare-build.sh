#!/usr/bin/env bash
# Build command for Cloudflare Pages: installs Flutter, then builds the PWA into app/dist/web.
# Variables: FLUTTER_REF (branch or tag, default stable), FLUTTER_HOME (existing or new SDK dir).
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/../.." && pwd)
FLUTTER_REF=${FLUTTER_REF:-stable}
FLUTTER_HOME=${FLUTTER_HOME:-$HOME/flutter}

if [ ! -x "$FLUTTER_HOME/bin/flutter" ]; then
  git clone --depth 1 --branch "$FLUTTER_REF" https://github.com/flutter/flutter.git "$FLUTTER_HOME"
fi
export PATH="$FLUTTER_HOME/bin:$PATH"
export FLUTTER_SUPPRESS_ANALYTICS=true CI=true

export SRC="$ROOT/app" WORK=/tmp/reflector-web OUT="$ROOT/app/dist" OVERLAY="$ROOT/app/docker/web"
exec bash "$ROOT/app/docker/build-web.sh"
