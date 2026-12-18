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
# Bun deduplicates node_modules with hard links. Android/Termux tar refuses
# to create them (Permission denied), so dereference every hard link into an
# independent file before packing. Symlinks are preserved as symlinks.
cp -R -P --preserve=mode,timestamps --no-preserve=links "$WORK/app/." "$WORK/stage/openclaw-rs-kit/app/"
if [ -n "$(find "$WORK/stage" -type f -links +1 -print -quit)" ]; then
  echo "ERROR: hard-linked files remain in stage" >&2
  exit 1
fi
cp -p "$ROOT"/kit/* "$WORK/stage/openclaw-rs-kit/"
cp -p "$ROOT/README.md" "$WORK/stage/openclaw-rs-kit/README.md"
chmod +x "$WORK/stage/openclaw-rs-kit/install.sh" \
  "$WORK/stage/openclaw-rs-kit/start" \
  "$WORK/stage/openclaw-rs-kit/stop" \
  "$WORK/stage/openclaw-rs-kit/openclaw"
OUT="$ROOT/openclaw-rs-$VERSION${OPENCLAW_RS_SUFFIX:-}.tar.gz"
tar --hard-dereference -czf "$OUT" -C "$WORK/stage" openclaw-rs-kit
# Hard gate: the published archive must contain zero hard-link entries.
HARDLINKS="$(tar -tvzf "$OUT" | awk '$1 ~ /^h/ {n++} END {print n+0}')"
echo "hard-link entries in archive: $HARDLINKS"
if [ "$HARDLINKS" != "0" ]; then
  echo "ERROR: archive contains hard links; refusing to publish" >&2
  exit 1
fi
sha256sum "$OUT"
ls -lh "$OUT"
