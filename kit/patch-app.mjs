#!/usr/bin/env node
// Re-applies the RS compatibility layer to a freshly installed app tree.
// Usage: node patch-app.mjs <app-dir>
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";

const appDir = process.argv[2];
if (!appDir) {
  console.error("usage: patch-app.mjs <app-dir>");
  process.exit(2);
}

// @lydell/node-pty has no android-arm64 prebuild and throws at import time.
// Replace it with an importable stub: PTY-backed terminal exec is disabled
// with a clear error, while ordinary (non-PTY) exec keeps working.
const ptyEntry = join(appDir, "node_modules", "@lydell", "node-pty", "index.js");
if (!existsSync(ptyEntry)) {
  console.error(`missing ${ptyEntry}`);
  process.exit(1);
}
const stub = `"use strict";
// RS kit stub: @lydell/node-pty publishes no android-arm64 binary.
// Importing must not crash the gateway; spawning a PTY is disabled.
function disabled() {
  throw new Error(
    "PTY terminal exec is disabled in the OpenClaw RS kit " +
      "(no android-arm64 node-pty binary). Use ordinary exec instead."
  );
}
module.exports = {
  spawn: disabled,
  fork: disabled,
  open: disabled,
  createTerminal: disabled,
  native: undefined,
};
`;
const current = readFileSync(ptyEntry, "utf8");
if (current !== stub) writeFileSync(ptyEntry, stub);
console.log("patched @lydell/node-pty -> RS stub (PTY exec disabled)");
