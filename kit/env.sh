# Shared environment for the OpenClaw RS kit. Sourced by start/stop/openclaw.
BASE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
export OPENCLAW_STATE_DIR="$BASE/data"
export OPENCLAW_CONFIG_PATH="$BASE/data/openclaw.json"
export OPENCLAW_WORKSPACE_DIR="$BASE/workspace"
export TMPDIR="$BASE/tmp"
export OPENCLAW_NO_AUTO_UPDATE=1
export DO_NOT_TRACK=1
mkdir -p "$BASE/data" "$BASE/workspace" "$BASE/tmp" "$BASE/logs"
chmod 700 "$BASE/data" "$BASE/tmp" 2>/dev/null || true
NODE_OPTIONS="--require $BASE/bionic-bypass.cjs${NODE_OPTIONS:+ $NODE_OPTIONS}"
export NODE_OPTIONS
