# OpenClaw RS kit

OpenClaw **2026.12.14** cooked for Termux RS (Android arm64), native Termux
only: no proot, no Ubuntu, no `pkg install` on the phone.

## Install (inside Termux RS)

One command downloads the release kit, extracts it, and installs it into
`~/openclaw-rs`. Upgrades replace only the app; `data/` and `workspace/`
are preserved.

## Run

- Start: `~/openclaw-rs/start`
- Stop: `~/openclaw-rs/stop`
- Dashboard: `http://127.0.0.1:18789`
- CLI: `~/openclaw-rs/openclaw <command>`
- Gateway token: `~/openclaw-rs/data/gateway-token` (generated on first
  install, never baked into the kit)

First start is slow (tens of seconds) and the gateway is heavy
(roughly 1 GB RSS in desktop testing). Give it time.

## Provider setup

No provider or key is included. After the first start, add one from the
dashboard settings, or run `~/openclaw-rs/openclaw onboard` in RS and
follow the prompts there. Keys stay on the phone.

## RS defaults and limits

- Gateway binds `127.0.0.1:18789` only, token auth, Tailscale off.
- Update checks and telemetry are off (`update.checkOnStart: false`,
  `telemetry.enabled: false`, plus env guards in the wrappers).
- New sessions start in `guarded` permission mode; exec mode is `ask`;
  `apply_patch` is workspace-only. Change these in the dashboard if wanted.
- `@lydell/node-pty` has no android-arm64 binary, so PTY-backed terminal
  exec is disabled by a stub with a clear error. Ordinary exec still works.
- `sqlite-vec` has no android-arm64 binary, so vector memory search is
  degraded/unavailable; OpenClaw reports this itself and keeps running.
- `@openclaw/fs-safe` / `@openclaw/proc-safe` native helpers have no
  android-arm64 build; their portable fallbacks are used.
- `esbuild` and `resvg` ship real android-arm64 binaries and are included.
- Browser automation needs a Chromium the kit does not bundle.

## Recooking a new version

`build-kit.sh <version>` installs the official npm package targeted at
android-arm64 with lifecycle scripts disabled, re-applies `kit/patch-app.mjs`,
and packs `openclaw-rs-<version>.tar.gz`. Verify the npm `dist.shasum`
before publishing.

The archive must contain **zero hard-link entries**: Bun deduplicates
`node_modules` with hard links, and tar inside Termux refuses to create
them (`Permission denied`, seen on a real phone with the first kit).
`build-kit.sh` dereferences hard links into independent files, packs with
`--hard-dereference`, and fails if any hard-link entry remains in the
archive listing. `install.sh` likewise copies with
`cp -R -P --preserve=mode,timestamps --no-preserve=links` so it never recreates them on the phone.
