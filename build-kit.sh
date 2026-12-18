#!/bin/sh
# Recook the RS kit for a new OpenClaw version.
# Usage: ./build-kit.sh 2026.12.14
set -eu
VERSION="${1:?usage: build-kit.sh <version>}"
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
WORK="${OPENCLAW_RS_BUILD:-$HOME/openclaw-rs-build-$VERSION}"

rm -rf "$WORK"
mkdir -p "$WORK/app" "$WORK/stage/openclaw-rs-kit"
cd "$WORK/app"
printf '{"name":"openclaw-rs-app","private":true,"dependencies":{"openclaw":"%s"}}\n' "$VERSION" >package.json
bun install --production --ignore-scripts --os=android --cpu=arm64
node "$ROOT/kit/patch-app.mjs" "$WORK/app"
# Complete the package lifecycle once here so the phone never runs it.
HOME="$WORK/home" OPENCLAW_NO_AUTO_UPDATE=1 DO_NOT_TRACK=1 \
  node node_modules/openclaw/openclaw.mjs --version

mkdir -p "$WORK/stage/openclaw-rs-kit/app"
tar -cf - -C "$WORK/app" . | tar --no-same-owner -xf - -C "$WORK/stage/openclaw-rs-kit/app"
cp -p "$ROOT"/kit/* "$WORK/stage/openclaw-rs-kit/"
cp -p "$ROOT/README.md" "$WORK/stage/openclaw-rs-kit/README.md"
chmod +x "$WORK/stage/openclaw-rs-kit/install.sh" \
  "$WORK/stage/openclaw-rs-kit/start" \
  "$WORK/stage/openclaw-rs-kit/stop" \
  "$WORK/stage/openclaw-rs-kit/openclaw"
tar -czf "$ROOT/openclaw-rs-$VERSION.tar.gz" -C "$WORK/stage" openclaw-rs-kit
sha256sum "$ROOT/openclaw-rs-$VERSION.tar.gz"
ls -lh "$ROOT/openclaw-rs-$VERSION.tar.gz"
