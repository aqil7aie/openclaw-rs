#!/bin/sh
# Installs/upgrades the OpenClaw RS kit into ~/openclaw-rs.
# Data (~/openclaw-rs/data) and workspace are never touched on upgrade.
set -eu
SRC="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
DEST="${OPENCLAW_RS_HOME:-$HOME/openclaw-rs}"

command -v node >/dev/null 2>&1 || {
  echo "Node.js not found in this Termux. OpenClaw needs Node >=24.16 <25 or >=26.1."
  exit 1
}
node -e '
const [maj, min] = process.versions.node.split(".").map(Number);
const ok = (maj === 24 && min >= 16) || maj >= 26;
if (!ok) { console.error("Node " + process.versions.node + " is too old/new; need >=24.16 <25 or >=26.1"); process.exit(1); }
'

mkdir -p "$DEST/data" "$DEST/workspace" "$DEST/tmp" "$DEST/logs"
chmod 700 "$DEST/data" "$DEST/tmp"

# Stage the new app beside the old one, verify it, then swap.
STAGE="$DEST/.app-new.$$"
rm -rf "$STAGE"
mkdir -p "$STAGE"
# Never recreate hard links: Android/Termux may refuse them (Permission
# denied). Copy file contents independently; symlinks stay symlinks.
cp -R -P --preserve=mode,timestamps --no-preserve=links "$SRC/app/." "$STAGE/"
for f in env.sh openclaw start stop bionic-bypass.cjs patch-app.mjs harden-config.mjs README.md; do
  [ -f "$SRC/$f" ] && cp -p "$SRC/$f" "$DEST/$f"
done
chmod +x "$DEST/openclaw" "$DEST/start" "$DEST/stop"

OPENCLAW_STATE_DIR="$DEST/data" OPENCLAW_CONFIG_PATH="$DEST/data/openclaw.json" \
OPENCLAW_WORKSPACE_DIR="$DEST/workspace" TMPDIR="$DEST/tmp" \
OPENCLAW_NO_AUTO_UPDATE=1 DO_NOT_TRACK=1 \
NODE_OPTIONS="--require $DEST/bionic-bypass.cjs" \
  node "$STAGE/node_modules/openclaw/openclaw.mjs" --version

if [ -d "$DEST/app" ]; then
  rm -rf "$DEST/.app-old"
  mv "$DEST/app" "$DEST/.app-old"
fi
mv "$STAGE" "$DEST/app"
rm -rf "$DEST/.app-old"

# First-time setup only: local gateway, loopback, random token, no provider.
if [ ! -f "$DEST/data/openclaw.json" ]; then
  if [ ! -f "$DEST/data/gateway-token" ]; then
    node -e "console.log(require('node:crypto').randomBytes(24).toString('hex'))" >"$DEST/data/gateway-token"
    chmod 600 "$DEST/data/gateway-token"
  fi
  TOKEN="$(cat "$DEST/data/gateway-token")"
  OPENCLAW_STATE_DIR="$DEST/data" OPENCLAW_CONFIG_PATH="$DEST/data/openclaw.json" \
  OPENCLAW_WORKSPACE_DIR="$DEST/workspace" TMPDIR="$DEST/tmp" \
  OPENCLAW_NO_AUTO_UPDATE=1 DO_NOT_TRACK=1 \
  NODE_OPTIONS="--require $DEST/bionic-bypass.cjs" \
    node "$DEST/app/node_modules/openclaw/openclaw.mjs" onboard \
      --non-interactive --accept-risk --mode local --auth-choice skip \
      --gateway-bind loopback --gateway-port 18789 --gateway-auth token \
      --gateway-token "$TOKEN" \
      --skip-channels --skip-daemon --skip-health --skip-hooks \
      --skip-search --skip-skills --skip-ui \
      --workspace "$DEST/workspace" --json >/dev/null
  node "$DEST/harden-config.mjs" "$DEST/data/openclaw.json"
  chmod 600 "$DEST/data/openclaw.json" || true
fi

echo "OpenClaw RS installed in $DEST"
echo "Start:  $DEST/start"
echo "Stop:   $DEST/stop"
echo "Local:  http://127.0.0.1:18789"
echo "Gateway token file: $DEST/data/gateway-token"
